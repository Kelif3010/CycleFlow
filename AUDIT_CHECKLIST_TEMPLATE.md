# CycleFlow 2.0 — Audit-Checkliste Vorlage

> Verwende diese Vorlage für JEDE View-Datei in Phase 2.
> Skills: swiftui-wcag-accessibility-auditor · ios-accessibility · swiftui-layout-components · apple-hig-designer · mobile-ios-design · swiftui-liquid-glass · interface-design · swiftui-patterns

---

## [DATEINAME.swift]

**Pfad:** `CycleFlow2.0/Views/[...]`
**Typ:** Screen / Component / Sheet / ViewModifier
**Priorität:** 🔴 Kritisch / 🟡 Hoch / 🟢 Mittel / ⚪ Niedrig
**Auditiert am:** ____-__-__
**Issues gefunden:** 0

---

### 1. Text-Truncation Check

- [ ] **Alle `Text()` Views auf `.lineLimit()` geprüft?**
  - Dynamische Strings (UserName, Phasenbeschreibung) können länger sein als erwartet
  - Fehlende `.lineLimit(nil)` oder falsche Limits identifiziert?
- [ ] **Feste `.frame(width:)` auf Truncation geprüft?**
  - Schmale Container → Text wird abgeschnitten statt umgebrochen?
  - Lösung: `.frame(maxWidth: .infinity)` statt fester Breite
- [ ] **Lange Strings auf `.minimumScaleFactor()` geprüft?**
  - z.B. Phasennamen, Datumsangaben in engen Badges
  - Empfehlung: `.minimumScaleFactor(0.7)` + `.lineLimit(1)` für einzeilige Labels
- [ ] **Mehrzeilige Texte mit `.fixedSize(horizontal: false, vertical: true)`?**
  - Verhindert vertikale Clipping bei dynamischem Content

**Gefundene Issues:**
```
- [Zeile XX] Text("...") ohne lineLimit in fixem Container → Truncation-Risiko
```

---

### 2. Lesbarkeit Check (WCAG 1.4.3 / 1.4.11)

- [ ] **Kontrast-Ratio gemessen?**
  - WCAG AA: Normal-Text ≥ 4.5:1 | Großtext (24pt+) ≥ 3:1 | UI-Elemente ≥ 3:1
  - `.secondary`-Farbe auf hellem Hintergrund: oft nur ~3:1 → prüfen
  - Hardcoded Farben in Dark Mode: oft invertiert unlesbar
- [ ] **Font-Größen mind. `.caption` oder größer?**
  - Nichts unter 11pt (`.caption2`) für lesbare Infos
  - Dekorative Mini-Texte: in Ordnung, aber als `.accessibilityHidden(true)` markieren
- [ ] **Dynamic Type Support vorhanden?**
  - Keine `.font(.system(size: 16))` → stets semantische Styles (`.body`, `.headline` etc.)
  - Custom Fonts: `.font(.custom("...", size: 17, relativeTo: .body))`
- [ ] **Farbe als einziges Info-Träger-Medium?** (WCAG 1.4.1)
  - Phasen-Farben immer mit Icon oder Text kombinieren
  - Fehler-/Erfolgs-Zustände: Immer Icon+Text, nicht nur rot/grün

**Gefundene Issues:**
```
- [Zeile XX] .foregroundStyle(.secondary) auf cardBackground → Kontrast evtl. < 4.5:1
```

---

### 3. Zeilenumbruch Check

- [ ] **Mehrzeilige Texte in HStack ohne ausreichend Platz?**
  - Fehlende `Spacer()` oder falsche Alignment-Logik
- [ ] **Ungewollte Umbrüche durch zu schmale Container?**
  - VStack `.frame(width: 120)` → Text bricht nach 1–2 Wörtern
- [ ] **Kürzungen bei Lokalisierung berücksichtigt?**
  - Deutsche Strings sind oft 30–40% länger als englische
  - `.allowsTightening(true)` als Fallback

---

### 4. Layout-Konsistenz Check (Design-System)

- [ ] **Spacing-Werte konsistent mit AppDesign?**
  - ✅ `AppDesign.Spacing.screenPadding` (20pt)
  - ✅ `AppDesign.Spacing.sectionSpacing` (24pt)
  - ✅ `AppDesign.Spacing.elementSpacing` (12pt)
  - ✅ `AppDesign.Spacing.cardPadding` (18pt)
  - ❌ Hardcoded: `.padding(15)`, `.padding(10)`, `.spacing(7)`
- [ ] **Corner Radius konsistent mit AppDesign?**
  - ✅ `AppDesign.Radius.hero` (36pt)
  - ✅ `AppDesign.Radius.card` (24pt)
  - ✅ `AppDesign.Radius.element` (12pt)
  - ❌ Hardcoded: `.cornerRadius(8)`, `.cornerRadius(20)`
- [ ] **Farben aus Design-System?**
  - ✅ `AppDesign.Palette.screenBackground`
  - ✅ `AppDesign.Palette.cardBackground`
  - ❌ Hardcoded: `Color(.systemGray6)`, `Color.white.opacity(0.1)`

---

### 5. Responsive Design Check

- [ ] **iPhone SE (375×667pt) — kleinste Zielgröße?**
  - Karten überlappe sich nicht
  - Buttons bleiben 44×44pt
  - Kein horizontales Clipping
- [ ] **iPhone 16 Pro Max (430×932pt) — größte Zielgröße?**
  - Kein übermäßiges Whitespace durch feste Frames
  - `maxWidth: .infinity` statt fixe Breiten wo möglich
- [ ] **Landscape-Modus?**
  - Kritische Screens: Funktioniert Content in Querformat?
  - `ScrollView` vorhanden wo Content groß ist?

---

### 6. Accessibility Check (WCAG 2.2 · ios-accessibility Skill)

#### 6.1 VoiceOver Labels (WCAG 1.1.1 / 4.1.2)
- [ ] Alle `Image(systemName:)` Buttons haben `.accessibilityLabel`?
- [ ] Alle Icon-only Buttons haben `.accessibilityLabel`?
- [ ] Dekorative Bilder/Icons haben `.accessibilityHidden(true)`?
- [ ] List-Rows mit mehreren Elementen: `.accessibilityElement(children: .combine)`?

#### 6.2 Touch Targets (WCAG 2.5.5)
- [ ] Alle interaktiven Elemente ≥ 44×44pt?
  - `.frame(minWidth: 44, minHeight: 44)` + `.contentShape(Rectangle())`
  - Kleine Badges/Pills: Tap-Area via `.contentShape` vergrößern

#### 6.3 Focus Management (WCAG 2.4.3)
- [ ] Nach Sheet-Dismiss: VoiceOver-Focus zurück zum Trigger?
  - `.accessibilityFocused($focusOnTrigger)` am Trigger-Button
  - `Task { @MainActor in focusOnTrigger = true }` im `.onDisappear`
- [ ] Custom Overlays haben `.accessibilityAddTraits(.isModal)`?

#### 6.4 Semantische Traits (WCAG 4.1.2)
- [ ] Section-Header haben `.accessibilityAddTraits(.isHeader)`?
- [ ] Custom Buttons haben `.accessibilityAddTraits(.isButton)` (nicht direkt zugewiesen)?

#### 6.5 Reduce Motion (WCAG 2.3.3)
- [ ] Animationen prüfen `@Environment(\.accessibilityReduceMotion)`?
- [ ] `AnimatedPhaseBackground`: Fallback ohne Bewegung?

#### 6.6 Kontrast (WCAG 1.4.3)
- [ ] Alle Text-Farben auf Hintergrundfarben gemessen?
- [ ] Dark Mode: Gleiche Kontrast-Anforderungen erfüllt?

---

### 7. HIG Compliance Check (apple-hig-designer Skill)

- [ ] **Safe Area beachtet?**
  - Kein Content hinter Home-Indicator oder Dynamic Island
  - `ignoresSafeArea()` nur wo explizit gewünscht (Hintergründe)
- [ ] **System Spacing verwendet?** (8pt-Grid)
  - Spacing-Werte: 8, 12, 16, 20, 24, 32pt
- [ ] **Native Controls wo möglich?**
  - `Toggle` statt Custom-Switch
  - `Picker` statt Custom-Selector
  - `DatePicker` statt Custom-Datumswahl
- [ ] **Tab Bar Guidelines?**
  - Nur in CycleFlowRootView: 3–5 Tabs, SF Symbols, einzeilige Labels
- [ ] **Sheet Guidelines?**
  - `.presentationDetents([.medium, .large])` wo sinnvoll
  - Dismiss-Button bei full-screen Sheets

---

### 8. Design-System Check (swiftui-liquid-glass / swiftui-patterns Skill)

- [ ] **GlassModifier korrekt angewendet?**
  - Nach Layout-Modifiern (`.padding()` → dann `.glassEffect()`)
  - Nicht auf nicht-interaktive Dekorations-Elemente
- [ ] **Liquid Glass Availability Gate?**
  - `if #available(iOS 26, *)` mit Fallback `.ultraThinMaterial`
- [ ] **GlassEffectContainer für gruppierten Glass?**
  - Sibling Glass-Views in Container eingewickelt
- [ ] **@Observable korrekt verwendet?**
  - ViewModels sind `@MainActor @Observable`
  - Kein `@ObservedObject` / `@StateObject` im neuem Code
- [ ] **Keine `AnyView` Type-Erasure?**
  - `@ViewBuilder` / `Group` statt `AnyView` verwenden

---

### Zusammenfassung für diese Datei

| Kategorie | Issues | Kritisch |
|-----------|--------|----------|
| Text-Truncation | 0 | 0 |
| Lesbarkeit/Kontrast | 0 | 0 |
| Zeilenumbruch | 0 | 0 |
| Layout-Konsistenz | 0 | 0 |
| Responsive Design | 0 | 0 |
| Accessibility | 0 | 0 |
| HIG Compliance | 0 | 0 |
| Design-System | 0 | 0 |
| **Gesamt** | **0** | **0** |

---

### Issues-Log (Format für AUDIT_PROGRESS.md)

```
## [DATEINAME.swift]

### 🔴 Critical Issues
- [ ] C1: [Beschreibung] — Zeile XX — WCAG: [SC]
  Fix: [konkrete Code-Änderung]

### 🟡 High Issues
- [ ] H1: [Beschreibung] — Zeile XX
  Fix: [konkrete Code-Änderung]

### 🟢 Medium Issues
- [ ] M1: [Beschreibung] — Zeile XX

### ⚪ Low Issues
- [ ] L1: [Beschreibung] — Zeile XX
```
