//
//  CarPlayManager.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay
import Combine
import OSLog

final class CarPlayConnectionStatus: ObservableObject {
    @Published var isConnected = false
    @Published var errorMessage: String?
    @Published var supportsNativeVideo = false
}

@MainActor
final class CarPlayManager: NSObject, CPNowPlayingTemplateObserver, CPSessionConfigurationDelegate {
    private let dependencies: AppDependencies
    private var interfaceController: CPInterfaceController?
    private let videoPresentation: CarPlayVideoPresentation
    private var sessionConfiguration: CPSessionConfiguration?
    private var nowPlaying: CPNowPlayingTemplate?
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "CarPlayExp", category: "CarPlay")

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        videoPresentation = CarPlayVideoPresentation(playback: dependencies.playback)
        super.init()
    }

    func connect(_ controller: CPInterfaceController) {
        interfaceController = controller
        let session = CPSessionConfiguration(delegate: self)
        sessionConfiguration = session
        videoPresentation.connect(session: session)
        dependencies.carPlayStatus.supportsNativeVideo = videoPresentation.supportsVideoPlayback
        dependencies.carPlayStatus.isConnected = true
        dependencies.carPlayStatus.errorMessage = nil
        let nowPlaying = NowPlayingTemplate.make()
        self.nowPlaying = nowPlaying
        nowPlaying.add(self)
        let root = CarPlayRootTemplate.make(repository: dependencies.repository, videoPresentation: videoPresentation,
            categorySelected: { [weak self] category in self?.showCategory(category) },
            itemSelected: { [weak self] item in self?.play(item, queue: self?.dependencies.repository.items ?? []) })
        controller.setRootTemplate(root, animated: false) { [weak self] _, error in self?.report(error) }
        logger.info("CarPlay connected")
    }

    func disconnect() {
        nowPlaying?.remove(self)
        nowPlaying?.isUpNextButtonEnabled = false
        videoPresentation.disconnect()
        sessionConfiguration?.delegate = nil
        sessionConfiguration = nil
        dependencies.carPlayStatus.supportsNativeVideo = false
        nowPlaying = nil
        interfaceController = nil
        dependencies.carPlayStatus.isConnected = false
        // Playback belongs to the app, so it continues on iPhone after disconnect.
        logger.info("CarPlay disconnected; presentation resources released")
    }

    private func showCategory(_ category: MediaCategory) {
        let items = dependencies.repository.items(in: category)
        push(CategoryTemplate.make(category: category, items: items, videoPresentation: videoPresentation) { [weak self] item in
            self?.play(item, queue: items)
        })
    }

    private func play(_ item: CarPlayMediaItem, queue: [CarPlayMediaItem]) {
        do {
            try dependencies.playback.play(item, queue: queue)
            // In the native scheme CPPlaybackConfiguration presents the player.
            // Pushing Now Playing here would compete with system video presentation.
            if !videoPresentation.usesSystemPresentation, let nowPlaying { push(nowPlaying) }
        } catch {
            let alert = CPAlertTemplate(titleVariants: ["Không thể phát", error.localizedDescription], actions: [
                CPAlertAction(title: "Đóng", style: .cancel) { [weak self] _ in
                    self?.interfaceController?.dismissTemplate(animated: true, completion: nil)
                }
            ])
            interfaceController?.presentTemplate(alert, animated: true, completion: nil)
        }
    }

    func nowPlayingTemplateUpNextButtonTapped(_ nowPlayingTemplate: CPNowPlayingTemplate) {
        let queue = dependencies.playback.queue
        push(VideoListTemplate.make(title: "Danh sách phát", items: queue, videoPresentation: videoPresentation) { [weak self] item in
            // Return to the existing Now Playing instance instead of pushing it twice.
            do {
                try self?.dependencies.playback.play(item, queue: queue)
                if self?.videoPresentation.usesSystemPresentation == false {
                    self?.interfaceController?.popTemplate(animated: true, completion: nil)
                }
            } catch { self?.report(error) }
        })
    }

    private func push(_ template: CPTemplate) {
        interfaceController?.pushTemplate(template, animated: true) { [weak self] _, error in self?.report(error) }
    }

    private func report(_ error: Error?) {
        guard let error else { return }
        dependencies.carPlayStatus.errorMessage = error.localizedDescription
        logger.error("CarPlay error: \(error.localizedDescription, privacy: .public)")
    }
}
