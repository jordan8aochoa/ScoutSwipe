import Foundation

struct HighlightVideo: Codable, Identifiable, Sendable, Hashable {
    let id: UUID
    let athleteId: UUID
    let muxAssetId: String
    let muxPlaybackId: String
    var thumbnailURL: String?
    var title: String?
    var durationSeconds: Int?
    var previewStartSeconds: Int        // where the 60s swipe preview begins
    var sortOrder: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case athleteId = "athlete_id"
        case muxAssetId = "mux_asset_id"
        case muxPlaybackId = "mux_playback_id"
        case thumbnailURL = "thumbnail_url"
        case title
        case durationSeconds = "duration_seconds"
        case previewStartSeconds = "preview_start_seconds"
        case sortOrder = "sort_order"
        case createdAt = "created_at"
    }

    /// HLS streaming URL for AVPlayer
    var hlsURL: URL? {
        URL(string: "https://stream.mux.com/\(muxPlaybackId).m3u8")
    }

    /// Mux thumbnail URL — snapped to the preview start time
    func thumbnailURL(width: Int = 640) -> URL? {
        let time = max(previewStartSeconds, 1)
        return URL(string: "https://image.mux.com/\(muxPlaybackId)/thumbnail.jpg?width=\(width)&time=\(time)")
    }

    var durationDisplay: String? {
        guard let d = durationSeconds else { return nil }
        let m = d / 60
        let s = d % 60
        return String(format: "%d:%02d", m, s)
    }
}
