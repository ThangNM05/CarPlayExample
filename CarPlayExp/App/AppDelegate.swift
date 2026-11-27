//
//  AppDelegate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import UIKit
import CarPlay

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        _ = AppDependencies.shared
        return true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Select the delegate explicitly, including when an older installation
        // left a scene configuration behind under the same bundle identifier.
        let configuration = UISceneConfiguration(
            name: connectingSceneSession.role == .carTemplateApplication ? "CarPlay" : "iPhone",
            sessionRole: connectingSceneSession.role
        )
        if connectingSceneSession.role == .carTemplateApplication {
            configuration.sceneClass = CPTemplateApplicationScene.self
            configuration.delegateClass = CarPlaySceneDelegate.self
        } else {
            configuration.sceneClass = UIWindowScene.self
            configuration.delegateClass = SceneDelegate.self
        }
        return configuration
    }
}
