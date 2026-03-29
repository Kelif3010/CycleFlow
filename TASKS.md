# CycleFlow 2.0 — UI/UX Audit Tasks

> **Projekt:** CycleFlow 2.0
> **Audit-Typ:** Vollständiges UI/UX Audit
> **Gestartet:** 2026-03-29
> **Skills:** swiftui-wcag-accessibility-auditor · ios-accessibility · swiftui-layout-components · apple-hig-designer · mobile-ios-design · swiftui-liquid-glass · interface-design · swiftui-patterns

---

## Phase 1: Inventar ✅

- [x] Projekt-Ordnerstruktur erfasst (11 Ordner)
- [x] 84 Swift-Dateien (App-Target) katalogisiert
- [x] 94 Swift-Dateien total (inkl. Tests + Widget) dokumentiert
- [x] View-Hierarchie dokumentiert (48 UI-Dateien)
- [x] Design-System (AppDesign.swift) analysiert
- [x] Navigation-Architektur kartiert
- [x] Audit-Reihenfolge nach Priorität definiert
- [x] AUDIT_CHECKLIST_TEMPLATE.md erstellt
- [x] AUDIT_PROGRESS.md erstellt

---

## Phase 2: Detailliertes Audit (48 View-Dateien)

### Runde 1: Design-System Fundament (4 Dateien) 🎯 ZUERST
*Fehler hier verbreiten sich in alle Views*

- [ ] `GlassModifier.swift` — ViewModifier-Fundament für alle Glassflächen
- [ ] `SheetComponents.swift` — Basis-Elemente aller 25 Sheets
- [ ] `AppDesign.swift` — Design-Token-System (Spacing, Radius, Colors)
- [ ] `CyclePhase+Visuals.swift` — Phasen-Farben & Icons (überall genutzt)

### Runde 2: Kritische Screens (7 Dateien)
*Screens die User täglich sehen — höchster User-Impact*

- [ ] `ContentView.swift` — App-Routing, Bootstrap-Splash
- [ ] `CycleFlowRootView.swift` — TabView-Root, QuickAdd-Routing
- [ ] `TodayScreen.swift` — Haupt-Screen (täglich geöffnet)
- [ ] `CalendarScreen.swift` — Zweithäufigst genutzt
- [ ] `InsightsScreen.swift` — Premium-Feature
- [ ] `OnboardingView.swift` — Erster Eindruck
- [ ] `SettingsScreen.swift` — Wichtig für Retention

### Runde 3: Kritische Components (8 Dateien)
*Hoch-Frequenz-Components die in allen Screens vorkommen*

- [ ] `AnimatedPhaseBackground.swift` — Läuft permanent, Reduce Motion!
- [ ] `TodayHeroView.swift` — Erster Blick auf Today-Screen
- [ ] `TodayRecommendationCarousel.swift` — Horizontales Scroll
- [ ] `CalendarDayCell.swift` — 28–35× pro Kalender-Ansicht
- [ ] `CycleTimelineView.swift` — Komplexe Visualisierung
- [ ] `PhaseBadge.swift` — In allen Screens + Sheets
- [ ] `MetricBar.swift` — Insights + mehrere Sheets
- [ ] `WorkoutHeatmapView.swift` — Komplexe Custom-View

### Runde 4: Primäre Flow Sheets (6 Dateien)
*Täglich genutzte Sheets — hoher User-Impact*

- [ ] `MorningCheckinSheet.swift` — Täglich, zentraler Flow
- [ ] `PeriodLogSheet.swift` — Kern-Feature
- [ ] `WorkoutLogSheet.swift` — Kern-Feature
- [ ] `DayDetailSheet.swift` — Via Calendar (häufig)
- [ ] `PaywallSheet.swift` — Conversion-kritisch
- [ ] `HealthPermissionPrimerSheet.swift` — Onboarding-kritisch

### Runde 5: Secondary Components (6 Dateien)

- [ ] `PhaseHeroCard.swift`
- [ ] `TodayDecisionCard.swift`
- [ ] `NutritionTipCard.swift`
- [ ] `BodyWeightContextCard.swift`
- [ ] `DaySummarySheet.swift`
- [ ] `BodyWeightLogSheet.swift`

### Runde 6: Insights-Detail Sheets — Teil 1 (6 Dateien)

- [ ] `PhaseInsightDetailSheet.swift`
- [ ] `PhasePreviewSheet.swift`
- [ ] `GewichtTrendSheet.swift`
- [ ] `HRVTrendSheet.swift`
- [ ] `ZykluslängenTrendSheet.swift`
- [ ] `WorkoutHistorySheet.swift`

### Runde 7: Insights-Detail Sheets — Teil 2 (6 Dateien)

- [ ] `StimmungsverlaufSheet.swift`
- [ ] `MusterDetailSheet.swift`
- [ ] `RegenMusterSheet.swift`
- [ ] `PRAnalyseSheet.swift`
- [ ] `PerformanceProfilSheet.swift`
- [ ] `TrainingPlanSheet.swift`

### Runde 8: Supplementary Sheets (5 Dateien)

- [ ] `WorkoutCompletionSheet.swift`
- [ ] `TodayRecommendationDetailSheets.swift`
- [ ] `DataTransparencySheet.swift`
- [ ] `ClueImportPreviewSheet.swift`
- [ ] `HealthImportPreviewSheet.swift`

---

## Phase 3: Konsolidierung

- [ ] Alle Issues aus AUDIT_PROGRESS.md gesammelt
- [ ] Issues nach Priorität sortiert (Critical → Low)
- [ ] Top 10 Critical Issues identifiziert
- [ ] Duplicate-Issues zusammengefasst
- [ ] Fix-Plan nach Aufwand/Impact priorisiert
- [ ] AUDIT_RESULTS.md erstellt

---

## Phase 4: Fixes

> *Wird nach Phase 3 Konsolidierung befüllt*

### 🔴 Critical Fixes
- [ ] C1: [Beschreibung] — [Datei:Zeile]
- [ ] C2: [Beschreibung] — [Datei:Zeile]
- [ ] C3: [Beschreibung] — [Datei:Zeile]
- [ ] C4: [Beschreibung] — [Datei:Zeile]
- [ ] C5: [Beschreibung] — [Datei:Zeile]

### 🟡 High Fixes
- [ ] H1: [Beschreibung] — [Datei:Zeile]
- [ ] H2: [Beschreibung] — [Datei:Zeile]
- [ ] H3: [Beschreibung] — [Datei:Zeile]
- [ ] H4: [Beschreibung] — [Datei:Zeile]
- [ ] H5: [Beschreibung] — [Datei:Zeile]

### 🟢 Medium Fixes
*(nach Critical/High)*

---

## Statistik

| Phase | Status | Dateien | Issues |
|-------|--------|---------|--------|
| Phase 1: Inventar | ✅ Abgeschlossen | 94 katalogisiert | — |
| Phase 2: Audit | 🔄 Bereit | 0/48 geprüft | 0 |
| Phase 3: Konsolidierung | ⏳ Wartend | — | — |
| Phase 4: Fixes | ⏳ Wartend | — | — |

**Gesamt-Fortschritt:** 0% (Phase 2 noch nicht gestartet)
