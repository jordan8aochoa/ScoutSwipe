import Foundation
import Supabase

enum VideoUploadStatus: Sendable {
    case idle
    case uploading(progress: Double)
    case processing
    case ready(playbackId: String)
    case failed(String)
}

@MainActor
@Observable
final class VideoService {
    static let shared = VideoService()

    var uploadStatus: VideoUploadStatus = .idle

    private let supabase = SupabaseService.shared.client

    private init() {}

    // MARK: - Get Signed Upload URL from Mux

    func getUploadURL(athleteId: UUID) async throws -> (uploadURL: URL, uploadId: String) {
        let body: [String: AnyJSON] = [
            "athlete_id": .string(athleteId.uuidString),
        ]

        let response = try await supabase.functions.invoke(
            "mux-upload-url",
            options: .init(body: body)
        )

        struct UploadURLResponse: Decodable {
            let uploadUrl: String
            let uploadId: String
            enum CodingKeys: String, CodingKey {
                case uploadUrl = "upload_url"
                case uploadId = "upload_id"
            }
        }

        let decoded = try JSONDecoder().decode(UploadURLResponse.self, from: response)
        guard let url = URL(string: decoded.uploadUrl) else {
            throw ScoutSwipeError.uploadFailed("Invalid upload URL from Mux")
        }

        return (url, decoded.uploadId)
    }

    // MARK: - Upload Video Data to Mux Direct Upload URL

    func uploadVideo(data: Data, to uploadURL: URL) async throws {
        uploadStatus = .uploading(progress: 0)

        var request = URLRequest(url: uploadURL)
        request.httpMethod = "PUT"
        request.setValue("video/mp4", forHTTPHeaderField: "Content-Type")

        let (_, response) = try await URLSession.shared.upload(for: request, from: data)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            uploadStatus = .failed("Upload failed")
            throw ScoutSwipeError.uploadFailed("Mux rejected the upload")
        }

        uploadStatus = .processing
    }

    // MARK: - Poll Mux Upload Status

    /// After a PUT upload, poll this to get the asset_id and playback_id.
    /// In production this would use a Mux webhook; for MVP we poll every 3s.
    func pollUploadStatus(uploadId: String, athleteId: UUID, sortOrder: Int) async throws -> HighlightVideo {
        let muxTokenId = Bundle.main.infoDictionary?["MUX_TOKEN_ID"] as? String ?? ""
        let muxTokenSecret = Bundle.main.infoDictionary?["MUX_TOKEN_SECRET"] as? String ?? ""
        let credentials = Data("\(muxTokenId):\(muxTokenSecret)".utf8).base64EncodedString()

        var attempts = 0
        let maxAttempts = 20  // 60 seconds total

        while attempts < maxAttempts {
            try await Task.sleep(for: .seconds(3))
            attempts += 1

            let url = URL(string: "https://api.mux.com/video/v1/uploads/\(uploadId)")!
            var request = URLRequest(url: url)
            request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")

            let (data, _) = try await URLSession.shared.data(for: request)

            struct MuxUploadData: Decodable {
                struct Data: Decodable {
                    let status: String
                    let assetId: String?
                    enum CodingKeys: String, CodingKey {
                        case status
                        case assetId = "asset_id"
                    }
                }
                let data: Data
            }

            let uploadResponse = try JSONDecoder().decode(MuxUploadData.self, from: data)
            let status = uploadResponse.data.status

            if status == "asset_created", let assetId = uploadResponse.data.assetId {
                // Fetch playback ID from asset
                let playbackId = try await fetchPlaybackId(assetId: assetId, credentials: credentials)

                // Save to database
                let video = try await saveHighlightVideo(
                    athleteId: athleteId,
                    assetId: assetId,
                    playbackId: playbackId,
                    sortOrder: sortOrder
                )

                uploadStatus = .ready(playbackId: playbackId)
                return video
            } else if status == "errored" {
                throw ScoutSwipeError.uploadFailed("Mux processing failed")
            }
        }

        throw ScoutSwipeError.uploadFailed("Upload timed out")
    }

    // MARK: - Delete Video

    func deleteVideo(videoId: UUID) async throws {
        try await supabase
            .from("highlight_videos")
            .delete()
            .eq("id", value: videoId.uuidString)
            .execute()
    }

    // MARK: - Private Helpers

    private func fetchPlaybackId(assetId: String, credentials: String) async throws -> String {
        let url = URL(string: "https://api.mux.com/video/v1/assets/\(assetId)")!
        var request = URLRequest(url: url)
        request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")

        let (data, _) = try await URLSession.shared.data(for: request)

        struct MuxAsset: Decodable {
            struct PlaybackId: Decodable { let id: String }
            struct Data: Decodable {
                let playbackIds: [PlaybackId]?
                enum CodingKeys: String, CodingKey { case playbackIds = "playback_ids" }
            }
            let data: Data
        }

        let asset = try JSONDecoder().decode(MuxAsset.self, from: data)
        guard let playbackId = asset.data.playbackIds?.first?.id else {
            throw ScoutSwipeError.uploadFailed("No playback ID from Mux asset")
        }
        return playbackId
    }

    private func saveHighlightVideo(
        athleteId: UUID,
        assetId: String,
        playbackId: String,
        sortOrder: Int
    ) async throws -> HighlightVideo {
        let thumbnailUrl = "https://image.mux.com/\(playbackId)/thumbnail.jpg?width=640&time=1"
        let body: [String: AnyJSON] = [
            "athlete_id":       .string(athleteId.uuidString),
            "mux_asset_id":     .string(assetId),
            "mux_playback_id":  .string(playbackId),
            "thumbnail_url":    .string(thumbnailUrl),
            "sort_order":       .number(Double(sortOrder)),
        ]

        let video: HighlightVideo = try await supabase
            .from("highlight_videos")
            .insert(body)
            .select()
            .single()
            .execute()
            .value

        return video
    }
}
