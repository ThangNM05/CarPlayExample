//
//  CarPlayMediaItem.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import Foundation

// Shared domain values: neither model depends on the CarPlay framework.
struct CarPlayMediaItem: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let categoryID: String
    let resourceName: String
    let symbol: String
    // All bundled demo clips are twelve seconds long.
    var duration: TimeInterval { 12 }
}

struct MediaCategory: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
}
