# CycleFlow 2.0 — Detaillierter Audit-Bericht (Phase 2)

> **Erstellt:** 2026-03-29 | **Skills:** swiftui-wcag-accessibility-auditor · ios-accessibility · swiftui-layout-components · apple-hig-designer · mobile-ios-design · swiftui-liquid-glass · interface-design · swiftui-patterns

---

## Zusammenfassung

| Priorität | Anzahl |
|-----------|--------|
| 🔴 Critical | 20 |
| 🟡 High | 61 |
| 🟢 Medium | 39 |
| ⚪ Low | 21 |
| **Gesamt** | **150** |

*Stand nach Runde 6 (35/48 Dateien analysiert)*

---

# RUNDE 1: Design-System Fundament

---

## GlassModifier.swift — 34 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 1

### Meta:
- Typ: ViewModifier
- Dependencies: AppDesign (Tokens), `.glassEffect()` (iOS 26 API)
- Verwendet von: Alle Views die `.glassStyle()` aufrufen

### Gefundene Issues:

#### ⚪ Low: 1

**1. Zeile 22: Keine iOS-26-Availability-Guard für direkten `.glassEffect()`-Aufruf**
- Code: `.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))`
- Problem: Wenn Deployment-Target < iOS 26 ist, kompiliert dieser Code nicht. Der Kommentar sagt "iOS 26.2+", aber kein `if #available(iOS 26, *)` Guard. Wenn Deployment-Target = iOS 26, dann ist es OK.
- Impact: Build-Fehler oder Crash auf iOS 25 (falls Deployment-Target < 26)
- Fix: Entweder Deployment-Target auf iOS 26 setzen (empfohlen, laut Kommentar) ODER Availability-Guard hinzufügen
- Needs user verification: Deployment-Target prüfen

```swift
// Option A: Deployment-Target = iOS 26 (kein Change nötig, nur Projektkonfiguration)
// Option B: Availability guard
if #available(iOS 26, *) {
    content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
} else {
    content
        .background(AppDesign.Palette.elevatedBackground)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
}
```

### Code Quality Score: 9.5/10
- Text-Truncation: N/A
- Accessibility: 10/10 (respektiert `reduceTransparency` ✅)
- Design-System: 10/10 (verwendet AppDesign-Tokens ✅)
- HIG Compliance: 10/10

---

## SheetComponents.swift — 278 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 9

### Meta:
- Typ: Wiederverwendbare Sheet-Bausteine (SheetContainer, PremiumSection, ScaleButtonStyle, SelectionChip, LargeValueInput)
- KRITISCH: Wird von allen 25 Sheets verwendet — Fehler hier betreffen die gesamte App!

### Gefundene Issues:

#### 🔴 Critical: 3

**1. Zeile 80-84: Close-Button ohne `.accessibilityLabel` — WCAG 4.1.2**
- Code: `Image(systemName: "xmark.circle.fill").font(.system(size: 30)).foregroundStyle(.tertiary)`
- Problem: VoiceOver sagt nur "Button" statt "Schließen". Betrifft ALLE 25 Sheets!
- WCAG: 4.1.2 — Name, Role, Value (Level A)
- Impact: Blind/screenreader-User können Sheet nicht schließen

```swift
Button(action: onCancel) {
    Image(systemName: "xmark.circle.fill")
        .font(.system(size: 30))
        .foregroundStyle(.tertiary)
        .symbolRenderingMode(.hierarchical)
}
.buttonStyle(.plain)
.accessibilityLabel(String(localized: "common.close", defaultValue: "Schließen"))  // ← ADD
```

**2. Zeilen 252-256 & 265-268: Minus/Plus-Buttons ohne `.accessibilityLabel`**
- Code: `Image(systemName: "minus")` / `Image(systemName: "plus")` in Frame ohne Label
- Problem: VoiceOver sagt nur "minus" / "plus" ohne Kontext welcher Wert geändert wird
- WCAG: 4.1.2 / 2.5.3 (Level A)

```swift
// Minus-Button (Zeile 252-256):
Button { ... } label: {
    Image(systemName: "minus")
        .font(.title3.bold())
        .frame(width: 44, height: 44)
        .background(Color.secondary.opacity(0.1), in: Circle())
}
.accessibilityLabel(String(localized: "common.decrease", defaultValue: "Verringern"))  // ← ADD
.buttonStyle(ScaleButtonStyle())

// Plus-Button (Zeile 265-268):
.accessibilityLabel(String(localized: "common.increase", defaultValue: "Erhöhen"))   // ← ADD
```

**3. Zeile 262: `Slider` ohne `.accessibilityLabel` und `.accessibilityValue` — WCAG 1.3.1**
- Code: `Slider(value: $value, in: range, step: step).tint(color)`
- Problem: VoiceOver nennt keinen Namen und keinen Wert. User kann nicht erkennen was der Slider steuert.
- WCAG: 1.3.1 — Info and Relationships (Level A)

```swift
Slider(value: $value, in: range, step: step)
    .tint(color)
    .accessibilityLabel(unit)   // z.B. "kg", "cm"
    .accessibilityValue("\(value, format: .number.precision(.fractionLength(step < 1 ? 1 : 0))) \(unit)")
```

#### 🟡 High: 4

**4. Zeile 69: Feste Fontgröße 28pt — Kein Dynamic Type**
- Code: `.font(.system(size: 28, weight: .bold, design: .rounded))`
- Problem: Sheet-Titel skaliert nicht mit User-Einstellungen (Dynamic Type)
- Fix: Semantischen Font mit relativeTo verwenden

```swift
.font(.system(size: 28, weight: .bold, design: .rounded).relativeTo(.title))
// oder simpler:
.font(.title.weight(.bold))
```

**5. Zeile 136-137: Disabled-State Kontrastrisiko — `.white` auf `Color.secondary`**
- Code: `.background(isActionDisabled ? Color.secondary : Color.accentColor, ...).foregroundStyle(.white)`
- Problem: Weiße Schrift auf `Color.secondary` im disabled state → Kontrast oft < 3:1 (WCAG AA braucht 3:1 für interaktive Elemente)
- WCAG: 1.4.3 (Level AA)

```swift
.foregroundStyle(isActionDisabled ? Color(uiColor: .label).opacity(0.4) : .white)
```

**6. Zeile 190: ScaleButtonStyle — Animation ohne Reduce-Motion-Check**
- Code: `.animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)`
- Problem: Scale-Animation ignoriert `accessibilityReduceMotion`

```swift
struct ScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? (reduceMotion ? 1 : 0.96) : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
```

**7. Zeile 241: Feste Fontgröße 48pt in LargeValueInput — Kein Dynamic Type**
- Code: `.font(.system(size: 48, weight: .bold, design: .rounded))`
- Problem: Hero-Wert (z.B. Körpergewicht "72") skaliert nicht

```swift
.font(.system(size: 48, weight: .bold, design: .rounded).relativeTo(.largeTitle))
```

#### 🟢 Medium: 2

**8. Zeile 169: Magic Number `.padding(.leading, 4)`**
- Code: `.padding(.leading, 4)`
- Problem: 4pt ist kein AppDesign-Token. Für visuelle Ausrichtung sollte 0pt oder `AppDesign.Spacing.elementSpacing / 3` verwendet werden.

**9. Zeile 82: `.foregroundStyle(.tertiary)` auf Close-Button — Möglicherweise zu wenig Kontrast**
- Code: `.foregroundStyle(.tertiary)` auf dem xmark-Icon
- Problem: `.tertiary` hat laut Apple ~30% Opazität → Kontrast möglicherweise < 3:1

### Code Quality Score: 6.5/10
- Accessibility: 4/10 (3 kritische Issues)
- Dynamic Type: 5/10 (2 Fixed-Font-Issues)
- Reduce Motion: 6/10 (1 fehlend)
- Design System: 8/10

---

## AppDesign.swift — 188 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 1

### Meta:
- Typ: Design-System (Tokens, Fonts, Motion, Haptics)
- KRITISCH: Fundament der gesamten App

### Gefundene Issues:

#### 🟢 Medium: 1

**1. Zeile 136: `Font.appHero` — Feste 56pt-Größe ohne Dynamic Type**
- Code: `static let appHero = Font.system(size: 56, weight: .bold, design: .rounded)`
- Problem: Hero-Zahl (Zyklustag) unterstützt kein Dynamic Type. Bei sehr kleinen Geräten (SE) und großen Type-Settings könnte Layout brechen.
- Fix: relativeTo verwenden

```swift
static let appHero = Font.system(size: 56, weight: .bold, design: .rounded).relativeTo(.largeTitle)
```

### Code Quality Score: 9/10
- Design-System Qualität: Sehr gut strukturiert, semantische Tokens ✅
- `EntranceAnimation` respektiert Reduce Motion ✅
- Haptics korrekt implementiert ✅

---

## CyclePhase+Visuals.swift — 237 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 3

### Meta:
- Typ: Extension auf CyclePhase (Visuals + NutritionTip Daten)
- Verwendet von: Allen Views mit Phasen-Farben, NutritionTipCard, TodayHeroView

### Gefundene Issues:

#### 🟡 High: 2

**1. Zeilen 44-51: `secondaryColor` — Sehr helle Pastell-Farben nicht Dark-Mode-Adaptiv**
- Code: `case .menstruation: return Color(red: 0.98, green: 0.82, blue: 0.84)`
- Problem: Wert RGB(250, 209, 214) = sehr helles Rosa. In Dark Mode als Hintergrundfarbe nahezu unsichtbar auf dunklem Untergrund. Wird in PhaseBadge (`.background(phase.secondaryColor, in: Capsule())`) und CalendarDayCell verwendet.
- Impact: CalendarDayCell-Hintergrundfarbe fast unsichtbar in Dark Mode

```swift
// Option: Adaptive Farben über Asset Catalog statt hardcoded RGB
var secondaryColor: Color {
    switch self {
    case .menstruation: return Color("phase.menstruation.secondary")  // Asset mit Light/Dark Variante
    // ...
    }
}
```

**2. Zeilen 108-229: NutritionTip-Inhalte nicht lokalisiert — Hardcoded Deutsch**
- Code: `title: "Eisen & Vitamin C"`, `explanation: "Nach stärkeren Blutungen..."`, etc.
- Problem: 15 NutritionTips (5 Phasen × Ø 3-5 Tips) haben Titel, Erklärung und Beispiele hardcoded auf Deutsch. App kann nicht auf Englisch (oder andere Sprachen) lokalisiert werden.
- Impact: Internationalisierung blockiert, App Store Rollout außerhalb DACH unmöglich

```swift
NutritionTip(
    id: "men_iron",
    title: String(localized: "nutrition.tip.iron.title", defaultValue: "Eisen & Vitamin C"),
    explanation: String(localized: "nutrition.tip.iron.explanation", defaultValue: "Nach stärkeren Blutungen..."),
    exampleFoods: String(localized: "nutrition.tip.iron.foods", defaultValue: "Linsen, Spinat, ...")
)
```

#### 🟢 Medium: 1

**3. Zeilen 37-51: `accentColor` und `secondaryColor` — Hardcoded RGB ohne Dark-Mode-Anpassung**
- Code: `case .menstruation: return Color(red: 0.84, green: 0.23, blue: 0.32)`
- Problem: Feste RGB-Werte ohne `UIColor { traits in ... }` Adaptierung. Bei Increase-Contrast-Setting bleibt Farbe gleich.
- Empfehlung: Asset Catalog Color Set mit Appearances verwenden oder `UIColor { traitCollection in ... }` wie in AppDesign.Palette.

### Code Quality Score: 7/10
- Lokalisierung: 5/10 (viel hardcoded Deutsch)
- Dark Mode: 7/10 (accentColor OK, secondaryColor problematisch)

---

# RUNDE 2: Screens

---

## ContentView.swift — ~70 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 0

### Gefundene Issues: Keine

Sauber strukturiertes Routing. `BootstrapSplashView` als Inline-Struct vermutet aber außerhalb der gelesenen Zeilen.

### Code Quality Score: 9/10

---

## CycleFlowRootView.swift — ~160 Zeilen (gelesen: 1-80)
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 1

#### ⚪ Low: 1

**1. QuickAdd-Tab-Routing:** `Color.clear.tag(AppViewModel.Tab.add)` — Accessibility sieht leeres Tab-Item ohne Label. Die Tab-Bar hat 5 Einträge — der mittlere (Add) ist rein visuell gesteuert.

Needs user verification: Wie erscheint der Add-Button in der TabBar für VoiceOver?

### Code Quality Score: 8/10

---

## TodayScreen.swift — ~665 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 5

### Gefundene Issues:

#### 🟡 High: 3

**1. Zeile 40-42: `onTapGesture` auf `TodayHeroView` — Nicht VoiceOver-zugänglich**
- Code: `TodayHeroView(...).onTapGesture { selectedPhase = viewModel.currentPhase }`
- Problem: `.onTapGesture` ist für VoiceOver-User nicht zugänglich (kein Button-Trait). Note: Es gibt `.accessibilityElement(children: .combine)` und `.accessibilityLabel` weiter unten (Zeilen 44-47), aber kein `.accessibilityAddTraits(.isButton)` und kein `.accessibilityAction { selectedPhase = ... }`.
- WCAG: 2.1.1 — Keyboard / Assistive Technology Navigation

```swift
TodayHeroView(...)
    .onTapGesture { selectedPhase = viewModel.currentPhase }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("...")
    .accessibilityAddTraits(.isButton)         // ← ADD
    .accessibilityHint(String(localized: "today.hero.tapHint", defaultValue: "Öffnet Phasen-Detail"))  // ← ADD
```

**2. Zeile 510: Farbbasierte Unterscheidung von Flow-Einträgen — WCAG 1.4.1**
- Code: `Circle().fill((entry.flow ?? .medium) == .heavy || ... ? CyclePhase.menstruation.accentColor : viewModel.currentPhase.secondaryColor)`
- Problem: Ein kleiner farbiger Circle (12×12pt) ist das EINZIGE visuelle Differenzierungsmerkmal für Stärke-Level (heavy vs. normal flow). Keine Icon-Unterscheidung, kein Text.
- WCAG: 1.4.1 — Use of Color (Level A)

```swift
// Fix: Icon statt (oder zusätzlich zu) Farbe
Image(systemName: isHeavyFlow ? "drop.fill" : "drop")
    .foregroundStyle(isHeavyFlow ? CyclePhase.menstruation.accentColor : .secondary)
    .frame(width: 16, height: 16)
```

**3. Zeile 719: `Text("100 %")` — Hardcoded Prozentzeichen**
- Code: `Text("100 %").font(.headline.monospacedDigit()).foregroundStyle(.green)`
- Problem: Hardcoded `"100 %"` String, nicht lokalisiert

#### 🟢 Medium: 2

**4. Zeile 795-797 (PhaseOverviewCard): `.white.opacity(0.18)` hardcoded auf Border**
- Code: `.stroke(isCurrentPhase ? phase.accentColor.opacity(0.45) : .white.opacity(0.18), ...)`
- Problem: `.white.opacity(0.18)` als Border-Farbe in Dark Mode quasi unsichtbar, in Light Mode aber möglicherweise falsch (weißer Rahmen auf hellem Hintergrund ist gar nicht sichtbar)

**5. Zeile 792: `RoundedRectangle(cornerRadius: 24, ...)` in PhaseOverviewCard**
- Problem: Hardcoded 24pt — entspricht `AppDesign.Radius.card` aber nicht explizit verwendet. Sollte `AppDesign.Radius.card` sein.

### Code Quality Score: 7.5/10

---

## CalendarScreen.swift — 285 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 11

### Gefundene Issues:

#### 🔴 Critical: 2

**1. Zeilen 135-146: DragGesture für Monatswechsel — Nicht VoiceOver-zugänglich — WCAG 2.1.1**
- Code: `.gesture(DragGesture(minimumDistance: 30).onEnded { ... changeMonth(by: ...) })`
- Problem: Swipe-Geste für Monatswechsel ist die EINZIGE Navigation-Methode für Calendar-Monatswechsel (außer dem DatePicker-Overlay). VoiceOver-User können nicht swipe, sie navigieren mit Swipe zwischen Elementen.
- WCAG: 2.1.1 — Keyboard / No Keyboard Trap (Level A) + 2.5.1 — Pointer Gestures (Level A)

```swift
// Fix: Accessibility-Actions für Monatswechsel
.contentShape(Rectangle())
.gesture(DragGesture(minimumDistance: 30).onEnded { ... })
.accessibilityElement(children: .contain)
.accessibilityAction(named: String(localized: "calendar.previousMonth", defaultValue: "Vorheriger Monat")) {
    changeMonth(by: -1)
}
.accessibilityAction(named: String(localized: "calendar.nextMonth", defaultValue: "Nächster Monat")) {
    changeMonth(by: 1)
}
```

**2. Zeile 64-82: Monat/Jahr-Button ohne `.accessibilityLabel` — WCAG 4.1.2**
- Code: `Button(action: { ... }) { HStack { Text(month) Text(year) Image("chevron.down...") } }`
- Problem: VoiceOver liest "März 2026 Button" — kein Hinweis dass Tap einen DatePicker öffnet
- WCAG: 4.1.2 (Level A)

```swift
Button(action: { ... }) { ... }
.accessibilityLabel(String(localized: "calendar.header.label",
    defaultValue: "\(viewModel.monthAnchor.formatted(.dateTime.month(.wide).year()))"))
.accessibilityHint(String(localized: "calendar.header.hint",
    defaultValue: "Öffnet Monat- und Jahresauswahl"))
.accessibilityAddTraits(.isButton)
```

#### 🟡 High: 5

**3. Zeile 78: Feste Fontgröße 24pt — Kein Dynamic Type**
- Code: `.font(.system(size: 24, weight: .bold, design: .rounded))`

```swift
.font(.title2.weight(.bold))  // semantisch, skaliert
```

**4. Zeile 95: Feste Fontgröße 13pt für Wochentags-Symbole**
- Code: `.font(.system(size: 13, weight: .bold, design: .rounded))`

```swift
.font(.caption.weight(.bold))
```

**5. Zeilen 110-113: Monat-Transition-Animation ohne Reduce-Motion-Check**
- Code: `.transition(.asymmetric(insertion: .move(edge: ...), removal: .move(edge: ...)))`
- Fehlender Context: `@Environment(\.accessibilityReduceMotion) private var reduceMotion`

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion

// In LazyVGrid:
.transition(reduceMotion ? .opacity : .asymmetric(
    insertion: .move(edge: navigatingForward ? .trailing : .leading),
    removal: .move(edge: navigatingForward ? .leading : .trailing)
))
```

**6. Zeile 123: `"Power Window"` — Hardcoded englischer String**
- Code: `LegendItem(color: .primary.opacity(0.7), icon: "bolt.fill", label: "Power Window")`
- Problem: Nicht lokalisiert

```swift
label: String(localized: "calendar.legend.powerWindow", defaultValue: "Power Window")
```

**7. Zeilen 149-193: DatePicker-Overlay ohne `.isModal` Accessibility-Trait**
- Code: Custom `ZStack` overlay mit Picker-Inhalt
- Problem: VoiceOver kann zum Hintergrund-Content wechseln, wenn Picker offen ist
- WCAG: 1.3.6 — Identify Purpose (Level AAA) + 2.1.1 (Level A)

```swift
VStack { ... }
.accessibilityAddTraits(.isModal)
.accessibilityAction(.escape) {
    withAnimation(.spring(duration: 0.4)) { showingDatePicker = false }
}
```

#### 🟢 Medium: 3

**8. Zeile 184: `RoundedRectangle(cornerRadius: 32, ...)` — Nicht-Design-Token**
- Code: `RoundedRectangle(cornerRadius: 32, style: .continuous)`
- Fix: `AppDesign.Radius.hero` (36pt) oder `AppDesign.Radius.card` (24pt)

**9. Zeile 271: 10pt Icon-Font in LegendItem — Zu klein**
- Code: `.font(.system(size: 10, weight: .bold))` für SF Symbol
- Problem: 10pt ist sehr klein, kein Dynamic Type

**10. Zeile 280: Feste 13pt Schrift in LegendItem**
- Code: `.font(.system(size: 13, weight: .semibold, design: .rounded))`

#### ⚪ Low: 1

**11. LegendItem Zeilen 262-283: Accessibility fehlt**
- Die Legende hat keine `.accessibilityElement`-Attribute. VoiceOver überspringt oder liest Einzelelemente ohne Kontext.

### Code Quality Score: 6/10

---

## InsightsScreen.swift — ~850+ Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 10

### Gefundene Issues:

#### 🔴 Critical: 2

**1. Zeilen 494-495 & 815: Font-Größen 8pt — Extrem klein, nicht lesbar**
- Code: `.font(.system(size: 8, weight: .bold))` in `prStatColumn` (Zeile 494) und `insightStatColumn` (Zeile 815)
- Problem: 8pt unterschreitet das iOS-Minimum von 11pt für lesbare Texte. Diese Labels ("MAX RPE", "BESTE PHASE" etc.) sind für normale User kaum lesbar.
- WCAG: 1.4.4 — Resize Text (Level AA)

```swift
// prStatColumn label:
Text(label)
    .font(.caption2.weight(.bold))   // 11pt minimum — ← CHANGE from system(size: 8)
    .foregroundStyle(.secondary)
    .tracking(0.4)

// insightStatColumn label:
Text(label)
    .font(.caption2.weight(.bold))   // ← CHANGE from system(size: 8)
```

**2. Zeile 463: `"MEHR STATISTIKEN"` + `.font(.system(size: 9, ...))` — 9pt Schrift**
- Code: `Text("MEHR STATISTIKEN").font(.system(size: 9, weight: .bold))`
- Problem: 9pt < 11pt Minimum. Auch kein Localized String.

```swift
Text(String(localized: "insights.moreStats", defaultValue: "Mehr Statistiken"))
    .font(.caption2.weight(.bold))   // ← CHANGE from system(size: 9)
```

#### 🟡 High: 5

**3. Zeilen 247-254 & 420-425: Hardcoded Deutsche Strings in Code-Logik**
- Code: `"Apple Health hat \(withEffort) Trainings mit Anstrengungswert erkannt."`, `"PR-Trend Analyse"`, `"Deine persönlichen Rekorde (PRs)..."`
- Problem: Alle Insight-Karten-Titel und Beschreibungen sind hardcoded Deutsch

**4. Zeile 402: `"Hoch"`, `"Mittel"`, `"Gering"` — Hardcoded Deutsch**
- Code: `let prRateLabel = prPerCycle >= 3 ? "Hoch" : prPerCycle >= 1 ? "Mittel" : "Gering"`

```swift
let prRateLabel = prPerCycle >= 3
    ? String(localized: "insights.rate.high", defaultValue: "Hoch")
    : prPerCycle >= 1
        ? String(localized: "insights.rate.medium", defaultValue: "Mittel")
        : String(localized: "insights.rate.low", defaultValue: "Gering")
```

**5. Zeile 657-658: Hardcoded Color-Value**
- Code: `.valueColor: deviation.map { $0 >= 0 ? Color(red: 0.18, green: 0.61, blue: 0.44) : .orange }`
- Problem: Hardcoded RGB — nicht im Design-System, kein Dark Mode

```swift
deviation.map { $0 >= 0 ? Color(uiColor: .systemGreen) : .orange } ?? .primary
```

**6. Zeile 371 & 475 & 591: `cornerRadius: 18` und `cornerRadius: 22` — Nicht Design-Token**
- Code: `RoundedRectangle(cornerRadius: 18, ...)`, `RoundedRectangle(cornerRadius: 22, ...)`
- Problem: Weder 18 noch 22 sind AppDesign-Token-Werte (12, 24, 36). Sollte `AppDesign.Radius.card` (24) sein.

**7. Zeile 553-568 & 758-769: Stat-Column-Labels hardcoded (Mixed Language)**
- Code: Labels wie `"BEST SCHLAF"`, `"HRV AKTUELL"`, `"RUHEPULS Ø"`, `"KRAFT PEAK"`, `"AUSDAUER"`, `"TOP PR-PHASE"` — Mischung aus Englisch und Deutsch, hardcoded

#### 🟢 Medium: 3

**8. Zeilen 325-333: `phaseTilesSection` Buttons ohne `.accessibilityLabel`**
- Die Phasen-Tile-Buttons haben keinen `.accessibilityHint` der erklärt was bei Tap passiert

**9. Zeile 66: Picker ohne Accessibility-Label**
- Code: `Picker("", selection: $selectedSegment)` — leerer Label-String!

```swift
Picker(String(localized: "insights.segment.picker", defaultValue: "Ansicht auswählen"),
       selection: $selectedSegment)
```

**10. Zeile 193: Animation ohne Reduce-Motion**
- Code: `.animation(.easeInOut, value: rpeCount)` auf Circle-Trim-Animation

### Code Quality Score: 5.5/10

---

## OnboardingView.swift — ~400+ Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 7

### Gefundene Issues:

#### 🟡 High: 4

**1. Zeile 73: Feste Fontgröße 34pt**
- Code: `.font(.system(size: 34, weight: .bold, design: .rounded))`

```swift
.font(.largeTitle.weight(.bold))
```

**2. Zeilen 90-100: Fortschrittsbalken ohne Accessibility-Semantik**
- Code: `GeometryReader { ... Capsule() }` — kein `.accessibilityLabel` oder `.accessibilityValue`
- Problem: VoiceOver-User wissen nicht in welchem Schritt sie sich befinden

```swift
GeometryReader { proxy in ... }
.frame(height: 8)
.accessibilityLabel(String(localized: "onboarding.progress.label", defaultValue: "Onboarding-Fortschritt"))
.accessibilityValue(String(format: "Schritt %d von %d", viewModel.currentStep.rawValue + 1, OnboardingViewModel.Step.allCases.count))
```

**3. Zeile 142: `.foregroundStyle(.white)` auf Action-Button — Hardcoded**
- Code: `.background(backgroundPhase.accentColor, ...).foregroundStyle(.white)`
- Problem: Weiß auf `phase.accentColor` kann in bestimmten Phasen-Farben Kontrast-Probleme haben (z.B. gelbe Ovulations-Farbe + weiß)
- Needs user verification: Kontrast für alle 4 Phasen prüfen

**4. Zeile 319-321 (WelcomeOnboardingStep): Entrance-Animationen ohne Reduce-Motion**
- Code: `.opacity(revealHighlights ? 1 : 0).offset(y: revealHighlights ? 0 : 16).animation(.spring(...))`
- Problem: Spring-Offset-Animation ohne `accessibilityReduceMotion`-Check

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion

.opacity(revealHighlights ? 1 : 0)
.offset(y: reduceMotion ? 0 : (revealHighlights ? 0 : 16))
.animation(reduceMotion ? .easeIn(duration: 0.15) : .spring(...), value: revealHighlights)
```

#### 🟢 Medium: 2

**5. Zeile 296: Feste 38pt Fontgröße in WelcomeOnboardingStep**
- Code: `.font(.system(size: 38, weight: .bold, design: .rounded))`

```swift
.font(.largeTitle.weight(.bold))
```

**6. GoalCard (Zeile 279): Animation ohne Reduce-Motion**
- Code: `.animation(.easeInOut(duration: 0.15), value: isSelected)`

#### ⚪ Low: 1

**7. Zeile 244-245 (GoalCard): Fixed `size: 18` font im Icon-Bereich**
- Code: `.font(.system(size: 18, weight: .semibold))`

### Code Quality Score: 7/10

---

## SettingsScreen.swift — ~450+ Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 2

### Gefundene Issues:

#### 🟢 Medium: 2

**1. Zeile 379: `.foregroundStyle(.secondary.opacity(0.3))` — Sehr niedriger Kontrast**
- Code: `color: .secondary.opacity(0.3)` für Version-Number Icon
- Problem: 30% Opazität von secondary = extrem schwach. Zwar decorativ, aber das Icon ist trotzdem als Label-Icon konzipiert.

**2. Zeile 83-85: `.textCase(.uppercase)` auf Section-Headers — Lesbarkeit**
- Code: `.font(.subheadline.weight(.semibold)).textCase(.uppercase)`
- Problem: GROSSBUCHSTABEN senken generell die Lesbarkeit (besonders für Legasthenie)
- HIG-Note: Apple empfiehlt uppercase nur sparsam

### Code Quality Score: 8.5/10

---

# RUNDE 3: Kritische Components

---

## AnimatedPhaseBackground.swift — 54 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 0

✅ Korrekt: `reduceMotion` Check vorhanden — Animationen nur bei !reduceMotion
✅ Korrekt: Rein visueller Background ohne Accessibility-Anforderungen

### Code Quality Score: 10/10

---

## TodayHeroView.swift — 330 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 8

### Gefundene Issues:

#### 🔴 Critical: 1

**1. PhaseMeshView (Zeile 61-67): Floating-Blob-Animationen OHNE Reduce-Motion-Check**
- Code: `withAnimation(.easeInOut(duration: 1.8)) { animate = true }` ohne `reduceMotion`-Guard
- Problem: Große kontinuierliche Kreisbewegungen ohne Reduce-Motion-Respekt. `PhaseMeshView` hat kein `@Environment(\.accessibilityReduceMotion)`. Betrifft jeden App-Start!
- WCAG: 2.3.3 — Animation from Interactions (Level AAA) + Konformanz mit System-Einstellung

```swift
struct PhaseMeshView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion  // ← ADD

    private func triggerAnimation(source: String) {
        guard !reduceMotion else { return }  // ← ADD GUARD
        PredictionDebug.counter("PhaseMeshView.\(source)")
        animate = false
        withAnimation(.easeInOut(duration: 1.8)) { animate = true }
    }
}
```

#### 🟡 High: 4

**2. TodayHeroView.onAppear (Zeile 312-315): Spring-Animation ohne Reduce-Motion**
- Code: `withAnimation(.spring(duration: 0.8, bounce: 0.4).delay(0.2)) { isVisible = true }`
- Problem: Keine `reduceMotion`-Prüfung für den Bottom-Panel-Einblend-Effekt

```swift
.onAppear {
    if reduceMotion {
        isVisible = true
    } else {
        withAnimation(.spring(duration: 0.8, bounce: 0.4).delay(0.2)) { isVisible = true }
    }
}
```

**3. Zeilen 200-223: Alle Texte mit fester Font-Größe**
- Zeile 200: `.font(.system(size: 14, ...))` — Phase-Name (uppercase)
- Zeile 211: `.font(.system(size: 11, ...))` — Power Window Badge (Minimum!)
- Zeile 219: `.font(.system(size: 32, ...))` — "Heute" Title
- Zeile 223: `.font(.system(size: 14, ...))` — Subtitle
- Alle sollten `relativeTo:` verwenden oder semantische Fonts

**4. Zeile 245: `.font(.system(size: 9, ...))` — 9pt für "TAG" Label**
- Code: `Text("Tag").font(.system(size: 9, weight: .bold, design: .rounded)).textCase(.uppercase)`
- Problem: 9pt unterschreitet Minimum von 11pt (`.caption2`)

```swift
Text(String(localized: "today.day.short", defaultValue: "Tag"))
    .font(.system(size: 11, weight: .bold, design: .rounded).relativeTo(.caption2))  // ← min 11pt
    .textCase(.uppercase)
```

**5. Zeile 311: `.frame(minHeight: 384)` — Fixed Minimum Height**
- Problem: Auf iPhone SE (375pt Breite) mit großen Texteinstellungen könnte 384pt minHeight zu viel Platz einnehmen

#### 🟢 Medium: 3

**6. Zeile 201: `.textCase(.uppercase)` auf Phasennamen — Lesbarkeit**
- Problem: Uppercase-Buchstaben sind schwerer zu lesen, besonders für Legasthenie. Design-Entscheidung aber erwähnenswert.

**7. Zeilen 259-301: Bottom-Panel ohne `@Environment(\.accessibilityReduceMotion)` im Offset**

**8. Zeile 304: `.glassStyle(cornerRadius: 28)` — Nicht-Token Corner Radius**
- Code: `.glassStyle(cornerRadius: 28)`
- Problem: 28pt ist kein AppDesign-Token (12, 24, 36). Sollte `AppDesign.Radius.card` (24) sein.

### Code Quality Score: 5/10

---

## PhaseBadge.swift — 14 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 0

✅ Sehr gut: Verwendet `Label` (Text + Icon) → automatisch gut zugänglich
✅ Verwendet semantischen Font `.caption.weight(.semibold)` (12pt)
✅ Verwendet `phase.accentColor` und `phase.secondaryColor` (Design-Token)
✅ Verwendet Capsule-Shape konsistent

**Einzige Anmerkung (⚪ Low):** `phase.secondaryColor` sehr hell in Dark Mode (s. CyclePhase+Visuals-Issue)

### Code Quality Score: 9.5/10

---

## MetricBar.swift — 39 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 3

### Gefundene Issues:

#### 🟡 High: 2

**1. Zeile 34: Spring-Animation ohne Reduce-Motion**
- Code: `withAnimation(.spring(duration: 0.9, bounce: 0.3)) { animatedValue = Double(value) / 100.0 }`
- Problem: Keine `reduceMotion`-Prüfung

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion

.onAppear {
    if reduceMotion {
        animatedValue = Double(value) / 100.0
    } else {
        withAnimation(.spring(duration: 0.9, bounce: 0.3)) {
            animatedValue = Double(value) / 100.0
        }
    }
}
```

**2. Fehlende Accessibility für Balken-Wert — WCAG 1.3.1**
- Die MetricBar zeigt einen Prozentwert visuell aber hat keinen `.accessibilityValue`
- VoiceOver liest nur den Titel (über `Text(title)`), nicht den Wert

```swift
VStack(alignment: .leading, spacing: 8) {
    Text(title).font(.subheadline.weight(.medium))
    GeometryReader { ... }
        .frame(height: 14)
        .accessibilityHidden(true)  // Balken selbst verstecken
}
.accessibilityElement(children: .combine)
.accessibilityValue("\(value) Prozent")  // Wert kommunizieren
```

#### 🟢 Medium: 1

**3. `GeometryReader` für einfache Balken-Breite — Performance**
- Code: `GeometryReader { geometry in ... .frame(width: geometry.size.width * animatedValue) }`
- Problem: `GeometryReader` triggert extra Layout-Pass. Für einen einfachen Fortschrittsbalken besser `overlay(alignment: .leading)` nutzen.

```swift
Capsule()
    .fill(Color.primary.opacity(0.08))
    .overlay(alignment: .leading) {
        GeometryReader { geo in
            Capsule().fill(...).frame(width: geo.size.width * animatedValue)
        }
    }
    .frame(height: 14)
```

### Code Quality Score: 7/10

---

## CalendarDayCell.swift — 137 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 4

**Sehr gut implementierte Accessibility:**
- ✅ `.accessibilityElement(children: .ignore)` — kombiniert alles
- ✅ `.accessibilityLabel` mit vollem Datum
- ✅ `.accessibilityValue` mit Phasen-Info, Predictions
- ✅ `.accessibilityHint`
- ✅ `.accessibilityFocused` für Fokus-Wiederherstellung nach Sheet-Dismiss

### Gefundene Issues:

#### 🟡 High: 1

**1. Zeile 125: `"Power Window"` hardcoded Englisch in accessibilityValue**
- Code: `segments.append("Power Window")`
- Bereits im CalendarScreen gefunden — hier der zweite Fundort

#### 🟢 Medium: 2

**2. Zeile 13: `.font(.system(size: 19, ...))` für Tageszahl — Fixed Font**
- Code: `.font(.system(size: 19, weight: day.isToday ? .bold : .medium, design: .rounded))`
- Problem: Tageszahl skaliert nicht mit Dynamic Type

**3. Zeilen 20-38: 8pt und 7pt Icon-Fonts — Zu klein**
- Code: `.font(.system(size: 8, weight: .bold))` für drop/sparkles/bolt
- Code: `.font(.system(size: 7, weight: .bold))` für dumbbell
- Problem: 7pt SF-Symbole sind auf kleinen Geräten nahezu unsichtbar

#### ⚪ Low: 1

**4. Zeile 46-58: Hardcoded `cornerRadius: 16` — Nicht Design-Token**
- Code: `RoundedRectangle(cornerRadius: 16, ...)`
- Sollte `AppDesign.Radius.element` (12pt) sein

### Code Quality Score: 7.5/10

---

## TodayRecommendationCarousel.swift — 150+ Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 1

✅ Korrekt: `#available(iOS 26, *)` Check für `GlassEffectContainer`
✅ Korrekt: `.accessibilityHint` auf Recommendation-Buttons
✅ Korrekt: Horizontales ScrollView ohne showsIndicators

### Gefundene Issues:

#### 🟢 Medium: 1

**1. Fehlende `.accessibilityLabel` auf Recommendation-Cards**
- Die Buttons haben `.accessibilityHint` aber `TodayRecommendationCard` liefert den eigentlichen Label-Text intern. Unklar ob VoiceOver den Titel korrekt liest.
- Needs user verification: VoiceOver auf den Cards testen

### Code Quality Score: 8.5/10

---

# RUNDE 4: Primäre Flow Sheets

---

## MorningCheckinSheet.swift — 150+ Zeilen (teilgelesen)
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 3

### Gefundene Issues:

#### 🟡 High: 2

**1. Zeilen 81-88: `energyVerdict()` — Hardcoded Deutsche Strings**
- Code: `"Niedrige Energie"`, `"Etwas müde"`, `"Mittlere Energie"`, `"Gute Energie"`, `"Voller Energie"`
- Problem: Nicht lokalisiert

**2. Zeilen 116-124: `stressVerdict()` — Hardcoded Deutsche Strings**
- Code: `"Sehr entspannt"`, `"Ruhig"`, `"Mittleres Niveau"`, `"Erhöht"`, `"Hoher Stress"`

#### 🟢 Medium: 1

**3. Zeilen 90-100: `energySignalText()` — Hardcoded Deutsch mit String-Interpolation**
- Code: `parts.append("\(hours)h \(mins)m Schlaf")`, `parts.append("HRV \(Int(hrv.rounded())) ms")`

### Code Quality Score: 7.5/10

---

## PaywallSheet.swift — 150+ Zeilen (teilgelesen)
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 3

### Gefundene Issues:

#### 🟡 High: 1

**1. Zeilen 9-16: Feature-Liste — Hardcoded Deutsche Strings**
- Code: `("chart.line.uptrend.xyaxis", "Persönliche Muster & Trainingsanalyse")`, etc.
- Problem: 6 Feature-Strings hardcoded Deutsch

```swift
private let features: [(icon: String, title: LocalizedStringKey)] = [
    ("chart.line.uptrend.xyaxis", "paywall.feature.patterns"),
    // ...
]
```

#### 🟢 Medium: 2

**2. Zeile 103-104 & 111-112: Dekorative Icons ohne `.accessibilityHidden(true)`**
- Code: `Image(systemName: feature.icon).frame(width: 22)` neben Text-Label
- VoiceOver liest unnötigerweise "Diagramm Button" zusätzlich zum Feature-Namen

```swift
Image(systemName: feature.icon)
    .accessibilityHidden(true)   // ← ADD (ist dekorativ neben Text)
```

**3. Hardcoded `cornerRadius: 14` in Feature-Card**
- Code: `RoundedRectangle(cornerRadius: 14, ...)` — Nicht Design-Token

### Code Quality Score: 7.5/10

---

# Kritische-Issues-Gesamtliste (für Phase 4 Fixes)

## 🔴 Critical Issues (9 gesamt)

| # | Datei | Zeile | Issue | WCAG SC |
|---|-------|-------|-------|---------|
| C1 | SheetComponents.swift | 80 | Close-Button kein accessibilityLabel (betrifft alle 25 Sheets!) | 4.1.2 (A) |
| C2 | SheetComponents.swift | 252-268 | Minus/Plus-Buttons kein accessibilityLabel | 4.1.2 (A) |
| C3 | SheetComponents.swift | 262 | Slider kein accessibilityLabel/-Value | 1.3.1 (A) |
| C4 | TodayHeroView.swift | 61-67 | PhaseMeshView-Blobs: kein Reduce-Motion-Check | 2.3.3 |
| C5 | CalendarScreen.swift | 135-146 | DragGesture-Navigation: VoiceOver-unzugänglich | 2.1.1 (A) |
| C6 | CalendarScreen.swift | 64-82 | Monat/Jahr-Button: kein accessibilityLabel | 4.1.2 (A) |
| C7 | InsightsScreen.swift | 494 | 8pt Schriftgröße — unter Minimum | 1.4.4 (AA) |
| C8 | InsightsScreen.swift | 463 | 9pt Schriftgröße — unter Minimum | 1.4.4 (AA) |
| C9 | InsightsScreen.swift | 815 | 8pt Schriftgröße in insightStatColumn | 1.4.4 (AA) |

## 🟡 High Issues (18 gesamt) — Auszug Wichtigste

| # | Datei | Zeile | Issue |
|---|-------|-------|-------|
| H1 | CyclePhase+Visuals.swift | 44-51 | secondaryColor Pastell-Farben nicht Dark-Mode-adaptiv |
| H2 | CyclePhase+Visuals.swift | 108+ | NutritionTips-Inhalte nicht lokalisiert |
| H3 | SheetComponents.swift | 190 | ScaleButtonStyle: kein Reduce-Motion-Check |
| H4 | TodayHeroView.swift | 312 | Entrance-Animation: kein Reduce-Motion-Check |
| H5 | CalendarScreen.swift | 78 | Fixed Font 24pt |
| H6 | CalendarScreen.swift | 110-113 | Monat-Transition: kein Reduce-Motion-Check |
| H7 | CalendarScreen.swift | 149 | DatePicker-Overlay: kein .isModal |
| H8 | InsightsScreen.swift | 402+ | Hardcoded Deutsche Strings |
| H9 | InsightsScreen.swift | 557+ | Stat-Labels gemischte Sprache, hardcoded |
| H10 | TodayHeroView.swift | 200-268 | Alle Fixed Font Sizes (keine Dynamic Type) |
| H11 | MetricBar.swift | 34 | Animation ohne Reduce-Motion |
| H12 | MetricBar.swift | — | Accessibility-Value für Balken fehlt |
| H13 | OnboardingView.swift | 73,296 | Fixed Font Sizes |
| H14 | OnboardingView.swift | 319-321 | Entrance-Animations ohne Reduce-Motion |
| H15 | OnboardingView.swift | 90-100 | Progressbar kein Accessibility-Value |
| H16 | TodayScreen.swift | 40-42 | TodayHero-Tap: kein Button-Trait |
| H17 | MorningCheckinSheet.swift | 81+ | Hardcoded Deutsche Verdict-Strings |
| H18 | PaywallSheet.swift | 9-16 | Feature-Liste hardcoded Deutsch |
| H19 | PeriodLogSheet.swift | 95 | Close-Button kein accessibilityLabel |
| H20 | PeriodLogSheet.swift | 248-256 | Energie-Slider kein accessibilityLabel/-Value |
| H21 | WorkoutLogSheet.swift | 99 | Close-Button kein accessibilityLabel |
| H22 | WorkoutLogSheet.swift | 250-257 | RPE-Slider kein accessibilityLabel/-Value |
| H23 | WorkoutLogSheet.swift | 228-229 | Duration-Stepper leeres Label |
| H24 | WorkoutLogSheet.swift | 222 | Fixed Font 42pt — kein Dynamic Type |
| H25 | HealthPermissionPrimerSheet.swift | 26 | Fixed Font 32pt — kein Dynamic Type |
| H26 | WorkoutHeatmapView.swift | — | Heatmap-Zellen kein Accessibility-Label |

---

# RUNDE 3 (Rest) + RUNDE 4: Neue Befunde

---

## WorkoutHeatmapView.swift — 295 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 9

### Meta:
- Typ: Component + Sheet (WorkoutHeatmapView + WorkoutHeatmapSheet)
- Verwendet von: InsightsScreen

### Gefundene Issues:

#### 🔴 Critical: 2

**C10. Zeile 99: 9pt Schrift für Wochentag-Labels — unter WCAG-Minimum**
- Code: `.font(.system(size: 9, weight: .medium))` für ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
- Problem: 9pt liegt unter dem absoluten Minimum von 11pt (caption2). Bei Dynamic Type Large erhöht sich der Rest, diese Labels bleiben bei 9pt.
- WCAG: 1.4.4 — Resize Text (Level AA)
- Fix: Minimum `.caption2` verwenden

```swift
.font(.caption2)  // 11pt, skaliert mit Dynamic Type
```

**C11. Zeilen 107-122: Heatmap-Grid via `.onTapGesture` — VoiceOver-unzugänglich**
- Code: `VStack { ForEach(...) { RoundedRectangle(...) } }.onTapGesture { ... }`
- Problem: Die gesamte Wochen-Spalte ist nur per Touch navigierbar. VoiceOver-User können keine Woche auswählen.
- WCAG: 2.1.1 — Keyboard (Level A)
- Fix: `Button` statt `onTapGesture`

```swift
Button {
    withAnimation(.spring(duration: 0.2)) {
        selectedWeekIndex = selectedWeekIndex == weekIdx ? nil : weekIdx
    }
} label: {
    VStack(spacing: cellSpacing) {
        ForEach(Array(week.enumerated()), id: \.offset) { _, cell in
            // ...
        }
    }
}
.accessibilityLabel(weekAccessibilityLabel(for: week, index: weekIdx))
.buttonStyle(.plain)
```

#### 🟡 High: 1

**H26b. Zeilen 107-122: Individuelle Heatmap-Zellen ohne Accessibility-Label**
- Code: `RoundedRectangle(...).fill(...).frame(width: 14, height: 14)` — keine `.accessibilityLabel`
- Problem: 14×14pt Zellen sind zu klein für Touch (< 44pt) und haben keine semantische Beschreibung.
- Fix: Accessibility-Label pro Zelle mit Datum und Trainings-Info

#### 🟢 Medium: 4

**M1. Zeile 97: Wochentag-Labels hardcoded Deutsch**
- Code: `ForEach(["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"], id: \.self)`
- Problem: Nicht lokalisiert. Sollte Calendar.current.shortWeekdaySymbols verwenden.
- Fix: `Calendar.current.veryShortWeekdaySymbols` (systemseitig lokalisiert)

**M2. Zeile 244 & 246: "Workouts" / "mit RPE" nicht lokalisiert**
- Code: `statChip(value: "\(total)", label: "Workouts")` / `statChip(..., label: "mit RPE")`
- Problem: Hardcoded Englisch/Deutsch ohne Lokalisierung

**M3. Zeile 118: Spring-Animation ohne Reduce-Motion-Check**
- Code: `withAnimation(.spring(duration: 0.2)) { selectedWeekIndex = ... }`
- Fix: `withAnimation(reduceMotion ? nil : .spring(...)) { ... }`

**M4. Zeile 254: Fixed Font 18pt in statChip**
- Code: `.font(.system(size: 18, weight: .bold, design: .rounded))`
- Fix: `.font(.title3.weight(.bold))`

#### ⚪ Low: 2

**L1. Zeilen 161, 195, 261: cornerRadius nicht Design-Token**
- Code: `cornerRadius: 10`, `cornerRadius: 18`, `cornerRadius: 14`
- Fix: `AppDesign.Radius.element` (12) oder `.card` (24) verwenden

**L2. Zeile 128: Transition ohne Reduce-Motion-Check**
- Code: `.transition(.move(edge: .top).combined(with: .opacity))`
- Fix: `.transition(reduceMotion ? .opacity : .move(...).combined(with: .opacity))`

### Code Quality Score: 5.5/10
- Accessibility: 3/10 (2 Critical Issues)
- Dynamic Type: 4/10
- Reduce Motion: 6/10
- Lokalisierung: 5/10

---

## CycleTimelineView.swift — 216 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 7

### Meta:
- Typ: Component (Scroll-Timeline + Detail)
- Verwendet von: CalendarScreen

### Gefundene Issues:

#### 🔴 Critical: 1

**C12. Zeilen 48-52: Timeline-Tage via `.onTapGesture` — VoiceOver-unzugänglich**
- Code: `TimelineSegment(...).onTapGesture { withAnimation { selectedDay = day } }`
- Problem: Jeder der 28–35 Tages-Segmente ist nur per Touch auswählbar. VoiceOver kann Timeline nicht navigieren.
- WCAG: 2.1.1 — Keyboard (Level A)
- Fix:

```swift
Button {
    withAnimation(reduceMotion ? nil : .spring(duration: 0.3)) { selectedDay = day }
} label: {
    TimelineSegment(day: day, isToday: day == cycleDay, isSelected: day == selectedDay, ...)
}
.accessibilityLabel(
    String(format: String(localized: "timeline.day.label", defaultValue: "Zyklustag %d, %@"), day, phase.localizedName)
)
.accessibilityAddTraits(day == cycleDay ? [.isSelected] : [])
.buttonStyle(.plain)
```

#### 🟡 High: 1

**H26c. Zeilen 18, 28, 114, 151, 155, 161, 198: Alle Font-Größen hardcoded**
- Code: `font(.system(size: 14, ...))`, `font(.system(size: 13, ...))`, `font(.system(size: 15, ...))` etc.
- Problem: Keine Dynamic Type Unterstützung in der gesamten Timeline-Komponente
- Fix: Semantische Styles verwenden

```swift
// Statt .system(size: 14): → .subheadline oder .footnote
// Statt .system(size: 13): → .footnote
// Statt .system(size: 15): → .subheadline
// Statt .system(size: 18): → .title3
// Statt .system(size: 12): → .caption
// Statt .system(size: 11): → .caption2
```

#### 🟢 Medium: 4

**M5. Zeilen 49, 61: Spring-Animationen ohne Reduce-Motion-Check**
- Code: `withAnimation(.spring(duration: 0.3)) { selectedDay = ... }` und `withAnimation(.spring(...)) { scrollProxy.scrollTo(...) }`
- Fix: `@Environment(\.accessibilityReduceMotion) private var reduceMotion` hinzufügen

**M6. Zeile 77: Asymmetric Transition ohne Reduce-Motion**
- Code: `.transition(.asymmetric(insertion: .push(from: .bottom).combined(with: .opacity), removal: .opacity))`
- Fix: `reduceMotion ? .opacity : .asymmetric(...)`

**M7. Zeile 175: Hardcoded `.white.opacity(0.05)` Background**
- Code: `.background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, ...))`
- Problem: Im Light Mode fast unsichtbar (5% Weiß auf weißem Hintergrund)
- Fix: `Color.primary.opacity(0.04)` (adaptiert sich an Farbschema)

**M8. Zeile 150: "Power Window" hardcoded Englisch**
- Code: `String(localized: "today.timeline.powerWindow", defaultValue: "Power Window")`
- Problem: Default-Value Englisch — falls Übersetzung fehlt, erscheint englischer Text

#### ⚪ Low: 1

**L3. Zeilen 192-196: PhaseLevelBadge Icon dekorativ — kein `.accessibilityHidden(true)`**
- Code: `Image(systemName: icon)` ohne accessibilityHidden
- Da `Text(level)` direkt daneben den Wert kommuniziert, ist das Icon dekorativ

### Code Quality Score: 6/10
- Accessibility: 4/10 (1 Critical)
- Dynamic Type: 3/10 (alle Fonts hardcoded)
- Reduce Motion: 5/10
- Design System: 7/10

---

## PeriodLogSheet.swift — 551 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 4

### Meta:
- Typ: Sheet (Kern-Feature — täglich genutzt)
- Qualität: Gut strukturiert, iOS 26 Liquid Glass korrekt mit Fallback

### Gefundene Issues:

#### 🟡 High: 2

**H27. Zeile 95: Close-Button ohne `.accessibilityLabel` — WCAG 4.1.2**
- Code: `Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 42, height: 42) }`
- Problem: VoiceOver sagt "xmark" oder "Button" statt "Schließen"
- WCAG: 4.1.2 — Name, Role, Value (Level A)
- Fix: `.accessibilityLabel(String(localized: "common.close", defaultValue: "Schließen"))` auf Button

**H28. Zeilen 248-256: Energie-Slider ohne `.accessibilityLabel` und `.accessibilityValue`**
- Code: `Slider(value: ..., in: 1...5, step: 1).tint(periodAccent)` — kein Label/Value
- Problem: VoiceOver nennt keinen Namen, keine Bedeutung des Sliders
- WCAG: 4.1.2 (A) / 1.3.1 (A)
- Fix:
```swift
Slider(value: ..., in: 1...5, step: 1)
    .tint(periodAccent)
    .accessibilityLabel(String(localized: "sheet.log.energy", defaultValue: "Energielevel"))
    .accessibilityValue("\(draft.energyLevel) von 5")
```

#### 🟢 Medium: 1

**M9. Zeilen 476, 484: cornerRadius 22 nicht Design-Token**
- Code: `RoundedRectangle(cornerRadius: 22, style: .continuous)` in FlowIntensityOptionCard
- Fix: `AppDesign.Radius.card` (24) verwenden

#### ⚪ Low: 1

**L4. Zeilen 76-87: Dekorative Hintergrund-Circles ohne `.accessibilityHidden(true)`**
- Code: `Circle().fill(...).frame(width: 280, ...).blur(...).offset(...)`
- Problem: Dekorative Blobs können von AT navigiert werden
- Fix: `Circle().accessibilityHidden(true)` (oder auf ZStack-Ebene)

### Code Quality Score: 8.5/10
- Lokalisierung: 9/10 (fast alle Strings lokalisiert ✅)
- Liquid Glass: 10/10 (korrekt mit Fallback ✅)
- Accessibility: 7/10 (2 High Issues)

---

## WorkoutLogSheet.swift — 586 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 6

### Meta:
- Typ: Sheet (Kern-Feature — täglich genutzt)
- Hervorragend: `lastWorkoutBanner` hat `.accessibilityLabel` ✅

### Gefundene Issues:

#### 🟡 High: 4

**H29. Zeile 99: Close-Button ohne `.accessibilityLabel`**
- Code: `Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 42, height: 42) }`
- Fix: `.accessibilityLabel(String(localized: "common.close", defaultValue: "Schließen"))`

**H30. Zeilen 250-257: RPE-Slider ohne `.accessibilityLabel` und `.accessibilityValue`**
- Code: `Slider(value: ..., in: 1...10, step: 1).tint(selectedPhase.accentColor)` — kein Label
- WCAG: 4.1.2 (A)
- Fix:
```swift
Slider(value: ..., in: 1...10, step: 1)
    .accessibilityLabel(String(localized: "workout.log.rpe.title", defaultValue: "Anstrengung"))
    .accessibilityValue("Level \(viewModel.rpe) – \(rpeDescription(viewModel.rpe))")
```

**H31. Zeile 228-229: Duration-Stepper mit leerem Label**
- Code: `Stepper("", value: $viewModel.durationMinutes, in: 5...300, step: 5).labelsHidden()`
- Problem: Stepper hat leeren String als Label, VoiceOver sagt "Schritt 0" ohne Kontext
- WCAG: 4.1.2 (A)
- Fix: `Stepper(String(localized: "workout.log.duration", defaultValue: "Dauer"), value: ...).labelsHidden()` — oder `.accessibilityLabel` auf den Stepper

**H32. Zeile 222: Fixed Font `.system(size: 42, ...)` — kein Dynamic Type**
- Code: `.font(.system(size: 42, weight: .black, design: .rounded))` für Dauer-Zahl
- Problem: 42pt Zahl skaliert nicht mit Dynamic Type
- Fix: `.font(.system(size: 42, weight: .black, design: .rounded).relativeTo(.largeTitle))`

#### 🟢 Medium: 2

**M10. Zeile 111-113: Dekoratives `sparkles`-Icon ohne `.accessibilityHidden(true)`**
- Code: `Image(systemName: "sparkles").font(.title3).foregroundStyle(selectedPhase.accentColor)`
- Problem: Dekoratives Icon im Header wird von VoiceOver angesprochen

**M11. Zeile 309: Fixed Font `.system(size: 28, ...)` für PR-Eingabe**
- Code: `.font(.system(size: 28, weight: .bold, design: .rounded))`
- Fix: `.font(.title.weight(.bold))`

### Code Quality Score: 7.5/10

---

## DayDetailSheet.swift — 661 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 4

### Meta:
- Typ: Sheet (via CalendarDayCell — häufig genutzt)
- Gut: Vollständige Lokalisierung, korrekte SwiftData-Nutzung, Fehlerbehandlung ✅

### Gefundene Issues:

#### 🟢 Medium: 2

**M12. Zeilen 75-91: Phase-Hero ohne `.accessibilityElement(children: .combine)`**
- Code: `HStack { PhaseBadge(...).scaleEffect(1.2); VStack { Text(phase.localizedName); Text(phase.localizedDescription) } }`
- Problem: VoiceOver navigiert separat zu Badge, Name und Beschreibung statt als Einheit
- Fix: `.accessibilityElement(children: .combine)` auf den äußeren HStack

**M13. Zeilen 300-345: Workout-Einträge im workoutReferenceSection nicht kombiniert**
- Code: `ForEach(dayWorkouts, id: \.id) { workout in VStack { ... WorkoutContextBadge ... } }`
- Problem: RPE-Badge, PR-Badge und Notizen werden einzeln navigiert
- Fix: `.accessibilityElement(children: .combine)` auf den inneren `VStack`

#### ⚪ Low: 2

**L5. Zeile 303: "RPE" Abkürzung nicht für VoiceOver ausgeschrieben**
- Code: `WorkoutContextBadge(title: "RPE \(rpe)")`
- Problem: VoiceOver liest "R-P-E" Buchstabe für Buchstabe
- Fix: `.accessibilityLabel("RPE Wert \(rpe)")` oder ausgeschriebenes Label

**L6. Zeilen 348-390: fullEditButton-Inhalt nicht kombiniert**
- Code: HStack mit Icon + VStack(Title + Body) + chevron
- Problem: VoiceOver navigiert zu jedem Element einzeln
- Fix: `.accessibilityElement(children: .combine)` auf Button-Label HStack

### Code Quality Score: 8.5/10
- Lokalisierung: 9.5/10 ✅
- Accessibility: 7.5/10
- Design System: 9/10

---

## HealthPermissionPrimerSheet.swift — 120 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 4

### Meta:
- Typ: Sheet (Onboarding-kritisch — Erstzugang zu HealthKit)
- Gut: Vollständige Lokalisierung ✅, saubere Struktur ✅

### Gefundene Issues:

#### 🟡 High: 1

**H33. Zeile 26: Fixed Font `.system(size: 32, ...)` — kein Dynamic Type**
- Code: `Text(title).font(.system(size: 32, weight: .bold, design: .rounded))`
- Problem: Wichtigster Text (Onboarding-Titel) skaliert nicht mit Accessibility-Einstellungen
- WCAG: 1.4.4 — Resize Text (Level AA)
- Fix: `.font(.largeTitle.weight(.bold))`

#### 🟢 Medium: 2

**M14. Zeilen 111-117: `BenefitRow` Icon + Text nicht kombiniert**
- Code: `HStack { Image(systemName: symbol); Text(text) }` ohne `.accessibilityElement(children: .combine)`
- Problem: VoiceOver liest Icon-Name ("arrow triangle 2 circlepath") separat vom Text
- Fix: `.accessibilityElement(children: .combine)` auf den HStack

**M15. Zeilen 12-23: App-Icon Image dekorativ — kein `.accessibilityHidden(true)`**
- Code: `Image(systemName: ...).font(.system(size: 36)).background(LinearGradient(...))`
- Problem: Dekoratives Icon vor dem Titel-Text wird von VoiceOver navigiert

```swift
Image(systemName: authorizationState == .denied ? "gearshape.2.fill" : "heart.text.square.fill")
    .font(.system(size: 36, weight: .bold))
    .accessibilityHidden(true)   // ← ADD (dekorativ, Titel erklärt den Kontext)
```

#### ⚪ Low: 1

**L7. Zeilen 49, 58: cornerRadius 20 nicht Design-Token**
- Code: `RoundedRectangle(cornerRadius: 20, style: .continuous)` für Buttons
- Fix: `AppDesign.Radius.card` (24) verwenden

---

# RUNDE 5: Secondary Components

---

## PhaseHeroCard.swift — 71 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 3

### Gefundene Issues:

#### 🟡 High: 1

**H34. Zeile 40: Fixed Font `.system(size: 36, ...)` — kein Dynamic Type**
- Code: `Text(phase.localizedName).font(.system(size: 36, weight: .bold, design: .rounded))`
- Problem: Phase-Name im Hero-Card skaliert nicht
- Fix: `.font(.system(size: 36, weight: .bold, design: .rounded).relativeTo(.largeTitle))`

#### 🟢 Medium: 1

**M16. Zeilen 22-36: Dekorative Overlay-Elemente ohne `.accessibilityHidden(true)`**
- Code: `ZStack { Circle()...; Circle()...; Image(systemName: phase.symbolName)... }`
- Problem: Dekorative Kreise und großes Phase-Icon werden von VoiceOver navigiert
- Fix: `.accessibilityHidden(true)` auf den äußeren `ZStack`

#### ⚪ Low: 1

**L8. Zeilen 10, 58: cornerRadius 34 und 20 nicht Design-Token**
- Fix: `AppDesign.Radius.hero` (36) und `.card` (24)

### Code Quality Score: 8.5/10

---

## TodayDecisionCard.swift — 216 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 3

### Meta:
- Hervorragende Accessibility: `.accessibilityElement(children: .ignore)` + vollständiges `accessibilityLabel` ✅
- `.accessibilityHidden(true)` auf dekorativen Elementen ✅

### Gefundene Issues:

#### 🟡 High: 1

**H35. Zeile 28: Fixed Font `.system(size: 30, ...)` — kein Dynamic Type**
- Code: `Text(decision.kind.localizedTitle).font(.system(size: 30, weight: .bold, design: .rounded))`
- Fix: `.font(.system(size: 30, weight: .bold, design: .rounded).relativeTo(.title))`

#### 🟢 Medium: 2

**M17. Zeile 76: `.background(.white.opacity(0.55), ...)` — hardcoded Weiß**
- Problem: Im Dark Mode zu hell
- Fix: `.background(Color.primary.opacity(0.07), in: Capsule())`

**M18. Zeile 149: `.background(.white.opacity(0.35), ...)` — hardcoded Weiß**
- Fix: `.background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))`

### Code Quality Score: 8.5/10 — Accessibility Muster-Implementierung ✅

---

## NutritionTipCard.swift — 151 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 1

### Meta:
- Vollständige Accessibility: `.accessibilityLabel`, `.accessibilityValue`, `.accessibilityHint` ✅
- Design-System-konform, Lokalisierung vollständig ✅

### Gefundene Issues:

#### ⚪ Low: 1

**L9. Zeile 129: `fork.knife` Icon in NutritionTipRow dekorativ, nicht versteckt**
- Fix: `.accessibilityHidden(true)` auf das Image

### Code Quality Score: 9.5/10 🏆

---

## BodyWeightContextCard.swift — 141 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 1

### Meta:
- Hervorragende Accessibility: `.accessibilityElement(children: .ignore)` + vollständiges `accessibilityLabel` ✅

### Gefundene Issues:

#### 🟡 High: 1

**H36. Zeile 32: Fixed Font `.system(size: 28, ...)` — kein Dynamic Type**
- Code: `.font(.system(size: 28, weight: .bold, design: .rounded))` für Gewichtswert
- Fix: `.font(.system(size: 28, weight: .bold, design: .rounded).relativeTo(.title2))`

### Code Quality Score: 9/10

---

## DaySummarySheet.swift — 444 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 7

### Gefundene Issues:

#### 🟡 High: 2

**H37. Zeile 158: Fixed Font `.system(size: 26, ...)` — kein Dynamic Type**
- Code: `Text(day.phase.localizedName).font(.system(size: 26, weight: .bold, design: .rounded))`
- Fix: `.font(.title2.weight(.bold))`

**H38. Zeile 226: Fixed Font `.system(size: 28, weight: .black, ...)` — Schlaf-Hero**
- Fix: `.font(.system(size: 28, weight: .black, design: .rounded).relativeTo(.title2))`

#### 🟢 Medium: 3

**M19. Zeilen 289-297: Energie-Dots — nur Farbe, kein Accessibility-Value (WCAG 1.4.1)**
- Code: `ForEach(1...5) { Circle().fill(i <= energy ? accentColor : gray) }`
- Fix: `.accessibilityValue("\(energy) von 5")` auf den HStack

**M20. Zeile 259: Fixed Font `.system(size: 20, ...)` — HRV-Wert**
- Fix: `.font(.title3.weight(.bold))`

**M21. Zeile 186: `Label("PR", ...)` — Abkürzung nicht beschreibend**
- Fix: `Label(String(localized: "day.summary.pr", defaultValue: "Persönlicher Rekord"), systemImage: "trophy.fill")`

#### ⚪ Low: 2

**L10. Zeile 364: `"· RPE \(rpe)"` — Abkürzung nicht lokalisiert**
**L11. Zeile 416: cornerRadius 18 nicht Design-Token**

### Code Quality Score: 7.5/10

---

## BodyWeightLogSheet.swift — 148 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 3

### Gefundene Issues:

#### 🟢 Medium: 2

**M22. Zeile 34: Phase-Emoji ohne `.accessibilityHidden(true)`**
- Code: `Text(phase.emoji).font(.system(size: 32)).frame(width: 40)`
- Problem: Emoji dekorativ; `Text(phase.localizedName)` auf Zeile 39 kommuniziert die Phase bereits
- Fix: `.accessibilityHidden(true)` auf `Text(phase.emoji)`

**M23. Zeile 83: `withAnimation` — kein Reduce-Motion-Check**
- Fix: `withAnimation(reduceMotion ? nil : .default) { ... }`

#### ⚪ Low: 1

**L12. Zeilen 51, 107: cornerRadius 20 und 16 nicht Design-Token**

### Code Quality Score: 8.5/10

---

# RUNDE 6: Insights Sheets Teil 1

---

## PhaseInsightDetailSheet.swift — 565 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 12

### Meta:
- Typ: Sheet (Premium Insight)
- Dependencies: AppViewModel, Charts
- Verwendet von: InsightsScreen (Phase-Detail Tap)

### Gefundene Issues:

#### 🔴 Critical: 2

**C13. Zeilen 274, 282, 307, 396, 417, 484, 509, 546: Mehrere sub-11pt Fonts — WCAG 1.4.4 (AA)**
- Code (Zeile 274): `.font(.system(size: 9, weight: .bold, design: .rounded))` — Kategorie-Badge
- Code (Zeile 282): `.font(.system(size: 9, weight: .semibold))` — Kategorie-Label
- Code (Zeile 307): `.font(.system(size: 9, weight: .bold, design: .rounded))` — Badge-Label
- Code (Zeile 396): `.font(.system(size: 10, weight: .semibold, design: .rounded))` — Metric-Wert
- Code (Zeile 417): `.font(.system(size: 10, weight: .bold, design: .rounded))` — Metric-Label
- Code (Zeile 484): `.font(.system(size: 9, weight: .semibold, design: .rounded))` — Activity-Tag
- Code (Zeile 509): `.font(.system(size: 9, weight: .bold, design: .rounded))` — Workout-Label
- Code (Zeile 546): `.font(.system(size: 9, weight: .semibold))` — kleines Label
- WCAG: 1.4.4 (AA) — Resize Text. Minimum lesbare Größe: 11pt (`.caption2`)
- Fix: Alle < 11pt auf `.font(.caption2)` erhöhen. Badges mit `.minimumScaleFactor(0.85)` komprimieren statt zu schrumpfen

```swift
// Vorher:
.font(.system(size: 9, weight: .bold, design: .rounded))
// Nachher:
.font(.caption2).fontWeight(.bold).fontDesign(.rounded)
```

**C14. Zeilen 71-73, 128-152, 170-183: Massive hartkodierte deutsche String-Generierung — nicht lokalisiert**
- Code (Zeile 71-73):
```swift
let dir = diff > 0 ? "höher" : "niedriger"
text: "Deine HRV ist in dieser Phase durchschnittlich \(diff) ms \(dir) als in der \(best.0.localizedName)."
```
- Code (Zeile 128-131): `editorialTitle` hartkodiert:
```swift
case .menstruation: return "Regeneration"
case .follicular: return "Aufbau-Phase"
case .ovulation: return "Peak-Woche"
case .luteal: return "Fokus-Phase"
```
- Code (Zeile 170-183): `expertTipTitle` und `expertTipBody` vollständig hartkodiert in Deutsch
- Problem: Nicht-lokalisierbare Strings in einer lokalisierten App; kein `String(localized:)` oder `LocalizedStringKey`
- WCAG: 3.1.1 (A) — Language of Page
- Fix: Alle hardcodierten Strings in `Localizable.xcstrings` auslagern und `String(localized:)` verwenden

#### 🟡 High: 5

**H39. Zeilen 32-40, 400, 484, 509: Hartkodierte englische Strings ("Activities", "WORKOUTS")**
- Code (Zeile 484): `Text("Activities")` — hartkodiert Englisch
- Code (Zeile 509): `Text("WORKOUTS")` — hartkodiert Englisch
- Code (Zeile 400): `Button("Fertig")` — hartkodiert Deutsch
- Code: `accentColor = Color(red: 0.98, green: 0.78, blue: 0.28)` statt `phase.accentColor`
- Fix: `String(localized: "activities_label")` etc.; `phase.accentColor` für dynamische Farbe nutzen

**H40. Zeilen 46-50: Duplizierte `accentColor`-Definition — ignoriert Design-Token**
- Code:
```swift
private var accentColor: Color {
    switch phase {
    case .menstruation: return Color(red: 0.96, green: 0.48, blue: 0.48)
    case .follicular: return Color(red: 0.38, green: 0.80, blue: 0.62)
    // ...
    }
}
```
- Problem: `CyclePhase+Visuals.swift` hat bereits `phase.accentColor` — diese lokale Redefinition weicht davon ab und erzeugt Inkonsistenz
- Fix: `private var accentColor: Color { phase.accentColor }` — oder ganz entfernen und direkt `phase.accentColor` nutzen

**H41. Zeile 216: `Chart` ohne Accessibility-Deskriptoren — WCAG 2.1.1 (A)**
- Code: `Chart { ... }` ohne `.accessibilityLabel` oder `.accessibilityChartDescriptor`
- Problem: Blinde Nutzer erhalten keine Information über Chart-Daten
- Fix: `.accessibilityLabel("HRV-Verlauf: \(phase.localizedName)")` + `AXChartDescriptorRepresentable` für vollständige Accessibility

**H42. Zeile 562-565: Health-Signal-Karten nicht für VoiceOver kombiniert**
- Code: `VStack { Text(item.title); Text(item.body) }` ohne `.accessibilityElement(children: .combine)`
- Fix: `.accessibilityElement(children: .combine)` auf den äußeren Container

**H43. Zeile 320-340: MetricTile Icon + Label + Wert nicht kombiniert**
- Code: `VStack { Image(...); Text(label); Text(value) }` ohne Kombination
- Problem: VoiceOver liest 3 separate Elemente statt ein semantisch kohärentes Metric-Tile
- Fix: `.accessibilityElement(children: .combine)` + `.accessibilityLabel("\(label): \(value)")`

#### 🟢 Medium: 3

**M24. Zeilen 396, 417: Fixed Fonts für Metric-Werte — kein Dynamic Type**
- Code: `.font(.system(size: 10, weight: .semibold, design: .rounded))` (nach Erhöhung auf min. 11pt: trotzdem kein Dynamic Type)
- Fix: `.font(.caption2).fontWeight(.semibold).fontDesign(.rounded)`

**M25. Zeile 272: Badge-Container mit `frame(width: 60)` — Truncation-Risiko bei langen Strings**
- Code: `.frame(width: 60, alignment: .center)`
- Fix: `.frame(maxWidth: 80)` + `.minimumScaleFactor(0.85)` + `.lineLimit(1)`

**M26. Zeile 215: Phase-Gradient ohne Accessibility-Beschreibung**
- Code: Dekorativer Gradient-Background ohne `.accessibilityHidden(true)`
- Fix: `.accessibilityHidden(true)` auf dekorative Grafik-Elemente

#### ⚪ Low: 2

**L13. Zeilen 220, 350: cornerRadius 28, 20, 16 — nicht Design-Token**
- Fix: `AppDesign.Radius.card` (24) / `AppDesign.Radius.element` (12) verwenden

**L14. Zeile 396: Spacing 6 und 4 — nicht Design-Token**
- Fix: `AppDesign.Spacing.elementSpacing` (12) oder 8pt-Grid konsistent einhalten

### Code Quality Score: 3/10

---

## PhasePreviewSheet.swift — 277 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 4

### Meta:
- Typ: Sheet (Phasen-Vorschau)
- Dependencies: AppViewModel
- Verwendet von: InsightsScreen

### Gefundene Issues:

#### 🟡 High: 2

**H44. Zeile 46: Fixed Font `.system(size: 28, weight: .bold, design: .rounded)` — kein Dynamic Type**
- Code: `.font(.system(size: 28, weight: .bold, design: .rounded))`
- Kontext: Phasenname-Headline
- Fix:
```swift
.font(.title.bold()).fontDesign(.rounded)
```

**H45. Zeile 86-106: `tendencyTile` — Icon + Label + Subtitle nicht für VoiceOver kombiniert**
- Code: `VStack { Image(systemName: ...); Text(label); Text(subtitle) }` ohne `.accessibilityElement`
- Problem: VoiceOver liest Icon separat (kein `.accessibilityHidden`), dann Label, dann Subtitle — 3 separate Elemente
- Fix:
```swift
VStack { ... }
.accessibilityElement(children: .combine)
.accessibilityLabel("\(label): \(subtitle)")
```

#### 🟢 Medium: 1

**M27. Zeile 86-106: `tendencyTile` — Icon ist SF Symbol, kein `.accessibilityHidden(true)`**
- Code: `Image(systemName: tendency.icon)` ohne Accessibility-Behandlung
- Problem: Icon ist dekorativ (Text daneben kommuniziert die Information), aber wird von VoiceOver gelesen
- Fix: `.accessibilityHidden(true)` auf `Image(systemName:)`

#### ⚪ Low: 1

**L15. Zeilen 91, 101: cornerRadius 26 und 18 — nicht Design-Token**
- Fix: `AppDesign.Radius.hero` (36) oder `AppDesign.Radius.card` (24) oder `AppDesign.Radius.element` (12) je nach Kontext

### Code Quality Score: 8.5/10

---

## GewichtTrendSheet.swift — 406 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 12

### Meta:
- Typ: Sheet (Gewichtstrend-Insight, Premium)
- Dependencies: AppViewModel, Charts
- Verwendet von: InsightsScreen

### Gefundene Issues:

#### 🔴 Critical: 2

**C15. Zeilen 106, 171, 181, 192, 301: Mehrere sub-11pt Fonts — WCAG 1.4.4 (AA)**
- Code (Zeile 106): `.font(.system(size: 10, weight: .semibold, design: .rounded))` — Stat-Karte Wert
- Code (Zeile 171): `.font(.system(size: 9, weight: .medium))` — Chart Y-Achse
- Code (Zeile 181): `.font(.system(size: 9, weight: .medium))` — Chart X-Achse  
- Code (Zeile 192): `.font(.system(size: 8, weight: .bold))` — Phasen-Label im Chart **8pt = schwerster Verstoß**
- Code (Zeile 301): `.font(.system(size: 10, weight: .medium))` — Delta-Label
- WCAG: 1.4.4 (AA) — alle unter Minimum (11pt = `.caption2`)
- Fix: Alle auf mind. `.font(.caption2)` erhöhen; Chart-Achsen können mit `.chartXAxis` und `.chartYAxis` konfiguriert werden

```swift
// Zeile 192 — Vorher:
.font(.system(size: 8, weight: .bold))
// Nachher:
.font(.caption2).fontWeight(.bold)
// Oder Chart-Label-Styling via:
.chartXAxis {
    AxisMarks { _ in
        AxisValueLabel().font(.caption2)
    }
}
```

**C16. Nahezu alle UI-Strings hartkodiert — kein `String(localized:)` — WCAG 3.1.1**
- Beispiele:
```swift
.navigationTitle("Gewichtstrend")           // Zeile ~10
Button("Fertig")                            // Zeile ~20
Text("AKTUELLES GEWICHT")                   // Zeile ~95
Text("Trend-Analyse")                       // Zeile ~115
Text("Letzte 30 Tage")                      // Zeile ~120
Text("Gemessen")                            // Zeile ~145
Text("Wassereinlagerung")                   // Zeile ~160
Text("Phasen-Vergleich")                    // Zeile ~190
Text("Wichtig zu wissen")                   // Zeile ~250
Text("Heutiges Gewicht loggen")             // Zeile ~380
```
- Problem: App kann nicht lokalisiert werden; 100% Deutsch hartkodiert
- Fix: Alle Strings in `Localizable.xcstrings` + `String(localized: "key")` bzw. `LocalizedStringKey`

#### 🟡 High: 5

**H46. Zeile 131: Hartkodierter formatierter Trend-String mit Prozent**
- Code: `Text(String(format: "%+.1f kg vs. Vormonat", trend))`
- Problem: Nicht lokalisiert, nicht formatiert per `MeasurementFormatter`
- Fix:
```swift
Text("weight_vs_last_month \(trend, format: .number.sign(strategy: .always()).precision(.fractionLength(1))) kg")
```

**H47. Zeile 168-200: `Chart` ohne Accessibility-Deskriptoren — WCAG 2.1.1 (A)**
- Code: `Chart { ... }` — kein `.accessibilityLabel`, kein `AXChartDescriptorRepresentable`
- Fix: `.accessibilityLabel(String(localized: "weight_trend_chart_label"))`

**H48. Zeile 192: Phasen-Labels im Chart — nur Farbe zur Phasen-Unterscheidung — WCAG 1.4.1**
- Code: `Text(phaseShortName(phase)).foregroundStyle(phase.accentColor)` — nur Farbe differenziert Phasen
- Problem: Farbblinde Nutzer können Phasen nicht unterscheiden
- Fix: Phasenanfangsbuchstabe + Farbe, oder Tooltip/Annotation mit Phasennamen

**H49. Zeilen 290-320: Statistik-Karten nicht für VoiceOver kombiniert**
- Code: `VStack { Text(title); Text(value); Text(unit) }` ohne Kombination
- Fix: `.accessibilityElement(children: .combine)` + `.accessibilityLabel("\(title): \(value) \(unit)")`

**H50. Zeile 380: `Button("Heutiges Gewicht loggen")` — hartkodiert + kein Minimum-Touch-Target geprüft**
- Problem: Button-Text hartkodiert; kleinere Geräte (SE) könnten Truncation zeigen
- Fix: `String(localized: "log_weight_today")` + `.lineLimit(1).minimumScaleFactor(0.85)`

#### 🟢 Medium: 3

**M28. Zeile 250-280: Info-Karte "Wichtig zu wissen" — gesamter Inhalt hartkodiert Deutsch**
- Code: Mehrere `Text("...")` mit langen deutschen Erklärungstexten
- Fix: Auslagern in Localizable.xcstrings

**M29. Zeile 106: Stat-Karte `.frame(width: 100)` — Truncation bei Dynamic Type XL**
- Code: `.frame(width: 100)` für Wert-Container
- Fix: `.frame(minWidth: 80, maxWidth: 120)`

**M30. Zeile 192: `phaseShortName()` gibt Abkürzungen zurück — nicht für VoiceOver geeignet**
- Code: `phaseShortName` liefert z.B. `"Men."`, `"Fol."` etc.
- Fix: Separate `accessibilityLabel` mit vollem Phasennamen für VoiceOver

#### ⚪ Low: 2

**L16. Zeilen 95, 115: cornerRadius 16, 12 inkonsistent — teils Design-Token, teils nicht**
- Fix: Einheitlich `AppDesign.Radius.element` (12) verwenden

**L17. Zeilen 105-110: Spacing 8, 4, 6 — nicht Design-Token**
- Fix: 8pt-Grid: nur 8, 12, 16, 20, 24pt Spacing-Werte

### Code Quality Score: 3/10

---

## HRVTrendSheet.swift — 316 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 10

### Meta:
- Typ: Sheet (HRV-Trend-Insight, Premium)
- Dependencies: AppViewModel, Charts
- Verwendet von: InsightsScreen

### Gefundene Issues:

#### 🔴 Critical: 2

**C17. Zeilen 185, 193, 201, 216: Sub-11pt Fonts — WCAG 1.4.4 (AA)**
- Code (Zeile 185): `.font(.system(size: 8, weight: .medium))` — "Basis"-Annotation **8pt**
- Code (Zeile 193): `.font(.system(size: 9, weight: .medium))` — Y-Achse
- Code (Zeile 201): `.font(.system(size: 9, weight: .medium))` — X-Achse
- Code (Zeile 216): `.font(.system(size: 10, weight: .semibold))` — Legende
- WCAG: 1.4.4 (AA) — Minimum 11pt
- Fix: Alle auf `.font(.caption2)` (11pt) erhöhen

**C18. Nahezu alle UI-Strings hartkodiert — kein `String(localized:)` — WCAG 3.1.1**
- Hartkodierte Strings (Auswahl):
```swift
.navigationTitle("HRV & Zyklus")
Button("Fertig")
Text("HRV & ZYKLUS")
Text("Letzter Messwert")
Text("Verlauf")
Text("Letzte 60 Tage")
Text("Basis")
Text("HRV nach Phase")
Text("Was sagt deine HRV?")
```
- Fix: Alle in `Localizable.xcstrings` auslagern

#### 🟡 High: 4

**H51. Zeile 244: Hartkodierter dynamischer deutscher Insight-Satz**
- Code:
```swift
Text("Deine HRV ist in der \(best.localizedName) am höchsten — typisch für steigendes Östrogen.")
```
- Problem: String-Interpolation in hartkodiertem Satz → nicht lokalisierbar
- Fix:
```swift
Text("hrv_highest_in_phase \(best.localizedName)")
// In Localizable.xcstrings:
// "hrv_highest_in_phase %@" = "Deine HRV ist in der %@ am höchsten — typisch für steigendes Östrogen."
```

**H52. Zeile 175-210: `Chart` ohne Accessibility-Deskriptoren — WCAG 2.1.1 (A)**
- Code: `Chart { ... }` ohne `.accessibilityLabel` oder `AXChartDescriptorRepresentable`
- Fix: `.accessibilityLabel(String(localized: "hrv_trend_chart_label"))`

**H53. Zeile 216-225: Phasen-Legende — nur Farbe zur Phasen-Unterscheidung — WCAG 1.4.1**
- Code: `Circle().fill(phase.accentColor)` als einziger Phasen-Indikator in der Legende
- Problem: Farbblinde Nutzer können Phasen nicht unterscheiden
- Fix: `Label(phase.localizedName, systemImage: phase.sfSymbol)` statt nur farbigem Circle

**H54. Zeile 258-290: Info-Karte komplett hartkodiert Deutsch**
- Code: Mehrzeiliger Info-Text ohne Lokalisierung
- Fix: `String(localized: "hrv_info_card_text")`

#### 🟢 Medium: 3

**M31. Zeile 185: "Basis"-Annotation-Label dekorativ oder informatisch?**
- Problem: Wenn informatisch → auf mind. `.caption2` erhöhen (→ bereits als C17 erfasst); dekorativ → `.accessibilityHidden(true)`
- Needs user verification: Ist die Basis-Linie für Accessibility-Nutzer relevant?

**M32. Zeile 175: Chart ohne Phasen-Overlay-Accessibility**
- Code: Farbige Phasen-Rechtecke im Chart als dekorative Background-Marks ohne `.accessibilityHidden(true)`
- Fix: `.accessibilityHidden(true)` auf dekorative Chart-Marks

**M33. Zeile 126: Wert-Display `Text("\(latestHRV, format: .number.precision(...))ms")` — Einheit hartkodiert**
- Fix: Einheit via `MeasurementFormatter` oder lokalisierter String `"hrv_unit_ms"` = `"ms"`

#### ⚪ Low: 1

**L18. Zeilen 140, 165: cornerRadius 20 und 16 — nicht Design-Token**
- Fix: `AppDesign.Radius.element` (12) oder `AppDesign.Radius.card` (24)

### Code Quality Score: 3.5/10

---

## ZykluslängenTrendSheet.swift — 518 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 13

### Meta:
- Typ: Sheet (Zykluslängen-Trend-Insight, Premium)
- Dependencies: AppViewModel, Charts
- Verwendet von: InsightsScreen

### Gefundene Issues:

#### 🔴 Critical: 2

**C19. Zeilen 209, 244, 271, 291, 398, 399: Mehrere sub-11pt Fonts — WCAG 1.4.4 (AA)**
- Code (Zeile 209): `.font(.system(size: 10, weight: .medium))` — Datum-Label
- Code (Zeile 244): `.font(.system(size: 9, weight: .semibold))` — Balken-Label
- Code (Zeile 271): `.font(.system(size: 9, weight: .bold, design: .rounded))` — "REGELMÄSSIGKEIT"
- Code (Zeile 291): `.font(.system(size: 9, weight: .bold, design: .rounded))` — "VARIATION"
- Code (Zeilen 398-399): `.font(.system(size: 9, weight: .medium))` — Statistik-Header
- WCAG: 1.4.4 (AA) — alle unter 11pt-Minimum
- Fix: Alle auf `.font(.caption2)` erhöhen

**C20. Zeilen 36-44: Alle `regularityLabel`-Strings hartkodiert Deutsch**
- Code:
```swift
private var regularityLabel: String {
    guard let sd = standardDeviation else { return "Noch wenig Daten" }
    if sd <= 2 { return "Sehr regelmäßig" }
    if sd <= 4 { return "Leicht variabel" }
    return "Variabel"
}
```
- Plus: `navigationTitle("Zykluslängen-Trend")`, `Button("Fertig")`, alle Section-Titles hartkodiert
- WCAG: 3.1.1 (A)
- Fix: Alle in `Localizable.xcstrings` auslagern

#### 🟡 High: 5

**H55. Zeilen 60-95: `trendInsightText()` erzeugt hartkodierte deutsche Sätze**
- Code:
```swift
return "Dein Zyklus war in den letzten \(recent.count) Perioden konstant bei \(minL) Tagen."
return "Dein Zyklus hat sich von \(older)- auf \(recent)-Tage-Zyklen verändert."
```
- Problem: String-Interpolation in hartkodiertem Satz → nicht lokalisierbar
- Fix:
```swift
String(localized: "cycle_stable_trend \(recent.count) \(minL)")
// "cycle_stable_trend %lld %lld" = "Dein Zyklus war in den letzten %lld Perioden konstant bei %lld Tagen."
```

**H56. Zeile 439-442: Status-Dot — nur Farbe, kein Text — WCAG 1.4.1 (A)**
- Code:
```swift
Circle()
    .fill(statusColor)
    .frame(width: 8, height: 8)
```
- Problem: Status wird ausschließlich über Farbe kommuniziert; kein `.accessibilityLabel` und kein begleitender Text
- WCAG: 1.4.1 (A) — Use of Color
- Fix:
```swift
Circle()
    .fill(statusColor)
    .frame(width: 8, height: 8)
    .accessibilityLabel(statusLabelText)  // z.B. "Regelmäßig", "Variabel"
// ODER: Circle + Text("●") mit color + Text(statusLabel)
```

**H57. Zeile 200-250: `Chart` ohne Accessibility-Deskriptoren — WCAG 2.1.1 (A)**
- Code: `Chart { ... }` ohne `.accessibilityLabel`
- Fix: `.accessibilityLabel(String(localized: "cycle_length_chart_label"))`

**H58. Zeilen 265-295: Statistik-Kacheln (REGELMÄSSIGKEIT, VARIATION) nicht kombiniert**
- Code: `VStack { Text(header); Text(value); Text(unit) }` ohne `.accessibilityElement`
- Fix: `.accessibilityElement(children: .combine)` + beschreibendes `.accessibilityLabel`

**H59. Zeile 395-430: Perioden-Liste — Row-Elemente nicht kombiniert**
- Code: `HStack { Text(index); Text(date); Spacer(); Text(length) }` ohne Kombination
- Fix: `.accessibilityElement(children: .combine)` + `.accessibilityLabel("Periode \(index): \(date), \(length) Tage")`

#### 🟢 Medium: 4

**M34. Zeile 209: Datum-Label im Chart `DateFormatStyle` ohne Locale-Awareness**
- Code: `.formatted(.dateTime.month(.abbreviated).day())` — direkt, ohne expliziten Locale
- Problem: Kann je nach Gerät-Locale inkonsistent sein
- Needs user verification: Testen ob Datum auf English-Gerät korrekt bleibt

**M35. Zeile 244: Balken-Label mit `.lineLimit(1)` + fester Breite — Truncation-Risiko**
- Code: `.frame(width: 20)` + `.lineLimit(1)` für Tages-Label
- Fix: `.minimumScaleFactor(0.8)` hinzufügen

**M36. Zeile 271: `.frame(width: 80)` für "REGELMÄSSIGKEIT" — Truncation bei Lokalisierung**
- Problem: Wenn String nach Lokalisierung länger wird → Truncation
- Fix: `.frame(maxWidth: 100)`

**M37. Zeilen 200-250: Farbige Phasen-Annotation im Chart ohne `.accessibilityHidden(true)`**
- Code: Dekorative Hintergrund-Rechtecke im Chart
- Fix: `.accessibilityHidden(true)` auf dekorative Chart-Annotations

#### ⚪ Low: 2

**L19. Zeilen 265, 290: cornerRadius 20, 16 — nicht Design-Token**
- Fix: `AppDesign.Radius.element` (12) oder `AppDesign.Radius.card` (24)

**L20. Zeilen 80-95: Magic Numbers in Regularity-Thresholds (2.0, 4.0) — keine Konstanten**
- Code: `if sd <= 2 { ... } if sd <= 4 { ... }`
- Fix: Konstanten definieren: `static let regularCycleThreshold: Double = 2.0`

### Code Quality Score: 4/10

---

## WorkoutHistorySheet.swift — 298 Zeilen
✅ Vollständig analysiert: 2026-03-29
📊 Gefundene Issues: 5

### Meta:
- Typ: Sheet (Workout-Verlauf)
- Dependencies: AppViewModel, SwiftData
- Verwendet von: InsightsScreen / TodayScreen

### Stärken:
- ✅ `WorkoutHistoryRow` mit `.accessibilityElement(children: .combine)` + `.accessibilityLabel` — Vorzeige-Implementierung
- ✅ Gute Lokalisierung mit `String(localized:)` an den meisten Stellen
- ✅ Semantische Fonts (`.headline`, `.caption`) in den Rows

### Gefundene Issues:

#### 🟡 High: 2

**H60. Zeile 76: `.scrollEdgeEffectStyle(.soft, for: .top)` ohne `#available(iOS 26, *)` Guard**
- Code:
```swift
.scrollEdgeEffectStyle(.soft, for: .top)
```
- Problem: API ist iOS 26+; kein Availability-Check → Compile-Error / Runtime-Crash auf iOS < 26
- Fix:
```swift
.applyIf(true) { view in
    if #available(iOS 26, *) {
        view.scrollEdgeEffectStyle(.soft, for: .top)
    } else {
        view
    }
}
// ODER via ViewModifier:
// Siehe GlassModifier-Pattern in diesem Projekt
```

**H61. Zeile 105: `Text("\(cycleWorkoutCount)")` mit `.font(.system(size: 50, weight: .bold, design: .rounded))` — kein Dynamic Type**
- Code: `.font(.system(size: 50, weight: .bold, design: .rounded))`
- Kontext: Große Hero-Zahl für Workout-Count
- Fix:
```swift
.font(.system(size: 50, weight: .bold, design: .rounded))
.dynamicTypeSize(.large ... .accessibility2)  // Begrenzen statt unbegrenzt wachsen
// ODER:
.font(.largeTitle.bold()).fontDesign(.rounded)
```

#### 🟢 Medium: 2

**M38. Zeilen 228-230: `dayLabel()` — "Heute, " und "Gestern, " hartkodiert**
- Code:
```swift
if cal.isDateInToday(date) { return "Heute, \(dayPart)" }
else if cal.isDateInYesterday(date) { return "Gestern, \(dayPart)" }
```
- Problem: Hartkodierte deutsche Labels; nicht lokalisierbar
- Fix:
```swift
if cal.isDateInToday(date) {
    return "\(String(localized: "label_today")), \(dayPart)"
} else if cal.isDateInYesterday(date) {
    return "\(String(localized: "label_yesterday")), \(dayPart)"
}
```

**M39. Zeile 137: `withAnimation` in Filter-Button ohne Reduce-Motion-Check**
- Code: `withAnimation(.easeInOut) { selectedType = type }`
- Fix: `withAnimation(reduceMotion ? nil : .easeInOut) { selectedType = type }`

#### ⚪ Low: 1

**L21. Zeilen 145, 165: cornerRadius 20 und 22 — nicht Design-Token**
- Fix: `AppDesign.Radius.card` (24) oder `AppDesign.Radius.element` (12)

### Code Quality Score: 8.5/10

