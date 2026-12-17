// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import SwiftUI

// MARK: Content

enum HelpKind { case tip, note, caution }

enum HelpBlock {
    case heading(String)
    case text(String)
    case steps([(title: String, text: String)])
    case items([(title: String, text: String)])
    case callout(HelpKind, String)
    case shortcuts([(keys: [String], text: String)])
    case paths([(title: String, path: String)])

    var searchable: [String] {
        switch self {
        case .heading(let t), .text(let t), .callout(_, let t): return [t]
        case .steps(let a), .items(let a): return a.flatMap { [$0.title, $0.text] }
        case .shortcuts(let a): return a.map(\.text)
        case .paths(let a): return a.flatMap { [$0.title, $0.path] }
        }
    }
}

struct HelpTopic: Identifiable {
    let id: String
    let group: String
    let title: String
    let symbol: String
    let lead: String
    let blocks: [HelpBlock]

    func matches(_ q: String) -> Bool {
        ([title, lead] + blocks.flatMap(\.searchable)).contains { $0.localizedCaseInsensitiveContains(q) }
    }
}

enum HelpContent {
    static let topics: [HelpTopic] = [
        HelpTopic(id: "start", group: "Basics", title: "Getting started", symbol: "sparkles",
                  lead: "Leyline runs Windows games on your Mac with its own build of Wine. Press Play and go: every setting saves as you change it.",
                  blocks: [
            .heading("Set up once"),
            .steps([
                ("Check the runtime", "The footer of the sidebar shows whether Leyline's Wine runtime is ready."),
                ("Import D3DMetal", "Open **Leyline → Settings** (⌘,) and choose the Game Porting Toolkit folder under D3DMetal. Leyline can't ship Apple's toolkit, so you download it from Apple yourself."),
                ("Add your game", "Press ⌘N and choose the game's program. Leyline fetches its icon and artwork."),
                ("Press Play", "Or press ⌘↩. The game's own settings are on its page."),
            ]),
            .callout(.tip, "D3DMetal is optional. Without it, pick the **wined3d** backend for a game: it needs nothing extra, but runs slower."),
        ]),
        HelpTopic(id: "add", group: "Basics", title: "Adding a game", symbol: "plus.square",
                  lead: "Games live in a Wine bottle: a folder that holds `drive_c` and `system.reg`. Pick the game's `.exe` from inside one and Leyline works out the rest.",
                  blocks: [
            .heading("Add it"),
            .steps([
                ("Open the sheet", "Choose **File → Add a Game…** (⌘N)."),
                ("Choose the program", "Click **Choose…** and pick the game's `.exe` inside its bottle."),
                ("Check the name", "Leyline fills it in from the file. Press **Add Game**."),
            ]),
            .heading("The program isn't in a bottle yet"),
            .text("If you pick an `.exe` outside a bottle, such as one in Downloads, the sheet offers **Copy into a Bottle…**. You choose the bottle, and Leyline copies that one file into its `Program Files (x86)` folder. Your original stays where it is."),
            .callout(.caution, "Only the `.exe` is copied. If the program needs other files next to it, copy its whole folder into the bottle yourself."),
            .heading("Icon and artwork"),
            .text("The icon comes from the program itself. Banner, logo and cover come from Steam's public store pages when the game is on Steam. If Leyline picked the wrong game, correct the **Steam app ID** on the game's page, then choose **Refresh Artwork** from the ••• menu."),
        ]),
        HelpTopic(id: "perf", group: "Game settings", title: "Performance", symbol: "gauge.with.dots.needle.67percent",
                  lead: "These switches sit on the game's page under Performance. Changes apply the next time you press Play.",
                  blocks: [
            .items([
                ("Frame-rate cap", "Stops the game drawing more frames than your display can show. Extra frames are never seen, only heat the Mac, and can cause stutter. The default is 60 fps."),
                ("Game Mode", "Runs the game so macOS recognises it as a game. In full screen, macOS gives it priority and trims background activity."),
                ("MSync", "Keeps thread synchronisation in shared memory so the game waits less. Turn it off if a game hangs right at launch."),
                ("Wine server priority", "Keeps Wine's background work from holding up frames."),
                ("Performance overlay", "Shows Apple's Metal HUD with the frame rate and frame times. It can't be hidden while the game runs."),
            ]),
        ]),
        HelpTopic(id: "graphics", group: "Game settings", title: "Graphics", symbol: "cube.transparent",
                  lead: "How the game's graphics reach your Mac's GPU.",
                  blocks: [
            .items([
                ("D3DMetal", "The fastest option for most modern games, DirectX 11 and 12. Needs the imported Game Porting Toolkit."),
                ("DXMT", "DirectX 10 and 11 straight to Metal. Try it when a game misbehaves on D3DMetal."),
                ("DXVK", "DirectX 9, 10 and 11 through Vulkan. The fast choice for older DirectX 9 games."),
                ("wined3d", "Wine's own translation. Works with every DirectX version and needs nothing extra, but is slower."),
                ("DirectX 12", "D3DMetal runs DirectX 12 best. With any other backend, DirectX 12 still works through Wine's vkd3d, at a lower feature level (11_0): enough for some games, not all."),
                ("Shader compiler: Leyline", "Leyline's own compiler. The default."),
                ("Shader compiler: Microsoft", "Uses the `D3DCompiler_47.dll` the game ships with. Choose that file when you select it."),
            ]),
        ]),
        HelpTopic(id: "quit", group: "Running games", title: "Quitting a game", symbol: "stop.circle",
                  lead: "Quit asks the game to close and Leyline tidies up behind it, so nothing is left running.",
                  blocks: [
            .items([
                ("Quit", "Asks the game to close, like pressing ⌘Q in it. If it doesn't answer within about ten seconds, Leyline ends it for you."),
                ("Cleaning up", "When the game has closed, Leyline also shuts down the background Wine processes left in its bottle, so nothing keeps running or blocks the next launch."),
                ("Force Quit", "In the ••• menu. Ends the game and everything in its bottle straight away. Unsaved progress is lost."),
            ]),
        ]),
        HelpTopic(id: "trouble", group: "Running games", title: "If something goes wrong", symbol: "wrench.and.screwdriver",
                  lead: "Find the symptom, then the fix.",
                  blocks: [
            .items([
                ("The game freezes soon after it starts", "It may be waiting on macOS for permission to use the microphone, for voice chat. Allow it in **System Settings → Privacy & Security → Microphone → Leyline**, then Quit and press Play again."),
                ("“Another program in the bottle is still running”", "Something from an earlier session is holding the bottle. Choose **Force Quit** from the ••• menu, then press Play again."),
                ("Play does nothing, or the game closes at once", "Open the ••• menu and choose **Show Log**. The log of the last launch has the reason."),
                ("Leyline doesn't show the game as running", "Check **Processes** on the game's page. It lists the program names Leyline looks for. A game that starts through a launcher needs the real game's name there too."),
                ("Wine runtime or D3DMetal isn't ready", "Open **Settings** (⌘,) and choose the missing folder."),
            ]),
        ]),
        HelpTopic(id: "files", group: "Reference", title: "Where things are kept", symbol: "folder",
                  lead: "Everything is plain files you can read, back up or delete.",
                  blocks: [
            .paths([
                ("Games and settings", "~/Library/Application Support/Leyline"),
                ("Logs, one per launch", "~/Library/Logs/Leyline"),
                ("Artwork (safe to delete)", "~/Library/Caches/org.leyline.Leyline"),
            ]),
            .callout(.note, "**Privacy.** Leyline searches Steam's public store by game name to find artwork, then downloads the images from Steam's image servers. Nothing else leaves your Mac."),
        ]),
        HelpTopic(id: "keys", group: "Reference", title: "Keyboard shortcuts", symbol: "keyboard",
                  lead: "The ones worth knowing.",
                  blocks: [
            .shortcuts([
                (["⌘", "N"], "Add a game"),
                (["⌘", "↩"], "Play the selected game"),
                (["⌘", ","], "Settings"),
                (["⌘", "F"], "Search the library"),
                (["⌘", "?"], "Leyline Help"),
            ]),
        ]),
    ]

    static let groups = ["Basics", "Game settings", "Running games", "Reference"]
}

// MARK: Window

struct HelpView: View {
    @State private var selection: String? = HelpContent.topics.first?.id
    @State private var search = ""

    private func topics(in group: String) -> [HelpTopic] {
        HelpContent.topics.filter { $0.group == group && (search.isEmpty || $0.matches(search)) }
    }

    private var anyResults: Bool { HelpContent.groups.contains { !topics(in: $0).isEmpty } }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(HelpContent.groups, id: \.self) { group in
                    let items = topics(in: group)
                    if !items.isEmpty {
                        Section(group) {
                            ForEach(items) { t in Label(t.title, systemImage: t.symbol).tag(t.id) }
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
            .overlay { if !anyResults { ContentUnavailableView.search(text: search) } }
        } detail: {
            if let topic = HelpContent.topics.first(where: { $0.id == selection }) {
                HelpTopicView(topic: topic).id(topic.id)
            } else {
                ContentUnavailableView("Pick a topic", systemImage: "questionmark.circle")
            }
        }
        .searchable(text: $search, placement: .sidebar, prompt: "Search help")
        .onChange(of: search) { _, _ in
            let visible = HelpContent.topics.filter { search.isEmpty || $0.matches(search) }
            if !visible.contains(where: { $0.id == selection }), let first = visible.first { selection = first.id }
        }
        .tint(Ley.ember)
        .preferredColorScheme(.dark)
        .frame(minWidth: 720, minHeight: 480)
    }
}

struct HelpTopicView: View {
    let topic: HelpTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                ForEach(Array(topic.blocks.enumerated()), id: \.offset) { _, block in
                    HelpBlockView(block: block)
                }
            }
            .frame(maxWidth: 600, alignment: .leading)
            .padding(.horizontal, 36).padding(.vertical, 32)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .navigationTitle(topic.title)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: topic.symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Ley.ember)
                .frame(width: 48, height: 48)
                .background(Ley.ember.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            Text(topic.title).font(.system(size: 30, weight: .bold))
            Text(.init(topic.lead))
                .font(.title3).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 6)
    }
}

struct HelpBlockView: View {
    let block: HelpBlock

    var body: some View {
        switch block {
        case .heading(let t):
            Text(t).font(.title3.weight(.semibold)).padding(.top, 8)
        case .text(let t):
            Text(.init(t)).fixedSize(horizontal: false, vertical: true)
        case .steps(let steps):
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(i + 1)")
                            .font(.system(.callout, design: .rounded).weight(.bold))
                            .foregroundStyle(Ley.onEmber)
                            .frame(width: 24, height: 24)
                            .background(Ley.ember, in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(step.title).font(.headline)
                            Text(.init(step.text)).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        case .items(let items):
            HelpCard {
                ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                    if i > 0 { Divider() }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title).font(.headline)
                        Text(.init(item.text)).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 12).padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        case .callout(let kind, let t):
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: kind.symbol).foregroundStyle(kind.color).font(.body.weight(.semibold))
                Text(.init(t)).fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(kind.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(kind.color.opacity(0.3)))
        case .shortcuts(let rows):
            HelpCard {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    if i > 0 { Divider() }
                    HStack {
                        Text(row.text)
                        Spacer()
                        HStack(spacing: 4) { ForEach(row.keys, id: \.self) { KeyCap(label: $0) } }
                    }
                    .padding(.vertical, 10).padding(.horizontal, 16)
                }
            }
        case .paths(let rows):
            HelpCard {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    if i > 0 { Divider() }
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(row.title).font(.headline)
                            Text(row.path).font(.system(.callout, design: .monospaced))
                                .foregroundStyle(.secondary).textSelection(.enabled)
                        }
                        Spacer()
                        Button("Show") { reveal(row.path) }
                    }
                    .padding(.vertical, 12).padding(.horizontal, 16)
                }
            }
        }
    }

    /// Opens the folder, or the nearest folder above it that exists.
    private func reveal(_ path: String) {
        var url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        while !FileManager.default.fileExists(atPath: url.path), url.pathComponents.count > 2 {
            url.deleteLastPathComponent()
        }
        NSWorkspace.shared.open(url)
    }
}

extension HelpKind {
    var symbol: String {
        switch self {
        case .tip: return "lightbulb.fill"
        case .note: return "info.circle.fill"
        case .caution: return "exclamationmark.triangle.fill"
        }
    }
    var color: Color {
        switch self {
        case .tip: return Ley.spark
        case .note: return Ley.flawless
        case .caution: return Ley.ember
        }
    }
}

struct HelpCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.white.opacity(0.08)))
    }
}

struct KeyCap: View {
    let label: String
    var body: some View {
        Text(label)
            .font(.system(.callout, design: .rounded).weight(.medium))
            .frame(minWidth: 24)
            .padding(.vertical, 3).padding(.horizontal, 6)
            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(Color.white.opacity(0.15)))
    }
}

// MARK: Help menu

struct HelpCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("Leyline Help") { openWindow(id: "help") }.keyboardShortcut("?")
            Divider()
            Button("Show Logs in Finder") {
                let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Leyline")
                try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                NSWorkspace.shared.open(dir)
            }
            Button("Show Library Folder in Finder") {
                NSWorkspace.shared.open(Paths.home)
            }
        }
    }
}
