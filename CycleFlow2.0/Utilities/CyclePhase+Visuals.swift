import SwiftUI
import UIKit

struct NutritionTip: Identifiable {
    let id: String
    let title: String
    let explanation: String
    let exampleFoods: String
    let relatedSymptom: Symptom?

    init(
        id: String,
        title: String,
        explanation: String,
        exampleFoods: String,
        relatedSymptom: Symptom? = nil
    ) {
        self.id = id
        self.title = title
        self.explanation = explanation
        self.exampleFoods = exampleFoods
        self.relatedSymptom = relatedSymptom
    }
}

extension CyclePhase {
    var symbolName: String {
        switch self {
        case .menstruation: return "drop.fill"
        case .follicular: return "leaf.fill"
        case .ovulation: return "sparkles"
        case .luteal: return "moon.stars.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .menstruation: return Color(red: 0.84, green: 0.23, blue: 0.32)
        case .follicular: return Color(red: 0.18, green: 0.68, blue: 0.55)
        case .ovulation: return Color(red: 1.0, green: 0.66, blue: 0.16)
        case .luteal: return Color(red: 0.48, green: 0.36, blue: 0.82)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .menstruation:
            return Color(UIColor { t in
                t.userInterfaceStyle == .dark
                    ? UIColor(red: 0.55, green: 0.20, blue: 0.25, alpha: 1)
                    : UIColor(red: 0.98, green: 0.82, blue: 0.84, alpha: 1)
            })
        case .follicular:
            return Color(UIColor { t in
                t.userInterfaceStyle == .dark
                    ? UIColor(red: 0.18, green: 0.48, blue: 0.38, alpha: 1)
                    : UIColor(red: 0.84, green: 0.98, blue: 0.93, alpha: 1)
            })
        case .ovulation:
            return Color(UIColor { t in
                t.userInterfaceStyle == .dark
                    ? UIColor(red: 0.65, green: 0.45, blue: 0.10, alpha: 1)
                    : UIColor(red: 1.0,  green: 0.92, blue: 0.72, alpha: 1)
            })
        case .luteal:
            return Color(UIColor { t in
                t.userInterfaceStyle == .dark
                    ? UIColor(red: 0.35, green: 0.25, blue: 0.58, alpha: 1)
                    : UIColor(red: 0.88, green: 0.84, blue: 0.98, alpha: 1)
            })
        }
    }

    var surfaceGradient: LinearGradient {
        LinearGradient(
            colors: [accentColor, secondaryColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var bodyImpact: String {
        switch self {
        case .menstruation:
            String(localized: "phase.detail.bodyImpact.menstruation")
        case .follicular:
            String(localized: "phase.detail.bodyImpact.follicular")
        case .ovulation:
            String(localized: "phase.detail.bodyImpact.ovulation")
        case .luteal:
            String(localized: "phase.detail.bodyImpact.luteal")
        }
    }

    nonisolated var trainingFocus: String {
        switch self {
        case .menstruation:
            String(localized: "phase.detail.trainingFocus.menstruation")
        case .follicular:
            String(localized: "phase.detail.trainingFocus.follicular")
        case .ovulation:
            String(localized: "phase.detail.trainingFocus.ovulation")
        case .luteal:
            String(localized: "phase.detail.trainingFocus.luteal")
        }
    }

    /// Qualitative energy tendency for this phase (no numeric measurement)
    var energyLabel: String {
        switch self {
        case .menstruation: return String(localized: "phase.energy.label.low", defaultValue: "Niedrig")
        case .follicular:   return String(localized: "phase.energy.label.high", defaultValue: "Hoch")
        case .ovulation:    return String(localized: "phase.energy.label.peak", defaultValue: "Peak")
        case .luteal:       return String(localized: "phase.energy.label.medium", defaultValue: "Mittel")
        }
    }

    /// Qualitative strength tendency for this phase (no numeric measurement)
    var strengthLabel: String {
        switch self {
        case .menstruation: return String(localized: "phase.strength.label.reduced", defaultValue: "Reduziert")
        case .follicular:   return String(localized: "phase.strength.label.high", defaultValue: "Hoch")
        case .ovulation:    return String(localized: "phase.strength.label.peak", defaultValue: "Peak")
        case .luteal:       return String(localized: "phase.strength.label.moderate", defaultValue: "Moderat")
        }
    }

    /// All nutrition tips for this phase (qualitative, no medical dosages)
    var nutritionTips: [NutritionTip] {
        switch self {
        case .menstruation:
            return [
                NutritionTip(
                    id: "men_iron",
                    title: "Eisen & Vitamin C",
                    explanation: "Nach stärkeren Blutungen ist eisenreiche Kost oft besonders sinnvoll. Vitamin C kann die Aufnahme unterstützen.",
                    exampleFoods: "Linsen, Spinat, rotes Fleisch, Paprika, Zitrusfrüchte",
                    relatedSymptom: .fatigue
                ),
                NutritionTip(
                    id: "men_magnesium",
                    title: "Magnesium",
                    explanation: "Magnesium wird oft mit Entspannung und einem ruhigeren Körpergefühl in Verbindung gebracht.",
                    exampleFoods: "Dunkle Schokolade, Kürbiskerne, Mandeln, Banane",
                    relatedSymptom: .cramps
                ),
                NutritionTip(
                    id: "men_omega3",
                    title: "Omega-3-Fettsäuren",
                    explanation: "Entzündungshemmend – kann Periodenschmerzen lindern.",
                    exampleFoods: "Lachs, Makrele, Walnüsse, Leinsamen, Chiasamen"
                ),
                NutritionTip(
                    id: "men_warm",
                    title: "Warme Mahlzeiten",
                    explanation: "Wärme entspannt die Gebärmuttermuskulatur und beruhigt Krämpfe.",
                    exampleFoods: "Suppen, Tees, warme Haferflocken, Ingwer-Brühe"
                ),
                NutritionTip(
                    id: "men_hydration",
                    title: "Hydrierung",
                    explanation: "Genug zu trinken kann an schweren Tagen entlastend sein und Energie sowie Kreislauf unterstützen.",
                    exampleFoods: "Wasser, Kräutertees, wasserreiche Früchte, Kokoswasser",
                    relatedSymptom: .headache
                )
            ]
        case .follicular:
            return [
                NutritionTip(
                    id: "fol_protein",
                    title: "Protein erhöhen",
                    explanation: "Östrogen steigt – optimale Zeit für Muskelaufbau. Protein unterstützt den Aufbau.",
                    exampleFoods: "Hühnchen, Eier, Hüttenkäse, Tofu, Hülsenfrüchte"
                ),
                NutritionTip(
                    id: "fol_carbs",
                    title: "Komplexe Kohlenhydrate",
                    explanation: "Energie steigt – komplexe Carbs halten den Spiegel stabil.",
                    exampleFoods: "Hafer, Vollkornreis, Süßkartoffel, Quinoa"
                ),
                NutritionTip(
                    id: "fol_fermented",
                    title: "Fermentierte Lebensmittel",
                    explanation: "Unterstützen die Darmgesundheit und den Östrogenmetabolismus.",
                    exampleFoods: "Joghurt, Kefir, Sauerkraut, Kimchi, Kombucha"
                )
            ]
        case .ovulation:
            return [
                NutritionTip(
                    id: "ovu_antioxidants",
                    title: "Antioxidantien",
                    explanation: "Schützen die Eizellen und reduzieren oxidativen Stress.",
                    exampleFoods: "Beeren, Brokkoli, Spinat, grüner Tee, Tomaten"
                ),
                NutritionTip(
                    id: "ovu_zinc",
                    title: "Zink",
                    explanation: "Unterstützt den Eisprung und die Eizellenqualität.",
                    exampleFoods: "Kürbiskerne, Rindfleisch, Cashews, Kichererbsen"
                ),
                NutritionTip(
                    id: "ovu_fiber",
                    title: "Ballaststoffe",
                    explanation: "Helfen überschüssiges Östrogen über den Darm auszuscheiden.",
                    exampleFoods: "Leinsamen, Haferkleie, Brokkoli, Birnen, Hülsenfrüchte"
                ),
                NutritionTip(
                    id: "ovu_light",
                    title: "Leichte Mahlzeiten",
                    explanation: "Energie ist auf Höchststand – leichte Mahlzeiten halten sie stabil.",
                    exampleFoods: "Salate, leichtes Protein, frisches Gemüse, Smoothies"
                )
            ]
        case .luteal:
            return [
                NutritionTip(
                    id: "lut_carbs",
                    title: "Komplexe Carbs erhöhen",
                    explanation: "Heißhunger ist biologisch – komplexe Carbs stabilisieren Serotonin und Blutzucker.",
                    exampleFoods: "Haferflocken, Süßkartoffel, Vollkornbrot, brauner Reis"
                ),
                NutritionTip(
                    id: "lut_magnesium",
                    title: "Magnesium",
                    explanation: "Reduziert PMS-Symptome, Blähungen und Schlafprobleme.",
                    exampleFoods: "Dunkle Schokolade, Avocado, Kürbiskerne, Blattgemüse"
                ),
                NutritionTip(
                    id: "lut_b6",
                    title: "Vitamin B6",
                    explanation: "Vitamin B6 wird in der Lutealphase oft mit Stimmung und Energie in Verbindung gebracht.",
                    exampleFoods: "Lachs, Hühnchen, Bananen, Kartoffeln, Kichererbsen"
                ),
                NutritionTip(
                    id: "lut_potassium",
                    title: "Kalium statt Salz",
                    explanation: "Kaliumreiche Lebensmittel koennen bei salzlastigen Tagen ein guter Gegenpol sein.",
                    exampleFoods: "Bananen, Avocado, Kartoffeln, Spinat, weiße Bohnen",
                    relatedSymptom: .bloating
                ),
                NutritionTip(
                    id: "lut_caffeine",
                    title: "Koffein reduzieren",
                    explanation: "Koffein kann Brustspannen und Angstzustände in der Lutealphase verstärken.",
                    exampleFoods: "Kräutertee, Matcha, entkoffeinierter Kaffee"
                )
            ]
        }
    }

    /// Today's rotating nutrition tip — changes daily within the phase
    var todayNutritionTip: NutritionTip {
        let tips = nutritionTips
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 1
        return tips[dayOfYear % tips.count]
    }
}
