//
//  UIViewController+Navigation.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI
import UIKit

/// Screens and confirmations that every tab can reach, so the map, lists, and feed open them
/// the same way
extension UIViewController {

    func showPlace(_ place: Place, context: AppContext) {
        let placeView = UIHostingController(rootView: PlaceView(
            place: place,
            context: context,
            actions: PlaceView.Actions(
                onRank: { [weak self] in self?.presentRateFlow(for: $0, context: context) },
                onOpenUser: { [weak self] in self?.showProfile(of: $0, context: context) },
                onEdit: { [weak self] in self?.presentEdit($0, context: context) },
                onReport: { [weak self] in self?.presentReport($0, by: $1, context: context) },
                onRemoveRanking: { [weak self] in
                    self?.confirmRemoveRanking($0, context: context)
                }
            )
        ))
        placeView.navigationItem.largeTitleDisplayMode = .never
        navigationController?.pushViewController(placeView, animated: true)
    }

    func showProfile(of user: User, context: AppContext) {
        let profile = ProfileViewController(user: user, context: context)
        navigationController?.pushViewController(profile, animated: true)
    }

    /// Someone's Been or Want to Try lists
    func showLists(of user: User, mode: ListsFilter.Mode, context: AppContext) {
        let lists = ListsViewController(user: user, mode: mode, context: context)
        navigationController?.pushViewController(lists, animated: true)
    }

    func showPeople(
        title: String,
        context: AppContext,
        canRemoveFollowers: Bool = false,
        users: @escaping () -> [User]
    ) {
        let people = PeopleViewController(
            title: title,
            context: context,
            canRemoveFollowers: canRemoveFollowers,
            users: users
        )
        navigationController?.pushViewController(people, animated: true)
    }

    func presentEditProfile(context: AppContext) {
        let editProfile = UIHostingController(rootView: EditProfileView(
            context: context,
            onClose: { [weak self] in self?.dismiss(animated: true) }
        ))
        present(editProfile, animated: true)
    }

    func presentBeliImport(context: AppContext) {
        let beliImport = UIHostingController(rootView: BeliImportView(
            context: context,
            onClose: { [weak self] in self?.dismiss(animated: true) }
        ))
        present(beliImport, animated: true)
    }

    func presentRateFlow(for summary: PlaceSummary, context: AppContext) {
        presentRateFlow(RateFlowModel(summary: summary, context: context))
    }

    /// Edits your notes, dishes, and photos without re-ranking
    func presentEdit(_ ranking: ScoredRanking, context: AppContext) {
        presentRateFlow(RateFlowModel(editing: ranking, context: context))
    }

    private func presentRateFlow(_ model: RateFlowModel) {
        let rateFlow = UIHostingController(rootView: RateFlowView(
            model: model,
            onClose: { [weak self] in self?.dismiss(animated: true) }
        ))
        present(rateFlow, animated: true)
    }

    func confirmRemoveRanking(_ ranking: ScoredRanking, context: AppContext) {
        confirm(
            title: "Remove \(ranking.restaurant.name)?",
            message: "Its score, notes, and photos will be deleted. This can't be undone.",
            action: "Remove from My Lists"
        ) {
            try await context.rankingStore.delete(ranking.id)
        }
    }

    /// Asks why, files the report, then offers to block the person too
    func presentReport(_ target: ReportTarget, by user: User, context: AppContext) {
        let title = switch target {
        case .ranking: "Report This Post?"
        case .user: "Report @\(user.handle)?"
        }
        let reasons = UIAlertController(
            title: title,
            message: "Tell us what's wrong. \(user.name) won't know who reported them.",
            preferredStyle: .actionSheet
        )
        for reason in ReportReason.allCases {
            reasons.addAction(UIAlertAction(title: reason.title, style: .default) { [weak self] _ in
                Task {
                    await context.report(target, reason: reason)
                    self?.presentReportThanks(for: user, context: context)
                }
            })
        }
        reasons.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(reasons, animated: true)
    }

    private func presentReportThanks(for user: User, context: AppContext) {
        let thanks = UIAlertController(
            title: "Thanks for Reporting",
            message: "We'll take a look. You can also block @\(user.handle) so you no longer "
                + "see each other.",
            preferredStyle: .alert
        )
        if !context.userStore.blockedByMe.contains(user.id) {
            thanks.addAction(UIAlertAction(title: "Block @\(user.handle)", style: .destructive) {
                _ in
                Task { try? await context.userStore.block(user.id) }
            })
        }
        thanks.addAction(UIAlertAction(title: "Done", style: .cancel))
        present(thanks, animated: true)
    }

    func confirmBlock(_ user: User, context: AppContext) {
        confirm(
            title: "Block @\(user.handle)?",
            message: "You'll stop following each other and won't see each other's places. "
                + "They won't be told.",
            action: "Block"
        ) {
            try await context.userStore.block(user.id)
        }
    }

    /// An action sheet with one destructive button and Cancel
    func confirm(
        title: String?,
        message: String,
        action: String,
        perform: @escaping () async throws -> Void
    ) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: action, style: .destructive) { _ in
            Task {
                do {
                    try await perform()
                } catch {
                    print("Failed to \(action.lowercased()): \(error)")
                }
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

}
