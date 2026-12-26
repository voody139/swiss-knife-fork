//
//  SKDotMatrix.swift
//  Swiss Knife by @Prodam_govna
//
//  Interactive dot-matrix canvas: tap/drag spawns ripple waves with haptics,
//  plus a scanline effect. Powers the launch intro, the fork avatar and the
//  customizable hero card on the main screen.
//

import SwiftUI
import UIKit

// MARK: - Interactive dot field

struct SKDotField: View {
    var accent: Color = .white
    var background: Color = .black
    var dotSpacing: CGFloat = 20
    var maxRipples: Int = 10
    var onInteract: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    struct Ripple: Identifiable, Equatable {
        let id: UUID
        var center: CGPoint
        var start: Date
    }

    @State private var ripples: [Ripple] = []
    @State private var lastRippleAt: Date = .distantPast
    @State private var lastHapticAt: Date = .distantPast

    private let hapticGenerator = UIImpactFeedbackGenerator(style: .soft)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 45.0, paused: ripples.isEmpty)) { timeline in
            Canvas { context, size in
                render(context: &context, size: size, now: timeline.date)
            }
        }
        .background(background.ignoresSafeArea())
        .contentShape(Rectangle())
        .gesture(rippleGesture)
    }

    private var rippleGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let now = Date()
                guard now.timeIntervalSince(lastRippleAt) > 0.16 else { return }
                lastRippleAt = now
                addRipple(at: value.location, now: now)
                onInteract?()
                if now.timeIntervalSince(lastHapticAt) > 0.25 {
                    lastHapticAt = now
                    hapticGenerator.impactOccurred(intensity: 0.6)
                }
            }
            .onEnded { value in
                let now = Date()
                addRipple(at: value.location, now: now)
                onInteract?()
                hapticGenerator.impactOccurred(intensity: 1.0)
            }
    }

    private func addRipple(at point: CGPoint, now: Date) {
        let ripple = Ripple(id: UUID(), center: point, start: now)
        ripples.append(ripple)
        if ripples.count > maxRipples {
            ripples.removeFirst(ripples.count - maxRipples)
        }
        let id = ripple.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            ripples.removeAll { $0.id == id }
        }
    }

    private func render(context: inout GraphicsContext, size: CGSize, now: Date) {
        guard size.width > 1, size.height > 1 else { return }
        let spacing = max(dotSpacing, 10)
        let cols = Int(ceil(size.width / spacing))
        let rows = Int(ceil(size.height / spacing))

        let t = now.timeIntervalSinceReferenceDate
        let scanY = size.height * CGFloat(fmod(t * 0.045, 1.0))
        let breath = reduceMotion ? 0.0 : 0.05 * sin(t * 0.8)

        for row in 0...rows {
            for col in 0...cols {
                let x = spacing * (CGFloat(col) + 0.5)
                let y = spacing * (CGFloat(row) + 0.5)
                guard x <= size.width, y <= size.height else { continue }

                var level = 0.16 + breath

                if !reduceMotion {
                    let dyScan = Double(abs(y - scanY))
                    if dyScan < 24 {
                        level += 0.08 * (1.0 - dyScan / 24.0)
                    }
                }

                for ripple in ripples {
                    let age = now.timeIntervalSince(ripple.start)
                    guard age >= 0, age < 2.4 else { continue }
                    let radius = age * 380.0
                    let d = hypot(Double(x - ripple.center.x), Double(y - ripple.center.y))
                    let width = 26.0
                    let delta = (d - radius) / width
                    let gaussian = exp(-delta * delta)
                    level += gaussian * max(0.0, 1.0 - age / 2.4) * 0.95
                }

                level = min(max(level, 0.0), 1.0)
                let strong = max(0.0, level - 0.6) / 0.4

                let dotColor: Color
                if strong > 0 {
                    dotColor = accent.opacity(0.3 + 0.7 * strong)
                } else {
                    dotColor = Color.white.opacity(0.06 + 0.5 * level)
                }

                let radius = 1.4 + 1.3 * Double(level)
                let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(dotColor))
            }
        }
    }
}

// MARK: - Nothing-style dot matrix avatar

struct DotMatrixAvatar: View {
    var size: CGFloat = 28
    var tint: Color = .white

    var body: some View {
        Canvas { context, size in
            let cols = 9
            let rows = 9
            let spacing = size.width / CGFloat(cols)

            context.stroke(
                Path(roundedRect: CGRect(x: 0.5, y: 0.5, width: size.width - 1, height: size.height - 1), cornerRadius: size.width * 0.2),
                with: .color(tint.opacity(0.35)),
                lineWidth: 1
            )

            for row in 0..<rows {
                for col in 0..<cols {
                    let x = spacing * (CGFloat(col) + 0.5)
                    let y = spacing * (CGFloat(row) + 0.5)

                    // Diagonal "blade" line + corner accents
                    let dist = abs((8 - col) - row)
                    let level: Double
                    if dist == 0 {
                        level = 1.0
                    } else if dist == 1 {
                        level = 0.55
                    } else if row == 0 || row == 8 || col == 0 || col == 8 {
                        level = 0.22
                    } else {
                        level = 0.10
                    }

                    let radius = spacing * (0.10 + 0.16 * level)
                    let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(tint.opacity(level)))
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Swiss Knife by @Prodam_govna")
    }
}

// MARK: - Hero card on the main screen

struct SKHeroCard: View {
    @ObservedObject private var themeManager = ThemeManager.shared
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 14) {
            if let img = themeManager.heroImage() {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 74, height: 74)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                DotMatrixAvatar(size: 74, tint: .white)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(themeManager.heroColor().opacity(0.85))
                    )
            }

            VStack(alignment: .leading, spacing: 5) {
                let customTitle = themeManager.heroTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                Text(customTitle.isEmpty ? "Swiss Knife" : customTitle)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.primary)
                Text("by @Prodam_govna")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .kerning(2)
                    .foregroundColor(themeManager.accentColor())
                Text("Фото и цвет карточки — Настройки → Оформление")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(themeManager.heroColor().opacity(0.14))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(borderColor, lineWidth: 1)
        )
    }

    private var borderColor: Color {
        ThemeManager.shared.palette(isDark: colorScheme == .dark).border
    }
}

// MARK: - Launch intro

struct DotMatrixIntroView: View {
    var onDone: () -> Void

    @State private var revealed: Bool = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            SKDotField(
                accent: ThemeManager.shared.accentColor(),
                background: .black,
                dotSpacing: 20,
                onInteract: {
                    if !revealed {
                        withAnimation(.easeOut(duration: 0.3)) {
                            revealed = true
                        }
                    }
                }
            )

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 12) {
                    Text("SWISS KNIFE")
                        .font(.system(size: 30, weight: .bold, design: .monospaced))
                        .kerning(8)
                        .foregroundColor(.white)
                    Text("by @Prodam_govna")
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .kerning(3)
                        .foregroundColor(Color.white.opacity(0.66))
                }

                Spacer()

                if revealed {
                    Button(action: onDone) {
                        Text("ПРОДОЛЖИТЬ")
                            .font(.system(size: 14, weight: .semibold, design: .monospaced))
                            .kerning(3)
                            .foregroundColor(.black)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(Color.white))
                    }
                    .buttonStyle(FluidPressButtonStyle())
                    .padding(.bottom, 46)
                    .transition(.opacity)
                } else {
                    Text("ПРИКОСНИСЬ К ЭКРАНУ")
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .kerning(4)
                        .foregroundColor(Color.white.opacity(0.45))
                        .padding(.bottom, 54)
                        .transition(.opacity)
                }
            }
        }
    }
}

// MARK: - Fork credits row (About)

struct SKForkCreditsRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                DotMatrixAvatar(size: 34, tint: .primary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("@Prodam_govna")
                        .font(.body.weight(.semibold))
                    Text("Мейнтейнер форка и редизайна")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            Text("Оригинальный Swiss Knife: Werpon (@iosfreedom), база — rooootdev/LARA. Эксплойты и низкоуровневые примитивы: opa334, felix-pb, forcequitOS, lostfnm, leminlimez, JJTech0130 и другие — полный список в README и NOTICE.")
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
