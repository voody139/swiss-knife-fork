import SwiftUI

struct AuthorBannerView: View {
    @ObservedObject private var themeManager = ThemeManager.shared

    var body: some View {
        HStack(spacing: 8) {
            DotMatrixAvatar(size: 22, tint: .white)

            Text("by @Prodam_govna")
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .kerning(1.5)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(themeManager.accentColor())
        )
        .buttonStyle(FluidPressButtonStyle())
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
