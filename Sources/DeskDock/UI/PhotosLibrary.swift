import SwiftUI
import Photos
import AppKit

// MARK: - Library access

@MainActor
final class PhotoLibraryService: ObservableObject {
    static let shared = PhotoLibraryService()

    @Published private(set) var status: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    @Published private(set) var assets: [PHAsset] = []
    @Published private(set) var thumbnails: [String: NSImage] = [:]
    @Published private(set) var loading = false

    private var images: [String: NSImage] = [:]
    private var requestedThumbnails: Set<String> = []

    var isAuthorized: Bool {
        status == .authorized || status == .limited
    }

    func prepare() async {
        var current = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if current == .notDetermined {
            current = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }
        status = current
        guard isAuthorized else { return }
        loadAssets()
    }

    func loadAssets() {
        guard assets.isEmpty, !loading else { return }
        loading = true
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 300
        let result = PHAsset.fetchAssets(with: .image, options: options)
        var list: [PHAsset] = []
        result.enumerateObjects { asset, _, _ in list.append(asset) }
        assets = list
        loading = false
    }

    func asset(with id: String) -> PHAsset? {
        assets.first { $0.localIdentifier == id }
    }

    func thumbnail(for id: String) async -> NSImage? {
        if let cached = thumbnails[id] { return cached }
        guard let asset = asset(with: id) else { return nil }
        guard let image = await requestImage(for: asset, target: CGSize(width: 220, height: 220)) else { return nil }
        thumbnails[id] = image
        return image
    }

    func image(for id: String, maxPixel: CGFloat = 1400) async -> NSImage? {
        if let cached = images[id] { return cached }
        guard let asset = asset(with: id) else { return nil }
        guard let image = await requestImage(for: asset, target: CGSize(width: maxPixel, height: maxPixel)) else { return nil }
        images[id] = image
        return image
    }

    func caption(for id: String) -> String? {
        guard let asset = asset(with: id), let date = asset.creationDate else { return nil }
        return Formatters.string("MMM d, yyyy", from: date)
    }

    private func requestImage(for asset: PHAsset, target: CGSize) async -> NSImage? {
        await withCheckedContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = true
            options.resizeMode = .fast
            let once = ResumeOnce()
            PHImageManager.default().requestImage(for: asset,
                                                  targetSize: target,
                                                  contentMode: .aspectFill,
                                                  options: options) { image, _ in
                guard once.claim() else { return }
                continuation.resume(returning: image)
            }
        }
    }
}

private final class ResumeOnce: @unchecked Sendable {
    private var used = false
    private let lock = NSLock()

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if used { return false }
        used = true
        return true
    }
}

// MARK: - Picker

struct PhotosPickerView: View {
    @Binding var selection: [String]
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var library = PhotoLibraryService.shared
    @State private var draft: [String] = []

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Choose Photos")
                        .font(.system(size: 15, weight: .semibold))
                    Text(selectionHint)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(draft.count) selected")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(16)

            Divider()

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button("Done") {
                    selection = draft
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(14)
        }
        .frame(width: 720, height: 560)
        .onAppear { draft = selection }
        .task { await library.prepare() }
    }

    private var selectionHint: String {
        if draft.isEmpty { return "Select the photos the face should rotate through" }
        return "These photos rotate on the face"
    }

    @ViewBuilder
    private var content: some View {
        switch library.status {
        case .authorized, .limited:
            if library.assets.isEmpty {
                ProgressView("Reading your library…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92, maximum: 120), spacing: 10)],
                              spacing: 10) {
                        ForEach(library.assets, id: \.localIdentifier) { asset in
                            PhotoCell(asset: asset,
                                      selected: draft.contains(asset.localIdentifier)) {
                                toggle(asset.localIdentifier)
                            }
                        }
                    }
                    .padding(16)
                }
            }
        case .denied, .restricted:
            VStack(spacing: 10) {
                Image(systemName: "photo.badge.exclamationmark")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(.secondary)
                Text("Photos access is off")
                    .font(.system(size: 13, weight: .semibold))
                Text("Allow DeskDock to read your library in System Settings → Privacy & Security → Photos.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 330)
                Button("Open System Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Photos") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            ProgressView("Asking for Photos access…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func toggle(_ id: String) {
        if let index = draft.firstIndex(of: id) {
            draft.remove(at: index)
        } else {
            draft.append(id)
        }
    }
}

private struct PhotoCell: View {
    let asset: PHAsset
    let selected: Bool
    let action: () -> Void
    @ObservedObject private var library = PhotoLibraryService.shared
    @State private var image: NSImage?

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let image {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Color.primary.opacity(0.06)
                            .overlay {
                                Image(systemName: "photo")
                                    .font(.system(size: 18, weight: .light))
                                    .foregroundStyle(.tertiary)
                            }
                    }
                }
                .frame(width: 92, height: 92)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.white, Color.accentColor)
                        .padding(5)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.08),
                                  lineWidth: selected ? 2 : 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .task(id: asset.localIdentifier) {
            if image == nil {
                image = await library.thumbnail(for: asset.localIdentifier)
            }
        }
    }
}
