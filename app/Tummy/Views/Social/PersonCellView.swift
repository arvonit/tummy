//
//  PersonCellView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// A person in search results and follower lists: avatar, name, @handle, and Follow
struct PersonCellView: View {
    let user: User
    let context: AppContext

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(user: user, diameter: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(user.name)
                    .font(.body.bold())
                HStack(spacing: 4) {
                    Text("@\(user.handle)")
                    if user.isPrivate {
                        Image(systemName: "lock.fill")
                            .imageScale(.small)
                            .accessibilityLabel("Private")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            FollowButton(user: user, context: context)
        }
    }
}

#Preview {
    let context = AppContext()
    List(context.userStore.users) { PersonCellView(user: $0, context: context) }
        .listStyle(.plain)
}
