//
//  User.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation

nonisolated struct User: Identifiable, Hashable {
    let id: UUID
    var name: String
    var handle: String
    let memberSince: Date
    /// Only approved followers see a private account's places and activity
    var isPrivate = false
    /// A square JPEG, or nil to show initials
    var photo: Data?

    /// "Maya Chen" → "MC"
    var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
    }

    /// 3–20 letters, numbers, underscores, or periods
    static func isValidHandle(_ handle: String) -> Bool {
        handle.wholeMatch(of: /[A-Za-z0-9_.]{3,20}/) != nil
    }
}

nonisolated enum FollowStatus: String, Decodable {
    /// Waiting for a private account to approve
    case pending
    case accepted
}

/// One-way: once accepted, `followerID` sees `followeeID`'s activity
nonisolated struct Follow: Hashable {
    let followerID: User.ID
    let followeeID: User.ID
    var status: FollowStatus
    let createdAt: Date
    var acceptedAt: Date?
}

/// Hides two people from each other everywhere. The blocked person isn't told.
nonisolated struct Block: Hashable {
    let blockerID: User.ID
    let blockedID: User.ID
    let createdAt: Date
}
