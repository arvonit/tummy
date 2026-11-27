//
//  TabBarController.swift
//  Tummy
//
//  Created by Arvind on 11/25/26.
//

import UIKit

class TabBarController: UITabBarController {

    // One set of stores, so a change made in one tab shows up in the others
    let context: AppContext

    init(context: AppContext = AppContext()) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        viewControllers = [
            makeTab(
                FeedViewController(context: context),
                title: "Home",
                imageName: "house"
            ),
            makeTab(
                ListsViewController(user: context.userStore.currentUser, context: context),
                title: "My Lists",
                imageName: "list.number"
            ),
            makeTab(SearchViewController(context: context), title: "Search", imageName: "map"),
            makeTab(
                ProfileViewController(user: context.userStore.currentUser, context: context),
                title: "Profile",
                imageName: "person.crop.circle"
            ),
        ]
    }

    func makeTab(
        _ rootViewController: UIViewController,
        title: String,
        imageName: String
    ) -> UINavigationController {
        let navigationController = UINavigationController(rootViewController: rootViewController)
        // Icons only. The title stays as the VoiceOver label.
        navigationController.tabBarItem = UITabBarItem(
            title: nil,
            image: UIImage(systemName: imageName),
            selectedImage: nil
        )
        navigationController.tabBarItem.accessibilityLabel = title
        return navigationController
    }

}

#Preview {
    TabBarController()
}
