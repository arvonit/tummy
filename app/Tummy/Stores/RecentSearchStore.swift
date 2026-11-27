//
//  RecentSearchStore.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import CoreLocation
import Foundation
import Observation

/// A place opened from search, saved with just enough to show it again and drop its pin
nonisolated struct RecentPlace: Hashable, Codable {
    let mapItemID: String
    let name: String
    let category: String
    let area: String
    let latitude: Double
    let longitude: Double
}

/// One row of Recents in the Places panel: something you searched for, or a place you opened
nonisolated enum RecentPlaceSearch: Hashable, Codable {
    case query(String)
    case place(RecentPlace)
}

/// Recent searches and hidden suggestions. They stay on this device, like Apple Maps, so the
/// backend never stores them.
protocol RecentSearchStore: AnyObject, Observable {
    /// Newest first, at most `RecentSearches.limit`
    var places: [RecentPlaceSearch] { get }
    /// People you opened from search, newest first, at most `RecentSearches.limit`
    var people: [User.ID] { get }
    /// People you dismissed from Suggested for You
    var hiddenSuggestions: Set<User.ID> { get }

    func add(_ search: RecentPlaceSearch)
    func remove(_ search: RecentPlaceSearch)
    func clearPlaces()
    func addPerson(_ id: User.ID)
    func clearPeople()
    func hide(_ id: User.ID)
    /// Signing out or deleting your account forgets everything
    func clearAll()
}

enum RecentSearches {
    static let limit = 10

    /// Moves `item` to the front, dropping an older copy and anything past the limit
    static func inserting<Item: Equatable>(_ item: Item, into items: [Item]) -> [Item] {
        Array(([item] + items.filter { $0 != item }).prefix(limit))
    }
}

/// Keeps each user's recents in `UserDefaults` under keys that include their ID
@Observable
class UserDefaultsRecentSearchStore: RecentSearchStore {
    private(set) var places: [RecentPlaceSearch] = []
    private(set) var people: [User.ID] = []
    private(set) var hiddenSuggestions: Set<User.ID> = []

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let keyPrefix: String

    init(userID: User.ID, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        keyPrefix = "recentSearches.\(userID.uuidString)"
        places = load([RecentPlaceSearch].self, key: "places") ?? []
        people = load([User.ID].self, key: "people") ?? []
        hiddenSuggestions = load(Set<User.ID>.self, key: "hidden") ?? []
    }

    func add(_ search: RecentPlaceSearch) {
        places = RecentSearches.inserting(search, into: places)
        save()
    }

    func remove(_ search: RecentPlaceSearch) {
        places.removeAll { $0 == search }
        save()
    }

    func clearPlaces() {
        places = []
        save()
    }

    func addPerson(_ id: User.ID) {
        people = RecentSearches.inserting(id, into: people)
        save()
    }

    func clearPeople() {
        people = []
        save()
    }

    func hide(_ id: User.ID) {
        hiddenSuggestions.insert(id)
        save()
    }

    func clearAll() {
        places = []
        people = []
        hiddenSuggestions = []
        save()
    }

    private func save() {
        store(places, key: "places")
        store(people, key: "people")
        store(hiddenSuggestions, key: "hidden")
    }

    private func store(_ value: some Encodable, key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: "\(keyPrefix).\(key)")
    }

    private func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: "\(keyPrefix).\(key)") else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

extension RecentPlace {

    init(_ place: Place) {
        mapItemID = place.id
        name = place.name
        category = place.category.rawValue
        area = place.city
        latitude = place.coordinate.latitude
        longitude = place.coordinate.longitude
    }

    /// The place to drop as a pin. A category Tummy no longer knows falls back to Restaurant.
    var place: Place {
        Place(
            Restaurant(
                id: UUID(),
                mapItemID: mapItemID,
                name: name,
                cuisine: nil,
                neighborhood: area,
                latitude: latitude,
                longitude: longitude
            ),
            category: PlaceCategory(rawValue: category) ?? .restaurant
        )
    }

}
