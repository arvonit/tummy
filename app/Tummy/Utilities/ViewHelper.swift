//
//  ViewHelper.swift
//  Tummy
//
//  Created by Arvind on 11/25/26.
//

import SwiftUI
import UIKit

enum ViewHelper {

    static func makeRankingCell() -> UICollectionView.CellRegistration<
        UICollectionViewListCell, RankingRow
    > {
        UICollectionView.CellRegistration<UICollectionViewListCell, RankingRow> {
            cell, indexPath, row in
            cell.contentConfiguration = UIHostingConfiguration {
                RankingCellView(row: row)
            }
        }
    }

    static func makeBookmarkCell() -> UICollectionView.CellRegistration<
        UICollectionViewListCell, Bookmark
    > {
        UICollectionView.CellRegistration<UICollectionViewListCell, Bookmark> {
            cell, indexPath, bookmark in
            cell.contentConfiguration = UIHostingConfiguration {
                BookmarkCellView(bookmark: bookmark)
            }
        }
    }

    static func makePersonCell(
        context: AppContext
    ) -> UICollectionView.CellRegistration<UICollectionViewListCell, User> {
        UICollectionView.CellRegistration<UICollectionViewListCell, User> {
            cell, indexPath, user in
            cell.contentConfiguration = UIHostingConfiguration {
                PersonCellView(user: user, context: context)
            }
        }
    }

    /// Feed and Profile cells. Edit and remove only fire for your own rankings, and report and
    /// block only for other people's items.
    static func makeFeedCell(
        context: AppContext,
        onOpenUser: @escaping (User) -> Void,
        onRank: @escaping (FeedItem) -> Void,
        onEdit: @escaping (ScoredRanking) -> Void,
        onRemove: @escaping (ScoredRanking) -> Void,
        onReport: @escaping (ReportTarget, User) -> Void,
        onBlock: @escaping (User) -> Void
    ) -> UICollectionView.CellRegistration<UICollectionViewListCell, FeedItem> {
        UICollectionView.CellRegistration<UICollectionViewListCell, FeedItem> {
            cell, indexPath, item in
            cell.contentConfiguration = UIHostingConfiguration {
                FeedCellView(
                    item: item,
                    context: context,
                    onOpenUser: { onOpenUser(item.user) },
                    onRank: { onRank(item) },
                    onEdit: onEdit,
                    onRemove: onRemove,
                    onReport: { onReport($0, item.user) },
                    onBlock: { onBlock(item.user) }
                )
            }
        }
    }

}
