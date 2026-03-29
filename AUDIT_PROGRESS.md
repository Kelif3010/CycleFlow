# Audit Progress Tracker

> **Projekt:** CycleFlow 2.0 — Vollständiges UI/UX Audit
> **Gestartet:** 2026-03-29
> **Fortschritt:** Phase 1 ✅ | Phase 2 laufend 🔄 (Runde 1-6 abgeschlossen)

---

## Status: Runde 1-6 ✅ — Runde 7 als nächstes 🔄

**Fortschritt:** 35/48 View-Dateien analysiert (73%)
**Gesamt Issues:** 150 gefunden

---

## Ordner-Status

### Runde 1: Design-System Fundament (4 Dateien) — 4/4 ✅

- [x] `GlassModifier.swift` — ✅ Score 9.5/10 · 1 Issue (Low)
- [x] `SheetComponents.swift` — ✅ Score 6.5/10 · 9 Issues (3 Critical!)
- [x] `AppDesign.swift` — ✅ Score 9/10 · 1 Issue (Medium)
- [x] `CyclePhase+Visuals.swift` — ✅ Score 7.5/10 · 3 Issues (2 High)

### Runde 2: Screens (7 Dateien) — 7/7 ✅

- [x] `ContentView.swift` — ✅ Score 9/10 · 0 Issues
- [x] `CycleFlowRootView.swift` — ✅ Score 8.5/10 · 1 Issue (Low)
- [x] `TodayScreen.swift` — ✅ Score 7.5/10 · 5 Issues (1 High)
- [x] `CalendarScreen.swift` — ✅ Score 6/10 · 11 Issues (2 Critical!)
- [x] `InsightsScreen.swift` — ✅ Score 5.5/10 · 10 Issues (3 Critical!)
- [x] `OnboardingView.swift` — ✅ Score 7/10 · 7 Issues (4 High)
- [x] `SettingsScreen.swift` — ✅ Score 8.5/10 · 2 Issues (Medium)

### Runde 3: Kritische Components (8 Dateien) — 8/8 ✅

- [x] `AnimatedPhaseBackground.swift` — ✅ Score 10/10 · 0 Issues 🏆
- [x] `TodayHeroView.swift` — ✅ Score 5/10 · 8 Issues (1 Critical!)
- [x] `TodayRecommendationCarousel.swift` — ✅ Score 8.5/10 · 2 Issues (Medium)
- [x] `CalendarDayCell.swift` — ✅ Score 7.5/10 · 4 Issues (Medium)
- [x] `CycleTimelineView.swift` — ✅ Score 6/10 · 7 Issues (1 Critical!)
- [x] `PhaseBadge.swift` — ✅ Score 9.5/10 · 0 Issues 🏆
- [x] `MetricBar.swift` — ✅ Score 7/10 · 3 Issues (High)
- [x] `WorkoutHeatmapView.swift` — ✅ Score 5.5/10 · 9 Issues (2 Critical!)

### Runde 4: Primäre Sheets (6 Dateien) — 6/6 ✅

- [x] `MorningCheckinSheet.swift` — ✅ Score 7.5/10 · 3 Issues (High)
- [x] `PeriodLogSheet.swift` — ✅ Score 8.5/10 · 4 Issues (2 High)
- [x] `WorkoutLogSheet.swift` — ✅ Score 7.5/10 · 6 Issues (4 High)
- [x] `DayDetailSheet.swift` — ✅ Score 8.5/10 · 4 Issues (Medium)
- [x] `PaywallSheet.swift` — ✅ Score 7.5/10 · 3 Issues (High)
- [x] `HealthPermissionPrimerSheet.swift` — ✅ Score 8/10 · 4 Issues (1 High)

### Runde 5: Secondary Components (6 Dateien) — 6/6 ✅

- [x] `PhaseHeroCard.swift` — ✅ Score 8.5/10 · 3 Issues (1 High)
- [x] `TodayDecisionCard.swift` — ✅ Score 8.5/10 · 3 Issues (1 High)
- [x] `NutritionTipCard.swift` — ✅ Score 9.5/10 · 1 Issue (Low) 🏆
- [x] `BodyWeightContextCard.swift` — ✅ Score 9/10 · 1 Issue (High)
- [x] `DaySummarySheet.swift` — ✅ Score 7.5/10 · 7 Issues (2 High)
- [x] `BodyWeightLogSheet.swift` — ✅ Score 8.5/10 · 3 Issues (Medium)

### Runde 6: Insights Sheets Teil 1 (6 Dateien) — 6/6 ✅

- [x] `PhaseInsightDetailSheet.swift` — ✅ Score 3/10 · 12 Issues (2 Critical!)
- [x] `PhasePreviewSheet.swift` — ✅ Score 8.5/10 · 4 Issues (2 High)
- [x] `GewichtTrendSheet.swift` — ✅ Score 3/10 · 12 Issues (2 Critical!)
- [x] `HRVTrendSheet.swift` — ✅ Score 3.5/10 · 10 Issues (2 Critical!)
- [x] `ZykluslängenTrendSheet.swift` — ✅ Score 4/10 · 13 Issues (2 Critical!)
- [x] `WorkoutHistorySheet.swift` — ✅ Score 8.5/10 · 5 Issues (2 High)

### Runde 7: Insights Sheets Teil 2 (6 Dateien) — 0/6 ⏳

- [ ] `StimmungsverlaufSheet.swift` — Pending
- [ ] `MusterDetailSheet.swift` — Pending
- [ ] `RegenMusterSheet.swift` — Pending
- [ ] `PRAnalyseSheet.swift` — Pending
- [ ] `PerformanceProfilSheet.swift` — Pending
- [ ] `TrainingPlanSheet.swift` — Pending

### Runde 8: Supplementary Sheets (5 Dateien) — 0/5 ⏳

- [ ] `WorkoutCompletionSheet.swift` — Pending
- [ ] `TodayRecommendationDetailSheets.swift` — Pending
- [ ] `DataTransparencySheet.swift` — Pending
- [ ] `ClueImportPreviewSheet.swift` — Pending
- [ ] `HealthImportPreviewSheet.swift` — Pending

---

## Gefundene Issues (Gesamt-Stand)

### 🔴 Critical: 20

| # | Datei | Zeile | Issue | WCAG SC |
|---|-------|-------|-------|---------|
| C1 | SheetComponents.swift | 80 | Close-Button kein accessibilityLabel (alle 25 Sheets!) | 4.1.2 (A) |
| C2 | SheetComponents.swift | 252-268 | Minus/Plus kein accessibilityLabel | 4.1.2 (A) |
| C3 | SheetComponents.swift | 262 | Slider kein accessibilityLabel/-Value | 1.3.1 (A) |
| C4 | TodayHeroView.swift | 61-67 | PhaseMesh: kein Reduce-Motion-Check | 2.3.3 |
| C5 | CalendarScreen.swift | 135-146 | DragGesture: VoiceOver-unzugänglich | 2.1.1 (A) |
| C6 | CalendarScreen.swift | 64-82 | Monat-Button: kein accessibilityLabel | 4.1.2 (A) |
| C7 | InsightsScreen.swift | 494 | 8pt Schrift — unter Minimum | 1.4.4 (AA) |
| C8 | InsightsScreen.swift | 463 | 9pt Schrift — unter Minimum | 1.4.4 (AA) |
| C9 | InsightsScreen.swift | 815 | 8pt Schrift in insightStatColumn | 1.4.4 (AA) |
| C10 | WorkoutHeatmapView.swift | 99 | 9pt Wochentag-Labels — unter Minimum | 1.4.4 (AA) |
| C11 | WorkoutHeatmapView.swift | 107-122 | Grid via onTapGesture: VoiceOver-unzugänglich | 2.1.1 (A) |
| C12 | CycleTimelineView.swift | 48-52 | Timeline via onTapGesture: VoiceOver-unzugänglich | 2.1.1 (A) |
| C13 | PhaseInsightDetailSheet.swift | 274,282,307,396,417,484,509,546 | 8-10pt Fonts — unter Minimum | 1.4.4 (AA) |
| C14 | PhaseInsightDetailSheet.swift | 71-183 | Massive hartkodierte Strings + dynamische Satzgenerierung | 3.1.1 (A) |
| C15 | GewichtTrendSheet.swift | 106,171,181,192,301 | 8-10pt Fonts — 8pt schwerster Verstoß | 1.4.4 (AA) |
| C16 | GewichtTrendSheet.swift | passim | Alle UI-Strings hartkodiert, kein String(localized:) | 3.1.1 (A) |
| C17 | HRVTrendSheet.swift | 185,193,201,216 | 8-10pt Fonts | 1.4.4 (AA) |
| C18 | HRVTrendSheet.swift | passim | Alle UI-Strings hartkodiert | 3.1.1 (A) |
| C19 | ZykluslängenTrendSheet.swift | 209,244,271,291,398,399 | 9-10pt Fonts | 1.4.4 (AA) |
| C20 | ZykluslängenTrendSheet.swift | 36-44,passim | regularityLabel + alle Strings hartkodiert | 3.1.1 (A) |

### 🟡 High: 61

*(Vollständige Liste in AUDIT_RESULTS.md — H1 bis H61)*

### 🟢 Medium: 39

*(Vollständige Liste in AUDIT_RESULTS.md — M1 bis M39)*

### ⚪ Low: 21

*(Vollständige Liste in AUDIT_RESULTS.md — L1 bis L21)*

**Total:** 150 Issues (nach Runde 6) | 35 Dateien analysiert

---

## Audit-Metriken (live)

| Metrik | Wert |
|--------|------|
| Dateien total | 48 View-Dateien |
| Analysiert | 35 |
| Ausstehend | 13 |
| Critical Issues | 20 |
| High Issues | 61 |
| Medium Issues | 39 |
| Low Issues | 21 |
| Gesamt Issues | 150 |

---

## Letzte Aktivität

```
2026-03-29 — Runde 1-6 abgeschlossen
  ✅ Runde 1 (4 Dateien): GlassModifier, SheetComponents, AppDesign, CyclePhase+Visuals
  ✅ Runde 2 (7 Dateien): Alle Screens
  ✅ Runde 3 (8 Dateien): Alle Components
  ✅ Runde 4 (6 Dateien): Alle primären Sheets
  ✅ Runde 5 (6 Dateien): Secondary Components
  ✅ Runde 6 (6 Dateien): Insights Sheets Teil 1
  → Runde 7 als nächstes: Insights Sheets Teil 2
  → 20 Critical Issues identifiziert
  → Schlechteste Dateien: PhaseInsightDetailSheet (3/10), GewichtTrendSheet (3/10), HRVTrendSheet (3.5/10), ZykluslängenTrendSheet (4/10)
  → Haupt-Pattern: Massiv hartkodierte Strings in allen Insight-Sheets + sub-11pt Fonts in Charts
```
