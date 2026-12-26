//
//  SKTheme.swift
//  Swiss Knife by @Prodam_govna
//
//  Fork theme system: Nothing OLED (default), Liquid Glass, Retro, Holiday.
//  One source of truth for palette values, accent color, hero photo/color.
//

import SwiftUI
import UIKit
import Combine

enum AppThemeKind: String, CaseIterable, Identifiable {
    case nothingOLED
    case liquidGlass
    case retro
    case holiday

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .nothingOLED: return "Nothing OLED"
        case .liquidGlass: return "Жидкое стекло"
        case .retro: return "Ретро"
        case .holiday: return "Новый год"
        }
    }

    var subtitle: String {
        switch self {
        case .nothingOLED: return "OLED-чёрный, точечная графика, тонкие линии"
        case .liquidGlass: return "Полупрозрачные панели и мягкое свечение"
        case .retro: return "Тёплый янтарный терминал"
        case .holiday: return "Ночная синева со снегом"
        }
    }

    var defaultAccentHex: String {
        switch self {
        case .nothingOLED: return "#E5484D"
        case .liquidGlass: return "#7C7CFF"
        case .retro: return "#FFB000"
        case .holiday: return "#E4433C"
        }
    }

    var swatchDark: Color {
        switch self {
        case .nothingOLED: return Color(white: 0.07)
        case .liquidGlass: return Color(red: 0.02, green: 0.03, blue: 0.05)
        case .retro: return Color(red: 0.06, green: 0.045, blue: 0.015)
        case .holiday: return Color(red: 0.015, green: 0.05, blue: 0.12)
        }
    }
}

struct ThemePalette {
    var canvas: Color
    var surface: Color
    var border: Color
    var accent: Color
    var isMono: Bool = false
}

final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    static let accentPresets: [String] = [
        "#E5484D", "#FF8A3D", "#FFB000", "#34D399", "#38BDF8", "#7C7CFF", "#F472B6"
    ]

    private static let kKind = "sk_theme_kind"
    private static let kAccent = "sk_theme_accent"
    private static let kHeroImage = "sk_hero_image"
    private static let kHeroColor = "sk_hero_color"
    private static let kHeroTitle = "sk_hero_title"

    @Published var kind: AppThemeKind {
        didSet { UserDefaults.standard.set(kind.rawValue, forKey: Self.kKind) }
    }
    @Published var accentHex: String {
        didSet { UserDefaults.standard.set(accentHex, forKey: Self.kAccent) }
    }
    @Published var heroImageData: Data? {
        didSet {
            if let d = heroImageData {
                UserDefaults.standard.set(d, forKey: Self.kHeroImage)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.kHeroImage)
            }
        }
    }
    @Published var heroColorHex: String {
        didSet { UserDefaults.standard.set(heroColorHex, forKey: Self.kHeroColor) }
    }
    @Published var heroTitle: String {
        didSet {
            let trimmed = heroTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                UserDefaults.standard.removeObject(forKey: Self.kHeroTitle)
            } else {
                UserDefaults.standard.set(trimmed, forKey: Self.kHeroTitle)
            }
        }
    }

    private init() {
        let d = UserDefaults.standard
        kind = AppThemeKind(rawValue: d.string(forKey: Self.kKind) ?? "") ?? .nothingOLED
        accentHex = d.string(forKey: Self.kAccent) ?? ""
        heroImageData = d.data(forKey: Self.kHeroImage)
        heroColorHex = d.string(forKey: Self.kHeroColor) ?? ""
        heroTitle = d.string(forKey: Self.kHeroTitle) ?? ""
    }

    func accentColor() -> Color {
        if let c = Self.color(fromHex: accentHex) { return c }
        return Self.color(fromHex: kind.defaultAccentHex) ?? .red
    }

    func heroColor() -> Color {
        if let c = Self.color(fromHex: heroColorHex) { return c }
        return accentColor()
    }

    func heroImage() -> UIImage? {
        guard let d = heroImageData, !d.isEmpty, let img = UIImage(data: d) else { return nil }
        return img
    }

    func setHeroImage(_ image: UIImage) {
        let maxSide: CGFloat = 720
        var img = image
        let side = max(image.size.width, image.size.height)
        if side > maxSide, side > 0 {
            let scale = maxSide / side
            let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            UIGraphicsBeginImageContextWithOptions(newSize, true, image.scale)
            image.draw(in: CGRect(origin: .zero, size: newSize))
            if let resized = UIGraphicsGetImageFromCurrentImageContext() {
                img = resized
            }
            UIGraphicsEndImageContext()
        }
        heroImageData = img.jpegData(compressionQuality: 0.82)
    }

    static func color(fromHex hex: String) -> Color? {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt64(s, radix: 16) else { return nil }
        let r = Double((v >> 16) & 0xFF) / 255.0
        let g = Double((v >> 8) & 0xFF) / 255.0
        let b = Double(v & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }

    static func hex(from color: Color) -> String {
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }

    func palette(isDark: Bool) -> ThemePalette {
        switch kind {
        case .nothingOLED:
            if isDark {
                return ThemePalette(
                    canvas: Color.black,
                    surface: Color(white: 0.07),
                    border: Color.white.opacity(0.16),
                    accent: accentColor(),
                    isMono: true
                )
            } else {
                return ThemePalette(
                    canvas: Color(white: 0.94),
                    surface: Color.white,
                    border: Color.black.opacity(0.10),
                    accent: accentColor(),
                    isMono: true
                )
            }
        case .liquidGlass:
            if isDark {
                return ThemePalette(
                    canvas: Color(red: 0.02, green: 0.03, blue: 0.05),
                    surface: Color.white.opacity(0.08),
                    border: Color.white.opacity(0.22),
                    accent: accentColor()
                )
            } else {
                return ThemePalette(
                    canvas: Color(white: 0.90),
                    surface: Color.white.opacity(0.62),
                    border: Color.black.opacity(0.08),
                    accent: accentColor()
                )
            }
        case .retro:
            if isDark {
                return ThemePalette(
                    canvas: Color(red: 0.06, green: 0.045, blue: 0.015),
                    surface: Color(red: 0.11, green: 0.085, blue: 0.03),
                    border: Color(red: 0.42, green: 0.33, blue: 0.13),
                    accent: accentColor(),
                    isMono: true
                )
            } else {
                return ThemePalette(
                    canvas: Color(red: 0.93, green: 0.90, blue: 0.81),
                    surface: Color(red: 1.0, green: 0.98, blue: 0.92),
                    border: Color(red: 0.69, green: 0.60, blue: 0.38),
                    accent: accentColor(),
                    isMono: true
                )
            }
        case .holiday:
            if isDark {
                return ThemePalette(
                    canvas: Color(red: 0.015, green: 0.05, blue: 0.12),
                    surface: Color(red: 0.05, green: 0.13, blue: 0.25),
                    border: Color(red: 0.12, green: 0.24, blue: 0.43),
                    accent: accentColor()
                )
            } else {
                return ThemePalette(
                    canvas: Color(red: 0.92, green: 0.95, blue: 1.0),
                    surface: .white,
                    border: Color(red: 0.72, green: 0.80, blue: 0.92),
                    accent: accentColor()
                )
            }
        }
    }
}
