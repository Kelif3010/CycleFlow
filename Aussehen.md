# CycleFlow 2.0 — Design Audit

*Erstellt als: Senior UI/UX Designer × Visual Design Auditor × iOS Design Reviewer*
*Datum: 23.03.2026*
*Methodik: Vollständige Analyse aller SwiftUI-Views, Komponenten, Sheets und des AppDesign-Token-Systems. Alle Befunde basieren direkt auf dem Code.*

---

## Gesamtfazit

CycleFlow 2.0 hat eine ehrgeizige, eigenständige Designsprache. Das Phasenfarb-System, die glassmorphen Oberflächen und der animierte Hero machen die App visuell sofort erkennbar. Das ist ein echter Stärke — viele Gesundheits-Apps wirken generisch, diese nicht.

Die größten Probleme liegen aber genau da, wo der Ehrgeiz am größten ist:

Das `AppDesign`-Token-System existiert und ist prinzipiell gut aufgebaut — aber es wird nur zu etwa **60% konsequent genutzt**. In nahezu jeder Datei finden sich Raw-Werte für Schriftgrößen, Abstände und Eckenradien, die die sorgfältig definierten Token unterlaufen. Das führt zu sichtbarer visueller Inkonsistenz zwischen Screens.

Es gibt darüber hinaus strukturelle Probleme: Die `TodayDecisionCard` ist die visuell ambitionierteste Komponente — und gleichzeitig die komplexeste. Sieben bis acht Informationsebenen auf einer Karte erzeugen eine hohe kognitive Dichte, die gegen die Klarheit des Kernprodukts arbeitet. Ähnliches gilt für den `TodayScreen` insgesamt: Die Kombination aus Hero (440pt), Checkin-Card, Decision-Card, Feedback-Card, Nutrition-Card, Action-Buttons und optionalen Sektionen macht den Screen zu einem visuell unruhigen Scrollen.

Ein weiteres, ernstes Problem ist **Dark Mode**: Mehrere Komponenten verwenden `Color.white.opacity(...)` als Hintergrundfarbe direkt in Cards — was in Dark Mode zu unsichtbaren oder sehr schwachen Elementen führt.

**Score-Einschätzung: 6/10**
Gut: Eigenständige Identität, solides Fundament, starke Einzel-Momente.
Schwach: Token-Inkonsistenz, Informationsüberdichte, Dark-Mode-Schwächen, fragmentierte Glaseffekte.

---

## Stärken des aktuellen Designs

### 1. Phasenbasiertes Farbsystem
Das 4-Phasen-Farbsystem (Rot/Teal/Orange/Lila) ist konsistent, semantisch sinnvoll und verleiht der App eine sofort erkennbare visuelle Identität. Jede Phase hat Akzentfarbe, Sekundärfarbe und Gradient — das erlaubt nuancierte Abstufungen ohne Willkür.

### 2. TodayHeroView — starker emotionaler Einstieg
Der animierte Gradient-Hero mit Floating-Blobs, dem Zyklustag-Ring und dem glassmorphen Gym-Tip-Panel schafft einen Premium-Eindruck beim ersten Blick. Die Spring-Animation mit Bounce (`.spring(duration: 0.8, bounce: 0.4)`) ist gut kalibriert — nicht zu sprunghaft, nicht zu träge.

### 3. AppDesign — Token-System mit guter Grundstruktur
`AppDesign` definiert Spacing, Radii, Shadows, Motion und Haptics als semantische Tokens. Das ist die richtige Architektur. Wo sie genutzt wird, erzeugt sie sichtbar konsistentere Ergebnisse.

### 4. Entrance-Animationen
Die gestaffelten Einblendungen im TodayScreen (Hero: 0s, Checkin: 0.08s, Decision: 0.1s, Feedback: 0.11s, Nutrition: 0.12s, Actions: 0.15s, Sections: 0.2+) erzeugen eine visuelle Lesereihenfolge. Das ist gut durchgedacht und stärkt die Informationshierarchie bei jedem App-Start.

### 5. GlassModifier — Accessibility-konform
Der `GlassModifier` respektiert `accessibilityReduceTransparency` und fällt auf opake Backgrounds zurück. Das ist korrektes iOS-Verhalten, das viele Apps ignorieren.

### 6. SheetContainer — solider Baustein
Der `SheetContainer` mit Sticky-Action-Button per `safeAreaInset` ist ein sauberes, wiederverwendbares Layout-Muster. Error-Anzeige direkt über dem Button ist gut platziert.

### 7. CalendarDayCell — klares Konzept
Die Tages-Zellen mit Phasen-Farbhintergrund, Perioden-Indikator und Power-Window-Badge funktionieren klar und sind auf kleinem Raum gut differenziert.

---

## Größte visuelle Schwächen

### 1. Token-Unterbrechung: Raw-Werte überall
Das `AppDesign`-System definiert 5 Schriftgrößen (56pt, title2, headline, callout, caption). In der App werden aber mindestens **12 verschiedene Raw-Größen** verwendet: 10pt, 11pt, 12pt, 13pt, 14pt, 16pt, 20pt, 24pt, 26pt, 28pt, 30pt, 32pt, 34pt. Keiner davon ist ein Token. Das führt zu minimalen, aber sichtbaren Größenunterschieden zwischen ähnlichen Elementen auf verschiedenen Screens.

Beispiele:
- `TodayHeroView`: `.system(size: 32)` für den Haupttitel, `.system(size: 14)` für Label
- `TodayDecisionCard`: `.system(size: 30)` für Entscheidungstitel
- `SheetContainer`: `.system(size: 28)` für Sheet-Titel
- `OnboardingView`: `.system(size: 34)` für den Onboarding-Titel

Ein Nutzer, der von `WorkoutLogSheet` (28pt Titel) zu `OnboardingView` (34pt Titel) wechselt, nimmt diese Inkonsistenz unbewusst als Unruhe wahr.

### 2. Dark Mode — strukturelle Brüche
Mehrere Komponenten setzen `Color.white.opacity(...)` als Hintergrundfarbe ein, was in Dark Mode entweder zu unsichtbaren oder zu schwach kontrastierten Elementen führt:

- `TodayDecisionCard` → `workoutSuggestionSection`: `.background(.white.opacity(0.35), in: RoundedRectangle(...))` — in Dark Mode kaum sichtbar
- `TodayDecisionCard` → Supporting Signals: `.background(.white.opacity(0.55), in: Capsule())` — in Dark Mode nahezu unsichtbar
- `TodayDecisionCard` → `backgroundOverlay` Gradient: `.white.opacity(0.08)` — geringfügig, aber messbar
- `AnimatedPhaseBackground`: `.white.opacity(0.3)` Blob — in Light Mode zu hell, in Dark Mode zu schwach

**Correct approach**: `.background(.white.opacity(...))` durch `.background(Color(.secondarySystemGroupedBackground))` oder `.background(.regularMaterial)` ersetzen.

### 3. Eckenradien — 9 verschiedene Werte, 4 Token
Das Token-System definiert 4 Radii: `hero: 36`, `card: 24`, `element: 12`, `button: 24`. Im Code gibt es darüber hinaus: **14pt** (workoutSuggestion-Inset), **28pt** (HeroGymTip), **30pt** (TodayDecisionCard), **32pt** (CalendarGlass + DatePicker), **40pt** (HeroView outer clipShape).

Das ergibt 9 verschiedene Radii in der App. Visuell fällt das vor allem auf, wenn Komponenten nebeneinander liegen: Der Hero (40pt) neben der Decision-Card (30pt) neben den Action-Buttons (24pt/token) — das ist keine bewusste Hierarchie, das ist Zufall.

### 4. TodayDecisionCard — Informationsüberdichte
Die Decision-Card hat sieben bis acht visuelle Ebenen:
1. Eyebrow-Label ("Heute sinnvoll") — uppercase, 0.9pt tracking
2. Entscheidungstitel (30pt bold)
3. Headline-Text (title3 semibold)
4. Erklärungstext (subheadline secondary)
5. Supporting Signals (horizontaler Scroll)
6. Workout-Vorschlag (Inset-Card in Card)
7. Primary Action Hint (capsule badge)
8. Trust Footer Line (optionales caption2 label)
9. Source-Badge + Goal-Badge (top trailing)

Das sind zu viele gleichzeitig aktive Informationen. Die Card wirkt voll und schwer. Die wichtigste Information — die Entscheidung selbst (Push / Moderate / Recovery) — verliert durch die umgebende Dichte an Wirkung.

### 5. Action-Buttons — unklar priorisiert
Die drei Action-Buttons (Workout / Periode / Gewicht) haben unterschiedliche visuelle Gewichtungen:
- Workout: Vollfarbiger Button mit Phasenfarbe + voller Breite → dominant
- Periode: Wechselt zwischen rotem Gradient (wenn relevant) und neutralem Material
- Gewicht: Immer `.thinMaterial`, immer halbbreit → sehr zurückhaltend

Das ist konzeptuell nachvollziehbar, aber die Umsetzung schafft keine stabile visuelle Hierarchie. Wenn `quickPeriodActionCard` sichtbar ist, gibt es **zwei rote volle Buttons** gleichzeitig (quickPeriod + periodDetailsButton), die visuell konkurrieren.

---

## Typografie / Texte / Zeilenumbrüche

### Problem 1 — Kein vollständiges Typo-Token-System
Das `Font`-Extension in `AppDesign` hat nur 5 Einträge. Die App nutzt aber ~13 verschiedene Größen mit Raw-System-Font-Aufrufen. Es fehlen insbesondere:
- Ein `appLargeTitle`-Token für Onboarding-Titel (34pt)
- Ein `appSubtitle`-Token für Hero-Subtext (32pt)
- Ein `appMedium`-Token für mittlere Karten-Texte (20pt, 24pt)
- Ein `appSmall`-Token für Labels im Micro-Bereich (11pt, 12pt)

### Problem 2 — UPPERCASE + Letter-Spacing inkonsistent
Mehrere Komponenten verwenden `.textCase(.uppercase)` mit `.tracking(...)`:
- HeroView Phase-Label: `tracking(1.2)`
- HeroView GymTip Header: `tracking(0.5)`
- TodayDecisionCard Eyebrow: `tracking(0.9)`
- SettingsScreen Gruppen-Header: `textCase(.uppercase)`, kein tracking

Kein einheitliches Tracking-System. Drei verschiedene Werte (0.5 / 0.9 / 1.2) für semantisch ähnliche Elemente (Label, Eyebrow, Header) wirken unruhig.

### Problem 3 — Hero-Titel-Stack zu dicht
`TodayHeroView` oben:
```
FOLLIKELPHASE (14pt uppercase, 1.2 tracking)
Heute              (32pt bold — "today.title")
dein Tag           (14pt medium — "today.subtitle")
```
Die Kombination aus three Lines mit geringem Abstand (spacing: 4) und unterschiedlichen Gewichtungen — sehr bold, dann sehr light — erzeugt einen unruhigen Rhythmus. Besonders auf kleineren iPhones (SE) kann das gequetscht wirken.

### Problem 4 — TodayDecisionCard Titel-Überlagerung
Die Decision-Card beginnt mit Eyebrow → 30pt Titel → title3 Headline in direkter Folge:
```
HEUTE SINNVOLL   (caption bold uppercase)
Push-Day          (30pt bold)
Dein Körper ist im Hochleistungsfenster. (title3 semibold)
```
Der Größensprung von `caption` (direkt) zu `30pt` zu `title3` in drei Zeilen wirkt wie drei verschiedene Hierarchiestufen ohne visuelle Luft dazwischen (spacing: 6 zwischen Zeilen). Auf kurzen Display-Breiten kann "Dein Körper ist im Hochleistungsfenster." in eine zweite Zeile umbrechen und wirkt dann unproportional gegenüber dem kurzen, dünnen Eyebrow.

### Problem 5 — Trust-Footer-Line mit dynamischen String-Interpolationen
```swift
"Basierend auf \(cyclesText)\(suffix)"
// suffix = " · noch \(3 - decision.cyclesCount) bis zur Personalisierung"
```
Bei kombinierten Strings entstehen lange, englisch strukturierte Satzkonstruktionen auf Deutsch. Der kombinierte String kann bei kurzen Zyklen lauten: *"Basierend auf 1 Zyklus · noch 2 bis zur Personalisierung"* — das ist grammatikalisch korrekt, aber unpersönlich und hart.

### Problem 6 — CalendarScreen Wochentag-Labels
Die Wochentag-Symbole verwenden `.system(size: 13, weight: .bold, design: .rounded)`. Das ist eine nicht-token Größe und der Kontrast zwischen bolden 13pt-Labels (Mo/Di/Mi...) und den Tageszellen darunter ist sehr gering.

---

## Layout / Abstände / Alignment

### Problem 1 — TodayHeroView: Zwei verschiedene Horizontal-Paddings
Der Hero-Content hat `.padding(.horizontal, 28)` oben (Top Info Bar) und `.padding(.horizontal, 20)` für die GymTip-Card unten. Der Außen-Clip-Shape hat `cornerRadius: 40`. Das erzeugt keine optische Konsistenz: Der Zyklustag-Ring oben sitzt weiter innen als die GymTip-Card unten.

Konkret: `28` ist kein Token. Liegt zwischen `cardPadding (18)` und `sectionSpacing (24)` und `screenPadding (20)` — und keinem davon gleich.

### Problem 2 — TodayScreen: Überlagerte Vertikalabstände
```
ScrollView.padding(.vertical, 16)
  VStack.sectionSpacing (24)
    HeroView
    ...
safeAreaInset.top (padding .top 10, .bottom 6)
```
Der Settings-Button im safeAreaInset überlagert den Beginn des Hero. `padding(.top, 10) + padding(.bottom, 6)` ergibt 16pt Höhe für den Button-Bereich. Da `ScrollView.padding(.vertical, 16)` gleichzeitig aktiv ist, entsteht am Scrollanfang ein optischer Konflikt: Hero scrollt unter den Button.

### Problem 3 — CalendarScreen: Inkonsistente Paddings
```swift
.padding(.horizontal, 12)   // äußere ContentVStack
.padding(12)                // CalendarBlock innen
.glassStyle(cornerRadius: 32)
```
12pt äußeres Padding ist nicht im Token-System (kleinster Token: `elementSpacing: 12` — trifft es, aber nur zufällig). Der CalendarBlock liegt damit näher an den Bildschirmkanten als alle anderen Screens (TodayScreen: 20pt).

### Problem 4 — Legend HStack: Unausgerichtete Positionierung
```swift
ScrollView(.horizontal) {
    HStack(spacing: 24) { ... }
    .padding(.horizontal, 8)
}
.padding(.top, 4)
```
Die Legende hat `.padding(.horizontal, 8)`, während der Kalender darüber `.padding(.horizontal, 12)` hat. Das führt dazu, dass Legenden-Items weiter außen stehen als der Kalender selbst. Besonders auffällig auf breiten Displays.

### Problem 5 — SheetContainer: Doppelte Padding-Logik
```swift
.padding(.bottom, 80) // ScrollView Content
.safeAreaInset(edge: .bottom) { ... button }
```
Die 80pt feste Bottom-Padding für den ScrollView-Content ist ein Hardcode, um Platz für den Sticky-Button zu schaffen. Wenn der Button höher wird (z.B. durch eine Fehlermeldung), überlappt er den Content — oder umgekehrt: Bei kleinerem Button bleibt zu viel Leerraum unten.

### Problem 6 — feedbackCard: Andere Padding-Logik als checkinCard
```swift
// checkinCard:
.padding(.horizontal, 16)
.padding(.vertical, 14)

// feedbackCard:
.padding(16)   // uniform padding
```
Beide Cards erscheinen im selben Kontext (TodayScreen) und sollten identisch gepaddet sein.

---

## Komponenten / Konsistenz

### Problem 1 — Drei verschiedene Glas-Ansätze

| Komponente | Ansatz | Material |
|---|---|---|
| HeroGymTip | `.glassStyle(cornerRadius: 28)` | iOS 26 native |
| CalendarBlock | `.glassStyle(cornerRadius: 32)` | iOS 26 native |
| checkinCard | `.background(.thinMaterial, in: RoundedRectangle)` | Direkt |
| feedbackCard | `.background(.thinMaterial, in: RoundedRectangle)` | Direkt |
| TodayDecisionCard | `.thinMaterial` + Gradient-ZStack | Hybrid |
| WorkoutSuggestion | `.background(.white.opacity(0.35))` | Kein Glass |

Das ergibt de facto drei verschiedene "Glass"-Stile in einer App. Für den Nutzer fühlen sich nicht alle Oberflächen gleich elegant an — besonders `.white.opacity(0.35)` im Workout-Vorschlag wirkt im Vergleich zum echten GlassEffect flach und altmodisch.

### Problem 2 — Buttons: Drei verschiedene Padding-Schemas
```swift
// Action Button (Workout):
.padding(.horizontal, 20).padding(.vertical, 18)

// Quick Period Card:
.padding(.horizontal, 20).padding(.vertical, 18)

// Feedback-Buttons:
.padding(.horizontal, 12).padding(.vertical, 8)  // Capsule-Buttons

// SelectionChip (Sheets):
.padding(.horizontal, 14).padding(.vertical, 10)
```
Capsule-Button-Padding variiert von 8pt bis 18pt vertikal — trotz ähnlicher konzeptueller Rolle. Das AppDesign.Radius.button-Token existiert, wird aber nicht mit konsistenter Padding-Logik kombiniert.

### Problem 3 — AppDesign.Motion wird kaum genutzt
```swift
enum Motion {
    static let smooth = SwiftUI.Animation.smooth
    static let snappy = SwiftUI.Animation.snappy
    static let bouncy = SwiftUI.Animation.bouncy
}
```
In den analysierten Screens:
- `AppDesign.Motion.smooth` → **nicht verwendet**
- `AppDesign.Motion.snappy` → **nicht verwendet**
- `AppDesign.Motion.bouncy` → **nicht verwendet**

Stattdessen: `.spring(duration: 0.4)`, `.spring(duration: 0.8, bounce: 0.4)`, `.easeInOut(duration: 0.2)`, `.easeInOut(duration: 1.8)` direkt. Das Token-System für Animationen ist vollständig definiert und vollständig ignoriert.

### Problem 4 — InsightsScreen: `Color.purple` hardcoded
```swift
Circle()
    .stroke(Color.purple.opacity(0.15), lineWidth: 6)
Circle()
    .trim(from: 0, to: progress)
    .stroke(Color.purple, ...)
Text("...")
    .foregroundStyle(.purple)
```
Der Insights-Progress-Ring verwendet `Color.purple` direkt — statt die Phasenfarbe der aktuellen Phase oder eine semantische Farbe. Das bricht visuell aus dem Farbsystem aus.

### Problem 5 — `AppDesign.Legacy.Animation.standard` wird noch verwendet
```swift
enum Animation {
    static let standard = SwiftUI.Animation.spring(response: 0.4, dampingFraction: 0.8)
    static let subtle = SwiftUI.Animation.easeOut(duration: 0.2)
}
```
Dieser Legacy-Block koexistiert mit dem modernen `Motion`-Block. Wo `AppDesign.Animation.standard` genutzt wird, entspricht es nicht mehr dem neuen semantic Motion-System. Das ist ein Debt-Punkt.

### Problem 6 — SettingsScreen: `Divider` mit `.padding(.leading, 56)`
```swift
Divider().padding(.leading, 56)
```
Der 56pt-Einzug für den Divider ist eine Magic Number — sie entspricht der Icon-Breite + Gap in den `SettingsIconLabel`-Rows. Das ist fragil: Wenn Icon-Größe oder Padding sich ändern, stimmt der Divider-Einzug nicht mehr.

---

## Screens mit den größten Problemen

### Screen 1 — TodayScreen (kritisch)

**Hauptprobleme:**
- Settings-Button als `person.circle.fill` mit 26pt Raw-Größe schwebt über dem Hero ohne visuelle Trennung
- Der Hero-Content-Padding (`28pt`) ist inkonsistent mit dem Screen-Padding (`20pt`) — creates a subtle misalignment
- Bei sichtbarem `quickPeriodActionCard` gibt es drei volle Buttons direkt untereinander (Workout + QuickPeriod + Period+Weight-Row) — unklare Hierarchie, zu viel Rot

**Textuelles Problem:**
- Hero zeigt drei Textzeilen (Phase / Titel / Subtitle) mit `spacing: 4` — zu eng
- Bei langen Phasennamen ("Follikelphase") und langem "today.title"-String kann die obere Info-Box in zwei Zeilen umbrechen und den Zyklustag-Ring vertikal verschieben

### Screen 2 — TodayDecisionCard (kritisch)

**Hauptproblem: Zu viele Schichten**
- 8 Informationselemente auf einer Karte
- `backgroundOverlay`: `.thinMaterial` + `LinearGradient(3 colors)` + `Circle().blur()` — dreischichtige Background-Komposition, die auf langsamen Geräten Performance kostet und visuell unruhig wirkt
- `workoutSuggestionSection` ist eine "Karte in der Karte" — erzeugt verschachtelte Tiefe ohne klaren Mehrwert
- Die `cornerRadius: 30` für diese Karte entspricht keinem Token (zwischen card: 24 und hero: 36)

**Dark-Mode-Bruch:**
- `.white.opacity(0.55)` Supporting Signals → nahezu unsichtbar
- `.white.opacity(0.35)` WorkoutSuggestion-Background → kaum sichtbar

### Screen 3 — InsightsScreen (mittelmäßig)

**Hauptproblem: Segment-Picker-Positionierung**
- Der Segment-Picker liegt in `.safeAreaInset(edge: .top)`, hat aber denselben `.systemGroupedBackground`-Hintergrund wie der ScrollView. Auf iOS wirkt das wie ein "hängender" Picker ohne saubere visuelle Trennung zum Inhalt darunter.
- Der Picker hat kein Subtitle, keine Erklärung — neue Nutzer wissen nicht, was "Uebersicht / Muster / Entwicklung" unterscheidet

**Color-Problem:**
- Progress-Ring hardcoded `Color.purple` — sollte phasenbasiert oder semantisch sein

**Typo-Problem:**
- Ring-Beschriftung `"3/5"` in `.system(size: 11)` — mit 56pt Ring-Durchmesser ist der Text sehr klein und auf 56pt Kreis kaum lesbar

### Screen 4 — CalendarScreen (gering bis mittelmäßig)

**Hauptproblem: Informationsarme Legende**
- Legende zeigt nur: `drop.fill` (Periode), `sparkles` (Ovulation), `bolt.fill` (Power Window)
- Power Window hat `.primary.opacity(0.7)` als Farbe — das ist zu schwach und nicht markant genug für den "wichtigsten USP der App"
- Kein Hinweis auf aktuelle Phase, kein Hinweis auf Vorhersage-Confidence

**Layout-Problem:**
- `cornerRadius: 32` für den Calendar-Glass-Container ist größer als `hero: 36`? Nein, 32 < 36 — aber kein Token
- Horizontal-Padding 12pt ist kleiner als alle anderen Screens (20pt) — Calendar-Inhalt fühlt sich breiter, "billiger" an

### Screen 5 — OnboardingView (mittelmäßig)

**Hauptproblem: Typo-Größe off-system**
- Onboarding-Titel: `.system(size: 34, weight: .bold, design: .rounded)` — nicht tokenisiert
- Der Fortschritts-Counter `"1 von 6"` steht im Kontrast zum großen Titel — gute Idee, aber klein-schrift gegen bold-large erzeugt einen merkwürdigen visuellen Rhythmus

**Progress-Bar:**
- Hintergrund: `.white.opacity(0.18)` auf AnimatedPhaseBackground — kann in hellen Phasen (Ovulation/Orange) zu wenig Kontrast haben

---

## Konkrete Verbesserungsvorschläge

### V1 — AppDesign Typo-Scale vervollständigen

```swift
extension Font {
    static let appHero = Font.system(size: 56, weight: .bold, design: .rounded)
    static let appDisplay = Font.system(size: 34, weight: .bold, design: .rounded)  // NEU
    static let appTitle = Font.title2.weight(.bold)
    static let appSubtitle = Font.system(size: 28, weight: .bold, design: .rounded) // NEU (Sheet-Titel)
    static let appCardTitle = Font.system(size: 24, weight: .bold, design: .rounded) // NEU
    static let appHeadline = Font.headline
    static let appBody = Font.callout
    static let appCaption = Font.caption.weight(.medium)
    static let appMicro = Font.system(size: 11, weight: .bold, design: .rounded)    // NEU (Ring-Labels)
}
```

Danach alle `.system(size: X)` Raw-Aufrufe durch Token ersetzen.

### V2 — Spacing-Lücke schließen: `28pt` als Token

Der Wert `28pt` (genutzt in TodayHeroView) liegt zwischen `screenPadding (20)` und `sectionSpacing (24)` und entspricht keinem Token. Entweder:
- `AppDesign.Spacing.heroPadding: CGFloat = 28` als expliziten Hero-spezifischen Token einführen
- Oder auf `sectionSpacing (24)` reduzieren und Hero-Layout entsprechend anpassen

### V3 — Dark-Mode-Brüche beheben

Alle `Color.white.opacity(...)` in Cards und Backgrounds ersetzen:

| Aktuell | Ersatz |
|---|---|
| `.white.opacity(0.35)` (WorkoutSuggestion) | `.background(Color(.secondarySystemGroupedBackground))` |
| `.white.opacity(0.55)` (Supporting Signals) | `.background(.regularMaterial)` |
| `.white.opacity(0.08)` (Decision Gradient) | Ganz entfernen oder durch `.clear` ersetzen |
| `.white.opacity(0.3)` (AnimatedBlob) | `.gray.opacity(0.15)` oder entfernen |

### V4 — TodayDecisionCard entschlacken

Minimal-Version: 4 Ebenen statt 8:
1. Icon + Titel (30pt) + Eyebrow
2. Erklärungstext
3. Workout-Vorschlag (Inset, aber ohne Karte-in-Karte)
4. Primary Action Hint Capsule

Entfernen oder in Insights auslagern:
- Supporting Signals (horizontaler Scroll) → zu viel Bewegung für sekundäre Info
- Trust Footer Line → gehört in eine Insights-Detailansicht

`backgroundOverlay` vereinfachen:
- `.thinMaterial` alleine reicht als Background
- Den dreischichtigen `ZStack` (Material + Gradient + Blur-Circle) auf Material + dezenten Gradient reduzieren

### V5 — Glas-Effekte vereinheitlichen

Zwei Klassen definieren, keine drei:

```swift
// Klasse A: Für große Oberflächen (Hero intern, Calendar)
// Nutzt .glassStyle(cornerRadius: AppDesign.Radius.hero)
// oder .glassStyle(cornerRadius: AppDesign.Radius.card)

// Klasse B: Für interaktive Cards (checkin, feedback, nutrition)
// Nutzt .background(.thinMaterial, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
```

`WorkoutSuggestion` in TodayDecisionCard: von `.white.opacity(0.35)` zu `.background(.thinMaterial, ...)` migrieren.

### V6 — AppDesign.Motion tatsächlich nutzen

Alle View-Animationen durch AppDesign.Motion-Token ersetzen:

| Aktuell | Soll |
|---|---|
| `.spring(duration: 0.4)` (CalendarScreen) | `AppDesign.Motion.smooth` |
| `.spring(duration: 0.8, bounce: 0.4)` (TodayHeroView) | `AppDesign.Motion.bouncy` |
| `.easeInOut(duration: 0.2)` (InsightsScreen) | `AppDesign.Motion.snappy` |
| `.easeInOut(duration: 1.8)` (PhaseMeshView) | `AppDesign.Motion.smooth.speed(0.7)` — bereits so definiert, nutzen |

`AppDesign.Motion.bouncy` ist definiert aber nie benutzt — genau für Onboarding-Celebration, Hero-Spring und Sheet-Confirmations gedacht.

### V7 — InsightsScreen Progress-Ring

```swift
// Statt:
.stroke(Color.purple, ...)

// Besser — phasenbewusst:
.stroke(settings.currentPhaseColor ?? .purple, ...)

// Oder semantisch-neutral:
.stroke(Color.accentColor, ...)
```

Ring-Beschriftung `"3/5"` von 11pt auf mindestens 13pt erhöhen, oder durch Icon statt Zahl ersetzen.

### V8 — Eckenradien konsolidieren

Ziel: Maximal 4 Tokens, keine Magic Numbers.

| Raw-Wert | Wo verwendet | Token-Empfehlung |
|---|---|---|
| `40` | TodayHeroView outer | → `AppDesign.Radius.hero` erhöhen auf 40, oder neuer Token `heroOuter: 40` |
| `36` | AppDesign.Radius.hero (aktuell) | → Beibehalten |
| `32` | CalendarGlass, DatePicker | → `AppDesign.Radius.hero` = 36 nutzen |
| `30` | TodayDecisionCard | → `AppDesign.Radius.card` = 24 anpassen oder `AppDesign.Radius.card` auf 28 setzen |
| `28` | HeroGymTip-Glass | → `AppDesign.Radius.card` nutzen |
| `24` | Standard Cards, Buttons | → `AppDesign.Radius.card` ✓ |
| `14` | WorkoutSuggestion-Inset | → `AppDesign.Radius.element` = 12 nutzen |
| `12` | AppDesign.Radius.element | → Beibehalten |

### V9 — Calendar Legende: Power Window hervorheben

```swift
// Aktuell (schwach):
LegendItem(color: .primary.opacity(0.7), icon: "bolt.fill", label: "Power Window")

// Besser — mit echter Farbe:
LegendItem(color: Color(red: 1.0, green: 0.75, blue: 0.0), icon: "bolt.fill", label: "Power Window")
// oder nach dem USP-Gold/Amber-Design aus HY-14
```

### V10 — SettingsScreen Divider-Padding

```swift
// Statt:
Divider().padding(.leading, 56)

// Token-basiert mit dokumentierter Ableitung:
// icon(44pt) + padding(AppDesign.Spacing.elementSpacing = 12) = 56pt
Divider().padding(.leading, AppDesign.Spacing.iconRowInset) // neuer Token
```

---

## Priorisierte Empfehlungen

### Sofort (Visuell kritisch, keine neuen Features)

| # | Problem | Datei | Aufwand |
|---|---|---|---|
| 1 | `.white.opacity()` Dark-Mode-Brüche beheben | `TodayDecisionCard.swift` | XS |
| 2 | TodayDecisionCard `cornerRadius: 30` → Token | `TodayDecisionCard.swift` | XS |
| 3 | InsightsScreen `Color.purple` → semantische Farbe | `InsightsScreen.swift` | XS |
| 4 | checkinCard + feedbackCard: Padding vereinheitlichen | `TodayScreen.swift` | XS |
| 5 | Supporting Signals Background: `.white.opacity(0.55)` → `.regularMaterial` | `TodayDecisionCard.swift` | XS |
| 6 | WorkoutSuggestion Background: `.white.opacity(0.35)` → `.thinMaterial` | `TodayDecisionCard.swift` | XS |

### Kurzfristig (Konsistenz und Token-Integrität)

| # | Problem | Datei | Aufwand |
|---|---|---|---|
| 7 | AppDesign Typo-Scale: 4 fehlende Tokens ergänzen | `AppDesign.swift` | S |
| 8 | Alle Raw `.system(size:)` durch Tokens ersetzen | Alle Views | M |
| 9 | AppDesign.Motion in allen Animationen nutzen | Alle Views | S |
| 10 | Eckenradien konsolidieren auf 4 Tokens | Alle Views | S |
| 11 | TodayHeroView: `.padding(.horizontal, 28)` → Token | `TodayHeroView.swift` | XS |
| 12 | Power Window Legend: Farbe von `.primary.opacity(0.7)` auf Amber | `CalendarScreen.swift` | XS |
| 13 | TodayDecisionCard: Supporting Signals + Trust Footer entschlacken | `TodayDecisionCard.swift` | S |
| 14 | Glas-Effekte: WorkoutSuggestion auf Material migrieren | `TodayDecisionCard.swift` | XS |

### Später (Strukturell, grösserer Scope)

| # | Problem | Datei | Aufwand |
|---|---|---|---|
| 15 | TodayDecisionCard: backgroundOverlay von 3-schichtig auf 1-schichtig | `TodayDecisionCard.swift` | M |
| 16 | TodayScreen: Settings-Button-Positionierung / Überlappung mit Hero | `TodayScreen.swift` | M |
| 17 | Action-Buttons: Hierarchie klarer (Workout dominant, Period sekundär, Gewicht tertiär) | `TodayScreen.swift` | S |
| 18 | SheetContainer: `.padding(.bottom, 80)` durch dynamische Messung ersetzen | `SheetComponents.swift` | S |
| 19 | InsightsScreen: Segment-Picker visuell vom Content trennen (Divider oder stärkerer Schatten) | `InsightsScreen.swift` | S |
| 20 | CalendarScreen: Padding auf 16–20pt erhöhen, konsistent mit anderen Screens | `CalendarScreen.swift` | XS |

---

*Ende Design-Audit — CycleFlow 2.0*
