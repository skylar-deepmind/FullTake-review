import SwiftUI

struct CatArt: View {
    let fullness: Fullness

    var body: some View {
        Image(decorative: asset)
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }

    private var asset: String {
        switch fullness {
        case .stillHungry: "CatStillHungry"
        case .justRight: "CatJustRight"
        case .tooFull: "CatTooFull"
        }
    }
}
