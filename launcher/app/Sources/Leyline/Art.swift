// SPDX-License-Identifier: GPL-3.0-or-later
// Game artwork: the icon inside the game's .exe, plus store art (cover, hero, logo) from
// Steam's public store CDN when the game is on Steam. Everything is cached on disk.
import AppKit
import Foundation
import Observation

// MARK: Icons from Windows executables

/// Reads the largest icon from a PE (.exe/.dll) file's resources and returns it as .ico data.
enum PEIcon {
    private struct Section { var va: UInt32; var size: UInt32; var raw: UInt32 }

    static func icoData(fromExe url: URL) -> Data? {
        guard let d = try? Data(contentsOf: url, options: .alwaysMapped), d.count > 0x40 else { return nil }
        func u16(_ o: Int) -> UInt16? { o >= 0 && o + 2 <= d.count ? UInt16(d[d.startIndex + o]) | UInt16(d[d.startIndex + o + 1]) << 8 : nil }
        func u32(_ o: Int) -> UInt32? {
            guard let lo = u16(o), let hi = u16(o + 2) else { return nil }
            return UInt32(lo) | UInt32(hi) << 16
        }
        guard u16(0) == 0x5A4D, let peOff = u32(0x3C).map(Int.init), u32(peOff) == 0x0000_4550,
              let nSections = u16(peOff + 6).map(Int.init), let optSize = u16(peOff + 20).map(Int.init),
              let magic = u16(peOff + 24) else { return nil }
        let opt = peOff + 24
        let dirBase = opt + (magic == 0x20B ? 112 : 96)          // PE32+ or PE32 data directories
        guard let resRVA = u32(dirBase + 2 * 8), resRVA != 0 else { return nil }
        var sections: [Section] = []
        let secBase = opt + optSize
        for i in 0..<nSections {
            let s = secBase + i * 40
            guard let vsize = u32(s + 8), let va = u32(s + 12), let rsize = u32(s + 16), let raw = u32(s + 20) else { return nil }
            sections.append(Section(va: va, size: max(vsize, rsize), raw: raw))
        }
        func fileOffset(_ rva: UInt32) -> Int? {
            for s in sections where rva >= s.va && rva < s.va &+ s.size { return Int(rva - s.va + s.raw) }
            return nil
        }
        guard let resBase = fileOffset(resRVA) else { return nil }

        /// Entries of a resource directory: (id or nil for named, offset, isDirectory).
        func entries(_ dir: Int) -> [(id: UInt32?, off: Int, isDir: Bool)] {
            guard let named = u16(dir + 12), let ids = u16(dir + 14) else { return [] }
            var out: [(UInt32?, Int, Bool)] = []
            for i in 0..<(Int(named) + Int(ids)) {
                let e = dir + 16 + i * 8
                guard let name = u32(e), let target = u32(e + 4) else { break }
                out.append((name & 0x8000_0000 != 0 ? nil : name,
                            resBase + Int(target & 0x7FFF_FFFF), target & 0x8000_0000 != 0))
            }
            return out
        }
        /// Data of the first language of a (type, name) leaf.
        func leafData(_ entry: (id: UInt32?, off: Int, isDir: Bool)) -> Data? {
            var node = entry
            while node.isDir { guard let first = entries(node.off).first else { return nil }; node = first }
            guard let rva = u32(node.off), let size = u32(node.off + 4), let o = fileOffset(rva),
                  o + Int(size) <= d.count else { return nil }
            return d.subdata(in: d.startIndex + o ..< d.startIndex + o + Int(size))
        }

        let types = entries(resBase)
        guard let groupType = types.first(where: { $0.id == 14 }), groupType.isDir,
              let iconType = types.first(where: { $0.id == 3 }), iconType.isDir,
              let group = entries(groupType.off).first, let grp = leafData(group), grp.count >= 6 else { return nil }
        let icons = entries(iconType.off)
        let count = Int(UInt16(grp[grp.startIndex + 4]) | UInt16(grp[grp.startIndex + 5]) << 8)

        // GRPICONDIRENTRY is 14 bytes; rebuild an .ico with 16-byte ICONDIRENTRYs.
        var images: [(entry: Data, image: Data)] = []
        for i in 0..<count {
            let e = grp.startIndex + 6 + i * 14
            guard e + 14 <= grp.endIndex else { break }
            let id = UInt32(UInt16(grp[e + 12]) | UInt16(grp[e + 13]) << 8)
            guard let iconEntry = icons.first(where: { $0.id == id }), let img = leafData(iconEntry) else { continue }
            images.append((grp.subdata(in: e ..< e + 12), img))
        }
        guard !images.isEmpty else { return nil }
        var ico = Data([0, 0, 1, 0, UInt8(images.count & 0xff), UInt8(images.count >> 8)])
        var offset = UInt32(6 + 16 * images.count)
        for (entry, img) in images {
            ico.append(entry.prefix(8))                                   // w, h, colours, reserved, planes, bpp
            var size = UInt32(img.count).littleEndian, off = offset.littleEndian
            ico.append(Data(bytes: &size, count: 4)); ico.append(Data(bytes: &off, count: 4))
            offset += UInt32(img.count)
        }
        for (_, img) in images { ico.append(img) }
        return ico
    }

    /// The best representation as PNG, for caching.
    static func png(fromExe url: URL) -> Data? {
        guard let ico = icoData(fromExe: url), let image = NSImage(data: ico) else { return nil }
        let best = image.representations.max { $0.pixelsWide < $1.pixelsWide }
        guard let rep = best as? NSBitmapImageRep ?? (best.flatMap { r -> NSBitmapImageRep? in
            guard let cg = r.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
            return NSBitmapImageRep(cgImage: cg)
        }) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }
}

// MARK: Store art

enum ArtKind: String, CaseIterable {
    case icon = "icon.png"          // from the .exe
    case cover = "cover.jpg"        // 600x900 portrait
    case hero = "hero.jpg"          // wide library banner
    case logo = "logo.png"          // transparent title logo
    case header = "header.jpg"      // 460x215 store header, used when there's no hero
}

@MainActor
@Observable
final class ArtStore {
    private(set) var images: [String: [ArtKind: NSImage]] = [:]
    private var loading: Set<String> = []

    static var cacheRoot: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("org.leyline.Leyline/art", isDirectory: true)
    }
    private func dir(_ id: String) -> URL { Self.cacheRoot.appendingPathComponent(id, isDirectory: true) }

    func image(_ kind: ArtKind, for game: Game) -> NSImage? { images[game.id]?[kind] }

    /// Loads cached art, then fills in what's missing. Returns a Steam app id when one was found
    /// so the library can remember it.
    func load(_ game: Game, force: Bool = false, foundAppID: @escaping (Int) -> Void) {
        guard !game.id.isEmpty, !loading.contains(game.id) else { return }
        loading.insert(game.id)
        let folder = dir(game.id)
        if force { try? FileManager.default.removeItem(at: folder) }
        readCache(game.id)
        let exeURL = Self.macPath(forWindowsPath: game.exe, prefix: game.prefix, processes: game.processes)
        let name = game.name, appid = game.steam_appid
        Task.detached(priority: .utility) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let icon = folder.appendingPathComponent(ArtKind.icon.rawValue)
            if !FileManager.default.fileExists(atPath: icon.path), let exeURL, let png = PEIcon.png(fromExe: exeURL) {
                try? png.write(to: icon)
            }
            var id = appid
            if id == nil { id = await Self.steamAppID(for: name) }
            if let id {
                for kind in [ArtKind.cover, .hero, .logo, .header] {
                    let file = folder.appendingPathComponent(kind.rawValue)
                    if FileManager.default.fileExists(atPath: file.path) { continue }
                    await Self.download(appid: id, kind: kind, to: file)
                }
            }
            let found = id
            await MainActor.run {
                self.loading.remove(game.id)
                self.readCache(game.id)
                if appid == nil, let found { foundAppID(found) }
            }
        }
    }

    private func readCache(_ id: String) {
        var set: [ArtKind: NSImage] = [:]
        for kind in ArtKind.allCases {
            if let img = NSImage(contentsOf: dir(id).appendingPathComponent(kind.rawValue)) { set[kind] = img }
        }
        images[id] = set
    }

    /// The icon comes from the game's own .exe (the first "processes" entry when it names one
    /// inside the game folder, otherwise the launched program).
    nonisolated static func macPath(forWindowsPath win: String, prefix: String, processes: String?) -> URL? {
        func resolve(_ w: String) -> URL? {
            guard w.count > 3, w.lowercased().hasPrefix("c:\\") else { return nil }
            let rel = w.dropFirst(3).replacingOccurrences(of: "\\", with: "/")
            let url = URL(fileURLWithPath: prefix).appendingPathComponent("drive_c").appendingPathComponent(rel)
            return FileManager.default.fileExists(atPath: url.path) ? url : nil
        }
        let launched = resolve(win)
        if let first = processes?.split(separator: ",").first?.trimmingCharacters(in: .whitespaces), !first.isEmpty,
           let folder = launched?.deletingLastPathComponent() {
            // Look for the main game exe under the launched program's folder (shallow search).
            let target = first.split(separator: "\\").last.map(String.init)?.lowercased() ?? first.lowercased()
            if let e = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil,
                                                      options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
                for case let url as URL in e {
                    if e.level > 4 { e.skipDescendants(); continue }
                    if url.lastPathComponent.lowercased() == target { return url }
                }
            }
        }
        return launched
    }

    /// Steam store search; only an exact (case- and punctuation-insensitive) name match counts.
    nonisolated static func steamAppID(for name: String) async -> Int? {
        var c = URLComponents(string: "https://store.steampowered.com/api/storesearch/")!
        c.queryItems = [URLQueryItem(name: "term", value: name), URLQueryItem(name: "l", value: "english"),
                        URLQueryItem(name: "cc", value: "US")]
        guard let url = c.url, let (data, resp) = try? await URLSession.shared.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["items"] as? [[String: Any]] else { return nil }
        func norm(_ s: String) -> String { s.lowercased().filter { $0.isLetter || $0.isNumber } }
        let want = norm(name)
        return items.first { norm($0["name"] as? String ?? "") == want }?["id"] as? Int
    }

    nonisolated static func download(appid: Int, kind: ArtKind, to file: URL) async {
        let remote: String
        switch kind {
        case .cover: remote = "library_600x900_2x.jpg"
        case .hero: remote = "library_hero.jpg"
        case .logo: remote = "logo.png"
        case .header: remote = "header.jpg"
        case .icon: return
        }
        guard let url = URL(string: "https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/\(appid)/\(remote)"),
              let (data, resp) = try? await URLSession.shared.data(from: url),
              let http = resp as? HTTPURLResponse, http.statusCode == 200,
              (http.mimeType ?? "").hasPrefix("image/"), NSImage(data: data) != nil else { return }
        try? data.write(to: file, options: .atomic)
    }
}
