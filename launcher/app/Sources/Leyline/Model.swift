// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Observation

/// Per-game launch options. Field names match the JSON the `leyline` CLI reads.
struct GameOptions: Codable, Equatable {
    var fps_limit: Int = 60
    var hud: Bool = false
    var game_mode: Bool = true
    var msync: Bool = true
    var server_priority: Bool = true
    var shader_compiler: String = "leyline"
    var microsoft_compiler_dll: String? = nil
    var dll_overrides: String? = nil
    var winedebug: String? = nil
    // Windows and Mac settings. nil leaves Wine's default; the CLI writes them into the bottle at launch.
    var windows_version: String? = nil      // win11, win10, win81, win8, win7, vista, winxp64, winxp
    var option_as_alt: String? = nil        // off, left, right, both
    var command_as_ctrl: String? = nil      // off, left, right, both
    var retina: Bool? = nil                 // whole bottle
    var virtual_desktop: String? = nil      // "1920x1080", or nil / "off"
    var video: Bool = true                  // cutscenes and in-game video, through GStreamer
    var dlss: Bool = false                  // NVIDIA DLSS through MetalFX (D3DMetal, DXMT)
    var avx: Bool = true                    // Rosetta tells the game the CPU has AVX
    var vulkan: String? = nil               // DXVK's Vulkan driver: nil (MoltenVK) or "kosmickrisp"
    var hidden: Bool = false                // hidden from the library

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func flag(_ k: CodingKeys, _ d: Bool) -> Bool {
            if let b = try? c.decode(Bool.self, forKey: k) { return b }
            if let i = try? c.decode(Int.self, forKey: k) { return i != 0 }
            if let s = try? c.decode(String.self, forKey: k) { return ["1", "true", "yes", "on"].contains(s.lowercased()) }
            return d
        }
        fps_limit = (try? c.decode(Int.self, forKey: .fps_limit))
            ?? (try? c.decode(String.self, forKey: .fps_limit)).flatMap { Int($0) } ?? 60
        hud = flag(.hud, false)
        game_mode = flag(.game_mode, true)
        msync = flag(.msync, true)
        server_priority = flag(.server_priority, true)
        shader_compiler = (try? c.decode(String.self, forKey: .shader_compiler)) ?? "leyline"
        microsoft_compiler_dll = try? c.decode(String.self, forKey: .microsoft_compiler_dll)
        dll_overrides = try? c.decode(String.self, forKey: .dll_overrides)
        winedebug = try? c.decode(String.self, forKey: .winedebug)
        windows_version = try? c.decode(String.self, forKey: .windows_version)
        option_as_alt = try? c.decode(String.self, forKey: .option_as_alt)
        command_as_ctrl = try? c.decode(String.self, forKey: .command_as_ctrl)
        retina = c.contains(.retina) ? flag(.retina, false) : nil
        virtual_desktop = (try? c.decode(String.self, forKey: .virtual_desktop)).flatMap { $0 == "off" ? nil : $0 }
        video = flag(.video, true)
        dlss = flag(.dlss, false)
        avx = flag(.avx, true)
        vulkan = try? c.decode(String.self, forKey: .vulkan)
        hidden = flag(.hidden, false)
    }
}

enum Rating: String, Codable, CaseIterable {
    case flawless, playable, tweaks, broken, untested
}

/// One game: `<id>.json` in the games folder.
struct Game: Codable, Identifiable, Equatable {
    var id: String = ""                 // file name, not stored in the JSON
    var name: String
    var prefix: String                  // the bottle (WINEPREFIX), a macOS path
    var exe: String                     // Windows path of the program to start
    var workdir: String?                // macOS path to start in
    var processes: String?              // comma-separated process names, for "is it running"
    var backend: String = "d3dmetal"
    var rating: Rating = .untested
    var art: String?                    // optional local image to use as the cover
    var steam_appid: Int?               // for store art; found by name, editable
    var args: String?                   // launch arguments, split the way a shell would
    var last_played: Date?
    var options: GameOptions = GameOptions()

    enum CodingKeys: String, CodingKey {
        case name, prefix, exe, workdir, processes, backend, rating, art, steam_appid, args, last_played, options
    }

    init(name: String, prefix: String, exe: String) {
        self.name = name; self.prefix = prefix; self.exe = exe
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        prefix = try c.decode(String.self, forKey: .prefix)
        exe = try c.decode(String.self, forKey: .exe)
        workdir = try c.decodeIfPresent(String.self, forKey: .workdir)
        processes = try c.decodeIfPresent(String.self, forKey: .processes)
        backend = try c.decodeIfPresent(String.self, forKey: .backend) ?? "d3dmetal"
        rating = (try? c.decodeIfPresent(Rating.self, forKey: .rating)) ?? .untested
        art = try c.decodeIfPresent(String.self, forKey: .art)
        steam_appid = try? c.decodeIfPresent(Int.self, forKey: .steam_appid)
        args = try? c.decodeIfPresent(String.self, forKey: .args)
        last_played = try? c.decodeIfPresent(Date.self, forKey: .last_played)
        options = (try? c.decodeIfPresent(GameOptions.self, forKey: .options)) ?? GameOptions()
    }

    var backendLabel: String {
        switch backend {
        case "auto": return "Automatic"
        case "d3dmetal": return "D3DMetal"
        case "dxmt": return "DXMT"
        case "dxvk": return "DXVK"
        default: return "wined3d"
        }
    }
}

/// Global settings: `config.json`.
struct LeylineConfig: Codable, Equatable {
    var runtime: String = ""            // install dir of the Leyline Wine build (has bin/wine)
    var gptk: String? = nil             // Apple's Game Porting Toolkit, imported by you
    var default_bottle: String? = nil   // where new games and opened Windows files go
}

enum RunState: Equatable {
    case stopped
    case launching
    case running(pids: [Int])
    case quitting(pids: [Int])

    var isActive: Bool { self != .stopped }
}

enum Paths {
    static var home: URL {
        if let env = ProcessInfo.processInfo.environment["LEYLINE_HOME"], !env.isEmpty {
            return URL(fileURLWithPath: env, isDirectory: true)
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Leyline", isDirectory: true)
    }
    static var games: URL { home.appendingPathComponent("games", isDirectory: true) }
    static var config: URL { home.appendingPathComponent("config.json") }

    /// The CLI ships inside the app bundle; LEYLINE_CLI overrides it for development.
    static var cli: URL {
        if let env = ProcessInfo.processInfo.environment["LEYLINE_CLI"], !env.isEmpty {
            return URL(fileURLWithPath: env)
        }
        return Bundle.main.url(forResource: "leyline", withExtension: nil)
            ?? URL(fileURLWithPath: "/usr/local/bin/leyline")
    }
}

/// Makes a file-name-safe id from a game name: "Blood Strike" -> "blood-strike".
func makeGameID(_ name: String, existing: Set<String>) -> String {
    let base = name.lowercased()
        .map { $0.isASCII && ($0.isLetter || $0.isNumber) ? String($0) : "-" }
        .joined()
        .split(separator: "-").joined(separator: "-")
    var id = base.isEmpty ? "game" : String(base.prefix(40))
    var n = 2
    while existing.contains(id) { id = "\(base)-\(n)"; n += 1 }
    return id
}
