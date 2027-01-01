import AppKit
import SwiftUI

/// Keep navigation in the content view: Settings promotes a TabView to a
/// tall icon toolbar, even when its tabs only have text labels.
struct LumaSettingsView: View {
    @ObservedObject var updateChecker: UpdateChecker
    @ObservedObject private var shortcuts: KeyboardShortcutStore
    @StateObject private var defaults = DefaultApplicationsModel()
    @AppStorage("luma.language") private var languageRaw = AppLanguage.automatic.rawValue
    @AppStorage("luma.appearance") private var appearanceRaw = AppAppearance.system.rawValue
    @AppStorage(CanvasPreferenceKey.panDirection) private var panDirectionRaw = CanvasPanDirection.followFingers.rawValue
    @AppStorage(CanvasPreferenceKey.navigationAxis) private var navigationAxisRaw = TrackpadNavigationAxis.vertical.rawValue
    @AppStorage(CanvasPreferenceKey.mouseWheelNavigation)
    private var mouseWheelNavigationEnabled = CanvasPreferenceKey.defaultMouseWheelNavigationEnabled
    @AppStorage(CanvasPreferenceKey.mouseWheelSensitivity)
    private var mouseWheelSensitivity = MouseWheelSensitivity.defaultLevel
    @AppStorage(CanvasPreferenceKey.mouseDragZoom)
    private var mouseDragZoomEnabled = CanvasPreferenceKey.defaultMouseDragZoomEnabled
    @AppStorage(CanvasPreferenceKey.mouseZoomButton)
    private var mouseZoomButtonRaw = MouseZoomButton.left.rawValue
    @AppStorage(CanvasPreferenceKey.imageTransitionStyle)
    private var imageTransitionStyleRaw = ImageTransitionStyle.crossfade.rawValue
    @AppStorage(CanvasPreferenceKey.canvasPaddingPercent)
    private var canvasPaddingPercent = ImageViewportGeometry.defaultCanvasPaddingPercent
    @AppStorage(CanvasPreferenceKey.windowContentWidth)
    private var windowContentWidth = CanvasPreferenceKey.defaultWindowContentWidth
    @AppStorage(CanvasPreferenceKey.windowContentHeight)
    private var windowContentHeight = CanvasPreferenceKey.defaultWindowContentHeight
    @State private var tab = 0

    init(
        updateChecker: UpdateChecker,
        defaultApplications: DefaultApplicationsModel? = nil,
        shortcutStore: KeyboardShortcutStore? = nil,
        initialTab: Int = 0
    ) {
        self.updateChecker = updateChecker
        _defaults = StateObject(wrappedValue: defaultApplications ?? DefaultApplicationsModel())
        _shortcuts = ObservedObject(wrappedValue: shortcutStore ?? KeyboardShortcutStore.shared)
        _tab = State(initialValue: initialTab)
    }

    private var language: AppLanguage { AppLanguage(rawValue: languageRaw) ?? .automatic }
    private var appearance: AppAppearance { AppAppearance(rawValue: appearanceRaw) ?? .system }
    private var l: L10n { L10n(language: language) }
    private var installedVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
    private var navigationWidth: CGFloat {
        let titles = ["settings.general", "settings.shortcuts", "settings.defaultApplications", "settings.about"]
        let width = titles.reduce(CGFloat(64)) { sum, key in
            sum + (l.text(key) as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 13)]).width
        }
        return max(260, width)
    }
    private var settingsHeight: CGFloat {
        if tab == 0 { return updateChecker.hasUpdate ? 720 : 680 }
        if tab == 1 { return 680 }
        return 510
    }
    private var wheelSensitivitySliderValue: Binding<Double> {
        Binding(
            get: {
                min(max(mouseWheelSensitivity,
                        MouseWheelSensitivity.minimumLevel),
                    MouseWheelSensitivity.maximumLevel)
            },
            set: { mouseWheelSensitivity = $0 }
        )
    }
    private var windowSizeSliderValue: Binding<Double> {
        Binding(
            get: {
                Double(min(max(windowContentWidth, CanvasPreferenceKey.minimumWindowContentWidth), 1_600))
            },
            set: { proposedWidth in
                let oldWidth = max(Double(windowContentWidth), 1)
                let aspectRatio = Double(windowContentHeight) / oldWidth
                let width = min(max(Int(proposedWidth.rounded()), 560), 1_600)
                let proportionalHeight = Int((Double(width) * aspectRatio).rounded())
                let height = min(max(proportionalHeight,
                                     CanvasPreferenceKey.minimumWindowContentHeight),
                                 CanvasPreferenceKey.maximumWindowContentDimension)
                windowContentWidth = width
                windowContentHeight = height
            }
        )
    }

    var body: some View {
        VStack(spacing: 24) {
            Picker(l.text("settings.title"), selection: $tab) {
                Text(l.text("settings.general")).tag(0)
                Text(l.text("settings.shortcuts")).tag(1)
                Text(l.text("settings.defaultApplications")).tag(2)
                Text(l.text("settings.about")).tag(3).accessibilityIdentifier("settings.about")
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(width: navigationWidth)
            .accessibilityIdentifier("settings.navigation")

            if tab == 0 {
                generalSettings
            } else if tab == 1 {
                KeyboardShortcutSettingsPane(store: shortcuts, l: l)
            } else if tab == 2 {
                DefaultApplicationsPane(model: defaults, l: l)
            } else {
                SettingsAboutPane(l: l)
            }
        }
        .padding(24)
        .frame(width: 560, height: settingsHeight)
        .lumaGlassWindowBackground(legacyColor: Color(nsColor: .windowBackgroundColor))
        .preferredColorScheme(appearance.colorScheme)
        .environment(\.locale, language.locale)
        .navigationTitle(l.text("settings.title"))

    }

    private var generalSettings: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 14) {
                    row("app.appearance") {
                        Picker(l.text("app.appearance"), selection: $appearanceRaw) {
                            ForEach(AppAppearance.allCases) { option in
                                Text(l.appearanceName(option)).tag(option.rawValue)
                            }
                        }
                        .labelsHidden().pickerStyle(.menu)
                        .accessibilityIdentifier("settings.appearance")
                    }
                    row("app.language") {
                        Picker(l.text("app.language"), selection: $languageRaw) {
                            ForEach(AppLanguage.menuOrder) { option in
                                Text(l.languageName(option)).tag(option.rawValue)
                            }
                        }
                        .labelsHidden().pickerStyle(.menu)
                        .accessibilityIdentifier("settings.language")
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Text(l.text("settings.mouseControls"))
                        .font(.headline)
                    row("settings.mouseWheelNavigation") {
                        Toggle("", isOn: $mouseWheelNavigationEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .accessibilityLabel(l.text("settings.mouseWheelNavigation"))
                            .accessibilityIdentifier("settings.mouseWheelNavigation")
                            .help(l.text("settings.mouseWheelNavigationHelp"))
                    }
                    row("settings.mouseWheelSensitivity") {
                        HStack(spacing: 8) {
                            Slider(value: wheelSensitivitySliderValue,
                                   in: MouseWheelSensitivity.minimumLevel...MouseWheelSensitivity.maximumLevel,
                                   step: 1)
                                .controlSize(.small)
                                .frame(height: 18)
                                .disabled(!mouseWheelNavigationEnabled)
                            .accessibilityLabel(l.text("settings.mouseWheelSensitivity"))
                                .accessibilityIdentifier("settings.mouseWheelSensitivity")
                                .help(l.text("settings.mouseWheelSensitivityHelp"))
                            Text("\(Int(wheelSensitivitySliderValue.wrappedValue.rounded()))")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(width: 40, alignment: .trailing)
                        }
                    }
                    row("settings.mouseDragZoom") {
                        Toggle("", isOn: $mouseDragZoomEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .accessibilityLabel(l.text("settings.mouseDragZoom"))
                            .accessibilityIdentifier("settings.mouseDragZoom")
                            .help(l.text("settings.mouseDragZoomHelp"))
                    }
                    row("settings.mouseButtonRole") {
                        Picker(l.text("settings.mouseButtonRole"), selection: $mouseZoomButtonRaw) {
                            Text(l.text("mouseButton.leftZoomRightHand"))
                                .tag(MouseZoomButton.left.rawValue)
                            Text(l.text("mouseButton.rightZoomLeftHand"))
                                .tag(MouseZoomButton.right.rawValue)
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .disabled(!mouseDragZoomEnabled)
                    .accessibilityLabel(l.text("settings.mouseButtonRole"))
                        .accessibilityIdentifier("settings.mouseButtonRole")
                        .help(l.text("settings.mouseButtonRoleHelp"))
                    }
                }

                Divider()

                VStack(spacing: 10) {
                    row("settings.panDirection") {
                        Picker(l.text("settings.panDirection"), selection: $panDirectionRaw) {
                            Text(l.text("pan.followFingers")).tag(CanvasPanDirection.followFingers.rawValue)
                            Text(l.text("pan.reverse")).tag(CanvasPanDirection.reverse.rawValue)
                        }
                        .labelsHidden().pickerStyle(.menu)
                        .accessibilityIdentifier("settings.panDirection")
                    }
                    row("settings.navigationGesture") {
                        Picker(l.text("settings.navigationGesture"), selection: $navigationAxisRaw) {
                            Text(l.text("navigation.vertical")).tag(TrackpadNavigationAxis.vertical.rawValue)
                            Text(l.text("navigation.horizontal")).tag(TrackpadNavigationAxis.horizontal.rawValue)
                        }
                        .labelsHidden().pickerStyle(.menu)
                        .accessibilityIdentifier("settings.navigationGesture")
                    }
                    row("settings.imageTransition") {
                        Picker(l.text("settings.imageTransition"), selection: $imageTransitionStyleRaw) {
                            Text(l.text("transition.crossfade")).tag(ImageTransitionStyle.crossfade.rawValue)
                            Text(l.text("transition.none")).tag(ImageTransitionStyle.none.rawValue)
                        }
                        .labelsHidden().pickerStyle(.menu)
                        .accessibilityIdentifier("settings.imageTransition")
                    }
                    row("settings.canvasPadding") {
                        HStack(spacing: 8) {
                            Slider(value: $canvasPaddingPercent, in: 0...100, step: 1)
                                .controlSize(.small)
                                .frame(height: 18)
                                .accessibilityIdentifier("settings.canvasPadding")
                                .help(l.text("settings.canvasPaddingHelp", Int(canvasPaddingPercent.rounded())))
                            Text("\(Int(canvasPaddingPercent.rounded()))%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(width: 40, alignment: .trailing)
                        }
                    }
                    row("settings.windowSize") {
                        VStack(alignment: .trailing, spacing: 5) {
                            Slider(value: windowSizeSliderValue, in: 560...1_600, step: 20)
                                .controlSize(.small)
                                .frame(height: 18)
                                .accessibilityLabel(l.text("settings.windowSize"))
                                .accessibilityIdentifier("settings.windowSizeSlider")
                                .help(l.text("settings.windowSizeHelp"))
                            HStack(spacing: 6) {
                                TextField("", value: $windowContentWidth, format: .number)
                                    .textFieldStyle(.roundedBorder)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 64)
                                    .accessibilityIdentifier("settings.windowWidth")
                                Text("×").foregroundStyle(.secondary)
                                TextField("", value: $windowContentHeight, format: .number)
                                    .textFieldStyle(.roundedBorder)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 64)
                                    .accessibilityIdentifier("settings.windowHeight")
                                Text(l.text("settings.windowSizeUnit"))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text(l.text("settings.currentVersion"))
                        Text(installedVersion).foregroundStyle(.secondary)
                        Spacer(minLength: 12)
                        if updateChecker.isChecking { ProgressView().controlSize(.small) }
                        Button(l.text(updateChecker.isChecking ? "update.checking" : "update.menu.check")) {
                            Task { await updateChecker.checkForUpdate(force: true, announceResult: true) }
                        }
                        .accessibilityIdentifier("settings.checkForUpdates")
                    }
                    if let update = updateChecker.availableUpdate {
                        HStack {
                            if update.canInstallDirectly {
                                Button(l.text("update.installNow")) { updateChecker.installAvailableUpdate() }
                                    .buttonStyle(.borderedProminent)
                                Button(l.text("update.viewVersion")) { updateChecker.openDownloadPage() }
                            } else {
                                Button(l.text("update.menu.available", update.version)) { updateChecker.openDownloadPage() }
                            }
                            Spacer(minLength: 12)
                            if !update.canInstallDirectly {
                            Button(l.text("button.downloadAndQuit")) {
                                updateChecker.resolveDeferredUpdateAndQuit()
                            }
                                    .help(l.text("update.quitHint"))
                            }
                        }
                    }
                    Text(l.text("settings.updatePrivacy"))
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row<Control: View>(_ key: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 20) {
            Text(l.text(key))
            Spacer(minLength: 0)
            control().frame(width: 220, alignment: .trailing)
        }
        .frame(minHeight: 28)
    }


}

struct DefaultApplicationsPane: View {
    @ObservedObject var model: DefaultApplicationsModel
    let l: L10n

    private let formatWidth: CGFloat = 88
    private let extensionWidth: CGFloat = 140

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(l.text("defaults.description"))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                columns {
                    Text(l.text("defaults.format")).frame(width: formatWidth, alignment: .leading)
                    Text(l.text("defaults.extensions")).frame(width: extensionWidth, alignment: .leading)
                    Text(l.text("defaults.currentApplication"))
                }
                .font(.caption).foregroundStyle(.secondary)
                .frame(height: 28)
                .background(LumaLegacyOnlyBackground(color: Color(nsColor: .windowBackgroundColor)))
                Divider()
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(DefaultImageFormat.common.enumerated()), id: \.element.id) { index, format in
                            columns {
                                Toggle(format.name, isOn: Binding(
                                    get: { model.isDefault(format) || model.selected.contains(format.id) },
                                    set: { model.select(format, enabled: $0) }
                                ))
                                .toggleStyle(.checkbox)
                                .disabled(model.isApplying || model.isDefault(format))
                                .frame(width: formatWidth, alignment: .leading)
                                .accessibilityIdentifier("defaults.format.\(format.name)")
                                Text(format.extensions)
                                    .foregroundStyle(.secondary)
                                    .frame(width: extensionWidth, alignment: .leading)
                                Text(model.isAnotherCopy(format) ? l.text("defaults.otherCopy", model.applicationName(for: format) ?? "LumaView2") : (model.applicationName(for: format) ?? l.text("defaults.none")))
                                    .lineLimit(1).truncationMode(.middle)
                                    .help(model.applicationDetails(for: format) ?? l.text("defaults.none"))
                            }
                            .frame(height: 28)
                            .background(index.isMultiple(of: 2) ? Color.clear : Color.primary.opacity(0.025))
                        }
                    }
                }
                .accessibilityIdentifier("defaults.formats")
            }
            .background(LumaLegacyOnlyBackground(color: Color(nsColor: .controlBackgroundColor)))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(nsColor: .separatorColor), lineWidth: 0.5))

            HStack(spacing: 16) {
                Button(l.text("defaults.selectImages")) { model.selectAllImages() }
                    .disabled(model.isApplying)
                Button(l.text("defaults.clear")) { model.clearSelection() }
                    .disabled(model.isApplying || model.selected.isEmpty)
                Spacer(minLength: 0)
            }
            .buttonStyle(.link)
            .font(.caption)

            if !model.isInstalled {
                status(l.text("defaults.installFirst"))
            }
            if let result = model.result {
                VStack(alignment: .leading, spacing: 4) {
                    if result.appliedCount > 0 { Text(l.text("defaults.applied", result.appliedCount)) }
                    if !result.failedFormats.isEmpty {
                        Text(l.text("defaults.failed", result.failedFormats.joined(separator: ", ")))
                    }
                    if result.cancelled { Text(l.text("defaults.cancelled")) }
                }
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("defaults.result")
            }

            HStack(alignment: .center, spacing: 20) {
                status(l.text("defaults.finderHint"))
                Spacer(minLength: 0)
                if model.isApplying { ProgressView().controlSize(.small) }
                Button(l.text("defaults.apply")) { Task { await model.apply() } }
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.isInstalled || model.isApplying || model.selected.isEmpty)
                    .fixedSize()
                    .accessibilityIdentifier("defaults.apply")
            }
            .padding(.top, 4)
        }
        .onAppear { model.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refresh()
        }
    }

    private func columns<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            content()
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
    }

    private func status(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
