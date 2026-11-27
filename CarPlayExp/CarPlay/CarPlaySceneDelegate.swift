//
//  CarPlaySceneDelegate.swift
//  CarPlayExp
//
//  Created by Thang Nguyen Minh on 27/11/2026.
//

import CarPlay

final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var manager: CarPlayManager?

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didConnect interfaceController: CPInterfaceController) {
        let manager = CarPlayManager(dependencies: .shared)
        self.manager = manager
        manager.connect(interfaceController)
    }

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        manager?.disconnect()
        manager = nil
    }
}
