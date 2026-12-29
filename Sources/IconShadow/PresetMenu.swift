import SwiftUI

struct PresetMenu: View {
    let model: EditorModel
    @State private var saving = false
    @State private var name = ""
    @State private var deleting: String?

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        let names = model.presets.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        Menu {
            Button("Save Preset…") {
                name = ""
                saving = true
            }
            if !names.isEmpty {
                Divider()
                ForEach(names, id: \.self) { key in
                    Button(key) {
                        if let values = model.presets[key] { model.apply(values) }
                    }
                }
                Divider()
                Menu("Delete Preset") {
                    ForEach(names, id: \.self) { key in
                        Button(key) { deleting = key }
                    }
                }
            }
        } label: {
            Label("My Presets", systemImage: "bookmark")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .controlSize(.small)
        .alert("Save Preset", isPresented: $saving) {
            TextField("Preset Name", text: $name)
            Button("Cancel", role: .cancel) {}
            Button("Save") { model.savePreset(named: trimmed) }
                .disabled(trimmed.isEmpty || model.presets[trimmed] != nil)
        } message: {
            if model.presets[trimmed] != nil { Text("This name is already in use.") }
        }
        .alert("Delete Preset", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { key in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { model.deletePreset(named: key) }
        } message: { key in
            Text(verbatim: key)
        }
    }
}
