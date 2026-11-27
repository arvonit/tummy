//
//  SceneDelegate.swift
//  Tummy
//
//  Created by Arvind on 11/5/26.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        self.window = window
        showNewSession()
        window.makeKeyAndVisible()
    }

    /// Builds the tabs on fresh stores. Signing out or deleting your account calls this again,
    /// which for now reloads the sample data.
    func showNewSession() {
        let authStore = SampleAuthStore()
        authStore.onReset = { [weak self] in self?.showNewSession() }
        window?.rootViewController = TabBarController(context: AppContext(authStore: authStore))
    }

}
