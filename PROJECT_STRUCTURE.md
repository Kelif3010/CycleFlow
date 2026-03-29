# CycleFlow 2.0 — Projekt-Struktur & Datei-Inventar

> **Erstellt:** 2026-03-29
> **Zweck:** Phase 1 des vollständigen UI/UX Audits
> **Skills:** swiftui-wcag-accessibility-auditor, ios-accessibility, swiftui-layout-components, apple-hig-designer, mobile-ios-design, swiftui-liquid-glass, interface-design, swiftui-patterns

---

## Ordner-Struktur (App-Target)

| # | Ordner | Dateien | Beschreibung |
|---|--------|---------|--------------|
| 1 | `CycleFlow2.0/` (Root) | 2 | App-Einstiegspunkt + ContentView |
| 2 | `Models/` | 11 | SwiftData-Modelle & Draft-Structs |
| 3 | `Services/` | 12 | Business-Logic, HealthKit, Purchases |
| 4 | `Utilities/` | 6 | Design-System, AppIntents, WidgetData |
| 5 | `ViewModels/` | 8 | @Observable ViewModels (MVVM) |
| 6 | `Views/Components/` | 14 | Wiederverwendbare UI-Bausteine |
| 7 | `Views/Screens/` | 6 | Haupt-Screens (TabView-Destinations) |
| 8 | `Views/Sheets/` | 25 | Modale Sheets & Detail-Ansichten |
| 9 | `CycleFocusWidget/` | 2 | Widget-Erweiterung (separates Target) |
| 10 | `CycleFlow2.0Tests/` | 6 | Unit-Tests |
| 11 | `CycleFlow2.0UITests/` | 2 | UI-Tests |

**App-Target Gesamt: 84 Swift-Dateien**
**Inklusive Tests + Widget: 94 Swift-Dateien**

---

## Alle Swift-Dateien — App-Target (84)

### Root (2 Dateien)

| # | Datei | Zweck |
|---|-------|-------|
| 1 | `ContentView.swift` | Routing: Onboarding vs. Hauptapp vs. Bootstrap-Splash |
| 2 | `CycleFlow2_0App.swift` | App-Einstieg, SwiftData ModelContainer, Background-Tasks |

---

### Models/ (11 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 3 | `BodyMetric.swift` | SwiftData Model | Körpermaß-Einträge (Gewicht, HRV, Herzrate...) |
| 4 | `BodyMetricSource.swift` | Enum/Struct | Quelle der Körperdaten (HealthKit / manuell) |
| 5 | `CycleEntry.swift` | SwiftData Model | Tages-Einträge (Symptome, Stimmung, Energie) |
| 6 | `CycleEnums.swift` | Enums | CyclePhase, Symptom, MoodLevel etc. |
| 7 | `CycleRecord.swift` | SwiftData Model | Perioden-Datensatz (Start, Ende, Dauer) |
| 8 | `CycleSettings.swift` | SwiftData Model | User-Einstellungen, Onboarding-Status |
| 9 | `DailyHealthContext.swift` | Struct | Aggregierte Tages-Gesundheitsdaten |
| 10 | `DayDetailDraft.swift` | Struct | Temporäres Draft für DayDetailSheet |
| 11 | `PeriodLogDraft.swift` | Struct | Temporäres Draft für PeriodLogSheet |
| 12 | `WorkoutEntry+Display.swift` | Extension | Display-Hilfsfunktionen für WorkoutEntry |
| 13 | `WorkoutEntry.swift` | SwiftData Model | Workout-Einträge (Typ, Dauer, Intensität) |

---

### Services/ (12 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 14 | `AnalyticsService.swift` | Service | App-Event-Tracking |
| 15 | `BackgroundRefreshHandler.swift` | Service | Background App Refresh Handling |
| 16 | `BodyMetricAnalyzer.swift` | Service | Analyse & Aggregation von Körperdaten |
| 17 | `CloudKitSyncMonitor.swift` | Service | CloudKit-Sync-Status-Monitor |
| 18 | `ClueDataImporter.swift` | Service | Import von Clue-App-Daten |
| 19 | `CycleCalculator.swift` | Service | Zyklus-Berechnungen & Phasen-Logik |
| 20 | `DataExportService.swift` | Service | CSV/JSON Export |
| 21 | `HealthKitManager.swift` | Service | HealthKit-Integration (Lesen/Schreiben) |
| 22 | `NotificationManager.swift` | Service | Local Notifications |
| 23 | `PeriodTrackingReconciler.swift` | Service | Daten-Reconciliation (HealthKit ↔ SwiftData) |
| 24 | `PurchaseManager.swift` | Service | StoreKit 2, In-App Purchases |
| 25 | `SimulatorSeedDataInstaller.swift` | Service | Testdaten für Simulator |

---

### Utilities/ (6 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 26 | `AppDesign.swift` | Design-System | Design-Token-System (Spacing, Radius, Colors, Fonts) |
| 27 | `AppIntents.swift` | App Intents | Siri & Shortcuts Integration |
| 28 | `AppModelContainer.swift` | Utility | SwiftData ModelContainer Konfiguration |
| 29 | `CyclePhase+Visuals.swift` | Extension | Visuelle Attribute je Zyklus-Phase (Farben, Icons) |
| 30 | `PredictionDebug.swift` | Debug | Debug-Logging & Performance-Messung |
| 31 | `WidgetDataManager.swift` | Utility | App Group / Widget-Datenaustausch |

---

### ViewModels/ (8 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 32 | `AppViewModel.swift` | @Observable ViewModel | Tab-Navigation, globale App-State |
| 33 | `BodyWeightLogViewModel.swift` | @Observable ViewModel | Gewicht-Logging State |
| 34 | `CalendarViewModel.swift` | @Observable ViewModel | Kalender-Ansicht State |
| 35 | `InsightsViewModel.swift` | @Observable ViewModel | Insights/Analytics State |
| 36 | `MorningCheckinViewModel.swift` | @Observable ViewModel | Morgen-Check-In Flow State |
| 37 | `OnboardingViewModel.swift` | @Observable ViewModel | Onboarding-Flow State |
| 38 | `TodayViewModel.swift` | @Observable ViewModel | Today-Screen State |
| 39 | `WorkoutLogViewModel.swift` | @Observable ViewModel | Workout-Logging State |

---

### Views/Components/ (14 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 40 | `AnimatedPhaseBackground.swift` | View/Component | Animierter Hintergrund je Zyklusphase |
| 41 | `BodyWeightContextCard.swift` | View/Component | Gewichtskarte mit Kontext |
| 42 | `CalendarDayCell.swift` | View/Component | Kalender-Tageszelle |
| 43 | `CycleTimelineView.swift` | View/Component | Zyklus-Zeitachsen-Visualisierung |
| 44 | `GlassModifier.swift` | ViewModifier | Glass-Effekt-Modifier (Custom) |
| 45 | `MetricBar.swift` | View/Component | Fortschrittsbalken für Metriken |
| 46 | `NutritionTipCard.swift` | View/Component | Ernährungs-Tipp-Karte |
| 47 | `PhaseBadge.swift` | View/Component | Phasen-Badge-Pill |
| 48 | `PhaseHeroCard.swift` | View/Component | Hero-Karte für aktuelle Phase |
| 49 | `SheetComponents.swift` | View/Component | Wiederverwendbare Sheet-UI-Elemente |
| 50 | `TodayDecisionCard.swift` | View/Component | Entscheidungs-Karte für Today-Screen |
| 51 | `TodayHeroView.swift` | View/Component | Hero-Sektion des Today-Screens |
| 52 | `TodayRecommendationCarousel.swift` | View/Component | Empfehlungs-Karussell |
| 53 | `WorkoutHeatmapView.swift` | View/Component | Workout-Heatmap-Visualisierung |

---

### Views/Screens/ (6 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 54 | `CycleFlowRootView.swift` | Screen (Root) | TabView-Container, QuickAdd-Routing |
| 55 | `TodayScreen.swift` | Screen (Tab 1) | Haupt-Today-Ansicht mit Hero + Cards |
| 56 | `CalendarScreen.swift` | Screen (Tab 2) | Kalender-Übersicht |
| 57 | `InsightsScreen.swift` | Screen (Tab 3) | Analytics & Insights |
| 58 | `OnboardingView.swift` | Screen (Onboarding) | Mehrstufiger Onboarding-Flow |
| 59 | `SettingsScreen.swift` | Screen (Sheet) | Einstellungen |

---

### Views/Sheets/ (25 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 60 | `MorningCheckinSheet.swift` | Sheet | Morgen-Check-In (Stimmung, Energie, Symptome) |
| 61 | `PeriodLogSheet.swift` | Sheet | Perioden-Eintrag erfassen |
| 62 | `WorkoutLogSheet.swift` | Sheet | Workout erfassen |
| 63 | `DayDetailSheet.swift` | Sheet | Tagesdetails anzeigen/bearbeiten |
| 64 | `DaySummarySheet.swift` | Sheet | Tages-Zusammenfassung |
| 65 | `PaywallSheet.swift` | Sheet | Premium-Paywall |
| 66 | `BodyWeightLogSheet.swift` | Sheet | Gewicht erfassen |
| 67 | `DataTransparencySheet.swift` | Sheet | Datentransparenz-Info |
| 68 | `ClueImportPreviewSheet.swift` | Sheet | Clue-Import-Vorschau |
| 69 | `HealthImportPreviewSheet.swift` | Sheet | HealthKit-Import-Vorschau |
| 70 | `HealthPermissionPrimerSheet.swift` | Sheet | HealthKit-Berechtigungs-Erklärung |
| 71 | `PhaseInsightDetailSheet.swift` | Sheet (Insights) | Phasen-Detail-Einblick |
| 72 | `PhasePreviewSheet.swift` | Sheet (Insights) | Phasen-Vorschau |
| 73 | `GewichtTrendSheet.swift` | Sheet (Insights) | Gewichts-Trend-Analyse |
| 74 | `HRVTrendSheet.swift` | Sheet (Insights) | HRV-Trend-Analyse |
| 75 | `ZykluslängenTrendSheet.swift` | Sheet (Insights) | Zykluslängen-Trend |
| 76 | `StimmungsverlaufSheet.swift` | Sheet (Insights) | Stimmungs-Verlauf |
| 77 | `MusterDetailSheet.swift` | Sheet (Insights) | Muster-Detail-Analyse |
| 78 | `RegenMusterSheet.swift` | Sheet (Insights) | Regenerations-Muster |
| 79 | `PRAnalyseSheet.swift` | Sheet (Insights) | Personal-Record-Analyse |
| 80 | `PerformanceProfilSheet.swift` | Sheet (Insights) | Performance-Profil |
| 81 | `TrainingPlanSheet.swift` | Sheet (Insights) | Trainingsplan-Ansicht |
| 82 | `WorkoutHistorySheet.swift` | Sheet (Workout) | Workout-Verlauf |
| 83 | `WorkoutCompletionSheet.swift` | Sheet (Workout) | Workout-Abschluss |
| 84 | `TodayRecommendationDetailSheets.swift` | Sheet | Empfehlungs-Detail (Today) |

---

### Widget-Target: CycleFocusWidget/ (2 Dateien)

| # | Datei | Typ | Beschreibung |
|---|-------|-----|--------------|
| 85 | `CycleFocusWidget.swift` | Widget | WidgetKit-Widget-View |
| 86 | `CycleFocusWidgetBundle.swift` | Widget | Widget-Bundle-Einstieg |

---

### Tests (8 Dateien — kein UI-Audit-Scope)

| # | Datei |
|---|-------|
| 87 | `CycleFlow2.0Tests/AppIntentsTests.swift` |
| 88 | `CycleFlow2.0Tests/CycleFlow2_0Tests.swift` |
| 89 | `CycleFlow2.0Tests/CyclePredictionAuditTests.swift` |
| 90 | `CycleFlow2.0Tests/DataExportServiceTests.swift` |
| 91 | `CycleFlow2.0Tests/PersonalInsightsTests.swift` |
| 92 | `CycleFlow2.0Tests/SheetActionFlowTests.swift` |
| 93 | `CycleFlow2.0UITests/CycleFlow2_0UITests.swift` |
| 94 | `CycleFlow2.0UITests/CycleFlow2_0UITestsLaunchTests.swift` |

---

## Design-System Überblick (aus AppDesign.swift)

```
AppDesign.Spacing
  .screenPadding  = 20pt
  .sectionSpacing = 24pt
  .elementSpacing = 12pt
  .cardPadding    = 18pt

AppDesign.Radius
  .hero    = 36pt  (Hintergründe, Full-Width)
  .card    = 24pt  (Karten, Sheets)
  .element = 12pt  (Pills, Badges, kleine Elemente)
  .button  = 24pt  (Buttons, abgeleitet von .card)
```

---

## Navigation-Architektur

```
CycleFlow2_0App
  └── ContentView
        ├── BootstrapSplashView  (wenn kein Settings)
        ├── OnboardingView       (wenn !onboardingCompleted)
        └── CycleFlowRootView    (Hauptapp)
              ├── AnimatedPhaseBackground (ZStack)
              └── TabView
                    ├── Tab 1: TodayScreen
                    │     ├── TodayHeroView
                    │     ├── TodayRecommendationCarousel
                    │     ├── TodayDecisionCard
                    │     ├── NutritionTipCard
                    │     └── [Sheets: MorningCheckin, PeriodLog, DayDetail...]
                    ├── Tab 2: CalendarScreen
                    │     ├── CalendarDayCell
                    │     ├── CycleTimelineView
                    │     └── [Sheets: DayDetail, DaySummary...]
                    ├── Tab 3: QuickAdd (Color.clear → QuickAdd-Sheet)
                    ├── Tab 4: InsightsScreen
                    │     ├── WorkoutHeatmapView
                    │     ├── MetricBar
                    │     └── [Sheets: PhaseInsight, GewichtTrend, HRV...]
                    └── [Sheet: SettingsScreen]
```
