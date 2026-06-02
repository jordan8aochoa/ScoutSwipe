import SwiftUI
@preconcurrency import PhotosUI
import ParadoxUI

/// Tappable avatar that opens a photo picker and uploads the result to Supabase Storage.
struct ProfilePhotoPicker: View {
    @Environment(\.paradoxTheme) var theme

    let userId: UUID
    let currentURL: String?
    var size: CGFloat = 96

    @State private var pickerItem: PhotosPickerItem?
    @State private var isUploading = false

    private let athleteService = AthleteService.shared

    var body: some View {
        let uploading = isUploading
        PhotosPicker(selection: $pickerItem, matching: .images) {
            ProfilePhotoPickerLabel(currentURL: currentURL, size: size, isUploading: uploading)
        }
        .buttonStyle(.plain)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await upload(item: item) }
        }
    }

    private func upload(item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let compressed = compressImage(data: data) else { return }
        isUploading = true
        defer { isUploading = false }
        try? await athleteService.uploadProfileImage(userId: userId, imageData: compressed)
    }

    /// Compress to JPEG at max 800×800, ~80% quality to keep upload size small
    private func compressImage(data: Data) -> Data? {
        guard let uiImage = UIImage(data: data) else { return nil }
        let maxDimension: CGFloat = 800
        let scale = min(maxDimension / uiImage.size.width, maxDimension / uiImage.size.height, 1)
        let newSize = CGSize(width: uiImage.size.width * scale, height: uiImage.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in uiImage.draw(in: CGRect(origin: .zero, size: newSize)) }
        return resized.jpegData(compressionQuality: 0.8)
    }
}

private struct ProfilePhotoPickerLabel: View {
    @Environment(\.paradoxTheme) private var theme

    let currentURL: String?
    let size: CGFloat
    let isUploading: Bool

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if let urlStr = currentURL, let url = URL(string: urlStr) {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    avatarPlaceholder
                }
                .frame(width: size, height: size)
                .clipShape(Circle())
            } else {
                avatarPlaceholder
            }

            ZStack {
                Circle()
                    .fill(theme.color.accent.primary)
                    .frame(width: size * 0.32, height: size * 0.32)
                if isUploading {
                    ProgressView()
                        .scaleEffect(0.6)
                        .tint(.white)
                } else {
                    Image(systemName: "camera.fill")
                        .font(.system(size: size * 0.13))
                        .foregroundStyle(.white)
                }
            }
            .offset(x: 2, y: 2)
        }
    }

    private var avatarPlaceholder: some View {
        ZStack {
            Circle()
                .fill(theme.color.surface.secondary)
                .frame(width: size, height: size)
            Image(systemName: "person.fill")
                .font(.system(size: size * 0.45))
                .foregroundStyle(theme.color.text.tertiary)
        }
    }
}
