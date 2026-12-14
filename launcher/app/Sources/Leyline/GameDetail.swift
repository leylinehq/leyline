// SPDX-License-Identifier: GPL-3.0-or-later
// The game page: hero art and logo, Play, then the game's settings in grouped rows.
import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct GameDetailView: View {
    @Environment(Library.self) private var library
    @Environment(ArtStore.self) private var art
    var game: Game
    @State private var confirmRemove = false
    @State private var confirmForce = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                actionBar
                    .padding(.horizontal, 32)
                    .padding(.top, 18)
                    .padding(.bottom, 26)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 360), spacing: 24, alignment: .top)],
                          alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 24) {
                        performance
                        graphics
                    }
                    about
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 40)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .navigationTitle(game.name)
        .confirmationDialog("Remove \(game.name) from your library?", isPresented: $confirmRemove) {
            Button("Remove", role: .destructive) { library.remove(game) }
        } message: {
            Text("Only the library entry goes. The game and its bottle stay on your Mac.")
        }
        .confirmationDialog("Force quit \(game.name)?", isPresented: $confirmForce) {
            Button("Force Quit", role: .destructive) { library.forceQuit(game) }
        } message: {
            Text("This ends every Windows program in the game's bottle. Unsaved progress is lost.")
        }
    }

    // MARK: Hero

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            // The banner takes the container's width; the art fills it without widening the layout.
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: 340)
                .overlay {
                    if let img = art.image(.hero, for: game) ?? art.image(.header, for: game) {
                        Image(nsImage: img).resizable().aspectRatio(contentMode: .fill)
                    } else if let icon = art.image(.icon, for: game) {
                        // No store art: the game's own icon, enlarged and blurred into a backdrop.
                        Image(nsImage: icon).resizable().aspectRatio(contentMode: .fill)
                            .blur(radius: 60).saturation(1.2).opacity(0.7)
                    } else {
                        LinearGradient(colors: [Ley.ember.opacity(0.35), Ley.rune.opacity(0.25)],
                                       startPoint: .bottomLeading, endPoint: .topTrailing)
                    }
                }
                .clipped()

            LinearGradient(stops: [
                .init(color: .clear, location: 0.35),
                .init(color: Color(nsColor: .windowBackgroundColor).opacity(0.85), location: 0.85),
                .init(color: Color(nsColor: .windowBackgroundColor), location: 1),
            ], startPoint: .top, endPoint: .bottom)

            Group {
                if let logo = art.image(.logo, for: game) {
                    Image(nsImage: logo).resizable().aspectRatio(contentMode: .fit)
                        .frame(maxWidth: 380, maxHeight: 130, alignment: .bottomLeading)
                        .shadow(color: .black.opacity(0.5), radius: 12, y: 2)
                        .accessibilityLabel(game.name)
                } else {
                    Text(game.name).font(.system(size: 40, weight: .bold)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 8)
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 4)
        }
        .frame(height: 340)
    }

    // MARK: Play bar

    private var actionBar: some View {
        let state = library.state(game)
        return HStack(spacing: 14) {
            switch state {
            case .stopped:
                Button { library.play(game) } label: {
                    Label("Play", systemImage: "play.fill").frame(minWidth: 96)
                }
                .buttonStyle(PlayButtonStyle())
                .disabled(game.rating == .broken)
                .keyboardShortcut(.return, modifiers: .command)
            case .launching:
                Button {} label: {
                    HStack(spacing: 8) { ProgressView().controlSize(.small).tint(Ley.onEmber); Text("Launching") }
                        .frame(minWidth: 96)
                }
                .buttonStyle(PlayButtonStyle()).disabled(true)
            case .running:
                Button { library.quit(game) } label: {
                    Label("Quit", systemImage: "stop.fill").frame(minWidth: 96)
                }
                .buttonStyle(.bordered).controlSize(.extraLarge)
            case .quitting:
                Button { confirmForce = true } label: { Text("Force Quit").frame(minWidth: 96) }
                    .buttonStyle(.bordered).controlSize(.extraLarge)
                    .disabled(!library.quitIsSlow(game))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(statusTitle(state)).font(.headline)
                    .foregroundStyle(state == .stopped ? Color.primary : Ley.spark)
                Text(statusDetail).font(.subheadline).foregroundStyle(.secondary)
            }

            Spacer()

            Menu {
                Button("Show Log") { library.showLog(game) }
                Button("Show Bottle in Finder") {
                    NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: game.prefix)
                }
                Button("Refresh Artwork") { art.load(game, force: true) { _ in } }
                Divider()
                Button("Force Quit…") { confirmForce = true }.disabled(!state.isActive || state == .launching)
                Button("Remove from Library…") { confirmRemove = true }.disabled(state.isActive)
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(.bordered)
            .controlSize(.large)
            .fixedSize()
            .help("More")
        }
    }

    private func statusTitle(_ state: RunState) -> String {
        switch state {
        case .stopped: return game.rating == .broken ? "Not playable" : "Ready to play"
        case .launching: return "Launching on \(game.backendLabel)…"
        case .running: return "Playing"
        case .quitting: return "Quitting…"
        }
    }

    private var statusDetail: String {
        var parts = [game.backendLabel]
        parts.append(game.options.fps_limit > 0 ? "\(game.options.fps_limit) fps cap" : "No fps cap")
        if let last = game.last_played {
            parts.append("Last played " + last.formatted(.relative(presentation: .named)))
        }
        return parts.joined(separator: " · ")
    }

    // MARK: Settings

    private func binding<T>(_ key: WritableKeyPath<Game, T>) -> Binding<T> {
        Binding(get: { library.games.first { $0.id == game.id }?[keyPath: key] ?? game[keyPath: key] },
                set: { value in library.update(game.id) { $0[keyPath: key] = value } })
    }

    private var performance: some View {
        SettingsGroup(title: "Performance") {
            SettingsRow(title: "Frame-rate cap",
                        detail: "Frames above your display's refresh rate are never shown, they only heat the Mac.") {
                Picker("", selection: binding(\.options.fps_limit)) {
                    Text("Off").tag(0)
                    Text("30 fps").tag(30)
                    Text("60 fps").tag(60)
                    Text("120 fps").tag(120)
                }
                .labelsHidden().fixedSize()
            }
            SettingsRow(title: "Game Mode", detail: "macOS gives the game priority when it's fullscreen.") {
                Toggle("", isOn: binding(\.options.game_mode)).labelsHidden().toggleStyle(.switch)
            }
            SettingsRow(title: "MSync", detail: "Keeps thread sync in shared memory, so games wait less. Turn it off if a game hangs at launch.") {
                Toggle("", isOn: binding(\.options.msync)).labelsHidden().toggleStyle(.switch)
            }
            SettingsRow(title: "Wine server priority", detail: "Keeps background work from holding up frames.") {
                Toggle("", isOn: binding(\.options.server_priority)).labelsHidden().toggleStyle(.switch)
            }
            SettingsRow(title: "Performance overlay", detail: "Apple's Metal HUD with frame rate and frame times.") {
                Toggle("", isOn: binding(\.options.hud)).labelsHidden().toggleStyle(.switch)
            }
        }
    }

    private var graphics: some View {
        SettingsGroup(title: "Graphics") {
            SettingsRow(title: "Backend", detail: "D3DMetal comes from Apple's Game Porting Toolkit, which you import yourself.") {
                Picker("", selection: binding(\.backend)) {
                    Text("D3DMetal").tag("d3dmetal")
                    Text("wined3d").tag("wined3d")
                }
                .labelsHidden().fixedSize()
            }
            SettingsRow(title: "Shader compiler", detail: "Leyline's own compiler, or the Microsoft one the game ships.") {
                Picker("", selection: binding(\.options.shader_compiler)) {
                    Text("Leyline").tag("leyline")
                    Text("Microsoft").tag("microsoft")
                }
                .labelsHidden().fixedSize()
            }
            if game.options.shader_compiler == "microsoft" {
                SettingsRow(title: "D3DCompiler_47.dll",
                            detail: game.options.microsoft_compiler_dll ?? "Choose the copy the game ships.") {
                    Button("Choose…") {
                        if let url = chooseFile(types: [UTType(filenameExtension: "dll") ?? .data],
                                                directory: game.workdir,
                                                message: "Choose the game's D3DCompiler_47.dll") {
                            library.update(game.id) { $0.options.microsoft_compiler_dll = url.path }
                        }
                    }
                }
            }
        }
    }

    private var about: some View {
        SettingsGroup(title: "Game") {
            SettingsRow(title: "Name") {
                TextField("", text: binding(\.name)).textFieldStyle(.roundedBorder).frame(width: 200)
                    .multilineTextAlignment(.trailing)
            }
            SettingsRow(title: "Compatibility") {
                Picker("", selection: binding(\.rating)) {
                    ForEach(Rating.allCases, id: \.self) { Text("\($0.glyph)  \($0.word)").tag($0) }
                }
                .labelsHidden().fixedSize()
            }
            SettingsRow(title: "Steam app ID", detail: "Used only to fetch the game's artwork.") {
                TextField("None", value: binding(\.steam_appid), format: .number.grouping(.never))
                    .textFieldStyle(.roundedBorder).frame(width: 110).multilineTextAlignment(.trailing)
                    .onSubmit { art.load(library.games.first { $0.id == game.id } ?? game, force: true) { _ in } }
            }
            SettingsRow(title: "Processes", detail: "How Leyline tells the game is running. The first gets Game Mode.") {
                TextField("Game.exe", text: Binding(get: { game.processes ?? "" },
                                                    set: { v in library.update(game.id) { $0.processes = v.isEmpty ? nil : v } }))
                    .textFieldStyle(.roundedBorder).font(.system(.body, design: .monospaced)).frame(width: 200)
            }
            PathRow(title: "Program", value: game.exe)
            PathRow(title: "Bottle", value: game.prefix, reveal: game.prefix)
        }
    }
}

/// Large ember Play button: dark text on ember (never white on ember).
struct PlayButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Ley.onEmber)
            .padding(.horizontal, 22).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Ley.ember.opacity(enabled ? (configuration.isPressed ? 0.82 : 1) : 0.55)))
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

// MARK: Grouped settings, in the style of System Settings

struct SettingsGroup<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).padding(.leading, 4)
            VStack(spacing: 0) {
                Group(subviews: content) { rows in
                    ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                        if i > 0 { Divider().padding(.leading, 14) }
                        row
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.045)))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
        }
    }
}

struct SettingsRow<Control: View>: View {
    var title: String
    var detail: String? = nil
    @ViewBuilder var control: Control
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail {
                    Text(detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            control
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }
}

struct PathRow: View {
    var title: String
    var value: String
    var reveal: String? = nil
    var body: some View {
        HStack(spacing: 16) {
            Text(title)
            Spacer()
            Text(value).font(.system(.callout, design: .monospaced)).foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                .help(value)
            if let reveal {
                Button { NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: reveal) } label: {
                    Image(systemName: "arrow.right.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain).help("Show in Finder")
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }
}
