//
//  ActivityViewController.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI
import UIKit

/// The inbox behind the Feed's bell: follow requests, then everything else about you
class ActivityViewController: UIViewController, UICollectionViewDelegate {

    nonisolated enum Section: Int {
        case requests
        case activity
    }

    let context: AppContext
    /// Items newer than this are marked unread. It's captured on open, so the dots stay while
    /// the screen is up even though opening it marks everything seen.
    let unreadSince: Date

    var collectionView: UICollectionView!
    var dataSource: UICollectionViewDiffableDataSource<Section, ActivityItem.ID>!
    var itemsByID: [ActivityItem.ID: ActivityItem] = [:]
    /// Rows only indent for unread dots when there's at least one
    var hasUnread = false

    init(context: AppContext) {
        self.context = context
        unreadSince = context.userStore.activitySeenAt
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

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        context.userStore.markActivitySeen()
    }

    override func updateProperties() {
        super.updateProperties()
        let (requests, activity) = context.activityItems
        applySnapshot(requests: requests, activity: activity)
    }

    func configViewController() {
        navigationItem.title = "Activity"
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemBackground
    }

    func configCollectionView() {
        var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        configuration.headerMode = .supplementary
        let layout = UICollectionViewCompositionalLayout.list(using: configuration)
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
        let unreadSince = unreadSince
        let activityCell = UICollectionView.CellRegistration<
            UICollectionViewListCell, ActivityItem
        > { [weak self] cell, _, item in
            let reservesDotSpace = self?.hasUnread ?? false
            cell.contentConfiguration = UIHostingConfiguration {
                ActivityCellView(
                    item: item,
                    isUnread: item.date > unreadSince,
                    reservesDotSpace: reservesDotSpace,
                    context: context
                )
            }
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] header, _, indexPath in
            let section = self?.dataSource.sectionIdentifier(for: indexPath.section)
            var content = header.defaultContentConfiguration()
            content.text = section == .requests ? "Follow Requests" : "Activity"
            header.contentConfiguration = content
        }

        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) {
            [weak self] collectionView, indexPath, id in
            guard let item = self?.itemsByID[id] else { return nil }
            return collectionView.dequeueConfiguredReusableCell(
                using: activityCell, for: indexPath, item: item
            )
        }
        dataSource.supplementaryViewProvider = { collectionView, _, indexPath in
            collectionView.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
    }

    func applySnapshot(requests: [ActivityItem], activity: [ActivityItem]) {
        itemsByID = Dictionary(
            (requests + activity).map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        hasUnread = (requests + activity).contains { $0.date > unreadSince }

        var snapshot = NSDiffableDataSourceSnapshot<Section, ActivityItem.ID>()
        if !requests.isEmpty {
            snapshot.appendSections([.requests])
            snapshot.appendItems(requests.map(\.id), toSection: .requests)
        }
        snapshot.appendSections([.activity])
        snapshot.appendItems(activity.map(\.id), toSection: .activity)
        // Follow buttons and scores change in place, so redraw the rows that stayed
        let previousIDs = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(snapshot.itemIdentifiers.filter(previousIDs.contains))

        dataSource.apply(snapshot, animatingDifferences: true)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath), let item = itemsByID[id] else {
            return
        }
        if let restaurant = item.restaurant, let category = item.category {
            showPlace(Place(restaurant, category: category), context: context)
        } else {
            showProfile(of: item.user, context: context)
        }
    }

}

#Preview {
    UINavigationController(rootViewController: ActivityViewController(context: AppContext()))
}
