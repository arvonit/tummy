//
//  PeopleViewController.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI
import UIKit

/// A list of people with Follow buttons: followers, following, or search results
class PeopleViewController: UIViewController, UICollectionViewDelegate {

    let context: AppContext
    /// Read in `updateProperties()`, so the list updates as follows change
    let users: () -> [User]
    /// Lets you swipe to remove someone from your own Followers list
    let canRemoveFollowers: Bool

    var collectionView: UICollectionView!
    var dataSource: UICollectionViewDiffableDataSource<Int, User.ID>!
    var usersByID: [User.ID: User] = [:]

    init(
        title: String,
        context: AppContext,
        canRemoveFollowers: Bool = false,
        users: @escaping () -> [User]
    ) {
        self.context = context
        self.users = users
        self.canRemoveFollowers = canRemoveFollowers
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = title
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

    override func updateProperties() {
        super.updateProperties()
        applySnapshot(users())
    }

    func configViewController() {
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
    }

    func configCollectionView() {
        var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        configuration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
            guard let self, canRemoveFollowers,
                  let id = dataSource.itemIdentifier(for: indexPath) else { return nil }
            return UISwipeActionsConfiguration(actions: [makeRemoveSwipeAction(for: id)])
        }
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
        let personCell = ViewHelper.makePersonCell(context: context)
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) {
            [weak self] collectionView, indexPath, id in
            guard let user = self?.usersByID[id] else { return nil }
            return collectionView.dequeueConfiguredReusableCell(
                using: personCell, for: indexPath, item: user
            )
        }
    }

    func makeRemoveSwipeAction(for id: User.ID) -> UIContextualAction {
        let remove = UIContextualAction(style: .destructive, title: "Remove") {
            [weak self] _, _, completion in
            completion(true)
            guard let self, let user = usersByID[id] else { return }
            confirm(
                title: "Remove @\(user.handle)?",
                message: "They won't be told. They'd need to follow you again to see your "
                    + "places if your account is private.",
                action: "Remove Follower"
            ) { [context] in
                try await context.userStore.removeFollower(id)
            }
        }
        return remove
    }

    func applySnapshot(_ users: [User]) {
        usersByID = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0) })
        var snapshot = NSDiffableDataSourceSnapshot<Int, User.ID>()
        snapshot.appendSections([0])
        snapshot.appendItems(users.map(\.id))
        // Follow buttons change without the list changing, so redraw the rows that stayed
        let previousIDs = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(users.map(\.id).filter(previousIDs.contains))
        dataSource.apply(snapshot, animatingDifferences: true)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath), let user = usersByID[id] else {
            return
        }
        showProfile(of: user, context: context)
    }

}

#Preview {
    let context = AppContext()
    UINavigationController(rootViewController: PeopleViewController(
        title: "People",
        context: context,
        users: { context.userStore.users }
    ))
}
