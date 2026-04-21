import SwiftUI

/// Wendet Liquid-Glass-Effekt an.
/// - iOS 26.2+: natives `.glassEffect(.regular)` via SwiftUI
/// - `reduceTransparency` ON: opaker Fallback ohne Glaseffekt
struct GlassModifier: ViewModifier {
    var cornerRadius: CGFloat = AppDesign.Radius.card

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(AppDesign.Palette.elevatedBackground)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .shadow(color: AppDesign.Shadow.card.color,
                        radius: AppDesign.Shadow.card.radius,
                        x: AppDesign.Shadow.card.x,
                        y: AppDesign.Shadow.card.y)
        } else {
            content
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }
}

extension View {
    /// Liquid-Glass-Effekt mit optionalem Corner Radius.
    /// Respektiert `accessibilityReduceTransparency`.
    func glassStyle(cornerRadius: CGFloat = AppDesign.Radius.card) -> some View {
        self.modifier(GlassModifier(cornerRadius: cornerRadius))
    }
}
