import SwiftUI

struct UpdateSheetView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Bindable var updater: UpdaterService

    private var tint: Double {
        self.colorScheme == .dark ? 0.18 : 0.10
    }

    var body: some View {
        VStack(spacing: 20) {
            self.header
            if let error = self.updater.lastError {
                self.errorBanner(error)
            }
            if self.updater.isInstallingUpdate {
                self.installProgressCard
            }
            self.changelogCard
                .frame(maxHeight: .infinity, alignment: .top)
            self.footer
        }
        .padding(24)
        .frame(width: 640)
        .frame(idealHeight: 620, maxHeight: 660, alignment: .top)
        .background {
            LinearGradient(
                colors: [
                    Color.accentColor.opacity(self.colorScheme == .dark ? 0.16 : 0.08),
                    Color(nsColor: .windowBackgroundColor),
                    Color(nsColor: .windowBackgroundColor),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            CassetteIcon(size: 44)
                .foregroundStyle(.tint)
                .frame(width: 76, height: 76)
                .background(Color.accentColor.opacity(self.tint), in: .rect(cornerRadius: 22, style: .continuous))

            if let update = self.updater.availableUpdate {
                Text("Update Available: \(update.title)")
                    .font(.title2.bold())
                HStack(spacing: 8) {
                    Text("Current: \(self.updater.currentVersion.description)")
                    Text("•")
                    Text("New: \(update.version.description)")
                    if let size = update.dmgSize {
                        Text("•")
                        Text(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            } else if self.updater.isCheckingForUpdates {
                Text("Checking for Updates…")
                    .font(.title2.bold())
                Text("Current version: \(self.updater.currentVersion.description)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("You're Up to Date")
                    .font(.title2.bold())
                Text("Kaset Pro \(self.updater.currentVersion.description) is the latest version.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.callout)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(.orange.opacity(0.12), in: .rect(cornerRadius: 12, style: .continuous))
    }

    private var installProgressCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let status = self.updater.installStatusMessage {
                Text(status)
                    .font(.subheadline.weight(.medium))
            }
            if let progress = self.updater.installProgress {
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
            } else {
                ProgressView()
                    .progressViewStyle(.linear)
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.9), in: .rect(cornerRadius: 16, style: .continuous))
    }

    private var changelogCard: some View {
        VStack(spacing: 0) {
            HStack {
                Label(String(localized: "Changelogs"), systemImage: "text.document")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if self.updater.isCheckingForUpdates {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider().opacity(0.5)

            if self.updater.releases.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    if self.updater.isCheckingForUpdates {
                        ProgressView()
                        Text("Loading changelogs from GitHub…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("No release notes loaded.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 20) {
                        ForEach(self.updater.releases) { release in
                            self.releaseRow(release)
                            if release.id != self.updater.releases.last?.id {
                                Divider().opacity(0.4)
                            }
                        }
                    }
                    .padding(20)
                }
            }
        }
        .background(
            Color(nsColor: .controlBackgroundColor).opacity(self.colorScheme == .dark ? 0.88 : 0.96),
            in: .rect(cornerRadius: 22, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(.white.opacity(self.colorScheme == .dark ? 0.08 : 0.28))
        }
    }

    private func releaseRow(_ release: AppRelease) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(release.title)
                    .font(.headline)
                if release.tagName == self.updater.availableUpdate?.tagName {
                    Text("New")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.18), in: .capsule)
                        .foregroundStyle(Color.accentColor)
                } else if release.version == self.updater.currentVersion {
                    Text("Installed")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(.secondary.opacity(0.15), in: .capsule)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let date = release.publishedAt {
                    Text(date, style: .date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            MarkdownContentView(blocks: MarkdownBlock.parse(release.changelog))
                .textSelection(.enabled)
        }
    }

    private var footer: some View {
        HStack {
            if let url = self.updater.availableUpdate?.htmlURL ?? UpdaterService.releasesPageURL as URL? {
                Link(String(localized: "View on GitHub"), destination: url)
                    .font(.subheadline)
            }

            Spacer()

            if let update = self.updater.availableUpdate {
                Button(String(localized: "Skip This Version")) {
                    self.updater.skipAvailableUpdate()
                }
                .disabled(self.updater.isInstallingUpdate)

                Button(String(localized: "Later")) {
                    self.dismiss()
                }
                .disabled(self.updater.isInstallingUpdate)

                if update.dmgURL != nil {
                    Button(String(localized: "Install & Relaunch")) {
                        self.updater.installAvailableUpdate()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(self.updater.isInstallingUpdate)
                } else if let htmlURL = update.htmlURL {
                    Link(String(localized: "Download Release"), destination: htmlURL)
                        .buttonStyle(.borderedProminent)
                }
            } else {
                Button(String(localized: "Check Again")) {
                    self.updater.checkForUpdates()
                }
                .disabled(!self.updater.canCheckForUpdates)

                Button(String(localized: "Done")) {
                    self.dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
