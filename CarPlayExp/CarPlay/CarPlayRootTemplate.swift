//
//  CarPlayRootTemplate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay

@MainActor
enum CarPlayRootTemplate {
    static func make(repository: MediaRepository,
                     videoPresentation: CarPlayVideoPresentation,
                     categorySelected: @escaping (MediaCategory) -> Void,
                     itemSelected: @escaping (CarPlayMediaItem) -> Void) -> CPTabBarTemplate {
        let home = HomeTemplate.make(categories: repository.categories, select: categorySelected)
        let library = VideoListTemplate.make(title: "Tất cả nội dung", items: repository.items, videoPresentation: videoPresentation, select: itemSelected)
        library.tabTitle = "Thư viện"
        library.tabImage = UIImage(systemName: "music.note.list")
        return CPTabBarTemplate(templates: [home, library])
    }
}
