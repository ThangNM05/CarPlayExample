//
//  DemoMediaService.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import Foundation

struct DemoMediaService {
    func loadCategories() -> [MediaCategory] {
        [MediaCategory(id: "relax", title: "Thư giãn", subtitle: "Video nhẹ nhàng khi đỗ xe", symbol: "leaf.fill"),
         MediaCategory(id: "energy", title: "Năng lượng", subtitle: "Video và giai điệu tươi sáng", symbol: "sun.max.fill")]
    }

    func loadItems() -> [CarPlayMediaItem] {
        [CarPlayMediaItem(id: "morning", title: "Bình minh", subtitle: "Video Demo • 12 giây", categoryID: "relax", resourceName: "morning", symbol: "sunrise.fill"),
         CarPlayMediaItem(id: "evening", title: "Chiều yên", subtitle: "Video Demo • 12 giây", categoryID: "relax", resourceName: "evening", symbol: "moon.stars.fill"),
         CarPlayMediaItem(id: "journey", title: "Lên đường", subtitle: "Video Demo • 12 giây", categoryID: "energy", resourceName: "journey", symbol: "car.fill")]
    }
}
