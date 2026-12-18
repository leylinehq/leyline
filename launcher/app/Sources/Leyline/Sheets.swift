// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Section heading in the brand's `label` style.
func chooseFile(types: [UTType], directory: String? = nil, message: String) -> URL? {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = types
    panel.allowsMultipleSelection = false
    panel.canChooseDirectories = false
    panel.message = message
    if let directory { panel.directoryURL = URL(fileURLWithPath: directory) }
    return panel.runModal() == .OK ? panel.url : nil
}

func chooseFolder(message: String) -> URL? {
    let panel = NSOpenPanel()
    panel.canChooseFiles = false
    panel.canChooseDirectories = true
    panel.allowsMultipleSelection = false
    panel.message = message
    return panel.runModal() == .OK ? panel.url : nil
}

// MARK: Add a game

/// Works out the bottle and Windows path from an .exe picked inside a bottle's drive_c.
struct ExeLocation {
    var prefix: String
    var windowsPath: String
    var folder: String

    init?(url: URL) {
        let parts = url.standardizedFileURL.pathComponents
        guard let i = parts.lastIndex(where: { $0.lowercased() == "drive_c" }), i > 0, i < parts.count - 1 else { return nil }
        prefix = NSString.path(withComponents: Array(parts[..<i]))
        // A real bottle has Wine's registry next to drive_c.
        guard FileManager.default.fileExists(atPath: prefix + "/system.reg") else { return nil }
        windowsPath = "C:\\" + parts[(i + 1)...].joined(separator: "\\")
        folder = url.deletingLastPathComponent().path
    }
}

struct AddGameSheet: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var location: ExeLocation?
    @State private var exeName = ""
    @State private var problem: String?
    /// A program picked from outside any bottle, waiting to be copied into one.
    @State private var loose: URL?

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    LabeledContent("Program") {
                        HStack {
                            Text(location?.windowsPath ?? "None")
                                .font(.system(.callout, design: .monospaced))
                                .foregroundStyle(location == nil ? .tertiary : .secondary)
                                .lineLimit(1).truncationMode(.middle)
                            Button("Choose…") { pick() }
                        }
                    }
                    if let location {
                        LabeledContent("Bottle") {
                            Text(location.prefix).font(.system(.callout, design: .monospaced))
                                .foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                                .help(location.prefix)
                        }
                    }
                    if let loose {
                        LabeledContent(loose.lastPathComponent) {
                            Button("Copy into a Bottle…") { copyIntoBottle(loose) }
                        }
                    }
                    TextField("Name", text: $name, prompt: Text("Game name"))
                } header: {
                    Text("Add a Game")
                } footer: {
                    Text(problem ?? "Choose the game's .exe inside its Wine bottle (the folder that contains drive_c). Leyline works out the rest and fetches the game's artwork.")
                        .foregroundStyle(problem == nil ? Color.secondary : Ley.broken)
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Add Game") { add() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(location == nil || name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding([.horizontal, .bottom], 20)
        }
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func pick() {
        guard let url = chooseFile(types: [UTType(filenameExtension: "exe") ?? .executable],
                                   message: "Choose the game's .exe inside its bottle") else { return }
        guard let loc = ExeLocation(url: url) else {
            loose = url
            location = nil
            problem = "\(url.lastPathComponent) isn't inside a Wine bottle yet. Copy it into one and Leyline will set it up."
            return
        }
        use(loc, exe: url)
    }

    private func use(_ loc: ExeLocation, exe: URL) {
        problem = nil
        loose = nil
        location = loc
        exeName = exe.lastPathComponent
        if name.isEmpty { name = exe.deletingPathExtension().lastPathComponent }
    }

    /// Copies just this program into a bottle, under Program Files (x86)/<name>/. Only the .exe is
    /// copied: a program that needs other files should be copied with its folder by hand.
    private func copyIntoBottle(_ exe: URL) {
        guard let picked = chooseFolder(message: "Choose the bottle to copy \(exe.lastPathComponent) into (the folder with drive_c and system.reg)") else { return }
        let fm = FileManager.default
        var bottle = picked
        if bottle.lastPathComponent.lowercased() == "drive_c" { bottle = bottle.deletingLastPathComponent() }
        guard fm.fileExists(atPath: bottle.appendingPathComponent("system.reg").path),
              fm.fileExists(atPath: bottle.appendingPathComponent("drive_c").path) else {
            problem = "\(picked.lastPathComponent) isn't a Wine bottle: it needs drive_c and system.reg."
            return
        }
        let folderName = exe.deletingPathExtension().lastPathComponent
        let dir = bottle.appendingPathComponent("drive_c/Program Files (x86)/\(folderName)", isDirectory: true)
        let dest = dir.appendingPathComponent(exe.lastPathComponent)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            if !fm.fileExists(atPath: dest.path) { try fm.copyItem(at: exe, to: dest) }
        } catch {
            problem = "Couldn't copy \(exe.lastPathComponent): \(error.localizedDescription)"
            return
        }
        guard let loc = ExeLocation(url: dest) else {
            problem = "Copied, but couldn't read the bottle at \(bottle.path)."
            return
        }
        use(loc, exe: dest)
        problem = "Copied \(exe.lastPathComponent) into \(bottle.lastPathComponent). Check it's the whole program: other files it needs must be copied too."
    }

    private func add() {
        guard let loc = location else { return }
        var g = Game(name: name.trimmingCharacters(in: .whitespaces), prefix: loc.prefix, exe: loc.windowsPath)
        g.workdir = loc.folder
        g.processes = exeName
        if let id = library.save(g) { library.applyKnownFixes(id) }
        dismiss()
    }
}

// MARK: Leyline settings (Cmd-,)

struct LeylineSettingsView: View {
    @Environment(Library.self) private var library
    @State private var config = LeylineConfig()
    @State private var importing = false
    @AppStorage("previewUpdates") private var previewUpdates = false

    var body: some View {
        Form {
            Section {
                pathRow("Wine runtime", value: config.runtime.isEmpty ? nil : config.runtime,
                        ok: FileManager.default.isExecutableFile(atPath: config.runtime + "/bin/wine")) {
                    if let url = chooseFolder(message: "Choose the Leyline Wine build (the folder with bin/wine)") {
                        config.runtime = url.path; library.saveConfig(config)
                    }
                }
            } footer: {
                Text("The Leyline build of Wine that runs your games.")
            }
            Section {
                pathRow("D3DMetal", value: config.gptk,
                        ok: FileManager.default.fileExists(atPath: (config.gptk ?? "") + "/external/libd3dshared.dylib")) {
                    importD3DMetal()
                }
            } footer: {
                Text(importing ? "Importing D3DMetal…" :
                     "Leyline never ships Apple's D3DMetal. Download \"Evaluation environment for Windows games\" from developer.apple.com/download/all (free Apple ID), then choose the .dmg here.")
            }
            Section {
                Toggle("Include preview releases", isOn: $previewUpdates)
                Button("Check for Updates Now") { library.checkForUpdates(preview: previewUpdates) }
            } header: {
                Text("Updates")
            } footer: {
                Text("Previews get new Wine and graphics changes first, and may have rough edges.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 560)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { config = library.config }
    }

    /// Apple's .dmg (or an unpacked folder) goes through `leyline components install gptk`.
    private func importD3DMetal() {
        let panel = NSOpenPanel()
        panel.message = "Choose Apple's \"Evaluation environment for Windows games\" .dmg, or its folder"
        panel.canChooseDirectories = true
        panel.allowedContentTypes = [.diskImage, .folder]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        importing = true
        Task {
            let r = await runCLI(["components", "install", "gptk", url.path])
            importing = false
            if r.status != 0 { library.alert = r.stderr }
            library.reload(); config = library.config
        }
    }

    private func pathRow(_ title: String, value: String?, ok: Bool, choose: @escaping () -> Void) -> some View {
        LabeledContent {
            HStack(spacing: 8) {
                Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(ok ? Color.green : Color.orange)
                Text(value ?? "Not set").font(.system(.callout, design: .monospaced)).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle).help(value ?? "")
                Button("Choose…", action: choose)
            }
        } label: {
            Text(title)
        }
    }
}
