//
//  AppDependencies.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import Foundation

@MainActor
final class AppDependencies {
    static let shared = AppDependencies()
    let repository: MediaRepository
    let playback: PlaybackManager
    let carPlayStatus = CarPlayConnectionStatus()

    private init() {
        repository = DemoMediaRepository(service: DemoMediaService())
        playback = PlaybackManager()
    }
}
