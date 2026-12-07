#if os(iOS)
import SwiftUI

/// Hosted by IOSMainWindow so changing a setting cannot re-host a tab's sheet.
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openDestination) private var openDestination

    var body: some View {
        SheetNavigationRoot {
            SettingsView()
                .navigationTitle("设置")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { dismiss() }
                    }
                }
        }
        .environment(\.manageDownloadedMusic, {
            dismiss()
            openDestination(.downloaded)
        })
    }
}

struct ManageDownloadedMusicKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var manageDownloadedMusic: () -> Void {
        get { self[ManageDownloadedMusicKey.self] }
        set { self[ManageDownloadedMusicKey.self] = newValue }
    }
}

/// Classic destination links work on both NavigationView (15) and
/// NavigationStack (16+); they do not rely on iOS 16 value destinations.
struct IOSSettingsContent: View {
    @EnvironmentObject private var settings: SettingsManager
    @EnvironmentObject private var account: AccountStore
    @Environment(\.manageDownloadedMusic) private var manageDownloads

    private var version: String {
        let info = Bundle.main.infoDictionary ?? [:]
        return "\(info["CFBundleShortVersionString"] as? String ?? "dev") (\(info["CFBundleVersion"] as? String ?? "0"))"
    }

    var body: some View {
        Form {
            Section("播放") {
                Picker("音质", selection: $settings.audioQuality) {
                    ForEach(AudioQuality.allCases) { Text($0.displayName).tag($0) }
                }
                Text("无损与 Hi-Res 需要黑胶 VIP，未开通时自动回落到可用音质")
                    .font(.caption).foregroundStyle(.secondary)
                NavigationLink {
                    SoundEffectsPage()
                } label: {
                    HStack {
                        Text("音效")
                        Spacer()
                        Text(settings.soundEffectPreset.displayName).foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("settingsSoundEffectsButton")
                Toggle("灰色歌曲解锁", isOn: $settings.enableUnblock)
                Text("无版权或下架歌曲将从已启用音源中匹配播放")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if settings.enableUnblock {
                Section("音源") {
                    ForEach(AudioSourceID.allCases, id: \.self) { source in
                        Toggle(source.displayName, isOn: Binding(
                            get: { settings.enabledAudioSourceIDs.contains(source) },
                            set: { enabled in
                                if enabled { settings.enabledAudioSourceIDs.insert(source) }
                                else { settings.enabledAudioSourceIDs.remove(source) }
                            }))
                    }
                }
            }
            Section("外观") {
                Picker("主题", selection: $settings.appearance) {
                    ForEach(AppAppearance.allCases) { Text($0.displayName).tag($0) }
                }
                Picker("播放页模式", selection: $settings.nowPlayingMode) {
                    ForEach(NowPlayingMode.allCases) { Text($0.displayName).tag($0) }
                }
                Picker("横屏播放页样式", selection: $settings.landscapeNowPlayingStyle) {
                    ForEach(LandscapeNowPlayingStyle.allCases) { Text($0.displayName).tag($0) }
                }
                Toggle("点击封面打开专辑", isOn: $settings.openAlbumOnArtworkClick)
                Toggle("左滑歌词查看评论", isOn: $settings.swipeToComments)
                Toggle("显示歌词翻译", isOn: $settings.showLyricsTranslation)
                Toggle("逐字歌词（卡拉OK）", isOn: $settings.verbatimLyrics)
                Picker("日文歌词读音", selection: $settings.lyricsAnnotation) {
                    ForEach(LyricsAnnotation.allCases) { Text($0.displayName).tag($0) }
                }
                Toggle("主界面环境色", isOn: $settings.showMainWindowAmbientBackground)
                if settings.showMainWindowAmbientBackground {
                    Slider(value: $settings.mainWindowAmbientBackgroundIntensity,
                           in: SettingsManager.mainWindowAmbientBackgroundIntensityRange, step: 0.1) {
                        Text("背景色强度")
                    }
                    Text("\(Int(settings.mainWindowAmbientBackgroundIntensity * 100))%")
                        .foregroundStyle(.secondary)
                }
            }
            Section("存储") {
                NavigationLink {
                    StorageSpaceView(onManageDownloads: manageDownloads)
                } label: { Label("存储空间", systemImage: "internaldrive") }
            }
            SyncSettingsSection()
            Section("账号") {
                if let profile = account.profile {
                    CompatLabeledContent(title: "当前账号", value: profile.nickname)
                    Button("退出登录", role: .destructive) {
                        Task {
                            do { try await account.logout() }
                            catch { ToastCenter.shared.show(error.localizedDescription) }
                        }
                    }
                } else {
                    Text("未登录").foregroundStyle(.secondary)
                }
            }
            if DistributionChannel.current.allowsSelfUpdate {
                Section("更新") {
                    Toggle("启动时自动检查更新", isOn: $settings.autoCheckUpdates)
                    Button {
                        IOSUpdater.shared.check(interactive: true)
                    } label: { Label("检查更新", systemImage: "arrow.triangle.2.circlepath") }
                }
            }
            Section {
                VStack(spacing: 2) {
                    Text("Kumone").font(.footnote)
                    Text(version).font(.caption2).monospacedDigit()
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
        }
        .compatGroupedFormStyle()
    }
}
#endif
