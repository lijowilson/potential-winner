import SwiftUI
import UIKit

enum RoomDesign {
    static let canvas = adaptive(light: 0xFFFBF4, dark: 0x241C18)
    static let surface = adaptive(light: 0xFFF6E9, dark: 0x322620)
    static let ink = adaptive(light: 0x372922, dark: 0xFFF0DE)
    static let secondaryInk = adaptive(light: 0x695348, dark: 0xE1C9B5)
    static let outline = adaptive(light: 0xE8D9C9, dark: 0x523D31)
    static let actionBackground = adaptive(light: 0x372922, dark: 0xF2D2B4)
    static let actionInk = adaptive(light: 0xFFFBF4, dark: 0x372922)
    static let brass = adaptive(light: 0x78531C, dark: 0xF0CB8A)
    static let brassSurface = adaptive(light: 0xF5E5C8, dark: 0x4B3A23)
    static let clay = adaptive(light: 0x973F36, dark: 0xFFB7A5)
    static let claySurface = adaptive(light: 0xF8E1D7, dark: 0x573029)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xff) / 255,
                green: CGFloat((hex >> 8) & 0xff) / 255,
                blue: CGFloat(hex & 0xff) / 255,
                alpha: 1
            )
        })
    }
}
