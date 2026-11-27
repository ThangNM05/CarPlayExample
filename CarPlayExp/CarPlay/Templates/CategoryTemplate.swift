//
//  CategoryTemplate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay

@MainActor
enum CategoryTemplate {
    static func make(category: MediaCategory, items: [CarPlayMediaItem],
                     videoPresentation: CarPlayVideoPresentation,
                     select: @escaping (CarPlayMediaItem) -> Void) -> CPListTemplate {
        VideoListTemplate.make(title: category.title, items: items, videoPresentation: videoPresentation, select: select)
    }
}
