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
                onEditVisit: { [weak self] in
                    self?.presentEditVisit($0, of: $1, context: context)
                },
                onDeleteVisit: { [weak self] in
                    self?.confirmDeleteVisit($0, of: $1, context: context)
                },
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

    func presentRateFlow(for summary: PlaceSummary, context: AppContext) {
        presentRateFlow(RateFlowModel(summary: summary, context: context))
    }

    func presentEditVisit(_ visit: Visit, of ranking: ScoredRanking, context: AppContext) {
        presentRateFlow(RateFlowModel(editing: visit, of: ranking, context: context))
    }

    private func presentRateFlow(_ model: RateFlowModel) {
        let rateFlow = UIHostingController(rootView: RateFlowView(
            model: model,
            onClose: { [weak self] in self?.dismiss(animated: true) }
        ))
        present(rateFlow, animated: true)
    }

    /// Deleting your only visit to a place means removing the place from your lists, so that
    /// case asks about the ranking instead
    func confirmDeleteVisit(_ visit: Visit, of ranking: ScoredRanking, context: AppContext) {
        guard context.visits(of: ranking.id).count > 1 else {
            confirmRemoveRanking(
                ranking,
                context: context,
                message: "This is your only visit to \(ranking.restaurant.name). Deleting it "
                    + "removes the place from My Lists."
            )
            return
        }
        confirm(
            title: nil,
            message: "Delete this visit and its photos? This can't be undone.",
            action: "Delete Visit"
        ) {
            try await context.rankingStore.deleteVisit(visit.id)
        }
    }

    func confirmRemoveRanking(
        _ ranking: ScoredRanking,
        context: AppContext,
        message: String? = nil
    ) {
        let count = context.visits(of: ranking.id).count
        let visitsText = count == 1 ? "Its visit" : "Its \(count) visits"
        confirm(
            title: "Remove \(ranking.restaurant.name)?",
            message: message ?? "\(visitsText) and photos will be deleted. This can't be undone.",
            action: "Remove from My Lists"
        ) {
            try await context.rankingStore.delete(ranking.id)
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
