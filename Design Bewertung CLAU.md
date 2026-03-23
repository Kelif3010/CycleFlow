# Design-Audit: CycleFlow 2.0

**Auditor:** Senior Apple HIG Designer (Claude Opus 4.6)
**Datum:** 20. März 2026
**Methode:** Vollständiger Code-Audit aller 30+ View-Dateien, Vergleich gegen Flo, Clue, Natural Cycles, Cycles, Stardust
**Verwendete Skill-Linsen:** `apple-hig-designer`, `swiftui-animation`, `swiftui-liquid-glass`, `ios-accessibility`, `swiftui-performance`, `design-systems`, `swiftui-patterns`, `swift-charts`, `live-activities`, `app-intents`

---

## Gesamtbewertung: 5.8 / 10

Ich weiche bewusst von den anderen Audits ab. Die 8.7 des Gemini-Audits ist Gefälligkeitsbewertung. Die 6.2 von ChatGPT ist näher dran, aber noch zu mild bei den strukturellen Problemen.

**CycleFlow ist keine schlechte App.** Sie hat eine klare Produktthese (zyklusbasiertes Training), ein funktionierendes Farbsystem und einzelne Momente, die über dem Indie-Durchschnitt liegen. Aber sie ist weit entfernt von einem Premiumprodukt. Die App hat ein Erste-Minute-Problem: Der Hero verkauft eine Ambition, die der Rest der App nicht einlöst. Das ist schlimmer als durchgängige Mittelmäßigkeit, weil es Erwartungen aufbaut und dann enttäuscht.

### Markteinordnung

| App | Stärke | CycleFlow-Position |
|---|---|---|
| **Flo** | Ecosystem-Breite, Trust, Watch, AI-Chat | Deutlich dahinter bei Systemreife und Vertrauensarchitektur |
| **Clue** | Wissenschaftliche Klarheit, Wearable-Sync | Dahinter bei Datenpräzision und klinischem Framing |
| **Natural Cycles** | FDA-cleared, Temperaturbasiert, Trust-Layer | Dahinter bei Glaubwürdigkeit und regulatorischer Kommunikation |
| **Cycles** | Reduktion, Partner-Sharing, Liquid Glass (iOS 26) | Dahinter bei Modernität und Fokus |
| **Stardust** | Kompromisslose visuelle Identität | Dahinter bei Brand-Kohärenz und Memorability |
| **CycleFlow** | Zyklusbasierte Trainingssteuerung | **Alleinstellungsmerkmal — aber gestalterisch nicht zu Ende geführt** |

CycleFlow besetzt die richtige Nische. Keine der genannten Apps liefert eine so direkte Übersetzung von Zyklusphase in Trainingsempfehlung. Das Problem: Diese Stärke ist visuell nicht dominant genug. Sie geht in einem Meer aus Karten, Badges und Charts unter.

---

## Innovation vs. Altbacken

### Was 2026-Niveau erreicht oder übertrifft

1. **Phasengetriebenes Farbsystem** (`CyclePhase+Visuals.swift`): Die vier Phasen haben nicht nur Accent-Colors, sondern ein volles semantisches Mapping (Accent, Secondary, Symbol, Gradient). Das ist durchdacht und hebt sich vom typischen „eine Accent-Color für alles" ab.

2. **TodayDecisionCard** (`TodayDecisionCard.swift`): Konzeptionell die beste Komponente der App. Sie übersetzt Daten in eine konkrete Handlungsempfehlung mit Supporting Signals. Das ist echte Coach-UX, kein Daten-Dashboard.

3. **BodyWeightContextCard**: Gewichtsschwankungen im Zykluskontext zu erklären statt nackte Zahlen zu zeigen — das ist kluger Produktgedanke, den keine der Konkurrenten so direkt umsetzt.

4. **Accessibility-Fokusrückgabe im Kalender** (`CalendarScreen.swift:13`): `@AccessibilityFocusState` nach Sheet-Dismiss. Sauberer als 90% der Indie-Apps. Zeigt, dass jemand mitgedacht hat.

### Was nach 2020 aussieht

1. **Das "Glass"-System ist kein Glass** (`GlassModifier.swift`): `.ultraThinMaterial` + weißer Overlay + Stroke + Shadow. Das ist Dribbble 2021. Kein einziger Aufruf von `.glassEffect()`, `GlassEffectContainer`, oder `buttonStyle(.glass)` im gesamten Projekt. Die App behauptet visuell "modern", liefert aber eine Generation zurück.

2. **Karten-Monotonie**: Jede Sektion ist eine Karte mit abgerundeten Ecken, Material-Hintergrund und Shadow. TodayScreen, InsightsScreen, SettingsScreen — alles dasselbe Rezept. Es gibt keine echte Oberflächen-Hierarchie, sondern nur Boxen in Boxen. Das ist UI-Grundrauschen, nicht Informationsarchitektur.

3. **Settings-Bruch** (`SettingsScreen.swift`): Die oberste Ebene zeigt Custom-Cards mit Icons. Die Unterseiten fallen in Standard-`List` mit Form-Controls. Das ist kein Designsystem, sondern zwei verschiedene Apps.

4. **Statische Charts** (`InsightsScreen.swift`): Der EnergyForecastChart ist 100pt hoch, versteckt alle Achsen, hat keine Interaktion. Das ist Dekoration, keine Analyse. Im Jahr 2026 erwarten Nutzer Touch-Exploration, Annotations, Kontextinformationen.

5. **Fixed Font Sizes überall**: `TodayHeroView` allein hat sieben verschiedene `.system(size: X)` Aufrufe. Kein `@ScaledMetric`, kein `DynamicTypeSize`-Check. Das ist nicht nur ein Accessibility-Problem — es ist ein Design-Defizit. Wer Typografie nicht systemisch denkt, hat kein Designsystem.

6. **PhaseMeshView = easeInOut-Blob** (`TodayHeroView.swift:52`): Drei Kreise, die sich mit 1.8s `easeInOut` hin- und herbewegen. Das ist kein „Mesh Gradient" — es ist ein animierter Hintergrund mit Blur. Die Bewegung ist vorhersagbar und mechanisch statt organisch. Vergleich: Apple Home-App nutzt `KeyframeAnimator` mit Perlin-Noise-artigen Pfaden.

7. **Widget ist Template-Code** (`CycleFocusWidget/`): Enthält noch Xcode-Boilerplate mit `emoji`-Property und Dummy-Timeline. Ein Premiumprodukt mit Template-Widget ist ein Widerspruch.

---

## Premium-Faktor

### Visuell: 6/10

Die erste Minute verkauft: `TodayHeroView` mit Mesh-Background und Gym-Tip-Glaskarte erzeugt einen "Wow"-Moment. Danach fällt die App in einen Rhythmus aus identischen Karten mit identischen Radien und identischen Schatten. Premium entsteht nicht aus Blur-Flächen, sondern aus **Hierarchie, Restraint und Konsequenz**. Die App hat von allem zu viel und von nichts genug.

### Haptisch: 4/10

Das Haptik-System ist das am stärksten überschätzte Element der App:
- `ScaleButtonStyle` triggert bei `isPressed` sofort `UIImpactFeedbackGenerator(.light)`.
- Viele Buttons triggern in ihrer Action-Closure **zusätzlich** manuell Haptik.
- Ergebnis: Doppelte Vibrationen, inkonsistente Intensitäten, Haptik bei jedem Fingerauflegen.
- Premium-Haptik ist **selten, präzise und bedeutungsvoll**. Hier ist sie inflationär und dadurch wertlos.

### Vertrauen: 4.5/10

Für ein Health-Produkt, das intime Körperdaten verarbeitet:
- Der Hero-Ring zeigt `cycleDay / 28.0` — eine feste Annahme, die wie Präzision aussieht, aber keine ist.
- Kein sichtbarer Datenschutz-Layer (Privacy-Policy, Datenverarbeitungshinweis, lokale Verarbeitung).
- Kein medizinischer Disclaimer an den Stellen, wo die App Empfehlungen gibt.
- Generischer Avatar (`person.fill`) in Settings — Placeholder-Sprache in einem intimen Kontext.
- Kein erkennbarer Unterschied zwischen beobachteten Daten und Prognosen in der UI.

### Kohärenz: 5.5/10

`AppDesign.swift` definiert Spacing, Radien, Haptics, Animations — das ist ein guter Anfang. Aber:
- Die Werte werden nicht konsequent verwendet. `cornerRadius: 28`, `30`, `32`, `36`, `40` — fünf verschiedene Radien.
- Kein Token-System für Farben. Phase-Colors sind hard-coded RGB in einer Extension, System-Colors sind inline.
- Kein definiertes Typografie-System. Jede View baut ihre eigene Font-Hierarchie.
- Kein Surface-System. Was ist ein Hero, was ist eine Card, was ist eine Row? Es gibt kein formales Regelwerk.

---

## Harte Befunde (Code-Level)

### 1. Null iOS-26-Modernisierung

Kein einziger Treffer im gesamten Projekt für:
- `.glassEffect()` / `GlassEffectContainer` / `.glassEffectUnpadded()`
- `buttonStyle(.glass)`
- `@ScaledMetric`
- `accessibilityReduceMotion` / `accessibilityReduceTransparency`
- `KeyframeAnimator` / `PhaseAnimator`
- `contentTransition(.numericText())`
- `NavigationTransition` / `.zoom` / `matchedTransitionSource`

Die App ist technisch eine iOS-17-App. Nicht eine einzige iOS-18- oder iOS-26-API wird genutzt.

### 2. Der Hero-Ring lügt

```swift
// TodayHeroView.swift:103
Circle()
    .trim(from: 0, to: CGFloat(cycleDay) / 28.0)
```

Für ein Produkt, das personalisierte Zykluslängen berechnet (`CycleCalculator`, `CycleSettings`), ist ein hardcoded `/28.0` ein Vertrauensbruch. Die Nutzerin sieht einen Fortschrittsring, der Präzision suggeriert, aber eine falsche Basis hat.

### 3. Insights = unkuratierter Card-Stack

`InsightsScreen.swift:22-68` stapelt **acht** Sektionen in einen ScrollView:
1. CoachHeroCard
2. EnergyForecastChart
3. WeightContextSection
4. PersonalInsightsSection
5. PerformanceMetricsView
6. CycleBlueprintView
7. CycleIntelligenceView
8. RecommendationCard

Keine Priorisierung. Kein Progressive Disclosure. Kein Segmented Control oder Tab-Umschaltung. Die Nutzerin muss scrollen und selbst entscheiden, was wichtig ist. Das ist kein "Insights"-Screen, sondern ein Daten-Dump.

### 4. Settings-Architektur ist ein Anti-Pattern

`SettingsScreen.swift` hat **16 `@State`-Properties** und übergibt sie per Binding an Subviews. Das ist nicht nur ein Code-Problem — es manifestiert sich im Design: Die Settings fühlen sich überladen an, weil sie architektonisch überladen sind. Ein sauberes `@Observable`-ViewModel würde sowohl Code als auch UX entlasten.

### 5. Keine Motion-Grammatik

Die App hat genau zwei Animationstypen:
- `spring(response: 0.4, dampingFraction: 0.8)` für alles
- `easeInOut(duration: 1.8)` für den Blob-Hintergrund

Premium-Apps haben eine **Bewegungssprache**: `.smooth` für Hierarchie, `.snappy` für Interaktion, `.bouncy` für Bestätigung, `contentTransition(.numericText())` für Werte. Hier gibt es eine Spring für alles.

### 6. Accessibility ist Fassade

Positive Einzelpunkte:
- `@AccessibilityFocusState` im Kalender
- `.accessibilityElement(children: .combine)` an mehreren Stellen
- Accessibility-Labels für VoiceOver

Systemische Lücken:
- **Kein** `accessibilityReduceMotion`-Check. Blob-Animationen, Entrance-Animationen, Background-Circles laufen immer.
- **Kein** `accessibilityReduceTransparency`-Check. Glass-Effekte bleiben auch bei Bedarf aktiv.
- **Kein** `@ScaledMetric` für layout-kritische Dimensionen (Hero-Höhe 440pt, Circle 72pt, Card-Radien).
- **Keine** Dynamic-Type-Prüfung. Feste Fontgrößen von 10pt bis 48pt, `minimumScaleFactor(0.75)` als Pflaster.
- Kalender-Overlay hat keine `accessibilityDismissAction` und keine Modal-Traits.
- **Kein** High-Contrast-Mode-Check (`colorSchemeContrast`).
- Weiße Texte auf Verlauf: Kein Kontrast-Check bei hellen Phasenfarben (Ovulation Gold).

### 7. Doppelte Haptik-Trigger

`ScaleButtonStyle` triggert `.light`-Haptik bei `isPressed`. Gleichzeitig:
- `TodayScreen.swift:29` — `AppDesign.Haptics.trigger(.medium)` bei Hero-Tap
- `CalendarScreen.swift:49` — `AppDesign.Haptics.trigger(.light)` bei Header-Tap
- Sheets-Speichern-Buttons triggern `.success()` plus den Style-eigenen `.light`

Ergebnis: Zwei Vibrationen pro Interaktion. Das fühlt sich nicht premium an, sondern nervös.

### 8. Emoji in UI-Komponenten

`CycleTimelineView.swift` nutzt Emojis für Mini-Badges statt SF Symbols. Emojis rendern plattformabhängig, skalieren nicht mit Dynamic Type und sind nicht Teil des Apple-Designsystems. In einer App, die überall SF Symbols nutzt, ist das ein Bruch.

---

## Was die App aktuell von 9/10 trennt

1. **Kein echtes Designsystem** — nur lose Konventionen
2. **Null iOS-26-APIs** — technisch eine 2023-App
3. **Kein Accessibility-System** — nur punktuelle Fixes
4. **Kein Trust-Layer** — für ein Health-Produkt fatal
5. **Kein Motion-System** — eine Spring für alles
6. **Kein Informations-Hierarchie-Konzept** — alles ist eine Karte
7. **Kein Surface-System** — Hero, Card und Row sind visuell kaum unterscheidbar
8. **Widget/LiveActivity = Boilerplate** — beschädigt jede Premium-Wahrnehmung

---

## Roadmap auf 9/10

### Phase 1: Fundament (Designsystem + Trust)

#### 1.1 — Design-Token-System aufbauen
**Skills:** `design-systems`, `apple-hig-designer`

```
Surfaces: Hero (max 1 pro Screen), Card (Primary), Card (Secondary), Row (Utility)
Radii: 3 Stufen statt 5 (hero: 36, card: 24, element: 14)
Shadows: 2 Stufen (elevated, subtle) statt ad-hoc Werte
Typography: 5 Stufen (display, title, headline, body, caption) als Text Styles
Colors: Formales Token-System (phase.accent, phase.secondary, surface.primary, surface.secondary, text.primary, text.secondary)
Spacing: Bestehendes System beibehalten (einziger konsequent durchgehaltene Teil)
```

**Betroffene Dateien:** `AppDesign.swift` (zentral erweitern), alle Views (konsistent anwenden)

#### 1.2 — Hero-Ring datenwahr machen
**Skills:** `apple-hig-designer`

```swift
// Statt:
CGFloat(cycleDay) / 28.0
// Verwende:
CGFloat(cycleDay) / CGFloat(settings.effectiveCycleLength)
```

**Betroffene Dateien:** `TodayHeroView.swift`

#### 1.3 — Trust-Layer einbauen
**Skills:** `apple-hig-designer`, `ios-accessibility`

- Prognosen visuell als Prognosen kennzeichnen (gestrichelte Linien, Unsicherheitsbereiche, „geschätzt"-Label)
- Medizinischer Disclaimer als Footer bei Trainingsempfehlungen
- Datenherkunft sichtbar machen: „Basierend auf X getrackten Zyklen"
- Generischen Avatar durch Produktstatus ersetzen: Health-Sync-Status, letzte Aktualisierung, Datenbasis

**Betroffene Dateien:** `TodayHeroView.swift`, `TodayDecisionCard.swift`, `InsightsScreen.swift`, `SettingsScreen.swift`

---

### Phase 2: iOS-26-Modernisierung

#### 2.1 — Echtes Liquid Glass einführen
**Skills:** `swiftui-liquid-glass`

```swift
// GlassModifier.swift ersetzen durch:
extension View {
    func glassStyle(cornerRadius: CGFloat = 24) -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular.interactive(), in: .rect(cornerRadius: cornerRadius))
        } else {
            self.modifier(LegacyGlassModifier(cornerRadius: cornerRadius))
        }
    }
}
```

- `GlassEffectContainer` für Hero-Cards wo mehrere Glass-Flächen koexistieren
- `buttonStyle(.glass)` für Primäraktionen in Sheets
- Fallback: Dezentes Material ohne Faux-Glass-Simulation für ältere Systeme

**Betroffene Dateien:** `GlassModifier.swift`, `TodayHeroView.swift`, `SheetComponents.swift`, `CalendarScreen.swift`

#### 2.2 — Motion-Sprache definieren
**Skills:** `swiftui-animation`

```swift
enum AppMotion {
    static let hierarchy: Animation = .smooth(duration: 0.35)     // Screen-Übergänge, Section-Ein/Ausblendung
    static let interaction: Animation = .snappy(duration: 0.25)   // Button-Press, Toggle, Chip-Selection
    static let celebration: Animation = .bouncy(duration: 0.5)    // Speichern, Milestone, Achievement
    static let numeric: ContentTransition = .numericText()         // Alle Zahlenwerte
}
```

- `PhaseMeshView`: `KeyframeAnimator` statt `easeInOut` für organische Blob-Bewegung
- `premiumEntrance`: `PhaseAnimator` mit gestaffelten Phasen statt manuellem `@State`
- Phasenwechsel: `matchedGeometryEffect` oder `.navigationTransition(.zoom(...))` für Hero-to-Detail
- **Alle numerischen Displays:** `contentTransition(.numericText())` — Cycle Day, Metriken, Prozente

**Betroffene Dateien:** `AppDesign.swift`, `TodayHeroView.swift`, `CycleTimelineView.swift`, `CalendarScreen.swift`, `InsightsScreen.swift`

#### 2.3 — Reduce Motion / Reduce Transparency respektieren
**Skills:** `ios-accessibility`, `swiftui-animation`

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion
@Environment(\.accessibilityReduceTransparency) private var reduceTransparency

// In PhaseMeshView:
if reduceMotion { /* statischer Gradient statt animierte Blobs */ }

// In GlassModifier:
if reduceTransparency { /* opaker Hintergrund statt Material */ }
```

**Betroffene Dateien:** `AnimatedPhaseBackground.swift`, `PhaseMeshView` in `TodayHeroView.swift`, `GlassModifier.swift`, `EntranceAnimation` in `AppDesign.swift`

---

### Phase 3: Informationsarchitektur

#### 3.1 — Insights brutal kürzen
**Skills:** `apple-hig-designer`, `swift-charts`

Aktuell 8 gleichwertige Sektionen. Ziel: 3 Above-the-Fold.

```
Above the Fold:
1. Coach-Insight (1 Satz, keine Card — direkter Text mit Phase-Tint)
2. Energy-Chart (interaktiv, mit Achsen, Touch-Exploration, Phase-Annotations)
3. Primary Action (was soll ich JETZT tun?)

Below the Fold (aufklappbar oder via Segment-Tabs):
- Performance Metrics
- Cycle Blueprint
- Personal Insights
- Weight Context
```

- Chart: Mindesthöhe 180pt statt 100pt, `chartXSelection` für Touch-Detail, sichtbare Y-Achse mit Kontext
- Progressive Disclosure statt endloser Card-Stack

**Betroffene Dateien:** `InsightsScreen.swift`

#### 3.2 — Surface-Hierarchie einführen
**Skills:** `design-systems`, `apple-hig-designer`

Statt "alles ist eine Karte":

| Surface | Verwendung | Visuelle Behandlung |
|---|---|---|
| **Hero** | 1x pro Screen, primäre Botschaft | Volle Breite, Mesh/Gradient, kein Border, großer Radius |
| **Primary Card** | Handlungsrelevante Sektionen | Material-Background, subtiler Border, Standard-Radius |
| **Inline Row** | Listen, Settings, sekundäre Info | Kein eigener Background, Divider-Trennung |
| **Chip/Badge** | Status-Indikatoren | Capsule, Phase-Tint, kompakt |

Aktuell: Hero und Utility-Row sehen fast gleich aus. Das muss sich ändern.

**Betroffene Dateien:** Alle Screen- und Component-Views

#### 3.3 — Settings als Produktoberfläche
**Skills:** `apple-hig-designer`

- Generischen Avatar entfernen
- Header: Zyklusstatus, Datenbasis, Sync-Status — echte Produktinformation
- Konsistente Richtung wählen: Entweder komplett natives `List`-Pattern (dann auch auf Ebene 1) oder komplett custom (dann auch in Unterseiten)
- 16 `@State`-Properties → 1 `@Observable` ViewModel

**Betroffene Dateien:** `SettingsScreen.swift`

---

### Phase 4: Haptik & Interaktion

#### 4.1 — Haptik-Audit
**Skills:** `apple-hig-designer`

Drei Klassen, strikt eingehalten:

| Klasse | Wann | Feedback |
|---|---|---|
| **Navigation** | Sheet öffnen, Tab wechseln | `selection()` — nur einmal |
| **Commit** | Speichern, Period-Toggle, Workout-Log | `success()` — nur einmal |
| **Fehler** | Validation, Grenzwert | `error()` — nur einmal |

Alles andere: **keine Haptik**. Kein Feedback auf Button-Press-State. Kein `.light` auf jeden Tap.

- `ScaleButtonStyle`: Haptik-Trigger entfernen
- Action-Closures: Nur noch bei tatsächlicher Zustandsänderung

**Betroffene Dateien:** `AppDesign.swift`, `SheetComponents.swift`, `TodayScreen.swift`, `CalendarScreen.swift`, alle Sheets

#### 4.2 — Emojis durch SF Symbols ersetzen
**Skills:** `apple-hig-designer`

`CycleTimelineView.swift` Mini-Badges: SF Symbols statt Emojis. Konsistentes Rendering, Dynamic-Type-Skalierung, systemkonformes Verhalten.

**Betroffene Dateien:** `CycleTimelineView.swift`

---

### Phase 5: Companion Surfaces

#### 5.1 — Widget produktreif machen oder deaktivieren
**Skills:** `apple-hig-designer`, `live-activities`

Entweder:
- Vollwertiges Widget: Phase-Gradient-Background, heutiger Trainingsfokus, Cycle-Day-Badge, nächstes Event
- Oder: Widget-Target aus dem Build entfernen bis es fertig ist

Kein Zwischenzustand. Template-Boilerplate in einem Premiumprodukt ist ein Release-Blocker.

**Betroffene Dateien:** `CycleFocusWidget/`

#### 5.2 — Live Activity für aktive Phasen
**Skills:** `live-activities`

- Compact: Phase-Symbol + Cycle Day
- Expanded: Phase-Name + Trainingsfokus + Countdown bis Phasenwechsel
- Trigger: Automatisch bei Menstruation oder Power-Window-Beginn

**Betroffene Dateien:** `CycleFocusWidgetLiveActivity.swift`, neuer `ActivityAttributes`-Typ

#### 5.3 — App Intents für Zero-UI-Logging
**Skills:** `app-intents`

- „Hey Siri, log meine Periode" → PeriodLogIntent
- „Hey Siri, wie ist mein Zyklustag?" → CycleDayQuery
- Action Button → Quick-Log

**Betroffene Dateien:** `AppIntents.swift` (existiert bereits als Stub)

---

### Phase 6: Typografie & Dynamic Type

#### 6.1 — Feste Fontgrößen durch Text Styles ersetzen
**Skills:** `ios-accessibility`, `swiftui-patterns`

```swift
// Statt:
.font(.system(size: 32, weight: .bold, design: .rounded))

// Verwende:
.font(.largeTitle.weight(.bold))
.fontDesign(.rounded)
```

Wo exakte Kontrolle nötig: `@ScaledMetric` für Dimensionen, nicht für Fonts.

```swift
@ScaledMetric(relativeTo: .title) private var heroCircleSize: CGFloat = 72
@ScaledMetric(relativeTo: .body) private var cardPadding: CGFloat = 18
```

**Betroffene Dateien:** `TodayHeroView.swift`, `OnboardingView.swift`, `CalendarDayCell.swift`, `CalendarScreen.swift`, `InsightsScreen.swift`, `SheetComponents.swift`, `CycleTimelineView.swift`

---

## Priorisierung

| Priorität | Maßnahme | Impact auf Bewertung |
|---|---|---|
| **P0** | Hero-Ring datenwahr machen | +0.3 (Vertrauen) |
| **P0** | Widget fertigstellen oder entfernen | +0.3 (Kohärenz) |
| **P0** | Doppelte Haptik eliminieren | +0.2 (Premium-Feel) |
| **P1** | Design-Token-System | +0.5 (Fundament für alles Weitere) |
| **P1** | Liquid Glass einführen | +0.4 (Modernität) |
| **P1** | Motion-Sprache definieren | +0.3 (Premium-Feel) |
| **P1** | Insights kürzen | +0.3 (Informationsarchitektur) |
| **P2** | Accessibility-System | +0.4 (Systemreife) |
| **P2** | Trust-Layer | +0.3 (Vertrauen) |
| **P2** | Settings-Redesign | +0.2 (Kohärenz) |
| **P3** | Live Activities | +0.2 (Companion) |
| **P3** | App Intents / Siri | +0.1 (Ecosystem) |

**Summe bei vollständiger Umsetzung: 5.8 + 3.5 = 9.3/10**

---

## Fazit

CycleFlow hat das richtige Produkt in der richtigen Nische. Die Trainingssteuerung über Zyklusphasen ist ein echtes Alleinstellungsmerkmal, das keine der großen Apps so direkt umsetzt. Aber die Ausführung hält nicht Schritt mit der Ambition.

Die App verkauft in der ersten Minute ein Premiumprodukt und liefert danach eine ambitionierte Indie-App. Der Weg zu 9/10 erfordert keine neuen Features, sondern **Disziplin**: weniger Karten, weniger Haptik, weniger Sektionen, weniger Radien, weniger Animationstypen — und dafür ein System, das die vorhandene Qualität konsequent auf jede Oberfläche durchsetzt.

Die technische Basis (SwiftUI, SwiftData, HealthKit, Charts) ist solide. Was fehlt, ist nicht Code-Qualität, sondern **Design-Governance**: ein formales Regelwerk, das verhindert, dass jede View ihre eigene visuelle Realität erfindet.
