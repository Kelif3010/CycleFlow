# Findings

## Initial Context
- Projektwurzel enthaelt `SPEC.md`, `TASKS.md`, `AGENT.md`, App-Target `CycleFlow2.0`, Tests und UI-Tests.
- Keine bestehenden Planungsdateien vorhanden; Kontext wird fuer diese Session neu aufgebaut.

## Product Picture
- `CycleFlow2.0` ist eine native SwiftUI-iOS-App fuer Zyklus-Tracking mit Trainings- und Recovery-Bezug.
- Kerndifferenzierung laut Doku und UI: starke Phasenvisualisierung, Prognosen, HealthKit-Import und sportbezogene Insights.
- Onboarding erhebt Zykluslaenge, Periodendauer, letzten Start und optionalen HealthKit-Sync.

## Architecture
- Technologiestack: SwiftUI, SwiftData, CloudKit, HealthKit, Swift Charts, Observation (`@Observable`), String Catalog.
- Struktur folgt grob MVVM mit `Models`, `Services`, `ViewModels`, `Views`, `Utilities`.
- Einstieg:
  - `CycleFlow2_0App` injiziert globalen `ModelContainer`.
  - `ContentView` entscheidet anhand `CycleSettings.onboardingCompleted` zwischen Onboarding und Haupt-App.
  - `CycleFlowRootView` baut `TabView` mit `Today`, `Calendar`, `Insights`, `Settings` und globalem Period-Logging-Sheet.

## Persistence And Sync
- `AppModelContainer` versucht zuerst SwiftData + private CloudKit DB (`iCloud.Ken.CycleFlow2`), faellt dann auf lokal und zuletzt in-memory zurueck.
- Modelle sind CloudKit-kompatibel mit Defaults/Optionals und Raw-String-Enums.
- Kernmodelle:
  - `CycleSettings`: Onboarding-Status, manueller/automatischer Berechnungsmodus, Today-Layout-Personalisierung, Sync-Flags.
  - `CycleEntry`: Tageslog mit Flow, Symptomen, Stimmung, Energie und Notizen.
  - `CycleRecord`: beobachtete Zyklen fuer adaptive Berechnung.
  - `WorkoutEntry`: importierte Workouts mit Zyklustag und Phase.

## Core Logic
- `CycleCalculator` ist die zentrale Pure-Swift-Logik fuer Zyklustag, Phase, Forecast, Konfidenz und adaptive Werte.
- Implementierung ist weiter als die SPEC:
  - manueller vs automatischer Modus
  - adaptive Periodendauer
  - gewichteter Durchschnitt bereits bei einer beobachteten Zykluslaenge
  - Seed-Records werden aus der Lernlogik herausgefiltert
- `TodayViewModel.save` schreibt `CycleEntry` und passt `CycleRecord`-Historie direkt beim Loggen an.

## Health And Import
- `HealthKitManager` deckt Berechtigungen, Menstrual-Flow-Writeback, Apple-Health-Importvorschau, Workout-Import und Recovery-Snapshot ab.
- Recovery-Daten umfassen Schlaf, Ruhepuls, HRV und Temperaturdelta.
- `ClueDataImporter` ist produktionsnah fuer JSON-Import mit Preview, Merge-Logik und Record-Erzeugung.
- Flo-CSV und Apple-Health-XML sind laut Doku geplant, im Code aber noch nicht vorhanden.

## UI State
- `TodayScreen` ist mittlerweile personalisierbar ueber sichtbare/reihenbare Sektionen wie Timeline, Phasen, Metriken und letzte Eintraege.
- `CalendarScreen` zeigt Phasenfarben, Prognosemarker, Swipe-Monatsnavigation und zusaetzliche Accessibility-Arbeit.
- `InsightsScreen` nutzt Swift Charts fuer Energiekurve, Workout-Korrelation und Zyklushistorie.
- `SettingsScreen` ist funktional sehr schwergewichtig und enthaelt Health, Berechnungsmodus, Today-Layout, Imports, Workout-Sync und Recovery.

## Testing State
- Unit-Tests konzentrieren sich fast ausschliesslich auf `CycleCalculator` und sind inhaltlich solide.
- UI-Tests sind aktuell nur das Xcode-Scaffold ohne echte Flows.
- Keine sichtbaren Tests fuer Import, HealthKit-Manager, ViewModels oder Screens.

## Project Drift And Risks
- Doku und Code sind nicht voll synchron:
  - `TASKS.md` nennt Bundle-ID `Ken.CycleFlow` und CloudKit `iCloud.Ken.CycleFlow`; im Projekt stehen `Ken.CycleFlow2` und `iCloud.Ken.CycleFlow2`.
  - `SPEC.md` bildet den Kern ab, aber nicht neuere Today-Layout- und Recovery-Funktionen.
- MVVM ist erkennbar, aber nicht durchgaengig streng; gerade `SettingsScreen` traegt viel Produktlogik.
- Widgets, App Intents, StoreKit, TipKit, Privacy Manifest und echte Notification-Logik fehlen im Code weiterhin.
- Lokalisierung ist praktisch auf `de` und `en` beschraenkt.

## GEM vs CLA Conclusion
- `CLA` ist fuer CycleFlow der staerkere Kern, weil das Konzept die zentrale Produktluecke schliesst: aus Zyklusphase werden konkrete Trainingsentscheidungen und persoenliche Leistungszusammenhaenge.
- `GEM` liefert das schaerfere Premium-Framing und gute spaetere Layer wie `Today Focus` bzw. einen vorsichtig formulierten `Readiness Score`.
- Kurzfristig sinnvoll:
  - manuelles Workout-Logging
  - RPE / subjektive Belastung
  - einfache phasenbezogene Trainingsempfehlung
  - spaeter PR-Korrelation und Widget
- Frueh nicht sinnvoll:
  - harter `PR-Predictor`
  - umfangreiche Makro-/Supplement-Logik
  - starre biologische Tagesversprechen
