//
//  FeedCellView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// One visit or bookmark in the Feed or a Profile's Activity: who went where (or wants to), the
/// score, and what they said
struct FeedCellView: View {
    let item: FeedItem
    let context: AppContext
    let onOpenUser: () -> Void
    let onRank: () -> Void
    /// Only called for your own visits
    var onEdit: (Visit, ScoredRanking) -> Void = { _, _ in }
    var onDelete: (Visit, ScoredRanking) -> Void = { _, _ in }

    private var restaurant: Restaurant { item.restaurant }
    private var place: Place { Place(restaurant, category: item.category) }
    private var isMine: Bool { item.user.id == context.currentUserID }
    private var symbolName: String { item.category.symbolName }
    /// "You" on your own items, like Beli
    private var who: String { isMine ? "You" : item.user.name }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Button(action: onOpenUser) {
                    AvatarView(user: item.user)
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Text(who).bold()) \(item.verb) \(Text(restaurant.name).bold())")
                    Text("\(Image(systemName: symbolName)) · \(restaurant.neighborhood)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                badge
            }

            if case .visit(_, let visit, _) = item.kind {
                details(of: visit)
            }

            HStack(spacing: 20) {
                Text(dayText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
                if case .visit(let ranking, let visit, _) = item.kind, isMine {
                    Menu("More", systemImage: "ellipsis") {
                        Button("Edit Visit", systemImage: "pencil") { onEdit(visit, ranking) }
                        Button("Delete Visit", systemImage: "trash", role: .destructive) {
                            onDelete(visit, ranking)
                        }
                    }
                    .labelStyle(.iconOnly)
                    .tint(.primary)
                }
                BookmarkButton(place: place, context: context)
                Button("Rank", systemImage: "plus.circle", action: onRank)
                    .labelStyle(.iconOnly)
                    .tint(.primary)
            }
            .font(.title2)
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var badge: some View {
        switch item.kind {
        case .visit(let ranking, _, _):
            ScoreBadgeView(score: ranking.score, bucket: ranking.bucket)
        case .bookmark:
            Image(systemName: "bookmark.fill")
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 44, height: 44)
                .background(Color(.systemGray6), in: .circle)
        }
    }

    @ViewBuilder
    private func details(of visit: Visit) -> some View {
        if !visit.photos.isEmpty {
            PhotoStripView(photos: visit.photos)
        }
        if !visit.notes.isEmpty {
            Text("\(Text("Notes:").bold()) \(visit.notes)")
        }
        if !visit.dishes.isEmpty {
            Text("\(Text("Dishes:").bold()) \(visit.dishes.joined(separator: ", "))")
        }
    }

    private var dayText: String {
        switch item.kind {
        case .visit(_, let visit, _): visit.dayText
        case .bookmark(let bookmark): Visit.relativeDay(bookmark.createdAt)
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
