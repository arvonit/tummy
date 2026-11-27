//
//  SearchBarView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// The capsule pinned to the bottom of the map. Tapping it opens the search sheet. After a
/// search, it shows the query with buttons to list the results or clear them.
struct SearchBarView: View {
    let query: String
    let hasResults: Bool
    let onOpen: () -> Void
    let onShowList: () -> Void
    let onClear: () -> Void

    var body: some View {
        HStack {
            Button(action: onOpen) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    Text(query.isEmpty ? "Search places and people" : query)
                        .foregroundStyle(query.isEmpty ? .secondary : .primary)
                        .lineLimit(1)
                    Spacer()
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            if hasResults {
                Button("List", systemImage: "list.bullet", action: onShowList)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.primary)
            }
            if !query.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill", action: onClear)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 52)
        .glassEffect(.regular.interactive(), in: .capsule)
    }
}

#Preview {
    VStack(spacing: 20) {
        SearchBarView(query: "", hasResults: false, onOpen: {}, onShowList: {}, onClear: {})
        SearchBarView(query: "pizza", hasResults: true, onOpen: {}, onShowList: {}, onClear: {})
    }
    .padding()
    .background(.green.opacity(0.3))
}
