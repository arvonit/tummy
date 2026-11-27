//
//  BookmarkButton.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// Saves a place to Want to Try. Hidden once you've ranked the place, since you've been.
struct BookmarkButton: View {
    let place: Place
    let context: AppContext

    var body: some View {
        // Read through the context so the icon updates when the bookmark changes
        let summary = context.summary(for: place)
        if !summary.isRanked {
            Button(
                summary.isBookmarked ? "Remove from Want to Try" : "Want to Try",
                systemImage: summary.isBookmarked ? "bookmark.fill" : "bookmark"
            ) {
                Task { await context.toggleBookmark(summary) }
            }
            .labelStyle(.iconOnly)
            .tint(.primary)
            .contentTransition(.symbolEffect(.replace))
        }
    }
}

#Preview {
    // Places you've bookmarked but not ranked, since ranked places hide the button
    let places = SampleData.bookmarks.map { Place($0.restaurant, category: $0.category) }
    HStack(spacing: 24) {
        ForEach(places.prefix(2)) { BookmarkButton(place: $0, context: AppContext()) }
    }
    .font(.largeTitle)
}
