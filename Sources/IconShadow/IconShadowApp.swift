import SwiftUI
import AppKit
import UniformTypeIdentifiers
#if SWIFT_PACKAGE
import IconShadowCore
#endif

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var reopenMainWindow: (() -> Void)?
    var openFileURL: ((URL) -> Void)?
    private var pendingURL: URL?

    func bind(reopen: @escaping () -> Void, openFile: @escaping (URL) -> Void) {
        reopenMainWindow = reopen
        openFileURL = openFile
        if let url = pendingURL {
            pendingURL = nil
            reopen()
            openFile(url)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { reopenMainWindow?() }
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first(where: \.isFileURL) else { return }
        if let openFileURL {
            reopenMainWindow?()
            openFileURL(url)
        } else {
            pendingURL = url
        }
    }
}

@main
struct IconShadowApp: App {
    private static let privacyPolicyURL = URL(string: "https://quaint-windscreen-5b3.notion.site/Privacy-Policy-for-Icon-Shadow-428474154efe80f7a7b5cac3da7ef3bc")!
    private static let technicalSupportURL = URL(string: "https://quaint-windscreen-5b3.notion.site/Technical-Support-for-Icon-Shadow-428474154efe80efbc69f846f0c8ce73")!

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.openWindow) private var openWindow
    @State private var model = EditorModel()
    var body: some Scene {
        Window("Icon Shadow", id: "main") {
            ContentView(model: model)
                .frame(minWidth: 820, minHeight: 580)
                .onOpenURL { url in
                    guard url.isFileURL else { return }
                    openWindow(id: "main")
                    model.load(url)
                }
                .task {
                    let openMain = openWindow
                    let editor = model
                    appDelegate.bind(
                        reopen: { openMain(id: "main") },
                        openFile: { editor.load($0) }
                    )
                }
        }
        .defaultSize(width: 1020, height: 720)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Icon Shadow") {
                    Self.showAboutPanel()
                }
            }
            CommandGroup(replacing: .newItem) {
                Button("Open…", systemImage: "folder") {
                    if NSApp.keyWindow == nil {
                        openWindow(id: "main")
                        Task { @MainActor in model.open() }
                    } else {
                        model.open()
                    }
                }.keyboardShortcut("o")
                Button("Remove Image", systemImage: "xmark.circle") {
                    model.clearImage()
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(!model.canClearImage)
                if model.mode == .folder {
                    Button("Apply to Folder…", systemImage: "folder.badge.plus") {
                        model.applyToFolder()
                    }
                    .keyboardShortcut("a", modifiers: [.command, .shift])
                    .disabled(!model.canExport)
                }
                Button("Copy PNG", systemImage: "doc.on.doc") { model.copyPNG() }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
                    .disabled(!model.canExport)
                Button("Export ICNS…") { model.export(icns: true) }
                    .keyboardShortcut("e").disabled(!model.canExport)
                Button("Export PNG…") { model.export(icns: false) }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
                    .disabled(!model.canExport)
            }
            CommandGroup(replacing: .help) {
                Button("Technical Support") {
                    NSWorkspace.shared.open(Self.technicalSupportURL)
                }
                Button("Privacy Policy") {
                    NSWorkspace.shared.open(Self.privacyPolicyURL)
                }
            }
        }
    }

    @MainActor
    private static func showAboutPanel() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let baseAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: paragraph,
        ]
        let credits = NSMutableAttributedString()
        credits.append(NSAttributedString(
            string: String(localized: "Privacy Policy"),
            attributes: baseAttributes.merging([.link: privacyPolicyURL]) { _, new in new }
        ))
        credits.append(NSAttributedString(string: "  ·  ", attributes: baseAttributes))
        credits.append(NSAttributedString(
            string: String(localized: "Technical Support"),
            attributes: baseAttributes.merging([.link: technicalSupportURL]) { _, new in new }
        ))

        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: credits,
        ])
    }
}

struct ContentView: View {
    @Bindable var model: EditorModel
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.undoManager) private var undoManager
    @State private var showSizes = true
    @State private var comparison = false
    @State private var targeted = false
    @State private var colorPanelBridge = FolderColorPanelBridge()

    private var isDarkCanvas: Bool {
        switch model.canvasAppearance {
        case .auto: systemColorScheme == .dark
        case .light: false
        case .dark: true
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                GeometryReader { geo in
                    ZStack {
                        Color.clear
                        if model.hasCanvasContent {
                            HStack(spacing: 0) {
                                if comparison, let original = model.comparisonOriginal {
                                    preview(original, label: "Original", edge: previewEdge(geo.size))
                                }
                                if let output = model.output {
                                    let edge = previewEdge(geo.size)
                                    preview(output, label: "Processed", edge: edge)
                                        .contentShape(Rectangle())
                                        .gesture(DragGesture(minimumDistance: 2)
                                            .onChanged { model.dragCrop($0.translation, edge: edge) }
                                            .onEnded { _ in model.endCrop() })
                                        .accessibilityElement(children: .combine)
                                        .accessibilityLabel(model.cropTravel != .zero ? Text("Drag to crop") : Text("Processed"))
                                        .accessibilityAdjustableAction { direction in
                                            guard model.cropTravel != .zero else { return }
                                            switch direction {
                                            case .increment: model.stepCrop(0.1)
                                            case .decrement: model.stepCrop(-0.1)
                                            @unknown default: break
                                            }
                                        }
                                }
                            }.padding(20)
                        } else {
                            ContentUnavailableView {
                                Label("Drop Image, App, or .icon", systemImage: "square.dashed")
                            } actions: {
                                Button("Open…") { model.open() }.keyboardShortcut("o")
                            }
                        }
                        if targeted {
                            Rectangle().stroke(.tint, lineWidth: 4)
                                .background(.tint.opacity(0.08)).allowsHitTesting(false)
                        }
                        if model.loading {
                            ProgressView("Opening…").padding(20).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .clipped()
                }
                if showSizes, let output = model.output {
                    SizePreview(image: output)
                }
            }
            .background(isDarkCanvas ? Color(white: 0.14) : Color(white: 0.92))
            .environment(\.colorScheme, isDarkCanvas ? .dark : .light)
            Divider()
            HStack(spacing: 8) {
                if model.rendering { ProgressView().controlSize(.mini) }
                if model.cropTravel != .zero {
                    Label("Drag to crop", systemImage: model.cropTravel.width > 0 ? "arrow.left.and.right" : "arrow.up.and.down")
                }
                Text(model.status).lineLimit(1).truncationMode(.middle)
                Spacer()
                if model.hasCanvasContent { Text(verbatim: "1024 × 1024").monospacedDigit() }
            }.font(.caption).foregroundStyle(.secondary).padding(.horizontal, 16).padding(.vertical, 8)
        }
        .navigationTitle("Icon Shadow")
        .inspector(isPresented: .constant(true)) {
            inspector.inspectorColumnWidth(min: 272, ideal: 288, max: 320)
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button("Open…", systemImage: "folder") { model.open() }
                    .labelStyle(.iconOnly)
                    .help("Open Image, App, or .icon (⌘O)").disabled(model.loading)
            }
            ToolbarItem(placement: .navigation) {
                Button {
                    model.clearImage()
                } label: {
                    Label("Remove Image", systemImage: "xmark.circle")
                }
                .labelStyle(.iconOnly)
                .help("Remove Image (⌘⌫)")
                .disabled(!model.canClearImage)
            }
            ToolbarItem(placement: .principal) {
                Picker("Mode", selection: Binding(get: { model.mode }, set: { model.switchMode($0) })) {
                    Text("App Icon").tag(EditorMode.appIcon)
                    Text("Folder").tag(EditorMode.folder)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            ToolbarItem(placement: .primaryAction) {
                Toggle(isOn: $showSizes) { Label("Size Preview", systemImage: "square.on.square") }
                    .help("Size Preview")
                    .toggleStyle(.button)
                    .labelStyle(.iconOnly)
                    .disabled(model.output == nil)
            }
            ToolbarItem(placement: .primaryAction) {
                Toggle(isOn: $comparison) { Label("Compare", systemImage: "rectangle.split.2x1") }
                    .help("Compare the original and processed icon").disabled(!model.canCompare)
                    .toggleStyle(.button)
                    .labelStyle(.iconOnly)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    model.cycleCanvasAppearance()
                } label: {
                    Label("Background", systemImage: model.canvasAppearance.symbolName)
                }
                .labelStyle(.iconOnly)
                .help(model.canvasAppearance.helpText)
                .accessibilityLabel(Text(model.canvasAppearance.helpText))
            }
        }
        .onDisappear {
            colorPanelBridge.unbind()
        }
        .onChange(of: model.canCompare) {
            if !model.canCompare { comparison = false }
        }
        .onChange(of: undoManager, initial: true) { model.undoManager = undoManager }
        .onChange(of: model.mode) { colorPanelBridge.unbind() }
        .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
            guard let provider = providers.first else { return false }
            model.loadDrop(provider)
            return true
        }
        .alert("Unable to Complete the Operation", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
            Button("OK", role: .cancel) { model.error = nil }
        } message: { Text(model.error ?? "") }
        .overlay(alignment: .bottom) {
            if model.busy { ProgressView("Exporting…").padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10)).padding() }
        }
    }

    private func previewEdge(_ size: CGSize) -> CGFloat {
        max(1, min(size.width / (comparison ? 2 : 1) - 40, size.height - 80))
    }

    private func preview(_ image: CGImage, label: LocalizedStringKey, edge: CGFloat) -> some View {
        VStack(spacing: 8) {
            Image(decorative: image, scale: 1).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                .frame(width: edge, height: edge)
            if comparison {
                Text(label).font(.caption).foregroundStyle(.secondary)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var inspector: some View {
        Form {
            if model.mode == .appIcon {
                appIconInspectorSections
            } else {
                folderInspectorSections
            }
        }
        .formStyle(.grouped)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                ExportControls(model: model)
            }
            .background(.bar)
        }
    }

    @ViewBuilder
    private var appIconInspectorSections: some View {
        Section {
            Picker("Preset", selection: Binding(get: { model.preset }, set: { model.applyPreset($0) })) {
                Text("macOS 26").tag(IconPreset.macOS26)
                Text("macOS 27").tag(IconPreset.macOS27)
                if model.preset == .custom { Text("Custom").tag(IconPreset.custom) }
            }
            .labelsHidden()
            .help("Both versions use the same measured static outline and shadow. Glass materials are already baked into your artwork.")
        } header: {
            HStack {
                Text("Preset")
                Spacer()
                PresetMenu(model: model)
                Button("Reset") { model.reset() }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .disabled(model.settings == IconSettings())
            }
        }
        Section("Artwork") {
            parameter("Scale", value: $model.settings.scale, range: 30...100, defaultValue: IconSettings().scale, unit: "%")
            parameter("X", value: $model.settings.horizontal, range: -180...180, defaultValue: 0)
            parameter("Y", value: $model.settings.vertical, range: -180...180, defaultValue: 0)
            Toggle("Round Mask", isOn: $model.settings.fitToMask)
                .help("Fit to the native continuous-corner mask while preserving the artwork’s proportions.")
            Toggle("Trim Edges", isOn: $model.settings.trimTransparentEdges)
                .help("Remove transparent padding before scaling the artwork.")
        }
        Section("Shadow") {
            parameter("Opacity", value: $model.settings.shadowOpacity, range: 0...0.7, defaultValue: IconSettings().shadowOpacity, unit: "%", multiplier: 100)
            parameter("Blur", value: $model.settings.shadowBlur, range: 0...60, defaultValue: IconSettings().shadowBlur)
            parameter("Offset", value: $model.settings.shadowOffset, range: -40...60, defaultValue: IconSettings().shadowOffset)
        }
    }

    @ViewBuilder
    private var folderInspectorSections: some View {
        Section {
            Picker("Style", selection: Binding(get: { model.folderSettings.style }, set: { model.setFolderStyle($0) })) {
                Text("Logo").tag(FolderStyle.appLogo)
                Text("Embossed").tag(FolderStyle.embossed)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            HStack(spacing: 8) {
                Text("Emblem")
                Spacer()
                if model.activeFolderArtwork != nil || model.canRestoreFileInFolder {
                    Menu {
                        Button {
                            model.open()
                        } label: {
                            Label("Choose File…", systemImage: "folder")
                        }
                        if model.canRestoreFileInFolder {
                            Button {
                                model.useDroppedArtworkInFolder()
                            } label: {
                                Label(String(format: String(localized: "Use Dropped File (%@)"), model.filename), systemImage: "photo")
                            }
                        }
                        if model.activeFolderArtwork != nil {
                            Divider()
                            Button {
                                model.clearFolderEmblem()
                            } label: {
                                Label("None", systemImage: "slash.circle")
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            if model.activeFolderArtwork != nil {
                                Image(systemName: "app.dashed")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            Text(model.folderEmblemSummary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        .frame(maxWidth: 136, alignment: .trailing)
                    }
                    .menuStyle(.button)
                    .controlSize(.small)
                    .fixedSize(horizontal: true, vertical: false)
                } else {
                    Button {
                        model.open()
                    } label: {
                        Text("Choose File…")
                    }
                    .controlSize(.small)
                }
            }

            FolderColorPaletteView(
                preset: $model.folderSettings.colorPreset,
                customColor: $model.folderSettings.customColor,
                onOpenCustomColorPanel: {
                    model.folderSettings.colorPreset = .custom
                    colorPanelBridge.open(initial: model.folderSettings.customColor) { updated in
                        model.folderSettings.customColor = updated
                        model.folderSettings.colorPreset = .custom
                    }
                }
            )

            Toggle("Paper Sheet", isOn: $model.folderSettings.hasFiles)
                .help("Show a white paper sheet tucked inside the folder, matching non-empty macOS folders.")
        } header: {
            HStack {
                Text("Appearance")
                Spacer()
                PresetMenu(model: model)
                Button("Reset") { model.resetFolderSettings() }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .disabled(isDefaultFolderSettings)
            }
        }

        Section("Layout") {
            parameter(
                "Scale",
                value: $model.folderSettings.scale,
                range: 15...65,
                defaultValue: FolderSettings.defaultScale(for: model.folderSettings.style),
                unit: "%"
            )
            parameter("X", value: $model.folderSettings.horizontal, range: -220...220, defaultValue: 0)
            parameter("Y", value: $model.folderSettings.vertical, range: -220...220, defaultValue: 0)
            Toggle("Trim Edges", isOn: $model.folderSettings.trimTransparentEdges)
                .help("Remove transparent padding before scaling the artwork.")
        }

        Section("Effects") {
            if model.folderSettings.style == .embossed {
                parameter("Depth", value: $model.folderSettings.embossDepth, range: 0...1.5, defaultValue: 1.0, unit: "%", multiplier: 100)
                if model.activeFolderArtwork?.isOpaqueTile == true {
                    parameter("Cutout", value: $model.folderSettings.embossThreshold, range: 0...1, defaultValue: 0.50, unit: "%", multiplier: 100)
                        .help("Adjust background removal strength for opaque images and apps.")
                }
            } else {
                if model.activeFolderArtwork?.hasExteriorShadow != true || model.folderSettings.roundLogoCorners {
                    parameter("Shadow", value: $model.folderSettings.badgeShadowOpacity, range: 0...0.6, defaultValue: 0.22, unit: "%", multiplier: 100)
                }
                Toggle("Round Corners", isOn: $model.folderSettings.roundLogoCorners)
                    .help("Clip artwork with native continuous corners.")
            }
        }
    }

    private var isDefaultFolderSettings: Bool {
        model.folderSettings == FolderSettings.defaults(for: model.folderSettings.style)
    }

    private func parameter(
        _ title: LocalizedStringKey,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        defaultValue: Double,
        unit: String = "px",
        multiplier: Double = 1
    ) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int((value.wrappedValue * multiplier).rounded()))\(unit == "%" ? "%" : " px")")
                    .monospacedDigit().foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                value.wrappedValue = defaultValue
            }
            .help("Double-click to reset")
            Slider(value: value, in: range, onEditingChanged: model.setAdjusting)
                .controlSize(.small).accessibilityLabel(title)
        }.padding(.vertical, 3)
    }
}

@MainActor
private final class FolderColorPanelBridge: NSObject {
    private var onSelect: ((FolderRGB) -> Void)?
    private var isSyncing = false

    func open(initial: FolderRGB, onSelect: @escaping (FolderRGB) -> Void) {
        self.onSelect = onSelect
        let panel = NSColorPanel.shared
        panel.showsAlpha = false
        panel.isContinuous = false
        isSyncing = true
        panel.color = NSColor(srgbRed: initial.red, green: initial.green, blue: initial.blue, alpha: 1)
        isSyncing = false
        panel.setTarget(self)
        panel.setAction(#selector(handleColorChange(_:)))
        panel.makeKeyAndOrderFront(nil)
    }

    func unbind() {
        let panel = NSColorPanel.shared
        panel.setTarget(nil)
        panel.setAction(nil)
        onSelect = nil
    }

    @objc private func handleColorChange(_ sender: NSColorPanel) {
        guard !isSyncing, let srgb = sender.color.usingColorSpace(.sRGB) else { return }
        onSelect?(FolderRGB(
            red: Double(srgb.redComponent),
            green: Double(srgb.greenComponent),
            blue: Double(srgb.blueComponent)
        ))
    }
}

private struct FolderColorPaletteView: View {
    @Binding var preset: FolderColorPreset
    @Binding var customColor: FolderRGB
    let onOpenCustomColorPanel: () -> Void

    private let presets: [FolderColorPreset] = [
        .systemDefault, .red, .orange, .yellow,
        .green, .blue, .purple, .graphite,
    ]

    private static let rainbowGradient = AngularGradient(
        colors: [
            Color(.sRGB, red: 0.96, green: 0.36, blue: 0.36),
            Color(.sRGB, red: 0.98, green: 0.65, blue: 0.24),
            Color(.sRGB, red: 0.97, green: 0.85, blue: 0.25),
            Color(.sRGB, red: 0.35, green: 0.82, blue: 0.46),
            Color(.sRGB, red: 0.24, green: 0.78, blue: 0.92),
            Color(.sRGB, red: 0.26, green: 0.52, blue: 0.96),
            Color(.sRGB, red: 0.72, green: 0.42, blue: 0.92),
            Color(.sRGB, red: 0.96, green: 0.38, blue: 0.64),
            Color(.sRGB, red: 0.96, green: 0.36, blue: 0.36),
        ],
        center: .center
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Color")
                Spacer()
                Text(label(for: preset))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 0) {
                ForEach(presets) { item in
                    swatchButton(for: item)
                    Spacer(minLength: 2)
                }
                customWheelButton
            }
        }
        .padding(.vertical, 2)
    }

    private func swatchButton(for item: FolderColorPreset) -> some View {
        let selected = preset == item
        return Button {
            preset = item
        } label: {
            swatch(for: item, selected: selected)
        }
        .buttonStyle(.plain)
        .help(label(for: item))
        .accessibilityLabel(label(for: item))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var customWheelButton: some View {
        let selected = preset == .custom
        return Button {
            onOpenCustomColorPanel()
        } label: {
            ZStack {
                if selected {
                    Circle()
                        .strokeBorder(Self.rainbowGradient, lineWidth: 2.5)
                    Circle()
                        .fill(Color(.sRGB, red: customColor.red, green: customColor.green, blue: customColor.blue))
                        .frame(width: 11, height: 11)
                        .overlay {
                            Circle()
                                .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.5)
                        }
                } else {
                    Circle()
                        .strokeBorder(Self.rainbowGradient, lineWidth: 4.5)
                    Circle()
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.5)
                }
            }
            .frame(width: 18, height: 18)
            .overlay {
                if selected {
                    Circle()
                        .strokeBorder(Color.primary.opacity(0.45), lineWidth: 1.5)
                        .frame(width: 22, height: 22)
                }
            }
            .frame(width: 22, height: 22)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help("Custom Color…")
        .accessibilityLabel("Custom Color…")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private func swatch(for item: FolderColorPreset, selected: Bool) -> some View {
        ZStack {
            if item == .systemDefault {
                // Split two-tone swatch (left native sky-blue, right neutral surface) unmistakably
                // communicates "System Default / Untinted" without colliding with solid Blue.
                ZStack {
                    Circle()
                        .fill(Color.primary.opacity(0.08))
                    HalfCircleLeft()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(.sRGB, red: 0.45, green: 0.82, blue: 0.98),
                                    Color(.sRGB, red: 0.28, green: 0.70, blue: 0.94),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
                .frame(width: 18, height: 18)
                .overlay {
                    Circle()
                        .strokeBorder(Color.primary.opacity(0.22), lineWidth: 0.75)
                }
            } else if let rgb = item.targetRGB {
                Circle()
                    .fill(Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue))
                    .frame(width: 18, height: 18)
                    .overlay {
                        Circle()
                            .strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.75)
                    }
            }
            if selected {
                Circle()
                    .strokeBorder(Color.primary.opacity(0.45), lineWidth: 1.5)
                    .frame(width: 22, height: 22)
            }
        }
        .frame(width: 22, height: 22)
        .contentShape(Circle())
    }

    private func label(for item: FolderColorPreset) -> LocalizedStringKey {
        switch item {
        case .systemDefault: "Default"
        case .skyBlue: "Sky Blue"
        case .blue: "Blue"
        case .purple: "Purple"
        case .pink: "Pink"
        case .red: "Red"
        case .orange: "Orange"
        case .yellow: "Yellow"
        case .green: "Green"
        case .graphite: "Gray"
        case .custom: "Custom"
        }
    }
}

private struct HalfCircleLeft: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        path.move(to: center)
        path.addArc(center: center, radius: radius, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
        path.closeSubpath()
        return path
    }
}
