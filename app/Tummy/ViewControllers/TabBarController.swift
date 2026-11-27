//
//  TabBarController.swift
//  Tummy
//
//  Created by Arvind on 11/25/26.
//

import SwiftUI
import UIKit

class TabBarController: UITabBarController {

    enum TabID {
        static let home = "home"
        static let lists = "lists"
        static let profile = "profile"
        static let add = "add"
    }

    // One set of stores, so a change made in one tab shows up in the others
    let context: AppContext
    var profileTab: UITab?

    init(context: AppContext = AppContext()) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        let currentUser = context.userStore.currentUser
        let profileTab = makeTab(
            title: "Profile",
            imageName: "person.crop.circle",
            identifier: TabID.profile
        ) { [context] in ProfileViewController(user: currentUser, context: context) }
        self.profileTab = profileTab

        tabs = [
            makeTab(title: "Home", imageName: "house", identifier: TabID.home) { [context] in
                FeedViewController(context: context)
            },
            makeTab(title: "My Lists", imageName: "list.number", identifier: TabID.lists) {
                [context] in ListsViewController(user: currentUser, context: context)
            },
            profileTab,
            makeAddTab(),
        ]
    }

    override func updateProperties() {
        super.updateProperties()
        // Reading `currentUser` here redraws the avatar when you edit your name.
        // TODO: Once profiles have photos, show the photo and fall back to `person.crop.circle`
        // when there's none, instead of the initials.
        profileTab?.image = avatarImage(for: context.userStore.currentUser)
    }

    /// A tab with an icon only. The title is the VoiceOver label, since a `UITab` title would
    /// otherwise show under the icon.
    func makeTab(
        title: String,
        imageName: String,
        identifier: String,
        rootViewController: @escaping () -> UIViewController
    ) -> UITab {
        let tab = UITab(title: "", image: UIImage(systemName: imageName), identifier: identifier) {
            _ in UINavigationController(rootViewController: rootViewController())
        }
        tab.accessibilityLabel = title
        return tab
    }

    /// The + set apart at the trailing end. As a search-role tab, selecting it turns the tab bar
    /// into the system search field that `AddViewController` provides.
    func makeAddTab() -> UISearchTab {
        let tab = UISearchTab { [context] _ in
            UINavigationController(rootViewController: AddViewController(context: context))
        }
        tab.title = "Add"
        tab.image = UIImage(systemName: "plus")
        tab.automaticallyActivatesSearch = true
        return tab
    }

    /// Switches to My Lists in the given mode
    func showMyLists(_ mode: ListsFilter.Mode) {
        guard let tab = tab(forIdentifier: TabID.lists) else { return }
        let navigationController = tab.viewController as? UINavigationController
        (navigationController?.viewControllers.first as? ListsViewController)?.filter.mode = mode
        selectedTab = tab
    }

    /// Your initials avatar, drawn as-is so the tab bar doesn't tint it
    func avatarImage(for user: User) -> UIImage? {
        let renderer = ImageRenderer(content: AvatarView(user: user, diameter: 28))
        renderer.scale = traitCollection.displayScale
        return renderer.uiImage?.withRenderingMode(.alwaysOriginal)
    }

}

#Preview {
    TabBarController()
}
