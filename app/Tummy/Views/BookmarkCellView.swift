//
//  BookmarkCellView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// A row in Want to Try: the place, when it was saved, and the community score
struct BookmarkCellView: View {
    let bookmark: Bookmark

    private var score: Double { SampleData.communityScore(for: bookmark.restaurant.mapItemID) }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: bookmark.category.symbolName)
                .foregroundStyle(.secondary)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(bookmark.restaurant.name)
                    .font(.body.bold())
                Text(bookmark.restaurant.details)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Saved \(bookmark.createdAt.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            ScoreBadgeView(score: score, bucket: ScoreCurve.bucket(for: score))
        }
    }
}

#Preview {
    List(SampleData.bookmarks) { BookmarkCellView(bookmark: $0) }
        .listStyle(.plain)
}
