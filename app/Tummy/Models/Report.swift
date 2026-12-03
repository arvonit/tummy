//
//  Report.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import Foundation

/// What a report is about: someone's ranking (its notes and photos) or their profile
nonisolated enum ReportTarget: Hashable {
    case ranking(Ranking.ID)
    case user(User.ID)
}

nonisolated enum ReportReason: String, CaseIterable, Hashable {
    case spam
    case inappropriatePhotos
    case harassment
    case other

    var title: String {
        switch self {
        case .spam: "Spam"
        case .inappropriatePhotos: "Inappropriate Photos"
        case .harassment: "Harassment"
        case .other: "Something Else"
        }
    }
}

nonisolated struct Report: Hashable {
    let reporterID: User.ID
    let target: ReportTarget
    let reason: ReportReason
    let createdAt: Date
}
