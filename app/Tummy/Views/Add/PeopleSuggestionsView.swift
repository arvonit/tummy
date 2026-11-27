//
//  PeopleSuggestionsView.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import SwiftUI

/// People mode before you type: Suggested for You cards, then Recent people, sitting just above
/// the search field
struct PeopleSuggestionsView: View {
    let context: AppContext
    let onOpenUser: (User) -> Void

    private var recents: RecentSearchStore { context.recentSearchStore }
    private var recentPeople: [User] { recents.people.compactMap(context.userStore.user) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Spacer(minLength: 0)

            let suggestions = context.suggestedPeople()
            if !suggestions.isEmpty {
                Text("Suggested for You")
                    .font(.headline)
                    .padding(.horizontal)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(suggestions) { suggestion in
                            SuggestedPersonCardView(
                                suggestion: suggestion,
                                context: context,
                                onOpen: { onOpenUser(suggestion.user) },
                                onHide: {
                                    withAnimation { recents.hide(suggestion.user.id) }
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 4)
                }
            }

            if !recentPeople.isEmpty {
                HStack {
                    Text("Recent")
                        .font(.headline)
                    Spacer()
                    Button("Clear") { recents.clearPeople() }
                        .font(.subheadline)
                }
                .padding(.horizontal)
                VStack(spacing: 12) {
                    ForEach(recentPeople) { user in
                        PersonCellView(user: user, context: context)
                            .contentShape(.rect)
                            .onTapGesture { onOpenUser(user) }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.bottom, 12)
    }
}

/// A card in Suggested for You: avatar, name, @handle, why, Follow, and × to hide
struct SuggestedPersonCardView: View {
    let suggestion: PersonSuggestion
    let context: AppContext
    let onOpen: () -> Void
    let onHide: () -> Void

    private var user: User { suggestion.user }

    var body: some View {
        VStack(spacing: 6) {
            AvatarView(user: user, diameter: 64)
                .padding(.top, 8)
            Text(user.name)
                .font(.subheadline.bold())
                .lineLimit(1)
            Text("@\(user.handle)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(suggestion.reason)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
            FollowButton(user: user, context: context)
        }
        .padding(12)
        .frame(width: 160)
        .contentShape(.rect)
        .onTapGesture(perform: onOpen)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
        .overlay(alignment: .topTrailing) {
            Button("Hide \(user.name)", systemImage: "xmark", action: onHide)
                .labelStyle(.iconOnly)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(10)
        }
    }
}

#Preview {
    PeopleSuggestionsView(context: AppContext(), onOpenUser: { _ in })
}
