//
//  Color+Extensions.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import Combine

extension Color {
    // MARK: - Brand Colors
    
    // #ff5900 = RGB(255, 89, 0)
    static let thriveOrange = Color(red: 255/255, green: 89/255, blue: 0/255)
    
    static let thrivePrimary = Color.thriveOrange
    static let thriveSecondary = Color.blue
    static let thriveBackground = Color(uiColor: .systemBackground)
    static let thriveSecondaryBackground = Color(uiColor: .secondarySystemBackground)
    static let thriveText = Color(uiColor: .label)
    static let thriveSecondaryText = Color(uiColor: .secondaryLabel)
    
    // Aliases to match usages across the app
    static let brandPrimary = Color.thrivePrimary
    static let brandSecondary = Color.thriveSecondary
    
    // MARK: - Custom Colors
    
    static func hex(_ hex: String) -> Color {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        return Color(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

extension ShapeStyle where Self == Color {
    static var thriveOrange: Color { .thriveOrange }
}

