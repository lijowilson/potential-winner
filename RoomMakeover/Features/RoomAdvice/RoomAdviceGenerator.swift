import Foundation

enum RoomAdviceGoal: String, CaseIterable, Identifiable {
    case moreOpen
    case lessCluttered

    var id: Self { self }

    var title: String {
        switch self {
        case .moreOpen: "More open"
        case .lessCluttered: "Less cluttered"
        }
    }
}

struct RoomAdviceRequest: Equatable {
    let keepItem: String
    let goal: RoomAdviceGoal

    init?(keepItem: String, goal: RoomAdviceGoal) {
        let trimmedItem = keepItem.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedItem.isEmpty else { return nil }
        self.keepItem = trimmedItem
        self.goal = goal
    }
}

struct RoomAdviceStep: Equatable, Identifiable {
    let title: String
    let detail: String

    var id: String { "\(title)-\(detail)" }
}

enum RoomAdviceGenerator {
    static func generate(for request: RoomAdviceRequest) -> [RoomAdviceStep] {
        switch request.goal {
        case .moreOpen:
            [
                RoomAdviceStep(
                    title: "Clear the easiest walking route",
                    detail: "Start with the path you use most often and move temporary items away from it. Measure or walk the route first before moving \(request.keepItem)."
                ),
                RoomAdviceStep(
                    title: "Give \(request.keepItem) one clear role",
                    detail: "Arrange the rest of the room around how you use \(request.keepItem), rather than adding another focal point. Check the available space before changing its position."
                ),
                RoomAdviceStep(
                    title: "Remove one visual obstacle",
                    detail: "Store or relocate one non-essential item that interrupts the room’s sightlines, then reassess the view from the doorway."
                )
            ]
        case .lessCluttered:
            [
                RoomAdviceStep(
                    title: "Make \(request.keepItem) the anchor",
                    detail: "Keep the area around \(request.keepItem) for items you use with it, and relocate unrelated items to another room or closed storage."
                ),
                RoomAdviceStep(
                    title: "Edit one surface at a time",
                    detail: "Keep only the items you use or genuinely enjoy on one visible surface, then repeat elsewhere instead of rearranging everything at once."
                ),
                RoomAdviceStep(
                    title: "Create a simple return-home spot",
                    detail: "Choose one contained place for everyday items so they do not collect around \(request.keepItem). Check that it does not block a walking route."
                )
            ]
        }
    }
}
