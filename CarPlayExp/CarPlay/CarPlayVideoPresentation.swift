//
//  CarPlayVideoPresentation.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay
import Combine
import CoreMedia

/// Bridges shared playback to the system's CarPlay video presentation.
/// The native scheme enables this code with an SDK that declares the video APIs.
@MainActor
final class CarPlayVideoPresentation {
    private final class Binding {
        weak var row: CPListItem?
        let media: CarPlayMediaItem
        init(row: CPListItem, media: CarPlayMediaItem) {
            self.row = row
            self.media = media
        }
    }

    private let playback: PlaybackManager
    private var bindings: [Binding] = []
    private var subscription: AnyCancellable?
    private(set) var supportsVideoPlayback = false

    var usesSystemPresentation: Bool {
        #if CARPLAY_VIDEO_NATIVE
        if #available(iOS 27.0, *) { return true }
        #endif
        return false
    }

    init(playback: PlaybackManager) {
        self.playback = playback
    }

    func connect(session: CPSessionConfiguration) {
        #if CARPLAY_VIDEO_NATIVE
        if #available(iOS 27.0, *) {
            supportsVideoPlayback = session.supportsVideoPlayback
            subscription = Publishers.CombineLatest4(
                playback.$currentItem, playback.$isPlaying, playback.$elapsed, playback.$duration
            )
            // @Published emits before the property is stored; use the emitted snapshot.
            .receive(on: DispatchQueue.main)
            .sink { [weak self] snapshot in
                self?.refresh(current: snapshot.0, elapsed: snapshot.2, duration: snapshot.3)
            }
        }
        #endif
    }

    func bind(_ row: CPListItem, to media: CarPlayMediaItem) {
        guard usesSystemPresentation else { return }
        bindings.removeAll { $0.row == nil }
        let binding = Binding(row: row, media: media)
        bindings.append(binding)
        update(binding, current: playback.currentItem, elapsed: playback.elapsed, duration: playback.duration)
    }

    func disconnect() {
        subscription?.cancel()
        subscription = nil
        bindings.removeAll()
        supportsVideoPlayback = false
    }

    private func refresh(current: CarPlayMediaItem?, elapsed: TimeInterval, duration: TimeInterval) {
        bindings.removeAll { $0.row == nil }
        for binding in bindings {
            update(binding, current: current, elapsed: elapsed, duration: duration)
        }
    }

    private func update(_ binding: Binding, current: CarPlayMediaItem?, elapsed: TimeInterval, duration: TimeInterval) {
        #if CARPLAY_VIDEO_NATIVE
        if #available(iOS 27.0, *), let row = binding.row {
            let isCurrent = current?.id == binding.media.id
            // PlaybackManager owns selection and remote-command actions. Only let
            // CarPlay choose presentation; don't request a second automatic play.
            row.playbackConfiguration = CPPlaybackConfiguration(
                preferredPresentation: supportsVideoPlayback ? .video : .audio,
                playbackAction: .none,
                elapsedTime: CMTime(seconds: isCurrent ? elapsed : 0, preferredTimescale: 600),
                duration: CMTime(seconds: isCurrent && duration > 0 ? duration : binding.media.duration,
                                 preferredTimescale: 600)
            )
            row.isPlaying = isCurrent
        }
        #endif
    }
}
