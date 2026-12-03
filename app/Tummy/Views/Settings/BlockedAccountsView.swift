//
//  BlockedAccountsView.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import SwiftUI

/// People you blocked, each with Unblock. Unblocking doesn't restore follows.
struct BlockedAccountsView: View {
    let context: AppContext

    var body: some View {
        let blocked = context.userStore.blockedByMe.compactMap(context.userStore.user)
        List(blocked) { user in
            PersonCellView(user: user, context: context)
        }
        .overlay {
            if blocked.isEmpty {
                ContentUnavailableView(
                    "No Blocked Accounts",
                    systemImage: "hand.raised",
                    description: Text("People you block can't see your places, and you won't "
                        + "see theirs.")
                )
            }
        }
        .navigationTitle("Blocked Accounts")
    }
}

#Preview {
    NavigationStack {
        BlockedAccountsView(context: AppContext())
    }
}
