//
//  VideoListTemplate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay

// Native builds attach playback metadata so CarPlay can present the system video player.
@MainActor
enum VideoListTemplate {
    static func make(title: String, items: [CarPlayMediaItem],
                     videoPresentation: CarPlayVideoPresentation,
                     select: @escaping (CarPlayMediaItem) -> Void) -> CPListTemplate {
        let rows = items.map { item in
            let row = CPListItem(text: item.title, detailText: item.subtitle,
                                 image: UIImage(systemName: item.symbol))
            videoPresentation.bind(row, to: item)
            row.handler = { _, completion in
                defer { completion() }
                select(item)
            }
            return row
        }
        let template = CPListTemplate(title: title, sections: [CPListSection(items: rows)])
        template.emptyViewTitleVariants = ["Chưa có nội dung"]
        template.emptyViewSubtitleVariants = ["Hãy chọn danh mục khác."]
        return template
    }
}
