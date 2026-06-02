import SwiftUI
@preconcurrency import PhotosUI
import ParadoxUI

struct VideoUploadView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    let athleteId: UUID
    let sortOrder: Int
    var onComplete: ((HighlightVideo) -> Void)?

    @State private var selectedItem: PhotosPickerItem?
    @State private var uploadStatus: VideoUploadStatus = .idle
    @State private var errorMessage: String?
    @State private var videoTitle = ""

    private let videoService = VideoService.shared

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: "Add Highlight",
                subtitle: "Video \(sortOrder) of 3",
                leading: {
                    Button("Cancel") { dismiss() }.buttonStyle(.paradoxLink)
                }
            )

            ScrollView {
                VStack(spacing: theme.spacing.xl) {
                    // Picker
                    PhotosPicker(
                        selection: $selectedItem,
                        matching: .videos,
                        photoLibrary: .shared()
                    ) {
                        VideoUploadZone()
                    }
                    .onChange(of: selectedItem) { _, item in
                        guard let item else { return }
                        Task { await startUpload(item: item) }
                    }

                    // Title field
                    if case .idle = uploadStatus {} else {
                        VStack(alignment: .leading, spacing: theme.spacing.xs) {
                            Text("Video Title (optional)")
                                .paradoxText(theme.typography.label)
                                .foregroundStyle(theme.color.text.secondary)
                            TextField("e.g. Senior Season Highlights", text: $videoTitle)
                                .paradoxTextFieldStyle()
                        }
                    }

                    // Status
                    statusView

                    // Error
                    if let msg = errorMessage {
                        ParadoxCard {
                            Text(msg)
                                .paradoxText(theme.typography.bodySmall)
                                .foregroundStyle(theme.color.status.error)
                        }
                    }
                }
                .padding(theme.spacing.xl)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
    }

    // MARK: - Upload Zone

    private struct VideoUploadZone: View {
        @Environment(\.paradoxTheme) private var theme

        var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: theme.radius.xl)
                .fill(theme.color.surface.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: theme.radius.xl)
                        .strokeBorder(
                            theme.color.border.default,
                            style: StrokeStyle(lineWidth: 2, dash: [8, 4])
                        )
                )
                .frame(height: 200)

            VStack(spacing: theme.spacing.md) {
                Image(systemName: "video.badge.plus")
                    .font(.system(size: 44))
                    .foregroundStyle(theme.color.accent.primary)
                Text("Tap to select video")
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)
                Text("MP4, MOV · Max 2 minutes")
                    .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.text.tertiary)
        }
    }
    }
    }

    // MARK: - Status View

    @ViewBuilder
    private var statusView: some View {
        switch uploadStatus {
        case .idle:
            EmptyView()

        case .uploading(let progress):
            VStack(spacing: theme.spacing.md) {
                ProgressView(value: progress)
                    .tint(theme.color.accent.primary)
                Text("Uploading... \(Int(progress * 100))%")
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.secondary)
            }

        case .processing:
            VStack(spacing: theme.spacing.md) {
                ProgressView()
                    .tint(theme.color.accent.primary)
                Text("Processing video...")
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.secondary)
                Text("This usually takes under a minute")
                    .paradoxText(theme.typography.caption)
                    .foregroundStyle(theme.color.text.tertiary)
            }

        case .ready:
            VStack(spacing: theme.spacing.md) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(theme.color.status.success)
                Text("Video ready!")
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)
            }

        case .failed(let msg):
            VStack(spacing: theme.spacing.md) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(theme.color.status.error)
                Text(msg)
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.secondary)
                Button("Try Again") {
                    uploadStatus = .idle
                    selectedItem = nil
                    errorMessage = nil
                }
                .buttonStyle(.paradoxSecondary)
            }
        }
    }

    // MARK: - Upload Flow

    private func startUpload(item: PhotosPickerItem) async {
        do {
            // Load video data
            guard let data = try await item.loadTransferable(type: Data.self) else {
                errorMessage = "Could not load video"
                return
            }

            // Get signed upload URL from Mux
            let (uploadURL, uploadId) = try await videoService.getUploadURL(athleteId: athleteId)

            // Upload to Mux
            try await videoService.uploadVideo(data: data, to: uploadURL)

            // Poll until processing completes
            let video = try await videoService.pollUploadStatus(
                uploadId: uploadId,
                athleteId: athleteId,
                sortOrder: sortOrder
            )

            onComplete?(video)

            // Dismiss after short delay
            try? await Task.sleep(for: .seconds(1.5))
            dismiss()
        } catch {
            uploadStatus = .failed(error.localizedDescription)
            errorMessage = error.localizedDescription
        }
    }
}
