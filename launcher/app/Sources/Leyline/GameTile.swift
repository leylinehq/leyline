// SPDX-License-Identifier: GPL-3.0-or-later
// Small shared pieces: the game icon, compatibility badge and the sidebar row.
import AppKit
import SwiftUI

struct GameIcon: View {
    @Environment(ArtStore.self) private var art
    var game: Game
    var size: CGFloat

    var body: some View {
        Group {
            if let icon = art.image(.icon, for: game) {
                Image(nsImage: icon).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            } else if let cover = art.image(.cover, for: game) {
                Image(nsImage: cover).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .fill(Color.secondary.opacity(0.18))
                    .overlay(Image(systemName: "gamecontroller.fill")
                        .font(.system(size: size * 0.48)).foregroundStyle(.secondary))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Compatibility: always a glyph plus a word (brand rule), never colour alone.
struct CompatBadge: View {
    var rating: Rating
    var body: some View {
        HStack(spacing: 4) {
            Text(rating.glyph)
            Text(rating.word)
        }
        .font(.callout.weight(.medium))
        .foregroundStyle(rating.color)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Compatibility: \(rating.word)")
    }
}

struct GameRow: View {
    @Environment(Library.self) private var library
    var game: Game

    var body: some View {
        HStack(spacing: 10) {
            GameIcon(game: game, size: 24)
            Text(game.name).lineLimit(1)
            Spacer(minLength: 4)
            switch library.state(game) {
            case .running:
                Image(systemName: "play.fill").font(.caption2).foregroundStyle(Ley.spark)
                    .help("Playing").accessibilityLabel("Playing")
            case .launching, .quitting:
                ProgressView().controlSize(.mini)
            case .stopped:
                EmptyView()
            }
        }
        .padding(.vertical, 2)
    }
}
