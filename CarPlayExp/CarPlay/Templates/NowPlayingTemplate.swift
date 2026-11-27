//
//  NowPlayingTemplate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay

@MainActor
enum NowPlayingTemplate {
    static func make() -> CPNowPlayingTemplate {
        let template = CPNowPlayingTemplate.shared
        template.isUpNextButtonEnabled = true
        template.upNextTitle = "Danh sách phát"
        template.isAlbumArtistButtonEnabled = false
        return template
    }
}
