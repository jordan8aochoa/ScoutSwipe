import SwiftUI
import AVKit
import ParadoxUI

// MARK: - Feed Player (muted autoplay, 60s cap, shows "Watch Full" at end)

struct FeedVideoPlayerView: View {
    let video: HighlightVideo
    var autoPlay: Bool = true

    @State private var player: AVPlayer?
    @State private var hitLimit = false
    @State private var timeObserver: Any?

    private var previewStart: Double { Double(video.previewStartSeconds) }
    private var clipEnd: Double { previewStart + 60.0 }

    var body: some View {
        ZStack {
            Color.black

            if let player {
                VideoPlayer(player: player)
                    .disabled(true)   // block touch — swipe gesture owns the card
                    .aspectRatio(contentMode: .fit) // never crop — show full field of view
            } else {
                // Thumbnail while player loads
                if let thumbURL = video.thumbnailURL(width: 800) {
                    AsyncImage(url: thumbURL) { image in
                        image.resizable().aspectRatio(contentMode: .fit)
                    } placeholder: {
                        ProgressView().tint(.white)
                    }
                } else {
                    ProgressView().tint(.white)
                }
            }

            // "1 min preview" badge top-left
            VStack {
                HStack {
                    Label("1 min preview", systemImage: "clock")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.black.opacity(0.5))
                        .clipShape(Capsule())
                        .padding(12)
                    Spacer()
                }
                Spacer()
            }

            // "Clip ended" overlay
            if hitLimit {
                ZStack {
                    Color.black.opacity(0.7)
                    VStack(spacing: 12) {
                        Image(systemName: "play.rectangle.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.white)
                        Text("Watch full highlight reel")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
                .onTapGesture {
                    NotificationCenter.default.post(name: .showFullVideo, object: video)
                }
            }
        }
        .onAppear { setupPlayer() }
        .onDisappear { tearDown() }
        .onChange(of: autoPlay) { _, shouldPlay in
            if shouldPlay { player?.play() } else { player?.pause() }
        }
    }

    // MARK: - Player Setup

    private func setupPlayer() {
        guard let url = video.hlsURL else { return }

        let item = AVPlayerItem(url: url)
        let p = AVPlayer(playerItem: item)
        p.isMuted = true

        // Seek to preview start before playing
        if previewStart > 0 {
            let seekTime = CMTime(seconds: previewStart, preferredTimescale: 600)
            p.seek(to: seekTime, toleranceBefore: .zero, toleranceAfter: CMTime(seconds: 1, preferredTimescale: 600))
        }

        // Periodic observer — pause at previewStart + 60s
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = p.addPeriodicTimeObserver(forInterval: interval, queue: .main) { time in
            let seconds = time.seconds
            Task { @MainActor in
                if seconds >= self.clipEnd && !self.hitLimit {
                    p.pause()
                    self.hitLimit = true
                }
            }
        }

        player = p
        if autoPlay { p.play() }
    }

    private func tearDown() {
        if let obs = timeObserver { player?.removeTimeObserver(obs) }
        timeObserver = nil
        player?.pause()
        player = nil
        hitLimit = false
    }
}

// MARK: - Full-Screen Video Player

struct FullScreenVideoPlayerView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    let video: HighlightVideo

    @State private var player: AVPlayer?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
            } else {
                ProgressView().tint(.white)
            }

            VStack {
                HStack {
                    Button {
                        player?.pause()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.white)
                            .background(Color.black.opacity(0.4).clipShape(Circle()))
                    }
                    .padding(theme.spacing.xl)
                    Spacer()
                }
                Spacer()
            }
        }
        .onAppear {
            guard let url = video.hlsURL else { return }
            let p = AVPlayer(playerItem: AVPlayerItem(url: url))
            p.isMuted = false
            player = p
            p.play()
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try? AVAudioSession.sharedInstance().setActive(true)
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}
