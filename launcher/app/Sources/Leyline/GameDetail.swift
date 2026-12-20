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
    @State private var uninstallPlan: UninstallPlan? = nil
    @State private var confirmForce = false
    @State private var installing: String? = nil
    @State private var installNote: String? = nil
    @State private var needsWinetricks = false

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
                        windows
                    }
                    VStack(alignment: .leading, spacing: 24) {
                        about
                        components
                    }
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
        .confirmationDialog("Uninstall \(game.name)?",
                            isPresented: Binding(get: { uninstallPlan != nil }, set: { if !$0 { uninstallPlan = nil } })) {
            Button("Move to Trash", role: .destructive) { library.uninstall(game) }
        } message: {
            if let p = uninstallPlan {
                let size = p.size.isEmpty ? "?" : p.size
                if p.wholeBottle {
                    Text("Its bottle (\(size)), with everything installed in it, goes to the Trash. No other game uses it. You can put it back from the Trash until you empty it.")
                } else {
                    Text("Its folder (\(size)) goes to the Trash. Other games share its bottle, so the bottle stays. You can put the folder back from the Trash until you empty it.")
                }
            }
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
                Button("Add to Dock as an App") { library.makeLauncher(game) }
                Button("Rate Compatibility on GitHub…") { library.rate(game) }
                Button(game.options.hidden ? "Show in Library" : "Hide from Library") {
                    library.update(game.id) { $0.options.hidden.toggle() }
                }
                Divider()
                Button("Force Quit…") { confirmForce = true }.disabled(!state.isActive || state == .launching)
                Button("Remove from Library…") { confirmRemove = true }.disabled(state.isActive)
                Button("Uninstall…") {
                    Task { uninstallPlan = await library.uninstallPlan(game) }
                }.disabled(state.isActive)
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
            SettingsRow(title: "Backend", detail: "Automatic picks one from the DirectX version the game uses. D3DMetal for DirectX 11 and 12. DXMT and DXVK are other fast routes, DXVK also for DirectX 9. wined3d runs everything, slower.") {
                Picker("", selection: binding(\.backend)) {
                    Text("Automatic").tag("auto")
                    Text("D3DMetal").tag("d3dmetal")
                    Text("DXMT").tag("dxmt")
                    Text("DXVK").tag("dxvk")
                    Text("wined3d").tag("wined3d")
                }
                .labelsHidden().fixedSize()
            }
            if ["auto", "d3dmetal", "dxmt"].contains(game.backend) {
                SettingsRow(title: "DLSS", detail: "NVIDIA DLSS upscaling through Apple's MetalFX, for games that offer DLSS. D3DMetal and DXMT.") {
                    Toggle("", isOn: binding(\.options.dlss)).labelsHidden().toggleStyle(.switch)
                }
            }
            if game.backend == "dxvk" {
                SettingsRow(title: "Vulkan driver", detail: "MoltenVK comes with Leyline. KosmicKrisp needs installing: leyline components install kosmickrisp.") {
                    Picker("", selection: binding(\.options.vulkan)) {
                        Text("MoltenVK").tag(String?.none)
                        Text("KosmicKrisp").tag("kosmickrisp" as String?)
                    }
                    .labelsHidden().fixedSize()
                }
            }
            SettingsRow(title: "AVX", detail: "Tells the game the processor has AVX (Rosetta runs it). Turn off for games that crash at start with it.") {
                Toggle("", isOn: binding(\.options.avx)).labelsHidden().toggleStyle(.switch)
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
                            detail: game.options.microsoft_compiler_dll.map { LocalizedStringKey($0) } ?? "Choose the copy the game ships.") {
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

    private var windows: some View {
        SettingsGroup(title: "Windows") {
            SettingsRow(title: "Windows version", detail: "The version the game is told it runs on. Applies from its next start.") {
                Picker("", selection: binding(\.options.windows_version)) {
                    Text("Default").tag(String?.none)
                    Text("Windows 11").tag("win11" as String?)
                    Text("Windows 10").tag("win10" as String?)
                    Text("Windows 8.1").tag("win81" as String?)
                    Text("Windows 7").tag("win7" as String?)
                    Text("Windows XP").tag("winxp" as String?)
                }
                .labelsHidden().fixedSize()
            }
            SettingsRow(title: "Option key", detail: "Games that use Alt get it from Option.") {
                Picker("", selection: binding(\.options.option_as_alt)) {
                    Text("Stays Option").tag(String?.none)
                    Text("Left is Alt").tag("left" as String?)
                    Text("Both are Alt").tag("both" as String?)
                }
                .labelsHidden().fixedSize()
            }
            SettingsRow(title: "Command key", detail: "Games that use Ctrl get it from Command.") {
                Picker("", selection: binding(\.options.command_as_ctrl)) {
                    Text("Stays Command").tag(String?.none)
                    Text("Left is Ctrl").tag("left" as String?)
                    Text("Both are Ctrl").tag("both" as String?)
                }
                .labelsHidden().fixedSize()
            }
            SettingsRow(title: "Retina resolution", detail: "Full resolution on Retina displays, for every game in this bottle.") {
                Toggle("", isOn: Binding(
                    get: { (library.games.first { $0.id == game.id } ?? game).options.retina ?? false },
                    set: { v in library.update(game.id) { $0.options.retina = v } }))
                    .labelsHidden().toggleStyle(.switch)
            }
            SettingsRow(title: "Video playback", detail: "Cutscenes and in-game video, through GStreamer.") {
                Toggle("", isOn: binding(\.options.video)).labelsHidden().toggleStyle(.switch)
            }
            SettingsRow(title: "Virtual desktop", detail: "Runs the game inside a window of this size. For games that fight with fullscreen.") {
                Picker("", selection: binding(\.options.virtual_desktop)) {
                    Text("Off").tag(String?.none)
                    ForEach(Self.desktopSizes, id: \.self) { Text($0.replacingOccurrences(of: "x", with: " × ")).tag($0 as String?) }
                    if let v = game.options.virtual_desktop, v != "off", !Self.desktopSizes.contains(v) {
                        Text(v).tag(v as String?)
                    }
                }
                .labelsHidden().fixedSize()
            }
        }
    }

    private static let desktopSizes = ["1280x720", "1600x900", "1920x1080", "2560x1440"]

    /// One-click installers, run through `leyline install`.
    private static let componentList: [(id: String, title: LocalizedStringKey, detail: LocalizedStringKey)] = [
        ("essentials", "Essentials", "Visual C++, DirectX 9 helpers, the shader compiler and core fonts. Start here."),
        ("vcrun", "Visual C++", "The 2015–2022 runtime most games are built against."),
        ("directx", "DirectX helpers", "D3DX 9, 10 and 11, the shader compilers and XACT audio."),
        ("fonts", "Core fonts", "Arial, Times New Roman, Verdana and the rest."),
        ("mono", "Wine Mono", "Wine's own .NET, for .NET launchers and tools."),
        ("dotnet48", ".NET Framework 4.8", "Microsoft's .NET, for programs Wine Mono can't run. Large and slow to install."),
    ]

    private var components: some View {
        let stopped = library.state(game) == .stopped
        return SettingsGroup(title: "Components") {
            ForEach(Self.componentList, id: \.id) { c in
                SettingsRow(title: c.title, detail: c.detail) {
                    if installing == c.id {
                        ProgressView().controlSize(.small)
                    } else {
                        Button("Install") { install(c.id) }
                            .disabled(installing != nil || !stopped)
                    }
                }
            }
            if needsWinetricks {
                SettingsRow(title: "winetricks", detail: "The installers run on winetricks. Leyline downloads it from its GitHub project.") {
                    if installing == "--setup" {
                        ProgressView().controlSize(.small)
                    } else {
                        Button("Get winetricks") { install("--setup") }.disabled(installing != nil)
                    }
                }
            }
            if let note = installNote {
                Text(note).font(.callout).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .textSelection(.enabled)
            } else if !stopped {
                Text("Quit the game to install components.").font(.callout).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14).padding(.vertical, 10)
            }
        }
    }

    private func install(_ what: String) {
        installing = what
        installNote = nil
        let args = what == "--setup" ? ["install", "--setup"] : ["install", game.id, what]
        Task {
            let r = await runCLI(args)
            installing = nil
            if r.status == 0 {
                if what == "--setup" { needsWinetricks = false }
                installNote = r.stdout.split(separator: "\n").last.map(String.init) ?? "Done."
            } else {
                needsWinetricks = r.stderr.contains("install --setup")
                installNote = r.stderr.split(separator: "\n").prefix(4).joined(separator: "\n")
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
            SettingsRow(title: "Community", detail: "How it runs for other Leyline players. Share yours from the ••• menu.") {
                CommunityRating(game: game)
            }
            SettingsRow(title: "Steam app ID", detail: "Used to fetch the game's artwork and match community ratings.") {
                TextField("None", value: binding(\.steam_appid), format: .number.grouping(.never))
                    .textFieldStyle(.roundedBorder).frame(width: 110).multilineTextAlignment(.trailing)
                    .onSubmit { art.load(library.games.first { $0.id == game.id } ?? game, force: true) { _ in } }
            }
            SettingsRow(title: "Processes", detail: "How Leyline tells the game is running. The first gets Game Mode.") {
                TextField("Game.exe", text: Binding(get: { game.processes ?? "" },
                                                    set: { v in library.update(game.id) { $0.processes = v.isEmpty ? nil : v } }))
                    .textFieldStyle(.roundedBorder).font(.system(.body, design: .monospaced)).frame(width: 200)
            }
            SettingsRow(title: "Launch options", detail: "Arguments for the program, like -windowed or -dx11.") {
                TextField("None", text: Binding(get: { game.args ?? "" },
                                                set: { v in library.update(game.id) { $0.args = v.isEmpty ? nil : v } }))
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
    var title: LocalizedStringKey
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
    var title: LocalizedStringKey
    var detail: LocalizedStringKey? = nil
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
