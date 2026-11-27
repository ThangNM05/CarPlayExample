//
//  HomeTemplate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay

@MainActor
enum HomeTemplate {
    static func make(categories: [MediaCategory], select: @escaping (MediaCategory) -> Void) -> CPListTemplate {
        let rows = categories.map { category in
            let row = CPListItem(text: category.title, detailText: category.subtitle,
                                 image: UIImage(systemName: category.symbol))
            row.accessoryType = .disclosureIndicator
            row.handler = { _, completion in
                defer { completion() }
                select(category)
            }
            return row
        }
        let template = CPListTemplate(title: "Hành trình", sections: [CPListSection(items: rows)])
        template.tabTitle = "Khám phá"
        template.tabImage = UIImage(systemName: "square.grid.2x2.fill")
        return template
    }
}
