import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var originalImage: UIImage?
    @State private var filteredImage: UIImage?
    @State private var smoothness: Double = 0.35
    @State private var brightness: Double = 0.05
    @State private var showOriginal = false

    private let engine = BeautyFilterEngine()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                ZStack {
                    if let displayImage = showOriginal ? originalImage : (filteredImage ?? originalImage) {
                        Image(uiImage: displayImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 420)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .onLongPressGesture(minimumDuration: 0.05, pressing: { pressing in
                                showOriginal = pressing
                            }, perform: {})
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.secondary.opacity(0.12))
                            .frame(height: 320)
                            .overlay(Text("Başlamak için galeriden fotoğraf seç"))
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Cilt Yumuşatma: \(Int(smoothness * 100))%")
                    Slider(value: $smoothness, in: 0...1)
                        .onChange(of: smoothness) { _, _ in updatePreview() }

                    Text("Aydınlatma: \(brightness, specifier: "%.2f")")
                    Slider(value: $brightness, in: -0.3...0.3)
                        .onChange(of: brightness) { _, _ in updatePreview() }
                }
                .padding(.horizontal)

                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Label("Fotoğraf Seç", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal)
                .onChange(of: selectedItem) { _, newItem in
                    Task { await loadImage(from: newItem) }
                }
            }
            .navigationTitle("Beauty Editor MVP")
        }
    }

    @MainActor
    private func loadImage(from item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        originalImage = image
        updatePreview()
    }

    @MainActor
    private func updatePreview() {
        guard let originalImage else { return }
        filteredImage = engine.renderPreview(
            from: originalImage,
            smoothness: smoothness,
            brightness: brightness
        )
    }
}
