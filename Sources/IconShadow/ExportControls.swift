import SwiftUI

struct ExportControls: View {
    let model: EditorModel

    var body: some View {
        let folder = model.mode == .folder
        VStack(spacing: 8) {
            if folder {
                Button { model.applyToFolder() } label: {
                    Label("Apply to Folder…", systemImage: "folder.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            HStack(spacing: 8) {
                Button { model.export(icns: false) } label: {
                    Text("PNG…").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .help("Export PNG… (⇧⌘E)")
                if folder {
                    icnsButton.buttonStyle(.bordered)
                } else {
                    icnsButton.buttonStyle(.borderedProminent)
                }
            }
            .controlSize(folder ? .regular : .large)
        }
        .disabled(!model.canExport)
        .padding(14)
    }

    private var icnsButton: some View {
        Button { model.export(icns: true) } label: {
            Text("ICNS…").frame(maxWidth: .infinity)
        }
        .help("Export ICNS… (⌘E)")
    }
}
