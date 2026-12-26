import SwiftUI
import PhotosUI

private enum EditMode: String, CaseIterable {
    case presets = "Hazır"
    case sliders = "Ayar"
    case liquify = "Çek-Bırak"
}

private struct PresetItem: Identifiable {
    let id = UUID()
    let title: String
    let params: FaceWarpParams
}

struct ContentView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var originalImage: UIImage?
    @State private var filteredImage: UIImage?

    @State private var mode: EditMode = .presets
    @State private var params = FaceWarpParams.natural
    @State private var strokes: [BrushStroke] = []
    @State private var history: [(FaceWarpParams, [BrushStroke])] = []

    @State private var brushRadius: Float = 0.12
    @State private var brushStrength: Float = 0.25
    @State private var showOriginal = false
    @State private var saveMessage: String?

    private let engine = BeautyFilterEngine()

    private let presets: [PresetItem] = [
        .init(title: "Doğal", params: .natural),
        .init(title: "Bebek Göz", params: .dollEyes),
        .init(title: "Dolgun Dudak", params: .plumpLips),
        .init(title: "V-Hat", params: .vShape),
        .init(title: "Sıfırla", params: .reset)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                canvasView

                Picker("Mod", selection: $mode) {
                    ForEach(EditMode.allCases, id: \.self) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                controlsView
            }
            .navigationTitle("DivaFace")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Geri") { undo() }
                        .disabled(history.isEmpty)
                    Button("Kaydet") { saveImage() }
                        .disabled((filteredImage ?? originalImage) == nil)
                }
            }
            .alert("Bilgi", isPresented: .constant(saveMessage != nil)) {
                Button("Tamam") { saveMessage = nil }
            } message: {
                Text(saveMessage ?? "")
            }
        }
    }

    private var canvasView: some View {
        GeometryReader { geo in
            ZStack {
                if let img = showOriginal ? originalImage : (filteredImage ?? originalImage) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .gesture(liquifyGesture(in: geo.size))
                        .onLongPressGesture(minimumDuration: 0.15, pressing: { pressing in
                            showOriginal = pressing
                        }, perform: {})
                } else {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.secondary.opacity(0.12))
                        .overlay(
                            PhotosPicker(selection: $selectedItem, matching: .images) {
                                Label("Galeriden Fotoğraf Seç", systemImage: "photo.on.rectangle")
                            }
                        )
                }
            }
        }
        .frame(height: 360)
        .padding(.horizontal)
        .onChange(of: selectedItem) { _, newItem in
            Task { await loadImage(from: newItem) }
        }
    }

    private func liquifyGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                guard mode == .liquify, size.width > 0, size.height > 0 else { return }
                let pt = CGPoint(
                    x: max(0, min(1, value.location.x / size.width)),
                    y: max(0, min(1, 1.0 - (value.location.y / size.height)))
                )
                if strokes.last?.normalizedPoints.isEmpty != false || value.translation == .zero {
                    pushHistory()
                    strokes.append(BrushStroke(normalizedPoints: [pt], radius: brushRadius, strength: brushStrength))
                } else {
                    strokes[strokes.count - 1].normalizedPoints.append(pt)
                }
                updatePreview()
            }
    }

    @ViewBuilder
    private var controlsView: some View {
        switch mode {
        case .presets:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(presets) { item in
                        Button(item.title) {
                            pushHistory()
                            params = item.params
                            if item.title == "Sıfırla" { strokes.removeAll() }
                            updatePreview()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(.horizontal)
            }

        case .sliders:
            VStack(spacing: 6) {
                sliderRow("Göz Büyütme", value: $params.eyeScale, range: -0.3...0.5)
                sliderRow("Dudak Dolgunluk", value: $params.lipScale, range: -0.3...0.5)
                sliderRow("Burun İnceltme", value: $params.noseSlim, range: 0...0.5)
                sliderRow("Yüz / Çene Hat", value: $params.faceSlim, range: 0...0.5)
                sliderRow("Cilt Yumuşatma", value: $params.smoothness, range: 0...1)
                sliderRow("Aydınlatma", value: $params.brightness, range: -0.3...0.3)
            }
            .padding(.horizontal)

        case .liquify:
            VStack(spacing: 8) {
                sliderRow("Fırça Boyutu", value: $brushRadius, range: 0.04...0.28)
                sliderRow("Çekme Gücü", value: $brushStrength, range: 0.05...0.6)
                Text("Fotoğraf üzerinde parmağını çekip bırakarak bölgeyi şekillendir.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
        }
    }

    private func sliderRow(_ title: String, value: Binding<Float>, range: ClosedRange<Float>) -> some View {
        HStack {
            Text(title).font(.caption).frame(width: 105, alignment: .leading)
            Slider(value: value, in: range)
                .onChange(of: value.wrappedValue) { _, _ in updatePreview() }
        }
    }

    private func pushHistory() {
        history.append((params, strokes))
        if history.count > 20 { history.removeFirst() }
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        params = last.0
        strokes = last.1
        updatePreview()
    }

    @MainActor
    private func loadImage(from item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        history.removeAll()
        strokes.removeAll()
        originalImage = image
        updatePreview()
    }

    @MainActor
    private func updatePreview() {
        guard let originalImage else { return }
        filteredImage = engine.renderPreview(from: originalImage, params: params, strokes: strokes)
    }

    private func saveImage() {
        guard let out = filteredImage ?? originalImage else { return }
        UIImageWriteToSavedPhotosAlbum(out, nil, nil, nil)
        saveMessage = "Fotoğraf galeriye kaydedildi."
    }
}
