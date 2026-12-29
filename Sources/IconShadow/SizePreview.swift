import SwiftUI

struct SizePreview: View {
    let image: CGImage

    var body: some View {
        HStack(alignment: .bottom, spacing: 24) {
            ForEach([16, 32, 64, 128], id: \.self) { size in
                VStack(spacing: 8) {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: CGFloat(size), height: CGFloat(size))
                    Text(verbatim: "\(size) pt")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.bottom, 20)
    }
}
