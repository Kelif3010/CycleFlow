# CycleFlow 2.0 — View-Hierarchie

> **Erstellt:** 2026-03-29 | **Audit-Phase:** 1 — Inventar

---

## Screens (Hauptansichten) — 6 Dateien

| # | View-Name | Datei | Navigation-Level | Tab/Flow |
|---|-----------|-------|-----------------|----------|
| 1 | `ContentView` | ContentView.swift | Root (L0) | App-Einstieg, Routing |
| 2 | `CycleFlowRootView` | CycleFlowRootView.swift | Root (L0) | TabView-Container |
| 3 | `TodayScreen` | Views/Screens/TodayScreen.swift | Tab (L1) | Tab 1 — Today |
| 4 | `CalendarScreen` | Views/Screens/CalendarScreen.swift | Tab (L1) | Tab 2 — Kalender |
| 5 | `InsightsScreen` | Views/Screens/InsightsScreen.swift | Tab (L1) | Tab 4 — Insights |
| 6 | `OnboardingView` | Views/Screens/OnboardingView.swift | Modal (L0) | Onboarding-Flow |
| 7 | `SettingsScreen` | Views/Screens/SettingsScreen.swift | Sheet (L2) | Via Settings-Button |

---

## Components (Wiederverwendbare UI) — 14 Dateien

| # | View-Name | Datei | Verwendet in | Priorität |
|---|-----------|-------|-------------|-----------|
| 1 | `AnimatedPhaseBackground` | Components/AnimatedPhaseBackground.swift | CycleFlowRootView | 🔴 Kritisch — jede Ansicht |
| 2 | `TodayHeroView` | Components/TodayHeroView.swift | TodayScreen | 🔴 Kritisch — erster Eindruck |
| 3 | `TodayRecommendationCarousel` | Components/TodayRecommendationCarousel.swift | TodayScreen | 🔴 Kritisch |
| 4 | `CalendarDayCell` | Components/CalendarDayCell.swift | CalendarScreen | 🔴 Kritisch — 28–35× pro Ansicht |
| 5 | `PhaseHeroCard` | Components/PhaseHeroCard.swift | TodayScreen, InsightsScreen | 🟡 Hoch |
| 6 | `TodayDecisionCard` | Components/TodayDecisionCard.swift | TodayScreen | 🟡 Hoch |
| 7 | `CycleTimelineView` | Components/CycleTimelineView.swift | CalendarScreen | 🟡 Hoch |
| 8 | `WorkoutHeatmapView` | Components/WorkoutHeatmapView.swift | InsightsScreen | 🟡 Hoch |
| 9 | `MetricBar` | Components/MetricBar.swift | InsightsScreen, Sheets | 🟡 Hoch |
| 10 | `PhaseBadge` | Components/PhaseBadge.swift | Multiple Screens+Sheets | 🟢 Mittel |
| 11 | `NutritionTipCard` | Components/NutritionTipCard.swift | TodayScreen | 🟢 Mittel |
| 12 | `BodyWeightContextCard` | Components/BodyWeightContextCard.swift | TodayScreen/Sheets | 🟢 Mittel |
| 13 | `SheetComponents` | Components/SheetComponents.swift | Alle Sheets | 🟡 Hoch — Sheet-Fundament |
| 14 | `GlassModifier` | Components/GlassModifier.swift | Diverse Views | 🟡 Hoch — Design-System |

---

## ViewModifiers — 1 Datei (+ CyclePhase+Visuals)

| # | Name | Datei | Beschreibung |
|---|------|-------|--------------|
| 1 | `GlassModifier` (ViewModifier) | Components/GlassModifier.swift | Custom Glass-Effekt-Modifier |
| 2 | `CyclePhase+Visuals` (Extension) | Utilities/CyclePhase+Visuals.swift | Phase-spezifische Farben, Icons, Texte |

---

## Sheets — 25 Dateien

### Primäre User-Flow Sheets (täglich genutzt)

| # | View-Name | Datei | Trigger | Priorität |
|---|-----------|-------|---------|-----------|
| 1 | `MorningCheckinSheet` | Sheets/MorningCheckinSheet.swift | TodayScreen-Button | 🔴 Kritisch |
| 2 | `PeriodLogSheet` | Sheets/PeriodLogSheet.swift | QuickAdd / Today | 🔴 Kritisch |
| 3 | `WorkoutLogSheet` | Sheets/WorkoutLogSheet.swift | QuickAdd / Today | 🔴 Kritisch |
| 4 | `DayDetailSheet` | Sheets/DayDetailSheet.swift | CalendarDayCell Tap | 🔴 Kritisch |
| 5 | `DaySummarySheet` | Sheets/DaySummarySheet.swift | Calendar | 🟡 Hoch |
| 6 | `BodyWeightLogSheet` | Sheets/BodyWeightLogSheet.swift | QuickAdd / Insights | 🟡 Hoch |

### Monetarisierung & Onboarding

| # | View-Name | Datei | Priorität |
|---|-----------|-------|-----------|
| 7 | `PaywallSheet` | Sheets/PaywallSheet.swift | 🔴 Kritisch — Conversion |
| 8 | `HealthPermissionPrimerSheet` | Sheets/HealthPermissionPrimerSheet.swift | 🔴 Kritisch — Erstzugang |
| 9 | `DataTransparencySheet` | Sheets/DataTransparencySheet.swift | 🟡 Hoch |
| 10 | `ClueImportPreviewSheet` | Sheets/ClueImportPreviewSheet.swift | 🟢 Mittel |
| 11 | `HealthImportPreviewSheet` | Sheets/HealthImportPreviewSheet.swift | 🟢 Mittel |

### Insights-Detail Sheets (Premium)

| # | View-Name | Datei | Priorität |
|---|-----------|-------|-----------|
| 12 | `PhaseInsightDetailSheet` | Sheets/PhaseInsightDetailSheet.swift | 🟡 Hoch |
| 13 | `PhasePreviewSheet` | Sheets/PhasePreviewSheet.swift | 🟡 Hoch |
| 14 | `GewichtTrendSheet` | Sheets/GewichtTrendSheet.swift | 🟡 Hoch |
| 15 | `HRVTrendSheet` | Sheets/HRVTrendSheet.swift | 🟡 Hoch |
| 16 | `ZykluslängenTrendSheet` | Sheets/ZykluslängenTrendSheet.swift | 🟡 Hoch |
| 17 | `StimmungsverlaufSheet` | Sheets/StimmungsverlaufSheet.swift | 🟢 Mittel |
| 18 | `MusterDetailSheet` | Sheets/MusterDetailSheet.swift | 🟢 Mittel |
| 19 | `RegenMusterSheet` | Sheets/RegenMusterSheet.swift | 🟢 Mittel |
| 20 | `PRAnalyseSheet` | Sheets/PRAnalyseSheet.swift | 🟢 Mittel |
| 21 | `PerformanceProfilSheet` | Sheets/PerformanceProfilSheet.swift | 🟢 Mittel |
| 22 | `TrainingPlanSheet` | Sheets/TrainingPlanSheet.swift | 🟢 Mittel |

### Workout Sheets

| # | View-Name | Datei | Priorität |
|---|-----------|-------|-----------|
| 23 | `WorkoutHistorySheet` | Sheets/WorkoutHistorySheet.swift | 🟡 Hoch |
| 24 | `WorkoutCompletionSheet` | Sheets/WorkoutCompletionSheet.swift | 🟡 Hoch |
| 25 | `TodayRecommendationDetailSheets` | Sheets/TodayRecommendationDetailSheets.swift | 🟡 Hoch |

---

## View-Typ Klassifikation (Gesamt)

| Typ | Anzahl | Dateien |
|-----|--------|---------|
| Screens (Hauptansichten) | 7 | ContentView + 6 Screens |
| Components (Wiederverwendbar) | 14 | Views/Components/ |
| Sheets (Modale) | 25 | Views/Sheets/ |
| ViewModifiers / Extensions | 2 | GlassModifier, CyclePhase+Visuals |
| **UI-Dateien gesamt** | **48** | |

---

## Abhängigkeits-Graph (kritische Pfade)

```
GlassModifier ──────────────────────→ alle Screens & Sheets
CyclePhase+Visuals ─────────────────→ alle Screens & Sheets
SheetComponents ────────────────────→ alle 25 Sheets
AnimatedPhaseBackground ────────────→ CycleFlowRootView (Root)
TodayHeroView ──────────────────────→ TodayScreen
CalendarDayCell (×28-35) ───────────→ CalendarScreen
MetricBar ──────────────────────────→ InsightsScreen + mehrere Sheets
PhaseBadge ─────────────────────────→ Today + Calendar + Insights + Sheets
```

**Konsequenz für Audit-Reihenfolge:**
Fundament-Komponenten (GlassModifier, SheetComponents, PhaseBadge) werden **vor** den Screens auditiert, da Fehler dort sich viral verbreiten.
