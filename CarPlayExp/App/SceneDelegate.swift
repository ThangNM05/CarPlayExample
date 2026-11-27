//
//  SceneDelegate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import SwiftUI
import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: ContentView(dependencies: .shared))
        self.window = window
        window.makeKeyAndVisible()
    }
}
