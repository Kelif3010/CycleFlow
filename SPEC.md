# SPEC.md — CycleFlow Technische Spezifikation

> Vollständige technische Spezifikation. Dieses Dokument ist die Wahrheit.
> Bei Widersprüchen zwischen Code und SPEC.md gewinnt SPEC.md.

---

## 1. Datenmodell (SwiftData + CloudKit)

### Wichtig: CloudKit-Kompatibilität
Alle Properties müssen optional sein ODER einen Default-Wert haben.
Enums werden als String rawValue gespeichert.

```swift
// ENUMS — als String speichern für CloudKit
enum FlowIntensity: String, Codable, CaseIterable {
    case spotting = "spotting"
    case light = "light"
    case medium = "medium"
    case heavy = "heavy"
    case veryHeavy = "very_heavy"
}

enum CyclePhase: String, Codable {
    case menstruation = "menstruation"
    case follicular = "follicular"
    case ovulation = "ovulation"
    case luteal = "luteal"

    var localizedName: String {
        String(localized: "phase.\(rawValue)")
    }

    var energyScore: Int {
        switch self {
        case .menstruation: return 20
        case .follicular:   return 72
        case .ovulation:    return 100
        case .luteal:       return 55
        }
    }

    var strengthScore: Int {
        switch self {
        case .menstruation: return 25
        case .follicular:   return 68
        case .ovulation:    return 100
        case .luteal:       return 48
        }
    }
}

enum Symptom: String, Codable, CaseIterable {
    case cramps = "cramps"
    case bloating = "bloating"
    case headache = "headache"
    case backPain = "back_pain"
    case breastTenderness = "breast_tenderness"
    case fatigue = "fatigue"
    case acne = "acne"
    case nausea = "nausea"
}

enum Mood: String, Codable, CaseIterable {
    case happy = "happy"
    case calm = "calm"
    case sensitive = "sensitive"
    case irritable = "irritable"
    case anxious = "anxious"
    case sad = "sad"
    case energized = "energized"
}

// SWIFTDATA MODELS

@Model
final class CycleEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    var flowRaw: String? = nil          // FlowIntensity.rawValue
    var symptomsRaw: [String] = []      // [Symptom.rawValue]
    var moodRaw: String? = nil          // Mood.rawValue
    var energyLevel: Int? = nil         // 1–5 subjektiv
    var notes: String? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // Computed (nicht gespeichert)
    var flow: FlowIntensity? {
        get { flowRaw.flatMap(FlowIntensity.init) }
        set { flowRaw = newValue?.rawValue }
    }
    var symptoms: [Symptom] {
        get { symptomsRaw.compactMap(Symptom.init) }
        set { symptomsRaw = newValue.map(\.rawValue) }
    }
    var mood: Mood? {
        get { moodRaw.flatMap(Mood.init) }
        set { moodRaw = newValue?.rawValue }
    }
}

@Model
final class CycleSettings {
    var id: UUID = UUID()
    // Vom Algorithmus berechnet, vom User überschreibbar
    var manualCycleLength: Int? = nil   // nil = auto-berechnet
    var manualPeriodDuration: Int? = nil
    var lastPeriodStartDate: Date = Calendar.current.date(
        byAdding: .day, value: -14, to: Date()) ?? Date()
    var onboardingCompleted: Bool = false
    var healthKitSyncEnabled: Bool = false
    var notificationsEnabled: Bool = false
    var createdAt: Date = Date()
}

@Model
final class CycleRecord {
    var id: UUID = UUID()
    var startDate: Date = Date()
    var endDate: Date? = nil
    var calculatedLength: Int? = nil    // Tage bis nächster Start
    var periodDuration: Int = 5
    var source: String = "manual"       // "manual" | "healthkit" | "import"
}

@Model
final class WorkoutEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    var workoutType: String = ""
    var durationSeconds: Double = 0
    var activeEnergyKcal: Double? = nil
    var avgHeartRate: Double? = nil
    var cycleDay: Int = 0
    var phaseRaw: String = CyclePhase.follicular.rawValue
    var healthKitUUID: String? = nil    // Für Deduplizierung
    
    // CLA-Core Erweiterungen
    var rpe: Int? = nil                 // 1–10 (Rate of Perceived Exertion)
    var isPR: Bool = false              // Personal Record Flag
    var prValue: Double? = nil          // Wert des PRs (z.B. Gewicht in kg)
    var prUnit: String? = nil           // Einheit des PRs (z.B. "kg", "lbs")
    var notes: String? = nil
    var feelRaw: String? = nil          // "strong" | "weak" | "normal"
}

@Model
final class BodyMetric {
    var id: UUID = UUID()
    var date: Date = Date()
    var weight: Double? = nil           // in kg
    var isBloated: Bool = false         // subjektiver Hinweis auf Wasserretention
    var notes: String? = nil
    var phaseRaw: String? = nil         // CyclePhase.rawValue Snapshot zum Messzeitpunkt
    var cycleDay: Int? = nil            // Zyklustag Snapshot zum Messzeitpunkt
}
```

## 2. Zyklus-Algorithmus (CycleCalculator)

```swift
struct CycleCalculator {

    // ── KERN-BERECHNUNGEN ──────────────────────────────

    /// Welcher Tag im Zyklus ist heute?
    /// - Parameter lastPeriodStart: Datum des letzten Periodenbeginns
    /// - Parameter cycleLength: Zykluslänge in Tagen
    /// - Returns: Zyklustag (1-basiert, max = cycleLength)
    func cycleDay(from lastPeriodStart: Date,
                  cycleLength: Int,
                  referenceDate: Date = .now) -> Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day],
            from: calendar.startOfDay(for: lastPeriodStart),
            to: calendar.startOfDay(for: referenceDate)).day ?? 0
        guard days >= 0 else {
            // Referenzdatum vor letzter Periode — rückwärts berechnen
            let adjusted = ((days % cycleLength) + cycleLength) % cycleLength
            return adjusted + 1
        }
        return (days % cycleLength) + 1
    }

    /// Welche Phase basierend auf Zyklustag?
    func phase(cycleDay: Int,
               periodDuration: Int,
               cycleLength: Int) -> CyclePhase {
        precondition(cycleDay >= 1 && cycleDay <= cycleLength)
        let ovulationStart = cycleLength - 13
        let ovulationEnd = ovulationStart + 2
        switch cycleDay {
        case 1...periodDuration:
            return .menstruation
        case let d where d < ovulationStart:
            return .follicular
        case let d where d <= ovulationEnd:
            return .ovulation
        default:
            return .luteal
        }
    }

    // ── LERNENDER ALGORITHMUS ─────────────────────────

    /// Berechnet adaptive Zykluslänge aus Historie
    /// Gewichteter Durchschnitt: neuere Zyklen zählen mehr
    func adaptiveCycleLength(from records: [CycleRecord]) -> Int {
        let validLengths = records
            .compactMap(\.calculatedLength)
            .filter { $0 >= 21 && $0 <= 45 } // Outlier raus
        guard validLengths.count >= 2 else { return 29 }

        let recent = Array(validLengths.suffix(6))
        let totalWeight = recent.count * (recent.count + 1) / 2
        let weightedSum = recent.enumerated().reduce(0) { sum, item in
            sum + item.element * (item.offset + 1)
        }
        return Int(round(Double(weightedSum) / Double(totalWeight)))
    }

    /// Konfidenz der Vorhersage
    func confidence(from records: [CycleRecord]) -> ConfidenceLevel {
        let lengths = records.compactMap(\.calculatedLength)
            .filter { $0 >= 21 && $0 <= 45 }
        guard lengths.count >= 3 else { return .low }
        let mean = Double(lengths.reduce(0, +)) / Double(lengths.count)
        let variance = lengths.map { pow(Double($0) - mean, 2) }
            .reduce(0, +) / Double(lengths.count)
        let stdDev = sqrt(variance)
        switch stdDev {
        case ..<3:  return .high
        case ..<6:  return .medium
        default:    return .low
        }
    }

    // ── FORECAST ──────────────────────────────────────

    struct ForecastDay: Identifiable {
        let id = UUID()
        let date: Date
        let cycleDay: Int
        let phase: CyclePhase
        let energyScore: Int
        let strengthScore: Int
        let isPredictedPeriodStart: Bool
        let isPredictedOvulation: Bool
    }

    /// Vorhersage für die nächsten N Tage
    func forecast(settings: CycleSettings,
                  cycleLength: Int,
                  periodDuration: Int,
                  days: Int = 90) -> [ForecastDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let ovDay = cycleLength - 13

        return (0..<days).compactMap { offset in
            guard let date = calendar.date(byAdding: .day,
                                           value: offset, to: today) else {
                return nil
            }
            let day = cycleDay(from: settings.lastPeriodStartDate,
                               cycleLength: cycleLength,
                               referenceDate: date)
            let ph = phase(cycleDay: day,
                           periodDuration: periodDuration,
                           cycleLength: cycleLength)
            return ForecastDay(
                date: date,
                cycleDay: day,
                phase: ph,
                energyScore: ph.energyScore,
                strengthScore: ph.strengthScore,
                isPredictedPeriodStart: day == 1,
                isPredictedOvulation: day == ovDay
            )
        }
    }

    // ── NEXT EVENTS ───────────────────────────────────

    func daysUntilNextPeriod(currentCycleDay: Int, cycleLength: Int) -> Int {
        cycleLength - currentCycleDay + 1
    }

    func daysUntilOvulation(currentCycleDay: Int, cycleLength: Int) -> Int {
        let ovDay = cycleLength - 13
        let diff = ovDay - currentCycleDay
        return diff >= 0 ? diff : diff + cycleLength
    }
}

enum ConfidenceLevel {
    case high, medium, low

    var localizedDescription: String {
        switch self {
        case .high:   return String(localized: "confidence.high")
        case .medium: return String(localized: "confidence.medium")
        case .low:    return String(localized: "confidence.low")
        }
    }
}
```

---

## 3. CloudKit-Konfiguration

```swift
// App.swift
@main
struct CycleFlowApp: App {
    let container: ModelContainer = {
        let schema = Schema([
            CycleEntry.self,
            CycleSettings.self,
            CycleRecord.self,
            WorkoutEntry.self,
        ])
        let config = ModelConfiguration(
            schema: schema,
            cloudKitDatabase: .private("iCloud.com.YOURTEAM.CycleFlow")
        )
        return try! ModelContainer(for: schema, configurations: [config])
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}

// WICHTIG: Entitlements
// CycleFlow.entitlements:
// com.apple.developer.icloud-services = [CloudKit]
// com.apple.developer.icloud-container-identifiers = [iCloud.com.YOURTEAM.CycleFlow]
// com.apple.developer.ubiquity-kvstore-identifier = [iCloud.com.YOURTEAM.CycleFlow]
```

### CloudKit-Sync-Verhalten:
- Automatischer Sync im Hintergrund (keine User-Action nötig)
- Merge bei Konflikten: neuester `updatedAt` gewinnt
- Offline: Änderungen werden lokal gespeichert und bei Verbindung sync'd
- Privacy: Container ist **privat** — nur das Gerät des Users hat Zugriff

---

## 4. HealthKit Integration

### Permissions
```swift
// Info.plist Keys (PFLICHT für App Review):
// NSHealthShareUsageDescription
// NSHealthUpdateUsageDescription

let readTypes: Set<HKObjectType> = [
    // Zyklus
    .categoryType(forIdentifier: .menstrualFlow)!,
    .categoryType(forIdentifier: .intermenstrualBleeding)!,
    // Temperatur (Apple Watch S9+ / Ultra 2)
    .quantityType(forIdentifier: .appleSleepingWristTemperature)!,
    .quantityType(forIdentifier: .bodyTemperature)!,
    // Training & Recovery
    .workoutType(),
    .quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
    .quantityType(forIdentifier: .restingHeartRate)!,
    .quantityType(forIdentifier: .activeEnergyBurned)!,
    // Schlaf
    .categoryType(forIdentifier: .sleepAnalysis)!,
]

let writeTypes: Set<HKSampleType> = [
    .categoryType(forIdentifier: .menstrualFlow)!,
]
```

### Apple Health Import
```swift
struct HealthKitImporter {
    func importMenstrualFlow(from store: HKHealthStore) async throws -> [CycleEntry] {
        let type = HKCategoryType(.menstrualFlow)
        let query = HKSampleQuery(
            sampleType: type,
            predicate: nil,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
        ) { _, samples, error in ... }
        // Konvertiere HKCategorySample → CycleEntry
        // HKCategoryValueMenstrualFlow: notPresent/light/medium/heavy → FlowIntensity
    }
}
```

### Temperatur-Analyse
```swift
struct TemperatureAnalyzer {
    // Baseline aus Follikelphase (Tag 6 bis Ovulation)
    // Anstieg ≥ 0.2°C nach Ovulation = Lutealphase bestätigt
    // Anzeigen: "Deine Temperatur bestätigt: Lutealphase ✓"
    // NUR zeigen wenn ausreichend Daten vorhanden (min. 7 Tage)
}
```

---

## 5. JSON/CSV/XML Import (Clue, Flo, Apple Health)

```swift
enum ImportFormat { case clue, flo, appleHealth }

struct UniversalImporter {

    // Auto-Format-Erkennung (kein manuelles Auswählen)
    func detectFormat(from data: Data) throws -> ImportFormat {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
           json.first?["type"] != nil { return .clue }
        if let csv = String(data: data, encoding: .utf8),
           csv.contains("flow") || csv.contains("period") { return .flo }
        if let xml = String(data: data, encoding: .utf8),
           xml.contains("HKCategoryType") { return .appleHealth }
        throw ImportError.unknownFormat
    }

    // Clue JSON Format:
    // [{type: "period", date: "2024-01-15", value: {option: "heavy"}}, ...]
    func importClue(_ data: Data) throws -> ImportPreview {
        let json = try JSONDecoder().decode([ClueEntry].self, from: data)
        let periodEntries = json.filter { $0.type == "period" }
        let entries = periodEntries.compactMap { entry -> CycleEntry? in
            guard let date = ISO8601DateFormatter().date(from: entry.date) else { return nil }
            let cycle = CycleEntry()
            cycle.date = date
            cycle.flow = FlowIntensity(rawValue: entry.value.option ?? "medium")
            return cycle
        }
        return ImportPreview(entries: entries, source: "Clue")
    }

    // Flo CSV: date,type,value
    func importFlo(_ data: Data) throws -> ImportPreview { ... }

    // Apple Health XML Export
    func importAppleHealthXML(_ url: URL) async throws -> ImportPreview { ... }
}

struct ImportPreview {
    let entries: [CycleEntry]
    let source: String
    var count: Int { entries.count }
    // UI zeigt Preview BEVOR Import bestätigt wird
}
```

---

## 6. Lokalisierung (String Catalogs)

### Dateistruktur
```
Resources/
└── Localizable.xcstrings   ← Xcode 15 String Catalog Format
```

### Sprach-Priorität
1. `de` — Deutsch (Default, vollständig)
2. `en` — Englisch (vollständig)
3. `es`, `it`, `fr`, `pt` — Struktur angelegt, Keys vorhanden, Werte TODO

### Wichtige String-Gruppen
```
// Phasen
"phase.menstruation" = "Menstruation"
"phase.follicular" = "Follikelphase"
"phase.ovulation" = "Eisprung"
"phase.luteal" = "Lutealphase"

// Pluralformen (Xcode String Catalog übernimmt das automatisch)
"days.until.period %lld" = {
    one: "Noch 1 Tag bis zur Periode"
    other: "Noch %lld Tage bis zur Periode"
}

// Gym-Tipps (pro Phase)
"gym.tip.menstruation" = "..."
"gym.tip.follicular" = "..."
"gym.tip.ovulation" = "..."
"gym.tip.luteal" = "..."
```

### Datum/Zahlen
```swift
// IMMER Locale-aware formatieren:
Text(date, format: .dateTime.day().month(.wide))  // "15. März" / "March 15"
Text(cycleDay, format: .number)                    // automatisch lokalisiert
```

---

## 7. Widget-Spezifikation (WidgetKit)

```swift
struct CycleWidget: Widget {
    // Small (2x2): Phasenfarbe + Emoji + Tag + Kraft%
    // Medium (4x2): + Energie/Kraft Balken + Gym-Tipp (kurz)
    // Lock Screen: Phasen-Emoji + Zyklustag
}

// Timeline: Alle 6 Stunden aktualisieren
// Bei Tageswechsel: sofort neu laden
```

---

## 8. Push Notifications

| Trigger | Timing | Text |
|---|---|---|
| Periode erwartet | 3 Tage vorher | "Deine Periode kommt wahrscheinlich in 3 Tagen 🗓" |
| Ovulations-Tag | Morgens 8:00 | "Heute ist dein Peak-Tag — perfekt für schwere Lifts! 💪" |
| Periode überfällig | +3 Tage | "Eintragen nicht vergessen — das verbessert deine Vorhersage" |
| Insight (nach 60+ Tagen) | Wöchentlich | Personalisierter Einblick aus Daten |

---

## 9. Freemium (StoreKit 2)

**Free:**
- Periode tracken, Phasen sehen
- Grundlegende Gym-Tipps
- Kalender (3 Monate)
- Import (einmalig)

**CycleFlow Pro:**
- Unbegrenzte Historie
- Apple Health Sync (vollständig)
- Workout-Korrelations-Analyse
- Temperatur-Feature
- Smarte Notifications
- 90-Tage-Forecast
- Siri Shortcuts + Widgets
- Export

**Preise:** 4,99€/Monat — 34,99€/Jahr — 79,99€ Einmalig (optional)

---

## 10. Onboarding (5 Screens)

1. **Welcome** — Claim + 3 Feature-Highlights (animiert)
2. **Zyklus-Setup** — Zykluslänge (Slider 21–45) + Periodendauer (Slider 2–10)
3. **Letzter Start** — DatePicker, max = heute
4. **Import** — "Daten aus Clue/Flo importieren?" (überspringbar)
5. **Health** — HealthKit Permission mit klarer Erklärung pro Datentyp

---

## 11. Disclaimer (Pflicht)

Muss im Onboarding UND in den Einstellungen sichtbar sein:

> DE: "CycleFlow ist kein Medizinprodukt und ersetzt keine ärztliche Beratung.
> Die Vorhersagen basieren auf statistischen Durchschnittswerten.
> Nicht zur Verhütung geeignet."

> EN: "CycleFlow is not a medical device and does not replace medical advice.
> Predictions are based on statistical averages.
> Not suitable for contraception."
