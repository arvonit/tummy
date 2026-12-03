//
//  FeedViewController.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI
import UIKit

/// Your rankings and bookmarks and those of people you follow, newest first
class FeedViewController: UIViewController, UICollectionViewDelegate {

    let context: AppContext

    var collectionView: UICollectionView!
    var dataSource: UICollectionViewDiffableDataSource<Int, FeedItem.ID>!
    var itemsByID: [FeedItem.ID: FeedItem] = [:]
    var activityButton: UIBarButtonItem!

    init(context: AppContext = AppContext()) {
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
        let userIDs = context.followingIDs.union([context.currentUserID])
        applySnapshot(context.feedItems(showing: userIDs))
        activityButton.badge = context.hasUnreadActivity ? .indicator() : nil
    }

    func configViewController() {
        // Not `title`, which would also set the tab's label
        navigationItem.title = "Home"
        navigationItem.titleView = makeAppNameLabel()
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemBackground

        activityButton = UIBarButtonItem(
            title: "Activity",
            image: UIImage(systemName: "bell"),
            primaryAction: UIAction { [weak self] _ in self?.showActivity() }
        )
        navigationItem.rightBarButtonItem = activityButton
    }

    /// "Tummy" in the center of the bar, in the serif used for place names
    func makeAppNameLabel() -> UILabel {
        let label = UILabel()
        label.text = "Tummy"
        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .title2)
            .withDesign(.serif)?
            .withSymbolicTraits(.traitBold)
        let font = descriptor.map { UIFont(descriptor: $0, size: 0) }
            ?? .preferredFont(forTextStyle: .title2)
        // Grows with the user's text size, like the rest of the bar
        label.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: font)
        label.adjustsFontForContentSizeCategory = true
        label.accessibilityTraits = .header
        return label
    }

    func showActivity() {
        let activity = ActivityViewController(context: context)
        navigationController?.pushViewController(activity, animated: true)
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
        let feedCell = ViewHelper.makeFeedCell(
            context: context,
            onOpenUser: { [weak self] in self?.showProfile(of: $0, context: context) },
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
            [weak self] collectionView, indexPath, id in
            guard let item = self?.itemsByID[id] else { return nil }
            return collectionView.dequeueConfiguredReusableCell(
                using: feedCell,
                for: indexPath,
                item: item
            )
        }
    }

    func applySnapshot(_ items: [FeedItem]) {
        itemsByID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

        var snapshot = NSDiffableDataSourceSnapshot<Int, FeedItem.ID>()
        snapshot.appendSections([0])
        snapshot.appendItems(items.map(\.id))
        // Scores shift as lists change, so redraw the items that stayed
        let previousIDs = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(items.map(\.id).filter(previousIDs.contains))

        dataSource.apply(snapshot, animatingDifferences: true)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath), let item = itemsByID[id] else {
            return
        }
        if let place = item.place {
            showPlace(place, context: context)
        } else {
            showProfile(of: item.user, context: context)
        }
    }

}

#Preview {
    UINavigationController(rootViewController: FeedViewController())
}
