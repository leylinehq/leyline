// SPDX-License-Identifier: GPL-3.0-or-later
// Windows files from Finder, recent files, bottles, launchers, ratings and updates. Each one goes
// through the leyline CLI, like everything else the app does.
import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Files Finder asks Leyline to open (a double-clicked .exe, .msi or .lnk, or one dropped on the Dock
/// icon). They can arrive before the window exists, so they wait here until the library is ready.
final class AppDelegate: NSObject, NSApplicationDelegate {
    @MainActor static var openHandler: (([URL]) -> Void)? {
        didSet { if let h = openHandler, !pending.isEmpty { h(pending); pending = [] } }
    }
    @MainActor static var pending: [URL] = []

    @MainActor func application(_ application: NSApplication, open urls: [URL]) {
        if let h = Self.openHandler { h(urls) } else { Self.pending += urls }
    }
}

/// Leyline runs as one copy with one window.
enum SingleInstance {
    /// Run before any window exists. A command given to the app's program file (`Leyline help`, as a
    /// script or another app might run it) goes to the leyline command, with its output and exit code,
    /// and opens nothing. A second copy hands over to the one already running and quits. Files opened
    /// from Finder arrive as Apple events, not arguments, so they still reach the running copy.
    static func enforce() {
        let args = Array(CommandLine.arguments.dropFirst())
        if let first = args.first, !first.hasPrefix("-") {
            guard let cli = Bundle.main.url(forResource: "leyline", withExtension: nil) else {
                FileHandle.standardError.write(Data("Leyline: the leyline command is missing from the app.\n".utf8))
                exit(64)
            }
            var argv: [UnsafeMutablePointer<CChar>?] = ([cli.path] + args).map { strdup($0) }
            argv.append(nil)
            execv(cli.path, argv)
            FileHandle.standardError.write(Data("Leyline: couldn't run \(cli.path)\n".utf8))
            exit(126)
        }
        let me = ProcessInfo.processInfo.processIdentifier
        guard let id = Bundle.main.bundleIdentifier,
              let other = NSRunningApplication.runningApplications(withBundleIdentifier: id)
                .filter({ $0.processIdentifier != me && !$0.isTerminated })
                .min(by: { ($0.launchDate ?? .distantPast) < ($1.launchDate ?? .distantPast) })
        else { return }
        other.activate()
        exit(0)
    }
}

struct RecentItem: Identifiable, Equatable {
    var id: String { file }
    var time: Date
    var bottle: String
    var file: String
}

extension Library {
    // MARK: Windows files

    /// Opens Windows programs, installers, shortcuts or documents in a bottle (`leyline start`).
    func openWindowsFiles(_ urls: [URL]) {
        for url in urls {
            Task {
                let r = await runCLI(["start", url.path])
                if r.status != 0 { alert = r.stderr.isEmpty ? "Couldn't open \(url.lastPathComponent)." : r.stderr }
                loadRecent()
            }
        }
    }

    func chooseAndOpenWindowsFile() {
        let panel = NSOpenPanel()
        panel.message = "Choose a Windows program, installer or shortcut to open"
        panel.allowedContentTypes = Self.windowsTypes
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { openWindowsFiles([url]) }
    }

    static var windowsTypes: [UTType] {
        ["exe", "msi", "lnk", "bat"].compactMap { UTType(filenameExtension: $0) }
    }

    /// The recent list `leyline start` keeps: <time>\t<bottle>\t<file> per line, newest first.
    func loadRecent() {
        let url = Paths.home.appendingPathComponent("recent")
        let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        recent = text.split(separator: "\n").compactMap { line in
            let f = line.split(separator: "\t", maxSplits: 2).map(String.init)
            guard f.count == 3, let t = TimeInterval(f[0]) else { return nil }
            return RecentItem(time: Date(timeIntervalSince1970: t), bottle: f[1], file: f[2])
        }
    }

    func openRecent(_ item: RecentItem) {
        Task {
            let r = await runCLI(["start", "--bottle", item.bottle, item.file])
            if r.status != 0 { alert = r.stderr }
            loadRecent()
        }
    }

    func clearRecent() {
        Task { _ = await runCLI(["recent", "clear"]); loadRecent() }
    }

    // MARK: Bottles

    var defaultBottle: String {
        config.default_bottle ?? Paths.home.appendingPathComponent("Bottles/default").path
    }

    /// Runs a `leyline bottle ...` command and shows what went wrong, or `done` when it worked.
    func bottleCommand(_ args: [String], done: String? = nil) {
        Task {
            let r = await runCLI(["bottle"] + args)
            if r.status != 0 { alert = r.stderr.isEmpty ? "That didn't work." : r.stderr }
            else if let done { alert = done }
            reload()
        }
    }

    func newBottle() {
        let a = NSAlert()
        a.messageText = "New Bottle"
        a.informativeText = "A bottle is a Windows C: drive of its own. Give it a name."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        field.placeholderString = "Office"
        a.accessoryView = field
        a.addButton(withTitle: "Create")
        a.addButton(withTitle: "Cancel")
        a.window.initialFirstResponder = field
        guard a.runModal() == .alertFirstButtonReturn else { return }
        let name = field.stringValue.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        bottleCommand(["new", name], done: "Made the bottle \(name).")
    }

    func runInstaller() {
        let panel = NSOpenPanel()
        panel.message = "Choose a Windows installer, or a folder or disc image with one"
        panel.canChooseDirectories = true
        panel.allowedContentTypes = Self.windowsTypes + [.diskImage, .folder]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        bottleCommand(["setup", defaultBottle, url.path])
    }

    func rebuildPrograms() {
        Task {
            let r = await runCLI(["programs", defaultBottle, "rebuild"])
            alert = r.status == 0 ? r.stdout : r.stderr
        }
    }

    // MARK: Games

    func makeLauncher(_ game: Game) {
        Task {
            let r = await runCLI(["launcher", game.id])
            if r.status == 0 {
                NSWorkspace.shared.selectFile(r.stdout, inFileViewerRootedAtPath: "")
            } else {
                alert = r.stderr
            }
        }
    }

    func rate(_ game: Game) {
        guard game.rating != .untested else {
            alert = "Choose how well \(game.name) runs under Compatibility first, then share it."
            return
        }
        Task {
            let r = await runCLI(["rate", game.id])
            if r.status != 0 { alert = r.stderr }
        }
    }

    // MARK: Updates

    func checkForUpdates(preview: Bool) {
        Task {
            let r = await runCLI(["update"] + (preview ? ["--preview"] : []))
            guard r.status == 0 else { alert = r.stderr.isEmpty ? "Couldn't check for updates." : r.stderr; return }
            guard r.stdout.contains("is out") else { alert = r.stdout; return }
            let a = NSAlert()
            a.messageText = "A new Leyline is out"
            a.informativeText = r.stdout.split(separator: "\n").first.map(String.init) ?? r.stdout
            a.addButton(withTitle: "Install and Restart")
            a.addButton(withTitle: "Later")
            guard a.runModal() == .alertFirstButtonReturn else { return }
            let i = await runCLI(["update", "--install"] + (preview ? ["--preview"] : []))
            guard i.status == 0 else { alert = i.stderr; return }
            // Open the new copy and quit this one.
            let app = Bundle.main.bundleURL
            let cfg = NSWorkspace.OpenConfiguration(); cfg.createsNewApplicationInstance = true
            NSWorkspace.shared.openApplication(at: app, configuration: cfg) { _, _ in
                DispatchQueue.main.async { NSApp.terminate(nil) }
            }
        }
    }
}

/// The community's rating of one game, from Leyline's shared ratings.
struct CommunityRating: View {
    var game: Game
    @State private var text: String? = nil

    var body: some View {
        Group {
            if let text { Text(text).foregroundStyle(.secondary) } else { Text("—").foregroundStyle(.tertiary) }
        }
        .task(id: game.id) {
            let r = await runCLI(["ratings", game.id])
            if r.status == 0 {
                let f = r.stdout.split(separator: "\t").map(String.init)
                if f.count >= 2, let rating = Rating(rawValue: f[0]) {
                    text = "\(rating.glyph)  \(rating.word) · \(f[1]) report\(f[1] == "1" ? "" : "s")"
                }
            } else if r.status == 3 {
                text = "Not rated yet"
            }
        }
    }
}

// MARK: Menus

struct WindowsFileCommands: Commands {
    var library: Library
    @AppStorage("showHiddenGames") private var showHidden = false

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("Open Windows Program…") { library.chooseAndOpenWindowsFile() }.keyboardShortcut("o")
            Menu("Open Recent") {
                ForEach(library.recent) { item in
                    Button(URL(fileURLWithPath: item.file).lastPathComponent) { library.openRecent(item) }
                }
                if !library.recent.isEmpty { Divider() }
                Button("Clear Menu") { library.clearRecent() }.disabled(library.recent.isEmpty)
            }
        }
        CommandGroup(after: .sidebar) {
            Toggle("Show Hidden Games", isOn: $showHidden)
        }
        CommandMenu("Bottle") {
            Button("New Bottle…") { library.newBottle() }
            Button("Run an Installer…") { library.runInstaller() }
            Divider()
            Menu("Control Panels") {
                ForEach(Self.panels, id: \.0) { p in
                    Button(p.1) { library.bottleCommand(["panel", library.defaultBottle, p.0]) }
                }
            }
            Button("Make Mac Apps for Its Start Menu") { library.rebuildPrograms() }
            Divider()
            Button("Repair Bottle") { library.bottleCommand(["repair", library.defaultBottle], done: "Repaired the bottle.") }
            Button("Show Bottles in Finder") {
                NSWorkspace.shared.open(Paths.home.appendingPathComponent("Bottles"))
            }
        }
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") {
                library.checkForUpdates(preview: UserDefaults.standard.bool(forKey: "previewUpdates"))
            }
        }
    }

    static let panels: [(String, String)] = [
        ("winecfg", "Wine Settings"), ("control", "Control Panel"), ("programs", "Add or Remove Programs"),
        ("joystick", "Game Controllers"), ("internet", "Internet Settings"), ("regedit", "Registry Editor"),
        ("taskmgr", "Task Manager"), ("explorer", "File Explorer"), ("cmd", "Command Prompt"),
        ("reboot", "Restart Windows"),
    ]
}
