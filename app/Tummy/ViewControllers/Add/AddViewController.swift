//
//  AddViewController.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import SwiftUI
import UIKit

/// The + tab: a Places map and a People search, sharing the system search field that replaces
/// the tab bar
class AddViewController: UIViewController {

    let model: AddSearchModel
    var context: AppContext { model.context }

    let searchController = UISearchController(searchResultsController: nil)
    let modeControl = UISegmentedControl(items: ["Places", "People"])
    let modeBackground = UIVisualEffectView(effect: UIGlassEffect())
    var placesMap: PlacesMapViewController!
    var peopleSearch: PeopleSearchViewController!
    var placesOverlay: UIHostingController<PlacesOverlayView>!

    /// Selecting the tab focuses the field on its own. Turning down that first request keeps
    /// the keyboard down, so the map shows first and a tap on the field starts typing.
    var skipsNextEditing = false
    /// The field's text is cleared as search closes, which shouldn't clear the results
    var isDismissingSearch = false

    init(context: AppContext = AppContext()) {
        model = AddSearchModel(context: context)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configViewController()
        configSearchController()
        configModeControl()
        configPlacesOverlay()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        skipsNextEditing = true
        // The map fills the screen, so the bar only shows on screens pushed from here
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
        // Leaving the tab mid-edit doesn't always end editing, so the panel would stay tall
        model.isEditing = false
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The tall panel fills the room between the mode switch and the search field
        let top = modeBackground.frame.maxY + 12
        let maxHeight = max(placesOverlay.view.frame.maxY - top, 200)
        if abs(model.panelMaxHeight - maxHeight) > 1 {
            model.panelMaxHeight = maxHeight
        }
    }

    override func updateProperties() {
        super.updateProperties()
        let isPlaces = model.mode == .places
        modeControl.selectedSegmentIndex = model.mode.rawValue
        placesMap.view.isHidden = !isPlaces
        placesOverlay.view.isHidden = !isPlaces
        peopleSearch.view.isHidden = isPlaces
        searchController.searchBar.placeholder = isPlaces ? "Search places" : "Search people"

        let searchBar = searchController.searchBar
        if searchBar.text != model.query {
            searchBar.text = model.query
        }
        // Picking a place or running a search puts the keyboard away so the map shows
        let isShowingResults = model.results != nil && model.trimmedQuery == model.submittedQuery
        if isPlaces && (model.selectedID != nil || isShowingResults) {
            searchBar.searchTextField.resignFirstResponder()
        }
    }

    func configViewController() {
        view.backgroundColor = .systemBackground

        placesMap = PlacesMapViewController(model: model)
        peopleSearch = PeopleSearchViewController(model: model)
        for child in [placesMap!, peopleSearch!] as [UIViewController] {
            child.view.translatesAutoresizingMaskIntoConstraints = false
            addChild(child)
            view.addSubview(child.view)
            child.didMove(toParent: self)

            NSLayoutConstraint.activate([
                child.view.topAnchor.constraint(equalTo: view.topAnchor),
                child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            ])
        }
    }

    func configSearchController() {
        searchController.searchResultsUpdater = self
        searchController.delegate = self
        searchController.searchBar.delegate = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.autocorrectionType = .no
        navigationItem.searchController = searchController
    }

    /// A glass Places / People switch floating at the top center
    func configModeControl() {
        modeControl.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            model.mode = AddSearchModel.Mode(rawValue: modeControl.selectedSegmentIndex) ?? .places
        }, for: .valueChanged)
        modeControl.translatesAutoresizingMaskIntoConstraints = false

        modeBackground.cornerConfiguration = .capsule()
        modeBackground.clipsToBounds = true
        modeBackground.translatesAutoresizingMaskIntoConstraints = false
        modeBackground.contentView.addSubview(modeControl)
        view.addSubview(modeBackground)

        NSLayoutConstraint.activate([
            modeBackground.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 4
            ),
            modeBackground.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            modeControl.topAnchor.constraint(
                equalTo: modeBackground.contentView.topAnchor,
                constant: 4
            ),
            modeControl.bottomAnchor.constraint(
                equalTo: modeBackground.contentView.bottomAnchor,
                constant: -4
            ),
            modeControl.leadingAnchor.constraint(
                equalTo: modeBackground.contentView.leadingAnchor,
                constant: 4
            ),
            modeControl.trailingAnchor.constraint(
                equalTo: modeBackground.contentView.trailingAnchor,
                constant: -4
            ),
            modeControl.widthAnchor.constraint(equalToConstant: 200),
        ])
    }

    /// The panel or card, sized to its content and sitting just above the search field. With
    /// the keyboard up, the field floats above the keyboard, so the panel moves up with it.
    func configPlacesOverlay() {
        placesOverlay = UIHostingController(rootView: PlacesOverlayView(
            model: model,
            onOpen: { [weak self] in
                guard let self else { return }
                showPlace($0.place, context: context)
            },
            onRank: { [weak self] in
                guard let self else { return }
                presentRateFlow(for: $0, context: context)
            }
        ))
        placesOverlay.sizingOptions = .intrinsicContentSize
        placesOverlay.view.backgroundColor = .clear
        placesOverlay.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(placesOverlay)
        view.addSubview(placesOverlay.view)
        placesOverlay.didMove(toParent: self)

        view.keyboardLayoutGuide.usesBottomSafeArea = false
        let restingBottom = placesOverlay.view.bottomAnchor.constraint(
            equalTo: view.safeAreaLayoutGuide.bottomAnchor,
            constant: -8
        )
        restingBottom.priority = .defaultHigh

        NSLayoutConstraint.activate([
            restingBottom,
            placesOverlay.view.bottomAnchor.constraint(
                lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -8
            ),
            // The field is about 58 points tall and floats just above the keyboard
            placesOverlay.view.bottomAnchor.constraint(
                lessThanOrEqualTo: view.keyboardLayoutGuide.topAnchor,
                constant: -66
            ),
            placesOverlay.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            placesOverlay.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

}

extension AddViewController: UISearchResultsUpdating {

    func updateSearchResults(for searchController: UISearchController) {
        guard !isDismissingSearch else { return }
        let text = searchController.searchBar.text ?? ""
        guard text != model.query else { return }
        // Clearing the field while typing clears the last search, like Apple Maps
        if text.isEmpty && model.results != nil {
            model.clearResults()
        }
        model.query = text
    }

}

extension AddViewController: UISearchControllerDelegate {

    func willDismissSearchController(_ searchController: UISearchController) {
        isDismissingSearch = true
    }

    func didDismissSearchController(_ searchController: UISearchController) {
        isDismissingSearch = false
        // Put the last search back, so the field matches the pins
        model.query = model.submittedQuery ?? ""
        searchController.searchBar.text = model.query
    }

}

extension AddViewController: UISearchBarDelegate {

    func searchBarShouldBeginEditing(_ searchBar: UISearchBar) -> Bool {
        if skipsNextEditing {
            skipsNextEditing = false
            return false
        }
        return true
    }

    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        model.isEditing = true
        model.selectedID = nil
    }

    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        model.isEditing = false
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.searchTextField.resignFirstResponder()
        guard model.mode == .places else { return }
        Task { await model.searchNearby(model.query) }
    }

}

#Preview {
    UINavigationController(rootViewController: AddViewController())
}
