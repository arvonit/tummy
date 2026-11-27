//
//  RecentSearchStoreTests.swift
//  TummyTests
//
//  Created by Arvind on 11/27/26.
//

import Foundation
import Testing
@testable import Tummy

@MainActor
struct RecentSearchStoreTests {

    let userID = UUID()
    let defaults: UserDefaults

    init() {
        // A fresh suite per test, so nothing leaks into the app's own defaults
        let suiteName = "RecentSearchStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    private func makeStore(userID: UUID? = nil) -> UserDefaultsRecentSearchStore {
        UserDefaultsRecentSearchStore(userID: userID ?? self.userID, defaults: defaults)
    }

    @Test func newestFirstAndDeduplicated() {
        let store = makeStore()
        store.add(.query("pizza"))
        store.add(.query("tacos"))
        store.add(.query("pizza"))
        #expect(store.places == [.query("pizza"), .query("tacos")])
    }

    @Test func keepsOnlyTheLastTen() {
        let store = makeStore()
        for index in 0..<12 {
            store.add(.query("query \(index)"))
        }
        #expect(store.places.count == RecentSearches.limit)
        #expect(store.places.first == .query("query 11"))
        #expect(!store.places.contains(.query("query 0")))
    }

    @Test func removeAndClear() {
        let store = makeStore()
        store.add(.query("pizza"))
        store.add(.query("tacos"))
        store.remove(.query("pizza"))
        #expect(store.places == [.query("tacos")])

        store.clearPlaces()
        #expect(store.places.isEmpty)
    }

    @Test func peopleAndHiddenSuggestions() {
        let store = makeStore()
        let maya = UUID()
        let sam = UUID()
        store.addPerson(maya)
        store.addPerson(sam)
        store.addPerson(maya)
        store.hide(sam)
        #expect(store.people == [maya, sam])
        #expect(store.hiddenSuggestions == [sam])

        store.clearPeople()
        #expect(store.people.isEmpty)
        #expect(store.hiddenSuggestions == [sam])
    }

    @Test func savedPerUserAndAcrossLaunches() {
        let place = RecentPlace(
            mapItemID: "joes",
            name: "Joe's Pizza",
            category: "restaurant",
            area: "Greenwich Village",
            latitude: 40.73,
            longitude: -74
        )
        let store = makeStore()
        store.add(.place(place))
        store.hide(userID)

        let reopened = makeStore()
        #expect(reopened.places == [.place(place)])
        #expect(reopened.hiddenSuggestions == [userID])
        #expect(makeStore(userID: UUID()).places.isEmpty)
    }

    @Test func clearAllForgetsEverything() {
        let store = makeStore()
        store.add(.query("pizza"))
        store.addPerson(UUID())
        store.hide(UUID())
        store.clearAll()

        let reopened = makeStore()
        #expect(reopened.places.isEmpty)
        #expect(reopened.people.isEmpty)
        #expect(reopened.hiddenSuggestions.isEmpty)
    }

}
