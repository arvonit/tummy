//
//  ProfileViewController.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI
import UIKit

/// A person's header, score stats, and activity. Read-only for people other than you, and only
/// the header for a private account you don't follow.
class ProfileViewController: UIViewController, UICollectionViewDelegate {

    // nonisolated so diffable data sources can hash it off the main actor
    nonisolated enum Item: Hashable {
        case header
        case stats
        case feedItem(FeedItem.ID)
    }

    let userID: User.ID
    let context: AppContext

    var collectionView: UICollectionView!
    var dataSource: UICollectionViewDiffableDataSource<Int, Item>!
    var rankings: [ScoredRanking] = []
    var itemsByID: [FeedItem.ID: FeedItem] = [:]

    /// Read from the store, so edits to your name and handle show right away
    var user: User { context.userStore.user(userID)! }
    var isCurrentUser: Bool { userID == context.currentUserID }

    init(user: User, context: AppContext = AppContext()) {
        userID = user.id
        self.context = context
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configViewController()
        configCollectionView()
        configDataSource()
    }

    /// Runs again whenever the rankings, bookmarks, or follows it reads change
    override func updateProperties() {
        super.updateProperties()
        navigationItem.title = user.name
        let canSee = context.canSee(userID)
        rankings = canSee ? context.scoredRankings(of: userID) : []
        applySnapshot(canSee ? context.feedItems(showing: [userID]) : [], showsStats: canSee)
    }

    func configViewController() {
        view.backgroundColor = .systemBackground
        navigationController?.navigationBar.prefersLargeTitles = true
        if isCurrentUser {
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                title: "Settings",
                image: UIImage(systemName: "gearshape"),
                primaryAction: UIAction { [weak self] _ in self?.showSettings() }
            )
        } else {
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                title: "More",
                image: UIImage(systemName: "ellipsis"),
                menu: UIMenu(children: [UIDeferredMenuElement.uncached { [weak self] completion in
                    completion(self?.moreMenuItems() ?? [])
                }])
            )
        }
    }

    /// Report and Block or Unblock, built when the menu opens so it shows the current block
    func moreMenuItems() -> [UIMenuElement] {
        let user = user
        let context = context
        let report = UIAction(
            title: "Report @\(user.handle)",
            image: UIImage(systemName: "flag")
        ) { [weak self] _ in
            self?.presentReport(.user(user.id), by: user, context: context)
        }
        let block = if context.userStore.blockedByMe.contains(user.id) {
            UIAction(title: "Unblock", image: UIImage(systemName: "hand.raised.slash")) { _ in
                Task { try? await context.userStore.unblock(user.id) }
            }
        } else {
            UIAction(
                title: "Block @\(user.handle)",
                image: UIImage(systemName: "hand.raised"),
                attributes: .destructive
            ) { [weak self] _ in
                self?.confirmBlock(user, context: context)
            }
        }
        return [report, block]
    }

    func configCollectionView() {
        let layout = UICollectionViewCompositionalLayout.list(
            using: UICollectionLayoutListConfiguration(appearance: .plain)
        )
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.delegate = self
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    func configDataSource() {
        let context = context
        let headerCell = UICollectionView.CellRegistration<UICollectionViewListCell, Item> {
            [weak self] cell, _, _ in
            guard let self else { return }
            cell.contentConfiguration = UIHostingConfiguration { self.makeHeader() }
        }
        let statsCell = UICollectionView.CellRegistration<UICollectionViewListCell, Item> {
            [weak self] cell, _, _ in
            guard let self else { return }
            cell.contentConfiguration = UIHostingConfiguration {
                ProfileStatsView(rankings: self.rankings)
            }
        }
        let feedCell = ViewHelper.makeFeedCell(
            context: context,
            // Already on this person's profile
            onOpenUser: { _ in },
            onRank: { [weak self] item in
                guard let place = item.place else { return }
                self?.presentRateFlow(for: context.summary(for: place), context: context)
            },
            onEdit: { [weak self] in self?.presentEdit($0, context: context) },
            onRemove: { [weak self] in self?.confirmRemoveRanking($0, context: context) },
            onReport: { [weak self] in self?.presentReport($0, by: $1, context: context) },
            onBlock: { [weak self] in self?.confirmBlock($0, context: context) }
        )

        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) {
            [weak self] collectionView, indexPath, item in
            switch item {
            case .header:
                collectionView.dequeueConfiguredReusableCell(
                    using: headerCell, for: indexPath, item: item
                )
            case .stats:
                collectionView.dequeueConfiguredReusableCell(
                    using: statsCell, for: indexPath, item: item
                )
            case .feedItem(let id):
                self?.itemsByID[id].map {
                    collectionView.dequeueConfiguredReusableCell(
                        using: feedCell, for: indexPath, item: $0
                    )
                }
            }
        }
    }

    func makeHeader() -> ProfileHeaderView {
        let context = context
        let userStore = context.userStore
        let canSee = context.canSee(userID)
        let userID = userID
        let followers = { context.unblocked(userStore.followers(of: userID)) }
        let following = { context.unblocked(userStore.following(of: userID)) }

        var actions = ProfileHeaderView.Actions()
        if canSee {
            actions.onOpenFollowers = { [weak self] in
                guard let self else { return }
                showPeople(
                    title: "Followers",
                    context: context,
                    canRemoveFollowers: isCurrentUser,
                    users: followers
                )
            }
            actions.onOpenFollowing = { [weak self] in
                guard let self else { return }
                showPeople(title: "Following", context: context, users: following)
            }
            actions.onOpenBeen = { [weak self] in self?.openLists(.been) }
            actions.onOpenWantToTry = { [weak self] in self?.openLists(.wantToTry) }
        }
        if isCurrentUser {
            actions.onEditProfile = { [weak self] in
                guard let self else { return }
                presentEditProfile(context: context)
            }
        }

        return ProfileHeaderView(
            user: user,
            context: context,
            followerCount: followers().count,
            followingCount: following().count,
            rankedCount: rankings.count,
            wantToTryCount: canSee ? context.bookmarks(of: userID).count : 0,
            isLocked: !canSee,
            actions: actions
        )
    }

    /// Your own lists are the My Lists tab. Other people's are pushed here.
    func openLists(_ mode: ListsFilter.Mode) {
        guard isCurrentUser else {
            showLists(of: user, mode: mode, context: context)
            return
        }
        (tabBarController as? TabBarController)?.showMyLists(mode)
    }

    func showSettings() {
        let settings = UIHostingController(rootView: SettingsView(
            context: context,
            onShowBlockedAccounts: { [weak self] in self?.showBlockedAccounts() },
            // Settings covers this screen, so present from the navigation controller
            onImportFromBeli: { [weak self, context] in
                self?.navigationController?.presentBeliImport(context: context)
            },
            onShowOldSearchMap: { [weak self] in self?.showOldSearchMap() }
        ))
        settings.navigationItem.largeTitleDisplayMode = .never
        navigationController?.pushViewController(settings, animated: true)
    }

    func showBlockedAccounts() {
        let blocked = UIHostingController(rootView: BlockedAccountsView(context: context))
        blocked.navigationItem.largeTitleDisplayMode = .never
        navigationController?.pushViewController(blocked, animated: true)
    }

    /// The SwiftUI map the Add tab replaced, kept to compare with the UIKit one. It's a sheet
    /// with its own navigation, since it hides the bar. Swipe down to close it.
    func showOldSearchMap() {
        let oldMap = UINavigationController(rootViewController: SearchViewController(context: context))
        present(oldMap, animated: true)
    }

    func applySnapshot(_ items: [FeedItem], showsStats: Bool) {
        itemsByID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        let allItems = [Item.header] + (showsStats ? [.stats] : [])
            + items.map { Item.feedItem($0.id) }

        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        snapshot.appendItems(allItems)
        // Counts and scores shift as lists change, so redraw everything that stayed
        let previousItems = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(allItems.filter(previousItems.contains))

        dataSource.apply(snapshot, animatingDifferences: true)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        shouldSelectItemAt indexPath: IndexPath
    ) -> Bool {
        if case .feedItem = dataSource.itemIdentifier(for: indexPath) { true } else { false }
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard case .feedItem(let id) = dataSource.itemIdentifier(for: indexPath),
              let place = itemsByID[id]?.place else { return }
        showPlace(place, context: context)
    }

}

#Preview {
    UINavigationController(rootViewController: ProfileViewController(
        user: SampleData.users.currentUser
    ))
}
