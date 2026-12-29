import SwiftUI
import AppKit
import UniformTypeIdentifiers

enum EditorMode: String, CaseIterable, Codable, Sendable {
    case appIcon
    case folder
}

enum CanvasAppearance: String, CaseIterable, Codable, Sendable {
    case auto
    case light
    case dark

    var next: CanvasAppearance {
        switch self {
        case .auto: .light
        case .light: .dark
        case .dark: .auto
        }
    }

    var symbolName: String {
        switch self {
        case .auto: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }

    var helpText: LocalizedStringKey {
        switch self {
        case .auto: "Background: Auto"
        case .light: "Background: Light"
        case .dark: "Background: Dark"
        }
    }
}

enum IconPreset: String, Codable, Sendable {
    case macOS26, macOS27, custom
    static let defaultForCurrentOS: IconPreset = ProcessInfo.processInfo.operatingSystemVersion.majorVersion <= 26 ? .macOS26 : .macOS27
}

private struct SavedPreferences: Codable {
    var mode: EditorMode = .appIcon
    var canvasAppearance: CanvasAppearance = .auto
    var preset: IconPreset = IconPreset.defaultForCurrentOS
    var settings: IconSettings = IconSettings()
    var folderSettings: FolderSettings = FolderSettings()
    var folderUsesEmpty: Bool = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SavedPreferences()
        mode = try c.decodeIfPresent(EditorMode.self, forKey: .mode) ?? d.mode
        canvasAppearance = try c.decodeIfPresent(CanvasAppearance.self, forKey: .canvasAppearance) ?? d.canvasAppearance
        preset = try c.decodeIfPresent(IconPreset.self, forKey: .preset) ?? d.preset
        settings = try c.decodeIfPresent(IconSettings.self, forKey: .settings) ?? d.settings
        folderSettings = try c.decodeIfPresent(FolderSettings.self, forKey: .folderSettings) ?? d.folderSettings
        folderUsesEmpty = try c.decodeIfPresent(Bool.self, forKey: .folderUsesEmpty) ?? d.folderUsesEmpty
    }
}

enum EditorParameters: Codable, Equatable {
    case app(IconSettings, IconPreset)
    case folder(FolderSettings)

    var mode: EditorMode {
        switch self {
        case .app: .appIcon
        case .folder: .folder
        }
    }
}

@MainActor @Observable
final class EditorModel {
    static let defaultPreset: IconPreset = IconPreset.defaultForCurrentOS
    private static let preferencesKey = "IconShadow.savedPreferences.v1"

    var mode: EditorMode = .appIcon
    var canvasAppearance: CanvasAppearance = .auto
    var source: IconSource?
    var output: CGImage?
    var filename = ""
    private var appValues = IconSettings()
    private var folderValues = FolderSettings()
    private(set) var preset = EditorModel.defaultPreset
    var settings: IconSettings {
        get { appValues }
        set { if newValue != appValues { apply(.app(newValue, .custom)) } }
    }
    var folderSettings: FolderSettings {
        get { folderValues }
        set { apply(.folder(newValue)) }
    }

    @ObservationIgnored weak var undoManager: UndoManager?
    private var cropStart: CGFloat?
    private var dragStart: EditorParameters?
    private static let libraryKey = "IconShadow.presets.v1"
    private var library: [String: [String: EditorParameters]] = [:]

    var presets: [String: EditorParameters] { library[mode.rawValue] ?? [:] }

    func savePreset(named name: String) {
        library[mode.rawValue, default: [:]][name] = parameters
        persistLibrary()
    }

    func deletePreset(named name: String) {
        library[mode.rawValue]?[name] = nil
        persistLibrary()
    }

    private func persistLibrary() {
        defaults.set(try? JSONEncoder().encode(library), forKey: Self.libraryKey)
    }

    private var parameters: EditorParameters {
        mode == .appIcon ? .app(settings, preset) : .folder(folderSettings)
    }

    private func registerUndo(_ previous: EditorParameters) {
        undoManager?.registerUndo(withTarget: self) { editor in
            editor.switchMode(previous.mode)
            editor.apply(previous)
        }
        undoManager?.setActionName(String(localized: "Adjustments"))
    }

    func apply(_ values: EditorParameters) {
        guard values.mode == mode, values != parameters else { return }
        if !isAdjusting { registerUndo(parameters) }
        switch values {
        case let .app(settings, preset):
            appValues = settings
            self.preset = preset
        case let .folder(settings):
            folderValues = settings
        }
        if !isAdjusting { savePreferences() }
        updatePreview()
    }

    var folderBase: FolderBaseMetrics?
    var folderUsesEmpty = false

    var busy = false
    var loading = false
    var rendering = false
    var error: String?
    var status = String(localized: "Image, App, or .icon")
    private var renderTask: Task<Void, Never>?
    private var loadID = UUID()
    private var loadingURL: URL?
    private var renderRevision = 0
    private var isAdjusting = false
    private var activeFilePanel: NSSavePanel?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.libraryKey) {
            library = (try? JSONDecoder().decode([String: [String: EditorParameters]].self, from: data)) ?? [:]
        }
        restorePreferences()
    }

    private func restorePreferences() {
        if let data = defaults.data(forKey: Self.preferencesKey),
           let saved = try? JSONDecoder().decode(SavedPreferences.self, from: data) {
            mode = saved.mode
            canvasAppearance = saved.canvasAppearance
            preset = saved.preset
            appValues = saved.settings
            folderValues = saved.folderSettings
            if folderValues.colorPreset == .pink || folderValues.colorPreset == .skyBlue {
                if let rgb = folderValues.colorPreset.targetRGB {
                    folderValues.customColor = rgb
                    folderValues.colorPreset = .custom
                } else {
                    folderValues.colorPreset = .systemDefault
                }
            }
            folderUsesEmpty = saved.folderUsesEmpty
        }
        if mode == .folder {
            ensureFolderBase()
            updateFolderStatus()
            updatePreview()
        }
    }

    private func savePreferences() {
        var saved = SavedPreferences()
        saved.mode = mode
        saved.canvasAppearance = canvasAppearance
        saved.preset = preset
        saved.settings = settings
        saved.folderSettings = folderSettings
        saved.folderUsesEmpty = folderUsesEmpty
        if let data = try? JSONEncoder().encode(saved) {
            defaults.set(data, forKey: Self.preferencesKey)
        }
    }

    func cycleCanvasAppearance() {
        canvasAppearance = canvasAppearance.next
        savePreferences()
    }

    var canClearImage: Bool {
        guard !loading, !busy else { return false }
        switch mode {
        case .appIcon: return source != nil
        case .folder: return activeFolderArtwork != nil
        }
    }

    func clearImage() {
        guard canClearImage else { return }
        undoManager?.removeAllActions(withTarget: self)
        cropStart = nil
        loadID = UUID()
        switch mode {
        case .appIcon:
            source = nil
            filename = ""
            output = nil
            status = String(localized: "Image, App, or .icon")
        case .folder:
            source = nil
            filename = ""
            folderUsesEmpty = false
            updateFolderStatus()
            updatePreview()
        }
        savePreferences()
    }

    var activeFolderArtwork: IconSource? {
        if folderUsesEmpty { return nil }
        return source
    }

    var comparisonOriginal: CGImage? {
        switch mode {
        case .appIcon: source?.image
        case .folder: folderBase?.baseImage
        }
    }

    var canCompare: Bool {
        comparisonOriginal != nil && output != nil
    }

    var hasCanvasContent: Bool {
        mode == .folder || source != nil
    }

    var folderEmblemSummary: String {
        if folderUsesEmpty { return String(localized: "None") }
        if source != nil, !filename.isEmpty { return filename }
        return String(localized: "None")
    }

    var canRestoreFileInFolder: Bool {
        source != nil && folderUsesEmpty
    }

    func switchMode(_ newMode: EditorMode) {
        guard mode != newMode else { return }
        setAdjusting(false)
        endCrop()
        mode = newMode
        if newMode == .folder {
            ensureFolderBase()
            updateFolderStatus()
            updatePreview()
        } else {
            if let source {
                status = "\(filename) · \(source.width) × \(source.height)"
                updatePreview()
            } else {
                output = nil
                status = String(localized: "Image, App, or .icon")
            }
        }
        savePreferences()
    }

    func ensureFolderBase() {
        guard folderBase == nil else { return }
        do {
            folderBase = try FolderIconRenderer.prepareSystemFolderBase()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func applyPreset(_ value: IconPreset) {
        if value != .custom { apply(.app(IconSettings(), value)) }
    }

    func reset() {
        applyPreset(preset == .custom ? Self.defaultPreset : preset)
    }

    private func styledFolder(_ style: FolderStyle) -> FolderSettings {
        var values = folderSettings
        if values.scale == FolderSettings.defaultScale(for: values.style) {
            values.scale = FolderSettings.defaultScale(for: style)
        }
        values.style = style
        return values
    }

    func setFolderStyle(_ style: FolderStyle) {
        folderSettings = styledFolder(style)
    }

    func resetFolderSettings() {
        folderSettings = FolderSettings.defaults(for: folderSettings.style)
    }

    func useDroppedArtworkInFolder() {
        guard source != nil else { return }
        folderUsesEmpty = false
        updateFolderStatus()
        savePreferences()
        updatePreview()
    }

    func clearFolderEmblem() {
        folderUsesEmpty = true
        updateFolderStatus()
        savePreferences()
        updatePreview()
    }

    private func updateFolderStatus() {
        if folderUsesEmpty {
            status = String(localized: "Empty Folder")
        } else if let source {
            status = "\(String(localized: "Folder")) · \(filename) (\(source.width) × \(source.height))"
        } else {
            status = String(localized: "Empty Folder")
        }
    }

    func open() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = IconRenderer.supportedImageTypes + NativeIconImporter.vectorTypes + [.applicationBundle, NativeIconImporter.composerType]
        panel.treatsFilePackagesAsDirectories = false
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        presentFilePanel(panel) { [weak self] response in
            if response == .OK, let url = panel.url { self?.load(url) }
        }
    }

    /// Attach file dialogs to the editor without entering a nested application-modal
    /// event loop from a SwiftUI button action. Keep only one panel active at a time.
    private func presentFilePanel(_ panel: NSSavePanel,
                                  completion: @escaping @MainActor (NSApplication.ModalResponse) -> Void) {
        if let activeFilePanel {
            activeFilePanel.makeKeyAndOrderFront(nil)
            return
        }
        let window = NSApp.keyWindow ?? NSApp.mainWindow
        if let sheet = window?.attachedSheet {
            sheet.makeKeyAndOrderFront(nil)
            return
        }
        activeFilePanel = panel
        let finish: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            self?.activeFilePanel = nil
            completion(response)
        }
        if let window {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            // A menu command may arrive before the editor has a key window.
            panel.begin(completionHandler: finish)
        }
    }

    func loadDrop(_ provider: NSItemProvider) {
        _ = provider.loadObject(ofClass: URL.self) { url, error in
            Task { @MainActor in
                guard let url, url.isFileURL else {
                    self.error = (error ?? IconError.invalidImage).localizedDescription
                    return
                }
                self.load((url as NSURL).filePathURL ?? url)
            }
        }
    }

    func load(_ url: URL) {
        let standardized = url.standardizedFileURL
        if loading, loadingURL == standardized { return }
        let id = UUID(); loadID = id
        loadingURL = standardized
        loading = true
        let ext = url.pathExtension.lowercased()
        Task {
            do {
                let loaded: IconSource
                if ext == "icon" {
                    loaded = try await NativeIconImporter.loadComposer(url)
                } else if NativeIconImporter.handles(url) {
                    loaded = try NativeIconImporter.load(url)
                } else {
                    loaded = try await Task.detached(priority: .userInitiated) {
                        let access = url.startAccessingSecurityScopedResource()
                        defer { if access { url.stopAccessingSecurityScopedResource() } }
                        return try IconRenderer.load(url)
                    }.value
                }
                guard loadID == id else { return }
                let baseName = url.deletingPathExtension().lastPathComponent
                cropStart = nil
                source = loaded; filename = baseName.isEmpty ? "Icon" : baseName
                folderUsesEmpty = false
                undoManager?.removeAllActions(withTarget: self)
                if ext == "app" || ext == "icon" { folderValues = styledFolder(.appLogo) }
                loading = false; loadingURL = nil; output = nil
                if mode == .folder {
                    ensureFolderBase()
                    updateFolderStatus()
                } else {
                    status = "\(url.lastPathComponent) · \(loaded.width) × \(loaded.height)"
                }
                savePreferences()
                updatePreview()
            } catch {
                guard loadID == id else { return }
                loading = false; loadingURL = nil; self.error = error.localizedDescription
                if hasCanvasContent, output == nil { updatePreview() }
            }
        }
    }

    var cropTravel: CGSize {
        guard let source, source.width != source.height, hasCanvasContent, !loading,
              mode == .appIcon || !folderUsesEmpty else { return .zero }
        let bounds = source.bounds(trim: mode == .appIcon ? settings.trimTransparentEdges : folderSettings.trimTransparentEdges)
        let scale = mode == .appIcon ? settings.scale : folderSettings.scale
        let side = min(bounds.width, bounds.height)
        return CGSize(width: (bounds.width - side) / side * scale / 100,
                      height: (bounds.height - side) / side * scale / 100)
    }

    func dragCrop(_ translation: CGSize, edge: CGFloat) {
        let travel = cropTravel
        guard travel != .zero, let source else { return }
        if cropStart == nil { cropStart = source.cropPosition }
        let offset = travel.width > 0 ? translation.width / travel.width : translation.height / travel.height
        moveCrop(to: min(1, max(0, (cropStart ?? source.cropPosition) - offset / edge)))
    }

    func endCrop() {
        guard let start = cropStart else { return }
        cropStart = nil
        if start != source?.cropPosition { registerCropUndo(start) }
        updatePreview()
    }

    func stepCrop(_ delta: CGFloat) {
        guard cropTravel != .zero, let current = source?.cropPosition else { return }
        moveCrop(to: min(1, max(0, current + delta)))
    }

    private func registerCropUndo(_ position: CGFloat) {
        undoManager?.registerUndo(withTarget: self) { $0.moveCrop(to: position) }
        undoManager?.setActionName(String(localized: "Crop"))
    }

    private func moveCrop(to position: CGFloat) {
        guard let current = source?.cropPosition, current != position else { return }
        if cropStart == nil { registerCropUndo(current) }
        source?.cropPosition = position
        updatePreview()
    }

    func setAdjusting(_ value: Bool) {
        guard isAdjusting != value else { return }
        isAdjusting = value
        if value {
            dragStart = parameters
        } else {
            if let dragStart, dragStart != parameters {
                registerUndo(dragStart)
                savePreferences()
            }
            dragStart = nil
        }
        updatePreview()
    }

    private enum RenderRequest: Sendable {
        case app(IconSource, IconSettings)
        case folder(IconSource?, FolderBaseMetrics, FolderSettings)

        func render(size: Int = 1024) throws -> CGImage {
            switch self {
            case let .app(source, settings):
                try IconRenderer.render(source, settings: settings, size: size)
            case let .folder(artwork, base, settings):
                try FolderIconRenderer.render(source: artwork, base: base, settings: settings, size: size)
            }
        }
    }

    private var renderRequest: RenderRequest? {
        switch mode {
        case .appIcon: source.map { .app($0, settings) }
        case .folder: folderBase.map { .folder(activeFolderArtwork, $0, folderSettings) }
        }
    }

    func updatePreview() {
        renderRevision += 1
        if mode == .folder { ensureFolderBase() }
        guard hasCanvasContent, !loading, renderTask == nil else { return }
        if mode == .folder, folderBase == nil { return }
        rendering = true
        // One in-flight render. Changes arriving during it are coalesced into the
        // next snapshot, rather than spawning unstructured work for every event.
        renderTask = Task {
            defer { renderTask = nil; rendering = false }
            while !loading, let request = renderRequest {
                let revision = renderRevision
                let currentLoadID = loadID
                let currentMode = mode
                let size = isAdjusting || cropStart != nil ? 512 : 1024
                do {
                    let image = try await Task.detached(priority: .userInitiated) {
                        try autoreleasepool { try request.render(size: size) }
                    }.value
                    // Keep intermediate frames visible during dragging, but never
                    // publish an old document after a different file is opened.
                    if currentLoadID == loadID, currentMode == mode { output = image }
                } catch {
                    if currentLoadID == loadID, revision == renderRevision {
                        self.error = error.localizedDescription
                    }
                }
                if revision == renderRevision { break }
            }
        }
    }

    private func defaultExportBaseName() -> String {
        switch mode {
        case .appIcon:
            return filename.isEmpty ? "Icon" : filename
        case .folder:
            if folderUsesEmpty { return "Folder" }
            return filename.isEmpty ? "Folder" : filename
        }
    }

    var canExport: Bool { output != nil && !busy && !loading }

    func export(icns: Bool) {
        guard canExport, let request = renderRequest else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = icns ? [.icns] : [.png]
        panel.nameFieldStringValue = "\(defaultExportBaseName()).\(icns ? "icns" : "png")"
        panel.canCreateDirectories = true
        presentFilePanel(panel) { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.performOutput(reveal: url) {
                try await Task.detached(priority: .userInitiated) {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let image = try request.render()
                    if icns { try IconExporter.exportICNS(image, to: url) }
                    else { try IconExporter.exportPNG(image, to: url) }
                }.value
                return String(format: String(localized: "Exported %@"), url.lastPathComponent)
            }
        }
    }

    func copyPNG(to pasteboard: NSPasteboard = .general) {
        guard canExport, let request = renderRequest else { return }
        performOutput {
            let data = try await Task.detached(priority: .userInitiated) {
                try IconRenderer.pngData(request.render())
            }.value
            pasteboard.clearContents()
            guard pasteboard.setData(data, forType: .png) else {
                throw IconError.exportFailed(String(localized: "Could not copy PNG."))
            }
            return String(localized: "PNG copied to clipboard")
        }
    }

    func applyToFolder() {
        guard mode == .folder, canExport, let request = renderRequest else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = String(localized: "Apply Icon")
        panel.message = String(localized: "Choose a folder to apply this icon.")
        presentFilePanel(panel) { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.performOutput(reveal: url) {
                let data = try await Task.detached(priority: .userInitiated) {
                    try IconExporter.icnsData(request.render())
                }.value
                try IconExporter.applyToFolder(icns: data, folderURL: url)
                return String(format: String(localized: "Applied to %@"), url.lastPathComponent)
            }
        }
    }

    private func performOutput(reveal url: URL? = nil, operation: @escaping @MainActor () async throws -> String) {
        busy = true
        Task {
            defer { busy = false }
            do {
                status = try await operation()
                if let url { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}
