// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import Foundation
import Observation

struct UninstallPlan {
    var wholeBottle: Bool
    var path: String
    var size: String
}

struct CLIResult {
    var status: Int32
    var stdout: String
    var stderr: String
}

/// Runs the `leyline` CLI off the main thread. Every launch goes through it, so the app,
/// scripts and the terminal behave the same.
func runCLI(_ args: [String]) async -> CLIResult {
    await withCheckedContinuation { cont in
        DispatchQueue.global(qos: .userInitiated).async {
            let p = Process()
            p.executableURL = Paths.cli
            p.arguments = args
            let out = Pipe(), err = Pipe()
            p.standardOutput = out
            p.standardError = err
            p.standardInput = FileHandle.nullDevice
            do { try p.run() } catch {
                cont.resume(returning: CLIResult(status: -1, stdout: "",
                    stderr: "Couldn't start the leyline tool at \(Paths.cli.path): \(error.localizedDescription)"))
                return
            }
            // Read both pipes before waiting, so a full pipe can't stall the tool.
            var errData = Data()
            let group = DispatchGroup()
            group.enter()
            DispatchQueue.global().async { errData = err.fileHandleForReading.readDataToEndOfFile(); group.leave() }
            let outData = out.fileHandleForReading.readDataToEndOfFile()
            group.wait()
            p.waitUntilExit()
            cont.resume(returning: CLIResult(
                status: p.terminationStatus,
                stdout: String(decoding: outData, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines),
                stderr: String(decoding: errData, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)))
        }
    }
}

@MainActor
@Observable
final class Library {
    var games: [Game] = []
    var states: [String: RunState] = [:]
    var config = LeylineConfig()
    var alert: String?
    var recent: [RecentItem] = []

    static let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()

    private var timer: Timer?
    private var launchStarted: [String: Date] = [:]
    private var quitStarted: [String: Date] = [:]
    private var polling = false

    init() {
        reload()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.poll() }
        }
        Task { await poll() }
    }

    // MARK: Files

    private var brokenFiles: Set<String> = []

    func reload() {
        let fm = FileManager.default
        try? fm.createDirectory(at: Paths.games, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: Paths.config),
           let c = try? Self.decoder.decode(LeylineConfig.self, from: data) {
            config = c
        }
        let files = (try? fm.contentsOfDirectory(at: Paths.games, includingPropertiesForKeys: nil)) ?? []
        var loaded: [Game] = []
        var broken: [String] = []
        for url in files where url.pathExtension == "json" {
            guard let data = try? Data(contentsOf: url),
                  var g = try? Self.decoder.decode(Game.self, from: data) else {
                broken.append(url.lastPathComponent); continue
            }
            g.id = url.deletingPathExtension().lastPathComponent
            loaded.append(g)
        }
        games = loaded.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        loadRecent()
        // Say once which files couldn't be read, instead of hiding them.
        let newBroken = Set(broken).subtracting(brokenFiles)
        brokenFiles = Set(broken)
        if !newBroken.isEmpty {
            alert = "Leyline couldn't read \(newBroken.sorted().joined(separator: ", ")) in \(Paths.games.path). It needs at least a name, prefix and exe."
        }
    }

    /// Ids already taken on disk, including files the app couldn't read.
    private var takenIDs: Set<String> {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: Paths.games.path)) ?? []
        return Set(files.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) })
    }

    private static let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return enc
    }()

    private func write<T: Encodable>(_ value: T, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Self.encoder.encode(value).write(to: url, options: .atomic)
    }

    /// Writes a game without losing anything the app doesn't know about: keys written by hand or
    /// by a newer Leyline are kept, and only the fields the app owns are replaced.
    private func writeGame(_ g: Game) throws {
        let url = Paths.games.appendingPathComponent("\(g.id).json")
        var merged = (try? Data(contentsOf: url))
            .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
        let mine = try JSONSerialization.jsonObject(with: Self.encoder.encode(g)) as? [String: Any] ?? [:]
        let gameKeys = ["name", "prefix", "exe", "workdir", "processes", "backend", "rating", "art", "steam_appid", "args", "last_played"]
        let optionKeys = ["fps_limit", "hud", "game_mode", "msync", "server_priority", "shader_compiler",
                          "microsoft_compiler_dll", "dll_overrides", "winedebug",
                          "windows_version", "option_as_alt", "command_as_ctrl", "retina", "virtual_desktop", "video",
                          "dlss", "avx", "vulkan", "hidden"]
        for k in gameKeys { merged[k] = mine[k] }                      // nil removes a cleared field
        var options = merged["options"] as? [String: Any] ?? [:]
        let myOptions = mine["options"] as? [String: Any] ?? [:]
        for k in optionKeys { options[k] = myOptions[k] }
        merged["options"] = options
        let data = try JSONSerialization.data(withJSONObject: merged,
                                              options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        try FileManager.default.createDirectory(at: Paths.games, withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    @discardableResult
    func save(_ game: Game) -> String? {
        var g = game
        if g.id.isEmpty { g.id = makeGameID(g.name, existing: takenIDs) }
        do {
            try writeGame(g)
            reload()
            return g.id
        } catch {
            alert = "Couldn't save \(g.name): \(error.localizedDescription)"
            return nil
        }
    }

    /// A new game gets Leyline's known fixes for its program, as `leyline add` gives them.
    func applyKnownFixes(_ id: String) {
        Task {
            let r = await runCLI(["fixes", id, "apply"])
            if r.status == 0 { reload() }
        }
    }

    /// Changes one game in place and writes it straight away (settings save as you change them).
    func update(_ id: String, _ change: (inout Game) -> Void) {
        guard let i = games.firstIndex(where: { $0.id == id }) else { return }
        var g = games[i]
        change(&g)
        guard g != games[i] else { return }
        games[i] = g
        do { try writeGame(g) }
        catch { alert = "Couldn't save \(g.name): \(error.localizedDescription)" }
    }

    func remove(_ game: Game) {
        try? FileManager.default.removeItem(at: Paths.games.appendingPathComponent("\(game.id).json"))
        reload()
    }

    /// What uninstalling would move to the Trash: the whole bottle when no other game uses it,
    /// else the game's own folder. Nil, with the reason in `alert`, when there's nothing safe to take.
    func uninstallPlan(_ game: Game) async -> UninstallPlan? {
        let r = await runCLI(["uninstall", game.id, "--dry-run"])
        let f = r.stdout.components(separatedBy: "\t")
        guard r.status == 0, f.count >= 2 else {
            alert = r.stderr.isEmpty ? "Leyline can't uninstall \(game.name)." : r.stderr
            return nil
        }
        return UninstallPlan(wholeBottle: f[0] == "bottle", path: f[1], size: f.count > 2 ? f[2] : "")
    }

    /// Removes the game and moves its files to the Trash, where they can be put back.
    func uninstall(_ game: Game) {
        Task {
            let r = await runCLI(["uninstall", game.id, "--yes"])
            if r.status != 0 { alert = r.stderr.isEmpty ? "Couldn't uninstall \(game.name)." : r.stderr }
            reload()
        }
    }

    /// Writes the settings the app knows and keeps every other key (dxmt, dxvk, gstreamer, ...),
    /// which the CLI owns.
    func saveConfig(_ c: LeylineConfig) {
        do {
            var merged = (try? Data(contentsOf: Paths.config))
                .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
            let mine = try JSONSerialization.jsonObject(with: Self.encoder.encode(c)) as? [String: Any] ?? [:]
            for k in ["runtime", "gptk", "default_bottle"] { merged[k] = mine[k] }
            let data = try JSONSerialization.data(withJSONObject: merged,
                                                  options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
            try FileManager.default.createDirectory(at: Paths.home, withIntermediateDirectories: true)
            try data.write(to: Paths.config, options: .atomic)
            config = c
        } catch { alert = "Couldn't save settings: \(error.localizedDescription)" }
    }

    func state(_ game: Game) -> RunState { states[game.id] ?? .stopped }

    // MARK: Running games

    private static let launchWindow: TimeInterval = 45
    /// How long a normal quit gets before Leyline ends the game itself (a hung game never answers).
    private static let quitWindow: TimeInterval = 10

    func play(_ game: Game) {
        guard !state(game).isActive else { return }
        states[game.id] = .launching
        launchStarted[game.id] = Date()
        update(game.id) { $0.last_played = Date() }
        Task {
            let r = await runCLI(["run", game.id])
            if r.status != 0 {
                states[game.id] = .stopped
                launchStarted[game.id] = nil
                alert = r.stderr.isEmpty ? "\(game.name) didn't start." : r.stderr
            }
            await poll()
        }
    }

    /// A normal quit, as if you pressed Cmd-Q in the game, sent to every one of its processes.
    func quit(_ game: Game) {
        guard case .running(let pids) = state(game) else { return }
        states[game.id] = .quitting(pids: pids)
        quitStarted[game.id] = Date()
        let sent = pids.filter { NSRunningApplication(processIdentifier: pid_t($0))?.terminate() == true }
        if sent.count < pids.count {
            Task {
                let r = await runCLI(["stop", game.id])
                if r.status != 0 { alert = r.stderr.isEmpty ? "Couldn't quit \(game.name)." : r.stderr }
            }
        }
    }

    /// Ends every Wine process in the game's bottle. Unsaved progress is lost.
    func forceQuit(_ game: Game) {
        guard state(game) != .launching else { return }
        Task {
            let r = await runCLI(["stop", game.id, "--force"])
            if r.status != 0, !r.stderr.isEmpty { alert = r.stderr }
            quitStarted[game.id] = nil
            await poll()
        }
    }

    /// Once the game is gone, ends what it left in its bottle (services, a stuck winedevice.exe),
    /// so nothing keeps running in the background or blocks the next launch.
    private func endBottle(_ game: Game) {
        Task { _ = await runCLI(["stop", game.id, "--bottle"]) }
    }

    /// True once a quit has had time to work, so the page can offer Force Quit.
    func quitIsSlow(_ game: Game) -> Bool {
        guard let t = quitStarted[game.id] else { return false }
        return Date().timeIntervalSince(t) > 8
    }

    func showLog(_ game: Game) {
        Task {
            let r = await runCLI(["logs", game.id])
            if r.status == 0, !r.stdout.isEmpty {
                NSWorkspace.shared.open([URL(fileURLWithPath: r.stdout)],
                    withApplicationAt: URL(fileURLWithPath: "/System/Applications/Utilities/Console.app"),
                    configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
            } else {
                alert = r.stderr.isEmpty ? "No log yet for \(game.name)." : r.stderr
            }
        }
    }

    func poll() async {
        guard !polling, !games.isEmpty else { return }
        polling = true
        defer { polling = false }
        var running: [String: [Int]] = [:]
        for g in games {
            let r = await runCLI(["status", g.id])
            if r.status == 0 {
                let pids = r.stdout.split(separator: " ").dropFirst().compactMap { Int($0) }
                if !pids.isEmpty { running[g.id] = pids }
            }
        }
        let now = Date()
        for g in games {
            let state = self.state(g)
            if let pids = running[g.id] {
                launchStarted[g.id] = nil
                if case .quitting = state, let t = quitStarted[g.id] {
                    if now.timeIntervalSince(t) < Self.quitWindow {
                        states[g.id] = .quitting(pids: pids)
                    } else {
                        // The game didn't answer the quit (it's hung, or busy): end it and its bottle.
                        quitStarted[g.id] = now          // stay "Quitting…"; tries again if needed
                        states[g.id] = .quitting(pids: pids)
                        Task { _ = await runCLI(["stop", g.id, "--force"]) }
                    }
                } else {
                    states[g.id] = .running(pids: pids)
                }
            } else if state == .launching, let t = launchStarted[g.id] {
                if now.timeIntervalSince(t) >= Self.launchWindow {
                    states[g.id] = .stopped
                    launchStarted[g.id] = nil
                    alert = "Leyline started \(g.name), but didn't see it running. If it opened, set its Processes in the game's settings so Leyline can find it; otherwise check its log."
                }
            } else {
                if case .running = state { endBottle(g) }
                if case .quitting = state { endBottle(g) }
                states[g.id] = .stopped
                launchStarted[g.id] = nil
                quitStarted[g.id] = nil
            }
        }
    }
}
