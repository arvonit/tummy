//
//  FeedCellView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// One ranking, bookmark, or Beli import in the Feed or a Profile's Activity: who went where (or
/// wants to), the score, and what they said
struct FeedCellView: View {
    let item: FeedItem
    let context: AppContext
    let onOpenUser: () -> Void
    let onRank: () -> Void
    /// Only called for your own rankings
    var onEdit: (ScoredRanking) -> Void = { _ in }
    var onRemove: (ScoredRanking) -> Void = { _ in }
    /// Only called for other people's items
    var onReport: (ReportTarget) -> Void = { _ in }
    var onBlock: () -> Void = {}

    private var isMine: Bool { item.user.id == context.currentUserID }
    /// "You" on your own items, like Beli
    private var who: String { isMine ? "You" : item.user.name }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Button(action: onOpenUser) {
                    AvatarView(user: item.user)
                }
                .buttonStyle(.plain)

                headline

                Spacer(minLength: 8)

                badge
            }

            if case .ranking(let ranking) = item.kind {
                details(of: ranking.ranking)
            }

            HStack(spacing: 20) {
                Text(item.date.relativeDayText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
                moreMenu
                if let place = item.place {
                    BookmarkButton(place: place, context: context)
                    RankButton(place: place, context: context, action: onRank)
                }
            }
            .font(.title2)
        }
        .padding(.vertical, 8)
    }

    /// Edit and Remove on your own rankings, Report and Block on other people's items
    @ViewBuilder
    private var moreMenu: some View {
        if isMine, case .ranking(let ranking) = item.kind {
            Menu("More", systemImage: "ellipsis") {
                Button("Edit", systemImage: "pencil") { onEdit(ranking) }
                Button("Remove from My Lists", systemImage: "trash", role: .destructive) {
                    onRemove(ranking)
                }
            }
            .labelStyle(.iconOnly)
            .tint(.primary)
        } else if !isMine {
            Menu("More", systemImage: "ellipsis") {
                if case .ranking(let ranking) = item.kind {
                    Button("Report Post", systemImage: "exclamationmark.bubble") {
                        onReport(.ranking(ranking.id))
                    }
                }
                Button("Report @\(item.user.handle)", systemImage: "flag") {
                    onReport(.user(item.user.id))
                }
                Button("Block @\(item.user.handle)", systemImage: "hand.raised", role: .destructive) {
                    onBlock()
                }
            }
            .labelStyle(.iconOnly)
            .tint(.primary)
        }
    }

    @ViewBuilder
    private var headline: some View {
        if case .imported(let count, _) = item.kind {
            Text("\(Text(who).bold()) imported \(Text("\(count) places").bold()) from Beli")
        } else if let restaurant = item.restaurant, let category = item.category {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(Text(who).bold()) \(item.verb) \(Text(restaurant.name).bold())")
                Text("\(Image(systemName: category.symbolName)) · \(restaurant.neighborhood)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var badge: some View {
        switch item.kind {
        case .ranking(let ranking):
            ScoreBadgeView(score: ranking.score, bucket: ranking.bucket)
        case .bookmark:
            Image(systemName: "bookmark.fill")
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 44, height: 44)
                .background(Color(.systemGray6), in: .circle)
        case .imported:
            EmptyView()
        }
    }

    @ViewBuilder
    private func details(of ranking: Ranking) -> some View {
        if !ranking.photos.isEmpty {
            PhotoStripView(photos: ranking.photos)
        }
        if !ranking.notes.isEmpty {
            Text("\(Text("Notes:").bold()) \(ranking.notes)")
        }
        if !ranking.dishes.isEmpty {
            Text("\(Text("Dishes:").bold()) \(ranking.dishes.joined(separator: ", "))")
        }
    }
}

#Preview {
    let context = AppContext()
    let items = context.feedItems(showing: Set(context.userStore.users.map(\.id)))
    List(items.prefix(8)) { item in
        FeedCellView(item: item, context: context, onOpenUser: {}, onRank: {})
    }
    .listStyle(.plain)
}
