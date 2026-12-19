// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import SwiftUI

@main
struct LeylineApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var library = Library()
    @State private var art = ArtStore()
    @State private var addingGame = false

    init() {
        SingleInstance.enforce()
    }

    var body: some Scene {
        Window("Leyline", id: "library") {
            RootView(addingGame: $addingGame)
                .environment(library)
                .environment(art)
                .tint(Ley.ember)
                .preferredColorScheme(.dark)
                .frame(minWidth: 860, minHeight: 560)
        }
        .defaultSize(width: 1180, height: 780)
        .windowToolbarStyle(.unified)
        .windowToolbarLabelStyle(fixed: .iconOnly)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Add a Game…") { addingGame = true }.keyboardShortcut("n")
            }
            HelpCommands()
            WindowsFileCommands(library: library)
        }

        Window("Leyline Help", id: "help") {
            HelpView()
        }
        .defaultSize(width: 860, height: 700)

        Settings {
            LeylineSettingsView()
                .environment(library)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @Environment(Library.self) private var library
    @Environment(ArtStore.self) private var art
    @Binding var addingGame: Bool
    @SceneStorage("selectedGame") private var selection: String?
    @State private var search = ""
    @AppStorage("showHiddenGames") private var showHidden = false

    private var filtered: [Game] {
        let shown = showHidden ? library.games : library.games.filter { !$0.options.hidden || $0.id == selection }
        return search.isEmpty ? shown : shown.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        @Bindable var library = library
        NavigationSplitView {
            List(selection: $selection) {
                Section("Library") {
                    ForEach(filtered) { game in
                        GameRow(game: game).tag(game.id)
                    }
                }
            }
            .listStyle(.sidebar)
            .frame(minWidth: 220)
            .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 320)
            .searchable(text: $search, placement: .sidebar, prompt: "Search")
            .safeAreaInset(edge: .bottom) { RuntimeFooter() }
            .toolbar {
                ToolbarItem {
                    Button { addingGame = true } label: { Label("Add a Game", systemImage: "plus") }
                        .help("Add a game")
                }
            }
        } detail: {
            if let game = library.games.first(where: { $0.id == selection }) {
                GameDetailView(game: game).id(game.id)
                    // The hero art runs under the title bar, as in Apple's Games and Music apps.
                    .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
                    .toolbar(removing: .title)
            } else if library.games.isEmpty {
                ContentUnavailableView {
                    Label("No games yet", systemImage: "gamecontroller")
                } description: {
                    Text("Every line starts somewhere. Add a Windows game that's installed in a Wine bottle.")
                } actions: {
                    Button("Add a Game…") { addingGame = true }.buttonStyle(.borderedProminent)
                }
            } else {
                ContentUnavailableView("Choose a game", systemImage: "gamecontroller",
                                       description: Text("Pick a game from your library."))
            }
        }
        .sheet(isPresented: $addingGame) { AddGameSheet() }
        .alert("Leyline", isPresented: Binding(get: { library.alert != nil }, set: { if !$0 { library.alert = nil } })) {
            Button("OK") { library.alert = nil }
        } message: {
            Text(library.alert ?? "")
        }
        .onAppear {
            loadArt()
            AppDelegate.openHandler = { urls in library.openWindowsFiles(urls) }
        }
        // Windows files dropped on the window open in a bottle too.
        .dropDestination(for: URL.self) { urls, _ in
            let windows = urls.filter { ["exe", "msi", "lnk", "bat"].contains($0.pathExtension.lowercased()) }
            library.openWindowsFiles(windows)
            return !windows.isEmpty
        }
        .onChange(of: library.games.map(\.id)) { loadArt() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            library.reload()
        }
    }

    private func loadArt() {
        if selection == nil || !library.games.contains(where: { $0.id == selection }) {
            selection = library.games.first?.id
        }
        for game in library.games {
            art.load(game) { id in library.update(game.id) { $0.steam_appid = id } }
        }
    }
}

/// Sidebar footer: is the runtime set up?
struct RuntimeFooter: View {
    @Environment(Library.self) private var library
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let runtimeOK = FileManager.default.isExecutableFile(atPath: library.config.runtime + "/bin/wine")
        let d3dOK = FileManager.default.fileExists(atPath: (library.config.gptk ?? "") + "/external/libd3dshared.dylib")
        Button { openSettings() } label: {
            HStack(spacing: 8) {
                Circle().fill(runtimeOK ? Color.green : Color.orange).frame(width: 7, height: 7)
                VStack(alignment: .leading, spacing: 1) {
                    Text(runtimeOK ? "Wine runtime ready" : "Set up the Wine runtime").font(.caption.weight(.medium))
                    Text(d3dOK ? "D3DMetal imported" : "D3DMetal not imported").font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16).padding(.vertical, 12)
        .help("Leyline settings")
    }
}
