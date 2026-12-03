//
//  ModerationStore.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import Foundation
import Observation

/// Where reports go. The backend will keep them in a table for review.
protocol ModerationStore: AnyObject, Observable {
    var reports: [Report] { get }

    func report(_ target: ReportTarget, by userID: User.ID, reason: ReportReason) async throws
}

/// Keeps reports in memory until the backend exists
@Observable
class SampleModerationStore: ModerationStore {
    private(set) var reports: [Report]

    init(reports: [Report] = []) {
        self.reports = reports
    }

    func report(_ target: ReportTarget, by userID: User.ID, reason: ReportReason) async throws {
        reports.append(Report(reporterID: userID, target: target, reason: reason, createdAt: .now))
    }
}
