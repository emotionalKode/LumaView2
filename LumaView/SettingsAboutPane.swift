import AppKit
import SwiftUI

/// Project story shown inside Settings. The compact product-facing copy is
/// intentionally separate from the app-menu About window and its license sheet.
struct SettingsAboutPane: View {
    let l: L10n

    private var version: LumaAboutVersion {
        LumaAboutVersion(bundle: .main)
    }

    private var versionLabel: String? {
        guard let number = version.number else { return nil }
        if let build = version.build {
            return l.text("about.versionBuild", number, build)
        }
        return l.text("about.version", number)
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 6) {
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 56, height: 56)
                    .accessibilityHidden(true)
                Text("LumaView2")
                    .font(.system(size: 23, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                if let versionLabel {
                    Text(versionLabel)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("settings.about.version")
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(l.text("settings.about.intro"))
                    Text(l.text("settings.about.story"))
                    Text(l.text("settings.about.credits"))
                }
                .font(.system(size: 13))
                .lineSpacing(4)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
                .padding(.trailing, 8)
                .accessibilityIdentifier("settings.about.story")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 132), spacing: 8, alignment: .leading)],
                alignment: .leading,
                spacing: 8
            ) {
                Link(l.text("about.source"), destination: LumaViewProjectLinks.repository)
                    .accessibilityIdentifier("settings.about.repository")
                Link(l.text("about.reportIssue"), destination: LumaViewProjectLinks.issues)
                    .accessibilityIdentifier("settings.about.issues")
                Link(l.text("about.upstream"), destination: LumaViewProjectLinks.upstreamRepository)
                    .accessibilityIdentifier("settings.about.upstream")
                Link(l.text("about.upstreamAuthor"), destination: LumaViewProjectLinks.upstreamDeveloper)
                    .accessibilityIdentifier("settings.about.upstreamAuthor")
                Link(l.text("about.mitLicense"), destination: LumaViewProjectLinks.upstreamLicense)
                    .accessibilityIdentifier("settings.about.license")
            }
            .font(.system(size: 12.5, weight: .medium))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityIdentifier("settings.about.pane")
    }
}
