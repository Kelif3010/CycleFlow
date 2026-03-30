import SwiftUI
import UIKit

/// Formales Design-Token-System für ein konsistentes Premium-Gefühl.
/// Alle UI-Werte ausschließlich über diese Tokens — keine Magie-Zahlen in Views.
enum AppDesign {

    // MARK: - Spacing & Padding

    enum Spacing {
        static let screenPadding: CGFloat = 20
        static let sectionSpacing: CGFloat = 24
        static let elementSpacing: CGFloat = 12
        static let cardPadding: CGFloat = 18
    }

    // MARK: - Corner Radii
    // 3 semantische Stufen: hero → card → element

    enum Radius {
        /// Große Hero-Flächen (z.B. Hintergrund-Cards, Full-Width-Blöcke)
        static let hero: CGFloat = 36
        /// Standard-Karten und Sheets
        static let card: CGFloat = 24
        /// Kleine interaktive Elemente, Pills, Badges
        static let element: CGFloat = 12
        /// Buttons (abgeleitet von card)
        static let button: CGFloat = 24
    }

    // MARK: - Color Palette

    enum Palette {
        static var screenBackground: Color {
            dynamicColor(
                light: .systemGroupedBackground,
                dark: UIColor(red: 26 / 255, green: 20 / 255, blue: 21 / 255, alpha: 1)
            )
        }

        static var cardBackground: Color {
            dynamicColor(
                light: .secondarySystemGroupedBackground,
                dark: UIColor(red: 36 / 255, green: 27 / 255, blue: 29 / 255, alpha: 1)
            )
        }

        static var elevatedBackground: Color {
            dynamicColor(
                light: .secondarySystemBackground,
                dark: UIColor(red: 45 / 255, green: 34 / 255, blue: 37 / 255, alpha: 1)
            )
        }

        private static func dynamicColor(light: UIColor, dark: UIColor) -> Color {
            Color(
                uiColor: UIColor { traits in
                    traits.userInterfaceStyle == .dark ? dark : light
                }
            )
        }
    }

    // MARK: - Shadows
    // 2 Stufen: erhöhte Elemente vs. flache Elemente

    enum Shadow {
        /// Subtile Erhebung — für Karten auf Hintergrund
        static let card = ShadowStyle(color: .black.opacity(0.07), radius: 12, x: 0, y: 4)
        /// Stärkere Erhebung — für Sheets, Modals, aktive Elemente
        static let modal = ShadowStyle(color: .black.opacity(0.14), radius: 24, x: 0, y: 8)

        struct ShadowStyle {
            let color: Color
            let radius: CGFloat
            let x: CGFloat
            let y: CGFloat
        }
    }

    // MARK: - Motion Grammar
    // 3 semantische Animationstypen — niemals raw Werte in Views

    enum Motion {
        /// Für hierarchische Übergänge (Tab-Wechsel, Screen-Einblenden)
        static let smooth = SwiftUI.Animation.smooth
        /// Für sofortige Interaktionsantworten (Button-Tap, Toggle)
        static let snappy = SwiftUI.Animation.snappy
        /// Für Bestätigungen (Speichern, Abschließen, Erfolg)
        static let bouncy = SwiftUI.Animation.bouncy

        /// Verzögerter Eintritt für gestaffelte Listen- und Sektionsanimationen
        static func entrance(delay: Double = 0) -> SwiftUI.Animation {
            SwiftUI.Animation.smooth.delay(delay)
        }
    }

    // MARK: - Haptics

    enum Haptics {
        static func commit() {
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.success)
        }

        static func error() {
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.error)
        }

        static func selection() {
            let generator = UISelectionFeedbackGenerator()
            generator.prepare()
            generator.selectionChanged()
        }
    }

    // MARK: - Legacy Animation Namespace (Rückwärtskompatibilität)

    enum Animation {
        static let standard = SwiftUI.Animation.spring(response: 0.4, dampingFraction: 0.8)
        static let subtle = SwiftUI.Animation.easeOut(duration: 0.2)

        static func entrance(delay: Double = 0) -> SwiftUI.Animation {
            Motion.entrance(delay: delay)
        }
    }
}

// MARK: - Typography Scale

extension Font {
    /// Große Hero-Zahl (z.B. Zyklustag im Hero) — skaliert mit Dynamic Type
    static let appHero = Font.system(.largeTitle, design: .rounded, weight: .bold)
    /// Sektion-Überschrift (z.B. Screen-Titel)
    static let appTitle = Font.title2.weight(.bold)
    /// Karten-Überschrift
    static let appHeadline = Font.headline
    /// Primärer Body-Text
    static let appBody = Font.callout
    /// Sekundäre Metadaten, Labels
    static let appCaption = Font.caption.weight(.medium)
}

// MARK: - View Modifiers

/// Respektiert `accessibilityReduceMotion`: bei ON keine Offset-Animation, sofortige Einblendung.
struct EntranceAnimation: ViewModifier {
    @State private var isVisible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let delay: Double

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible ? 0 : (reduceMotion ? 0 : 10))
            .onAppear {
                if reduceMotion {
                    isVisible = true
                } else {
                    withAnimation(AppDesign.Motion.entrance(delay: delay)) {
                        isVisible = true
                    }
                }
            }
    }
}

extension View {
    func premiumEntrance(delay: Double = 0) -> some View {
        self.modifier(EntranceAnimation(delay: delay))
    }

    func premiumCardStyle(backgroundColor: Color = AppDesign.Palette.cardBackground) -> some View {
        self
            .padding(AppDesign.Spacing.cardPadding)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
    }

    /// Wendet den semantischen Card-Schatten an.
    func cardShadow(level: AppDesign.Shadow.ShadowStyle = AppDesign.Shadow.card) -> some View {
        self.shadow(color: level.color, radius: level.radius, x: level.x, y: level.y)
    }
}
