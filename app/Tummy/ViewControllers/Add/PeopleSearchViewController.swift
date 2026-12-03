//
//  PeopleSearchViewController.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import SwiftUI
import UIKit

/// People mode in the Add tab: suggestions and recents until you type, then matching people
class PeopleSearchViewController: UIViewController, UICollectionViewDelegate {

    let model: AddSearchModel
    var context: AppContext { model.context }

    var suggestionsView: UIHostingController<PeopleSuggestionsView>!
    var collectionView: UICollectionView!
    var dataSource: UICollectionViewDiffableDataSource<Int, User.ID>!
    var usersByID: [User.ID: User] = [:]

    init(model: AddSearchModel) {
        self.model = model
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

    override func updateProperties() {
        super.updateProperties()
        let isTyping = !model.trimmedQuery.isEmpty
        suggestionsView.view.isHidden = isTyping
        collectionView.isHidden = !isTyping
        applySnapshot(context.matchingPeople(for: model.query))
    }

    func configViewController() {
        view.backgroundColor = .systemBackground
        suggestionsView = UIHostingController(rootView: PeopleSuggestionsView(
            context: context,
            onOpenUser: { [weak self] in self?.open($0) }
        ))
        suggestionsView.view.backgroundColor = .clear
        suggestionsView.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(suggestionsView)
        view.addSubview(suggestionsView.view)
        suggestionsView.didMove(toParent: self)

        NSLayoutConstraint.activate([
            // Below the Places / People switch, ending at the search field or keyboard
            suggestionsView.view.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 56
            ),
            suggestionsView.view.bottomAnchor.constraint(
                equalTo: view.keyboardLayoutGuide.topAnchor
            ),
            suggestionsView.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            suggestionsView.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    func configCollectionView() {
        let configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        let layout = UICollectionViewCompositionalLayout.list(using: configuration)
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.delegate = self
        collectionView.keyboardDismissMode = .onDrag
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 56
            ),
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

    func applySnapshot(_ users: [User]) {
        usersByID = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0) })
        var snapshot = NSDiffableDataSourceSnapshot<Int, User.ID>()
        snapshot.appendSections([0])
        snapshot.appendItems(users.map(\.id))
        // Follow buttons change without the list changing, so redraw the rows that stayed
        let previousIDs = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(users.map(\.id).filter(previousIDs.contains))
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    /// True when the list is at its top, so a drag down can close the Add view instead
    var isScrolledToTop: Bool {
        guard isViewLoaded, !collectionView.isHidden else { return true }
        return collectionView.contentOffset.y <= -collectionView.adjustedContentInset.top + 1
    }

    /// Opening someone from search puts them in Recent, and their profile opens in the tab under
    /// the Add view
    func open(_ user: User) {
        context.recentSearchStore.addPerson(user.id)
        let context = context
        (parent as? AddViewController)?.openInCurrentTab {
            $0.showProfile(of: user, context: context)
        }
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath), let user = usersByID[id] else {
            return
        }
        open(user)
    }

}
