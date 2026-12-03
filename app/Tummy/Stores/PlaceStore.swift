//
//  PlaceStore.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import MapKit

/// Where screens get places on the map from
protocol PlaceStore {
    /// Food places inside `region`, for browsing the map
    func places(in region: MKCoordinateRegion) async throws -> [Place]
    /// Places of one category inside `region`, for the Add tab's category chips
    func places(in region: MKCoordinateRegion, category: PlaceCategory) async throws -> [Place]
    func search(_ query: String, in region: MKCoordinateRegion) async throws -> [Place]
    /// Apple's full details for a place, such as its phone number and website
    func mapItem(for id: Place.ID) async throws -> MKMapItem
    /// Where a street address is, or nil if Apple can't find it
    func coordinate(of address: String) async throws -> CLLocationCoordinate2D?
}

/// Gets places straight from Apple Maps
class MapKitPlaceStore: PlaceStore {

    func places(in region: MKCoordinateRegion) async throws -> [Place] {
        let request = MKLocalPointsOfInterestRequest(coordinateRegion: region)
        request.pointOfInterestFilter = PlaceCategory.mapFilter
        return try await MKLocalSearch(request: request).start().mapItems.compactMap { Place($0) }
    }

    /// A text search for "Bars" can return places hours away, so categories Apple knows are
    /// looked up by category. Dessert isn't one, so it's still a text search.
    func places(in region: MKCoordinateRegion, category: PlaceCategory) async throws -> [Place] {
        guard !category.mapCategories.isEmpty else {
            return try await search(category.singularTitle, in: region)
        }
        let request = MKLocalPointsOfInterestRequest(coordinateRegion: region)
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: category.mapCategories)
        return try await MKLocalSearch(request: request).start().mapItems.compactMap { Place($0) }
    }

    func search(_ query: String, in region: MKCoordinateRegion) async throws -> [Place] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = region
        request.resultTypes = .pointOfInterest
        request.pointOfInterestFilter = PlaceCategory.mapFilter
        return try await MKLocalSearch(request: request).start().mapItems.compactMap { Place($0) }
    }

    func mapItem(for id: Place.ID) async throws -> MKMapItem {
        guard let identifier = MKMapItem.Identifier(rawValue: id) else {
            throw MKError(.placemarkNotFound)
        }
        return try await MKMapItemRequest(mapItemIdentifier: identifier).mapItem
    }

    func coordinate(of address: String) async throws -> CLLocationCoordinate2D? {
        guard let request = MKGeocodingRequest(addressString: address) else { return nil }
        return try await request.mapItems.first?.location.coordinate
    }

}
