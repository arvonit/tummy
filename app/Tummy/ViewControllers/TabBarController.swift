//
//  TabBarController.swift
//  Tummy
//
//  Created by Arvind on 11/25/26.
//

import SwiftUI
import UIKit

class TabBarController: UITabBarController, UITabBarControllerDelegate {

    enum TabID {
        static let home = "home"
        static let lists = "lists"
        static let profile = "profile"
        static let add = "add"
    }

    // One set of stores, so a change made in one tab shows up in the others
    let context: AppContext
    var profileTab: UITab?
    var addTab: UISearchTab?
    /// The Add view, kept between visits so it reopens with the same mode, map, and results
    lazy var addNavigation = makeAddNavigation()
    /// Stands in for the + button when the zoom transition can't find it
    let addAnchor = UIView()

    init(context: AppContext = AppContext()) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        addAnchor.isUserInteractionEnabled = false
        view.addSubview(addAnchor)

        let currentUser = context.userStore.currentUser
        let profileTab = makeTab(
            title: "Profile",
            imageName: "person.crop.circle",
            identifier: TabID.profile
        ) { [context] in ProfileViewController(user: currentUser, context: context) }
        self.profileTab = profileTab
        let addTab = makeAddTab()
        self.addTab = addTab

        tabs = [
            makeTab(title: "Home", imageName: "house", identifier: TabID.home) { [context] in
                FeedViewController(context: context)
            },
            makeTab(title: "My Lists", imageName: "list.number", identifier: TabID.lists) {
                [context] in ListsViewController(user: currentUser, context: context)
            },
            profileTab,
            addTab,
        ]
    }

    override func updateProperties() {
        super.updateProperties()
        // Reading `currentUser` here redraws the tab when you change your photo
        let user = context.userStore.currentUser
        profileTab?.image = user.photo == nil
            ? UIImage(systemName: "person.crop.circle")
            : avatarImage(for: user)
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

    /// The + set apart at the trailing end. It's a search-role tab only for that placement:
    /// selecting it is intercepted to present the Add view, so its own view never shows. Turning
    /// off `automaticallyActivatesSearch` would move it into the regular tab group.
    func makeAddTab() -> UISearchTab {
        let tab = UISearchTab { _ in UIViewController() }
        tab.title = "Add"
        tab.image = UIImage(systemName: "plus")
        tab.automaticallyActivatesSearch = true
        return tab
    }

    /// The Add view in its own navigation controller, zooming out of the + and back into it.
    /// A drag dismisses it only where `AddViewController` allows, so the map can still pan.
    func makeAddNavigation() -> UINavigationController {
        let add = AddViewController(context: context)
        let navigation = UINavigationController(rootViewController: add)
        let options = UIViewController.Transition.ZoomOptions()
        options.interactiveDismissShouldBegin = { [weak add] interaction in
            interaction.willBegin && (add?.allowsDragToDismiss(at: interaction.location) ?? true)
        }
        navigation.preferredTransition = .zoom(options: options) { [weak self] _ in
            self?.addButtonView()
        }
        return navigation
    }

    func tabBarController(_ tabBarController: UITabBarController, shouldSelectTab tab: UITab) -> Bool {
        guard tab === addTab else { return true }
        showAdd()
        return false
    }

    /// The tab bar's + button, found by its label, or an anchor over where it sits
    func addButtonView() -> UIView {
        func find(in view: UIView) -> UIView? {
            if view.accessibilityLabel == "Add", view.bounds.width > 20 { return view }
            return view.subviews.lazy.compactMap(find).first
        }
        if let button = find(in: tabBar) { return button }

        let side: CGFloat = 56
        addAnchor.frame = CGRect(
            x: view.bounds.maxX - view.safeAreaInsets.right - 16 - side,
            y: tabBar.frame.midY - side / 2,
            width: side,
            height: side
        )
        return addAnchor
    }

    /// Switches to My Lists in the given mode
    func showMyLists(_ mode: ListsFilter.Mode) {
        guard let tab = tab(forIdentifier: TabID.lists) else { return }
        let navigationController = tab.viewController as? UINavigationController
        (navigationController?.viewControllers.first as? ListsViewController)?.filter.mode = mode
        selectedTab = tab
    }

    /// Opens the Add view, to find a place to rank
    func showAdd() {
        guard presentedViewController == nil else { return }
        present(addNavigation, animated: true)
    }

    /// Your photo, drawn as-is so the tab bar doesn't tint it
    func avatarImage(for user: User) -> UIImage? {
        let renderer = ImageRenderer(content: AvatarView(user: user, diameter: 28))
        renderer.scale = traitCollection.displayScale
        return renderer.uiImage?.withRenderingMode(.alwaysOriginal)
    }

}

#Preview {
    TabBarController()
}
