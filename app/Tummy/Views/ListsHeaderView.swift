//
//  ListsHeaderView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// What a Lists screen shows. It's observable, so the screen redraws when the header or the
/// Profile tab changes it.
@Observable
class ListsFilter {

    enum Mode: String, CaseIterable {
        case been = "Been"
        case wantToTry = "Want to Try"
    }

    var mode: Mode
    /// nil shows every category
    var category: PlaceCategory?

    init(mode: Mode = .been) {
        self.mode = mode
    }

}

/// Been / Want to Try, then the category chips
struct ListsHeaderView: View {
    @Bindable var filter: ListsFilter

    var body: some View {
        VStack(spacing: 0) {
            Picker("List", selection: $filter.mode) {
                ForEach(ListsFilter.Mode.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.top, 4)

            CategoryChipsView(selectedCategory: $filter.category)
        }
    }
}

#Preview {
    ListsHeaderView(filter: ListsFilter())
}
