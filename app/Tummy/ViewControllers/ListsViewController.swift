//
//  ListsViewController.swift
//  Tummy
//
//  Created by Arvind on 11/25/26.
//

import SwiftUI
import UIKit

/// Someone's Been and Want to Try lists. Yours is the My Lists tab, where rows can be removed;
/// other people's are read-only.
class ListsViewController: UIViewController, UICollectionViewDelegate {

    // nonisolated so diffable data sources can hash it off the main actor
    nonisolated enum Item: Hashable {
        case ranking(Ranking.ID)
        case bookmark(Bookmark.ID)
    }

    let user: User
    let context: AppContext
    let filter: ListsFilter

    var collectionView: UICollectionView!
    var dataSource: UICollectionViewDiffableDataSource<Int, Item>!
    var header: UIHostingController<ListsHeaderView>!

    var rowsByID: [Ranking.ID: RankingRow] = [:]
    var bookmarksByID: [Bookmark.ID: Bookmark] = [:]

    var isCurrentUser: Bool { user.id == context.currentUserID }

    init(user: User, mode: ListsFilter.Mode = .been, context: AppContext = AppContext()) {
        self.user = user
        self.context = context
        filter = ListsFilter(mode: mode)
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

    /// UIKit calls this before layout and tracks the observable properties it reads, so it runs
    /// again whenever the lists or the filter change
    override func updateProperties() {
        super.updateProperties()
        applySnapshot()
        updateEmptyState()
    }

    /// Before you've ranked anything, your Been list offers ways to start
    func updateEmptyState() {
        guard isCurrentUser, filter.mode == .been,
              !context.rankingStore.rankings.contains(where: { $0.userID == user.id }) else {
            contentUnavailableConfiguration = nil
            return
        }
        let context = context
        contentUnavailableConfiguration = UIHostingConfiguration {
            ContentUnavailableView {
                Label("No Places Yet", systemImage: "fork.knife")
            } description: {
                Text("Rank a place you've been, or bring your rankings over from Beli.")
            } actions: {
                Button("Rank a Place") { [weak self] in
                    (self?.tabBarController as? TabBarController)?.showAdd()
                }
                .buttonStyle(.glassProminent)
                Button("Import from Beli") { [weak self] in
                    self?.presentBeliImport(context: context)
                }
                .buttonStyle(.glass)
            }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        // Grow the top safe area by the header's height so it acts as the nav bar's bottom edge:
        // the list starts below it and the bar's edge effect extends behind it
        let headerHeight = header.view.frame.height
        if additionalSafeAreaInsets.top != headerHeight {
            additionalSafeAreaInsets.top = headerHeight
        }
    }

    func configViewController() {
        // Not `title`, which would also rename the tab
        navigationItem.title = isCurrentUser ? "My Lists" : user.name
        view.backgroundColor = .systemBackground
        // Big title at the top that shrinks into the bar when scrolling
        navigationController?.navigationBar.prefersLargeTitles = true

        header = UIHostingController(rootView: ListsHeaderView(filter: filter))
        // Size the hosted view to the header's natural height
        header.sizingOptions = .intrinsicContentSize
        // The header lives inside the space it adds to the safe area, so it must ignore safe
        // areas itself or it'd keep pushing its own content down
        header.safeAreaRegions = []
        header.view.backgroundColor = .clear
        header.view.translatesAutoresizingMaskIntoConstraints = false

        addChild(header)
        view.addSubview(header.view)
        header.didMove(toParent: self)

        NSLayoutConstraint.activate([
            // Sits just above the safe area, in the space added by additionalSafeAreaInsets
            header.view.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            header.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            header.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    func configCollectionView() {
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeListLayout())
        collectionView.delegate = self
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        // Behind the header, so rows scroll underneath the glass. Being the first subview also
        // lets the large title collapse as the list scrolls.
        view.insertSubview(collectionView, at: 0)

        // Extend the bar's scroll edge effect down behind the header, as a solid bar with a
        // dividing line instead of the default soft fade
        collectionView.topEdgeEffect.style = .hard
        let edgeEffect = UIScrollEdgeElementContainerInteraction()
        edgeEffect.scrollView = collectionView
        edgeEffect.edge = .top
        header.view.addInteraction(edgeEffect)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    func configDataSource() {
        let rankingCell = ViewHelper.makeRankingCell()
        let bookmarkCell = ViewHelper.makeBookmarkCell()

        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) {
            [weak self] collectionView, indexPath, item in
            switch item {
            case .ranking(let id):
                self?.rowsByID[id].map {
                    collectionView.dequeueConfiguredReusableCell(
                        using: rankingCell, for: indexPath, item: $0
                    )
                }
            case .bookmark(let id):
                self?.bookmarksByID[id].map {
                    collectionView.dequeueConfiguredReusableCell(
                        using: bookmarkCell, for: indexPath, item: $0
                    )
                }
            }
        }
    }

    func makeListLayout() -> UICollectionViewCompositionalLayout {
        var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        configuration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
            guard let self, isCurrentUser,
                  let item = dataSource.itemIdentifier(for: indexPath) else { return nil }
            return UISwipeActionsConfiguration(actions: [makeRemoveSwipeAction(for: item)])
        }
        return UICollectionViewCompositionalLayout.list(using: configuration)
    }

    /// Removing a ranking asks first, since its notes and photos go with it. A bookmark goes right away.
    func makeRemoveSwipeAction(for item: Item) -> UIContextualAction {
        let remove = UIContextualAction(style: .destructive, title: "Remove") {
            [weak self] _, _, completion in
            completion(true)
            guard let self else { return }
            switch item {
            case .ranking(let id):
                if let ranking = rowsByID[id]?.ranking {
                    confirmRemoveRanking(ranking, context: context)
                }
            case .bookmark(let id):
                Task { [context] in try? await context.bookmarkStore.remove(id) }
            }
        }
        remove.image = UIImage(systemName: "trash.fill")
        return remove
    }

    func applySnapshot() {
        let items: [Item]
        switch filter.mode {
        case .been:
            let rows = visibleRows()
            rowsByID = Dictionary(uniqueKeysWithValues: rows.map { ($0.ranking.id, $0) })
            items = rows.map { .ranking($0.ranking.id) }
        case .wantToTry:
            let bookmarks = context.bookmarks(of: user.id)
                .filter { filter.category == nil || $0.category == filter.category }
            bookmarksByID = Dictionary(uniqueKeysWithValues: bookmarks.map { ($0.id, $0) })
            items = bookmarks.map { .bookmark($0.id) }
        }

        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        snapshot.appendSections([0])
        snapshot.appendItems(items)

        // IDs don't change when a score or rank does, so ask the rows that stayed to redraw
        let previousItems = Set(dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(items.filter(previousItems.contains))

        dataSource.apply(snapshot, animatingDifferences: true)
    }

    /// Rankings in the selected category (or all of them), numbered best first
    func visibleRows() -> [RankingRow] {
        context.scoredRankings(of: user.id)
            .filter { filter.category == nil || $0.category == filter.category }
            .enumerated()
            .map { index, ranking in RankingRow(rank: index + 1, ranking: ranking) }
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        switch dataSource.itemIdentifier(for: indexPath) {
        case .ranking(let id):
            if let row = rowsByID[id] { showPlace(Place(row.ranking.ranking), context: context) }
        case .bookmark(let id):
            if let bookmark = bookmarksByID[id] {
                let place = Place(bookmark.restaurant, category: bookmark.category)
                showPlace(place, context: context)
            }
        case nil:
            break
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        // How far the list is pulled down past its top (negative while scrolled into the list)
        let topOffset = -collectionView.adjustedContentInset.top
        let pullDistance = topOffset - collectionView.contentOffset.y

        // Hide the bar's edge effect while the list rests at its top. Without this, the effect
        // can stay on after scrolling back up and blur the large title.
        collectionView.topEdgeEffect.isHidden = pullDistance >= 0

        // The large title moves down with the list when it's pulled past the top, so move the
        // header by the same amount to keep it under the title
        header.view.transform = CGAffineTransform(translationX: 0, y: max(0, pullDistance))
    }

}

#Preview {
    UINavigationController(rootViewController: ListsViewController(
        user: SampleData.users.currentUser
    ))
}
