//
//  MediaRepository.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import Foundation

protocol MediaRepository {
    var categories: [MediaCategory] { get }
    var items: [CarPlayMediaItem] { get }
    func items(in category: MediaCategory) -> [CarPlayMediaItem]
}

final class DemoMediaRepository: MediaRepository {
    let categories: [MediaCategory]
    let items: [CarPlayMediaItem]

    init(service: DemoMediaService) {
        categories = service.loadCategories()
        items = service.loadItems()
    }

    func items(in category: MediaCategory) -> [CarPlayMediaItem] {
        items.filter { $0.categoryID == category.id }
    }
}
