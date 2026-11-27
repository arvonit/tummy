//
//  PlacesMapViewController.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import MapKit
import UIKit

/// The Places map in the Add tab: an `MKMapView` with reusable pins that merge into count
/// bubbles when they overlap. It replaces the SwiftUI `SearchMapView`.
class PlacesMapViewController: UIViewController, MKMapViewDelegate {

    let model: AddSearchModel
    var context: AppContext { model.context }

    let mapView = MKMapView()
    let controls = UIStackView()
    let locationButton = MKUserTrackingButton()
    let compassButton = MKCompassButton()
    let locationOffButton = UIButton(configuration: .glass())
    var annotationsByID: [Place.ID: PlaceAnnotation] = [:]
    var hasCenteredOnYou = false

    init(model: AddSearchModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configViewController()
        configMapView()
        configControls()

        context.locationManager.requestWhenInUseAuthorization()
        updateLocationAccess()
        // Setting the first region doesn't count as a region change, so load the first places
        Task { await model.loadNearbyPlaces() }
    }

    override func updateProperties() {
        super.updateProperties()
        applyPins(model.pins)
        applySelection(model.selectedID)
        if let request = model.cameraRequest {
            move(to: request)
            model.cameraRequest = nil
        }
    }

    func configViewController() {
        // Answering the permission prompt or coming back from Settings makes the app active
        NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateLocationAccess() }
        }
    }

    func configMapView() {
        mapView.delegate = self
        // Our pins replace Apple's own place labels
        mapView.pointOfInterestFilter = .excludingAll
        mapView.showsUserLocation = true
        mapView.showsCompass = false
        mapView.setRegion(model.region, animated: false)
        mapView.register(
            PlacePinAnnotationView.self,
            forAnnotationViewWithReuseIdentifier: PlacePinAnnotationView.reuseIdentifier
        )
        mapView.register(
            PlaceClusterAnnotationView.self,
            forAnnotationViewWithReuseIdentifier: PlaceClusterAnnotationView.reuseIdentifier
        )
        mapView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mapView)

        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: view.topAnchor),
            mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    /// The location and compass buttons sit just below the Places / People switch on the right
    func configControls() {
        locationButton.mapView = mapView
        compassButton.mapView = mapView
        compassButton.compassVisibility = .adaptive

        var configuration = locationOffButton.configuration
        configuration?.title = "Location Off"
        configuration?.image = UIImage(systemName: "location.slash")
        configuration?.imagePadding = 6
        configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer {
            var attributes = $0
            attributes.font = UIFont.preferredFont(forTextStyle: .subheadline).bold()
            return attributes
        }
        locationOffButton.configuration = configuration
        locationOffButton.accessibilityHint = "Opens Settings to turn on location for Tummy"
        locationOffButton.addAction(UIAction { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }, for: .primaryActionTriggered)

        controls.axis = .vertical
        controls.alignment = .trailing
        controls.spacing = 8
        controls.addArrangedSubview(locationButton)
        controls.addArrangedSubview(locationOffButton)
        controls.addArrangedSubview(compassButton)
        controls.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controls)

        NSLayoutConstraint.activate([
            controls.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 56
            ),
            controls.trailingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.trailingAnchor,
                constant: -16
            ),
        ])
    }

    /// Notes whether location is off, and the first time it's on, starts on your neighborhood.
    /// The system's user-location camera zooms out too far for Apple to return nearby places.
    func updateLocationAccess() {
        let status = context.locationManager.authorizationStatus
        let isLocationOff = status == .denied || status == .restricted
        locationButton.isHidden = isLocationOff
        locationOffButton.isHidden = !isLocationOff

        guard !hasCenteredOnYou, let location = context.locationManager.location else { return }
        hasCenteredOnYou = true
        mapView.setRegion(.neighborhood(around: location.coordinate), animated: false)
    }

    /// Adds and removes only the pins that changed, so the map doesn't rebuild every pin
    func applyPins(_ summaries: [PlaceSummary]) {
        var removed: [PlaceAnnotation] = []
        var added: [PlaceAnnotation] = []
        var newByID: [Place.ID: PlaceAnnotation] = [:]

        for summary in summaries {
            let annotation = PlaceAnnotation(summary: summary)
            if let existing = annotationsByID[summary.id], existing.look == annotation.look {
                newByID[summary.id] = existing
            } else {
                newByID[summary.id] = annotation
                added.append(annotation)
                if let existing = annotationsByID[summary.id] { removed.append(existing) }
            }
        }
        removed += annotationsByID.filter { newByID[$0.key] == nil }.map(\.value)

        annotationsByID = newByID
        mapView.removeAnnotations(removed)
        mapView.addAnnotations(added)
    }

    func applySelection(_ id: Place.ID?) {
        let selected = mapView.selectedAnnotations.first as? PlaceAnnotation
        guard selected?.summary.id != id else { return }
        if let id, let annotation = annotationsByID[id] {
            mapView.selectAnnotation(annotation, animated: true)
        } else if let selected {
            mapView.deselectAnnotation(selected, animated: true)
        }
    }

    func move(to request: AddSearchModel.CameraRequest) {
        switch request {
        case .center(let coordinate):
            mapView.setRegion(.neighborhood(around: coordinate), animated: true)
        case .fit(let places):
            // Fit the map to the places, with some room around the edges
            let bounds = places.reduce(MKMapRect.null) { bounds, place in
                bounds.union(MKMapRect(origin: MKMapPoint(place.coordinate), size: MKMapSize()))
            }
            let margin = max(bounds.width, bounds.height) * 0.2 + 500
            mapView.setVisibleMapRect(bounds.insetBy(dx: -margin, dy: -margin), animated: true)
        }
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        switch annotation {
        case is PlaceAnnotation:
            mapView.dequeueReusableAnnotationView(
                withIdentifier: PlacePinAnnotationView.reuseIdentifier,
                for: annotation
            )
        case is MKClusterAnnotation:
            mapView.dequeueReusableAnnotationView(
                withIdentifier: PlaceClusterAnnotationView.reuseIdentifier,
                for: annotation
            )
        default:
            nil
        }
    }

    func mapView(_ mapView: MKMapView, didSelect annotation: MKAnnotation) {
        if let cluster = annotation as? MKClusterAnnotation {
            // A count bubble zooms in until its places spread out
            mapView.deselectAnnotation(cluster, animated: false)
            mapView.showAnnotations(cluster.memberAnnotations, animated: true)
        } else if let place = annotation as? PlaceAnnotation {
            model.selectedID = place.summary.id
        }
    }

    func mapView(_ mapView: MKMapView, didDeselect annotation: MKAnnotation) {
        if let place = annotation as? PlaceAnnotation, model.selectedID == place.summary.id {
            model.selectedID = nil
        }
    }

    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        model.region = mapView.region
        Task { await model.loadNearbyPlaces() }
    }

}
