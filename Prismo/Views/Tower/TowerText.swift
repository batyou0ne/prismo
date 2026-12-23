import SwiftUI
import PrismoEngine

/// All words of the Broken Prism Tower in one place, ready for localization.
enum TowerText {
    static let title = "Broken Prism Tower"

    static let story = """
    A glass tower rises through the clouds. The Great Prism at its top once spread light across the world. \
    Now it lies in pieces across twelve floors, and a Warden keeps each act. \
    You are the Light Cartographer. Climb.
    """

    static let merchant = "Vitra the glass merchant holds out three lenses. Take one."

    static func actName(_ act: Int) -> String {
        switch act {
        case 1: "Glass Steps"
        case 2: "Violet Gallery"
        default: "Reverse Light"
        }
    }

    static func floorTitle(_ floor: TowerFloor) -> String {
        if let warden = floor.warden { return wardenName(warden) }
        return "Floor \(floor.number)"
    }

    static func goal(_ floor: TowerFloor, limit: Int? = nil) -> String {
        "Score \(floor.targetScore) in \(limit ?? floor.pieceLimit) pieces"
    }

    static func wardenName(_ warden: Warden) -> String {
        switch warden {
        case .columnWarden: "The Column Warden"
        case .heavyViolet: "Heavy Violet"
        case .reverseTide: "Reverse Tide"
        }
    }

    static func wardenRule(_ warden: Warden) -> String {
        switch warden {
        case .columnWarden: "Rows don't clear here. Only columns count."
        case .heavyViolet: "Every tray brings a heavy violet piece, and violet lines are never Harmony."
        case .reverseTide: "Your tray turns after every move, and Keep is sealed."
        }
    }

    /// Journal pages, one for each Warden beaten.
    static let journal: [String] = [
        "I beat the first Warden. Between its columns lay a note in handwriting much like my own: \u{201C}This time, don't touch the Prism.\u{201D}",
        "Heavy Violet knew my name. It said the Prism never fell. Someone carried it to the edge of the tower and let go.",
        "At the top the Warden turned, and the face was mine. No stranger broke the Prism. Tonight I put the pieces back, and the light comes home.",
    ]

    static func lensName(_ lens: Lens) -> String {
        switch lens {
        case .spark: "Spark"
        case .amber: "Amber Lens"
        case .patience: "Patience Stone"
        case .twinLight: "Twin Light"
        case .deepBreath: "Deep Breath"
        case .sandGrain: "Sand Grain"
        case .quickPrism: "Quick Prism"
        case .lightSeed: "Light Seed"
        case .mirror: "Mirror Lens"
        case .prismHeart: "Prism Heart"
        case .rainbow: "Rainbow"
        case .wildfire: "Wildfire"
        case .crystal: "Crystal Clear"
        case .heavyHand: "Heavy Hand"
        case .goldenRatio: "Golden Ratio"
        case .glassShield: "Glass Shield"
        }
    }

    static func lensBlurb(_ lens: Lens) -> String {
        switch lens {
        case .spark: "+25 points for every line you clear."
        case .amber: "+40 for every cleared line with an amber gem in it."
        case .patience: "Your streak survives 5 moves without a clear, not 3."
        case .twinLight: "Clear 2 or more lines at once for ×1.3 clear points."
        case .deepBreath: "+3 pieces on every floor."
        case .sandGrain: "Every tray brings a single-cell piece."
        case .quickPrism: "The Prism meter charges 50% faster."
        case .lightSeed: "Every floor starts with the Prism meter half full."
        case .mirror: "A line with one off-color gem still counts as Harmony."
        case .prismHeart: "Every Harmony line gives you one extra piece."
        case .rainbow: "+60 for a cleared line that holds all five colors."
        case .wildfire: "Streaks grow faster and go up to ×4."
        case .crystal: "The perfect-board bonus is tripled."
        case .heavyHand: "+20 for placing a piece of five cells or more."
        case .goldenRatio: "Harmony lines score 4× instead of 3×."
        case .glassShield: "Once per floor, a tray with no moves is swapped for a new one."
        }
    }

    static func lensIcon(_ lens: Lens) -> String {
        switch lens {
        case .spark: "sparkle"
        case .amber: "sun.max.fill"
        case .patience: "hourglass"
        case .twinLight: "square.on.square"
        case .deepBreath: "wind"
        case .sandGrain: "circle.dotted"
        case .quickPrism: "bolt.fill"
        case .lightSeed: "leaf.fill"
        case .mirror: "rectangle.split.2x1"
        case .prismHeart: "heart.fill"
        case .rainbow: "rainbow"
        case .wildfire: "flame.fill"
        case .crystal: "sparkles"
        case .heavyHand: "hand.raised.fill"
        case .goldenRatio: "crown.fill"
        case .glassShield: "shield.fill"
        }
    }

    static func lensColor(_ lens: Lens) -> Color {
        let gem: PieceColor
        switch lens {
        case .amber, .sandGrain, .goldenRatio: gem = .amber
        case .patience, .lightSeed, .glassShield: gem = .mint
        case .deepBreath, .quickPrism, .mirror, .crystal: gem = .sky
        case .twinLight, .heavyHand: gem = .violet
        case .spark, .prismHeart, .rainbow, .wildfire: gem = .coral
        }
        return Palette.color(for: gem)
    }
}
