import SwiftUI
import AppKit
import AmanDesign
import DiskHealthCore

/// Pied de page du volet principal : à gauche le lien vers Aman Disk (pour aller plus loin sur le disque),
/// à droite la signature « Conçu par VERIDIS▮GO » (VeridisGoLogo.swift), qui a remplacé le bouton Ko-fi.
struct ProjectFooter: View {
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            AmanDiskLink()
            Spacer(minLength: 12)
            MadeByVeridisGo()
        }
        .padding(.horizontal, AmanDesign.pagePadding)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

/// Petit lien vers Aman Disk (GitHub) : tests approfondis du disque, pour qui veut aller plus loin.
struct AmanDiskLink: View {
    @State private var isHovered = false

    var body: some View {
        Button {
            NSWorkspace.shared.open(AppInfo.amanDiskURL)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "internaldrive").accessibilityHidden(true)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AmanPalette.water)
                amanDiskText
                Image(systemName: "arrow.up.right").accessibilityHidden(true)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .opacity(isHovered ? 1 : 0.5)
            }
            .font(.caption)
            .lineLimit(1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .help(L("Aman Disk checks the health and speed of a disk in depth (S.M.A.R.T., benchmarks). Opens GitHub in your browser.",
                "Aman Disk vérifie en profondeur la santé et la vitesse d'un disque (S.M.A.R.T., tests de vitesse). Ouvre GitHub dans votre navigateur."))
        .accessibilityLabel(L("Aman Disk on GitHub", "Aman Disk sur GitHub"))
        .onHover { hovering in
            isHovered = hovering
            (hovering ? NSCursor.pointingHand : NSCursor.arrow).set()
        }
    }

    /// Texte en trois couleurs. `foregroundStyle` sur un `Text` demande macOS 14 ; sous 13, `foregroundColor`.
    private var amanDiskText: Text {
        let lead = Text(L("Go further on the disk: ", "Pour aller plus loin sur le disque : "))
        let name = Text("Aman Disk").fontWeight(.semibold)
        let tail = Text(L(" · free & open source", " · gratuit et open source"))
        if #available(macOS 14, *) {
            return lead.foregroundStyle(.secondary)
                + name.foregroundStyle(isHovered ? AmanPalette.water : .primary)
                + tail.foregroundStyle(.secondary)
        }
        return lead.foregroundColor(.secondary)
            + name.foregroundColor(isHovered ? AmanPalette.water : .primary)
            + tail.foregroundColor(.secondary)
    }
}
