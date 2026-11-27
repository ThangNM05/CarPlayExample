//
//  PlaybackManager.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import AVFoundation
import Combine
import MediaPlayer
import UIKit

@MainActor
final class PlaybackManager: NSObject, ObservableObject {
    @Published private(set) var currentItem: CarPlayMediaItem?
    @Published private(set) var isPlaying = false
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var errorMessage: String?
    private(set) var queue: [CarPlayMediaItem] = []
    let player = AVPlayer()
    @Published private(set) var isExternalPlaybackActive = false
    private var timeObserver: Any?
    private var itemObservers: [NSObjectProtocol] = []
    private var subscriptions = Set<AnyCancellable>()
    private var itemStatus: AnyCancellable?
    private var resumeAfterInterruption = false

    override init() {
        super.init()
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        player.audiovisualBackgroundPlaybackPolicy = .continuesIfPossible
        player.publisher(for: \.timeControlStatus).receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.isPlaying = status == .playing
                self?.updateNowPlaying()
            }.store(in: &subscriptions)
        player.publisher(for: \.isExternalPlaybackActive).receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.isExternalPlaybackActive = $0 }
            .store(in: &subscriptions)
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600), queue: .main) { [weak self] time in
            MainActor.assumeIsolated {
                self?.elapsed = time.seconds.isFinite ? time.seconds : 0
                self?.updateNowPlaying()
            }
        }
        configureRemoteCommands()
        NotificationCenter.default.addObserver(self, selector: #selector(interrupted(_:)),
            name: AVAudioSession.interruptionNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(routeChanged(_:)),
            name: AVAudioSession.routeChangeNotification, object: nil)
    }

    func play(_ item: CarPlayMediaItem, queue: [CarPlayMediaItem]) throws {
        do {
            guard let url = Bundle.main.url(forResource: item.resourceName, withExtension: "mp4") else {
                throw PlaybackError.missingResource
            }
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .moviePlayback, policy: .longFormVideo)
            try session.setActive(true)
            let next = AVPlayerItem(url: url)
            itemObservers.forEach(NotificationCenter.default.removeObserver)
            itemObservers.removeAll()
            itemStatus = next.publisher(for: \.status).receive(on: DispatchQueue.main)
                .sink { [weak self, weak next] status in
                    guard let self, let next else { return }
                    if status == .readyToPlay {
                        let seconds = next.duration.seconds
                        self.duration = seconds.isFinite ? seconds : 0
                        self.updateNowPlaying()
                    } else if status == .failed {
                        self.pause()
                        self.errorMessage = next.error?.localizedDescription ?? PlaybackError.cannotPlay.localizedDescription
                    }
                }
            itemObservers.append(NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: next, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.next() }
            })
            itemObservers.append(NotificationCenter.default.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: next, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.pause()
                    self?.errorMessage = PlaybackError.cannotPlay.localizedDescription
                }
            })
            player.replaceCurrentItem(with: next)
            self.queue = queue.contains(item) ? queue : [item]
            currentItem = item
            duration = 0
            elapsed = 0
            errorMessage = nil
            player.play()
            updateNowPlaying()
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    func resume() {
        guard player.currentItem != nil else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            player.play()
        } catch { errorMessage = error.localizedDescription }
    }

    func pause() {
        player.pause()
        isPlaying = false
        updateNowPlaying()
    }

    func toggle() { isPlaying ? pause() : resume() }

    func next() { move(by: 1) }
    func previous() { move(by: -1) }

    func seek(to time: TimeInterval) {
        let seconds = min(max(time, 0), duration)
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600))
        elapsed = seconds
        updateNowPlaying()
    }

    private func move(by offset: Int) {
        guard let currentItem, let index = queue.firstIndex(of: currentItem), !queue.isEmpty else { return }
        let nextIndex = (index + offset + queue.count) % queue.count
        do { try play(queue[nextIndex], queue: queue) }
        catch { errorMessage = error.localizedDescription }
    }

    private func updateNowPlaying() {
        guard let currentItem else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: currentItem.title,
            MPMediaItemPropertyArtist: "CarPlay Demo",
            MPMediaItemPropertyAlbumTitle: "Hành trình",
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.video.rawValue
        ]
        if let image = UIImage(systemName: currentItem.symbol) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    // Remote handlers run on the main queue before touching shared playback state.
    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        let commands: [(MPRemoteCommand, () -> Void)] = [
            (center.playCommand, { [weak self] in self?.resume() }),
            (center.pauseCommand, { [weak self] in self?.pause() }),
            (center.togglePlayPauseCommand, { [weak self] in self?.toggle() }),
            (center.nextTrackCommand, { [weak self] in self?.next() }),
            (center.previousTrackCommand, { [weak self] in self?.previous() })
        ]
        for (command, action) in commands {
            command.isEnabled = true
            command.addTarget { _ in
                DispatchQueue.main.async { action() }
                return .success
            }
        }
        center.changePlaybackPositionCommand.isEnabled = true
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let position = event.positionTime
            DispatchQueue.main.async { self?.seek(to: position) }
            return .success
        }
    }

    @objc private func interrupted(_ notification: Notification) {
        guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        if type == .began {
            resumeAfterInterruption = isPlaying
            pause()
        } else {
            let rawOptions = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            if resumeAfterInterruption && AVAudioSession.InterruptionOptions(rawValue: rawOptions).contains(.shouldResume) {
                resume()
            }
            resumeAfterInterruption = false
        }
    }

    @objc private func routeChanged(_ notification: Notification) {
        let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
        if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { pause() }
    }
}

private enum PlaybackError: LocalizedError {
    case missingResource, cannotPlay
    var errorDescription: String? {
        switch self {
        case .missingResource: "Không tìm thấy video demo trong ứng dụng."
        case .cannotPlay: "Không thể phát video. Hãy thử chọn lại nội dung."
        }
    }
}
