import SwiftUI
import UIKit
import DivotCore

/// Dimple Kit: the shared colours and sizes every course, screen, golfer and club is drawn from.
/// Change a value here and it changes everywhere. Picks are in the "Dimple design system plan" doc
/// ("The locked kit", 19 Dec 2026): Tidied colours, Soft lip course edges, Ink clay screens.
enum Kit {
    /// Outline ink for screens, golfers and clubs, and the shadow colour on courses.
    static let ink = "#2b2541"
    static let card = "#fffaf0"
    static let yellow = "#ffd23f"
    static let muted = "#6d5f86"

    /// Tidied palette: one fairway, one green, one sand and one water colour on every course,
    /// made-up and real alike.
    enum Course {
        static let fairway = "#78d468"
        static let fairwayStripe = "#69c45b"
        static let firstCut = "#62c066"
        static let rough = "#4caa5c"
        static let fringe = "#94e47a"
        static let green = "#a6ee88"
        static let sand = "#ffe39a"
        static let water = "#3f8fc4"
        /// Water seen in the ground picture, under the clear pond surface.
        static let waterDeep = "#2d6f9a"
        /// Land past the playable area.
        static let outOfBounds = "#3f9450"
        static let woods = "#469a52"
        static let trees = "#3f8a4a"
        static let grass = "#5bb05e"
    }

    /// Every surface the game knows, by colour role.
    static let surface: [Surface: String] = [
        .fair: Course.fairway, .rough: Course.rough, .sand: Course.sand, .green: Course.green,
        .wood: "#c4874e", .bounce: "#ff6b8b", .ice: "#b5def3", .snow: "#ffffff",
        .roof: "#8a8ea3", .turf: "#7be06a", .carpet: "#e0734f", .counter: "#f4f1ea",
        .rock: "#6a5866", .ash: "#9a8183", .moon: "#aeabbd", .dust: "#8c889c",
        .metal: "#b4bccc", .rug: "#6fd0a8", .floor: "#b77a4b", .oob: Course.outOfBounds,
    ]

    /// Corner sizes for screen parts (points).
    enum Radius {
        static let card: CGFloat = 22
        static let button: CGFloat = 18
        static let box: CGFloat = 10
    }

    /// Type sizes (points): title, heading, body, note.
    enum Size {
        static let title: CGFloat = 34
        static let heading: CGFloat = 22
        static let body: CGFloat = 17
        static let note: CGFloat = 14
    }
}
