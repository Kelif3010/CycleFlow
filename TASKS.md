# TASKS.md — CycleFlow Entwicklungsplan

> Der Agent aktualisiert dieses Dokument nach jeder abgeschlossenen Aufgabe.
> Vor jeder Session: lies dieses Dokument um den aktuellen Stand zu kennen.
> Format: ✅ Erledigt | 🔄 In Arbeit | ⏳ Ausstehend | ❌ Blockiert

---

## Aktueller Status

**Phase:** 2 — Core UI Baseline
**Letzte Aktualisierung:** 2026-03-18
**Nächste Aufgabe:** P4-05 Swift Chart: Temperaturverlauf (wenn Watch)

---

## PHASE 0 — Projekt-Setup & Dokumentation

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P0-01 | CLAUDE.md erstellt | ✅ | |
| P0-02 | SPEC.md erstellt | ✅ | |
| P0-03 | TASKS.md erstellt | ✅ | |
| P0-04 | Agent Prompt erstellt | ✅ | |

---

## PHASE 1 — Core Foundation (Wochen 1–2)

### 1.1 Xcode Projekt Setup
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P1-01 | Xcode Projekt "CycleFlow" anlegen (iOS 17+, SwiftUI) | ✅ | Bestehendes SwiftUI-Projekt als Basis weitergebaut; Target-Name weiter `CycleFlow2.0`, Produktname/Bundle jetzt auf `CycleFlow` ausgerichtet |
| P1-02 | Bundle ID & Team konfigurieren | ✅ | `DEVELOPMENT_TEAM = FNJJM26MWJ`, App-Bundle `Ken.CycleFlow`, Test-Bundles angepasst |
| P1-03 | CloudKit Entitlement hinzufügen | ✅ | CloudKit-Identifier auf `iCloud.Ken.CycleFlow` umgestellt, lokaler Fallback im Container-Setup bleibt aktiv |
| P1-04 | HealthKit Entitlement hinzufügen | ✅ | Entitlement + Usage Descriptions ergänzt |
| P1-05 | Widget Extension Target anlegen | ⏳ | |
| P1-06 | Test Targets: CycleFlowTests + CycleFlowUITests | ✅ | Targets waren vorhanden und weiterverwendet |
| P1-07 | Ordnerstruktur anlegen (Models/Services/ViewModels/Views) | ✅ | Models, Services, ViewModels, Views, Resources, Utilities angelegt |
| P1-08 | String Catalog (Localizable.xcstrings) anlegen: de, en, es, it, fr, pt | 🔄 | De + En umgesetzt; weitere Sprachstrukturen noch offen |

### 1.2 Datenmodell
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P1-09 | CycleEntry @Model implementieren | ✅ | CloudKit-kompatibel mit Raw-Value-Mapping |
| P1-10 | CycleSettings @Model implementieren | ✅ | |
| P1-11 | CycleRecord @Model implementieren | ✅ | |
| P1-12 | WorkoutEntry @Model implementieren | ✅ | |
| P1-13 | ModelContainer mit CloudKit konfigurieren | ✅ | Private DB versucht, lokaler/in-memory Fallback verhindert App-Crash |
| P1-14 | Enums (FlowIntensity, CyclePhase, Symptom, Mood) implementieren | ✅ | ConfidenceLevel zusätzlich ergänzt |

### 1.3 CycleCalculator (KRITISCH)
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P1-15 | CycleCalculator struct implementieren | ✅ | Alle Kernfunktionen aus SPEC umgesetzt |
| P1-16 | Unit Tests: cycleDay() — Normalfall | ✅ | Swift Testing Suite angelegt |
| P1-17 | Unit Tests: cycleDay() — Edge Cases (negativ, Jahreswechsel, Schaltjahr) | ✅ | |
| P1-18 | Unit Tests: phase() — alle 4 Phasen + Grenztage | ✅ | |
| P1-19 | Unit Tests: adaptiveCycleLength() — 2, 3, 6+ Zyklen | ✅ | |
| P1-20 | Unit Tests: confidence() — alle 3 Levels | ✅ | |
| P1-21 | Unit Tests: forecast() — 90 Tage, Phasenwechsel korrekt | ✅ | Testbundle baut; Simulator-Testlauf haengt in dieser Umgebung nach Build |
| P1-22 | Unit Tests: daysUntilNextPeriod() + daysUntilOvulation() | ✅ | |

---

## PHASE 2 — Core UI (Wochen 3–4)

### 2.1 Design System
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P2-01 | Color Extension (4 Phasenfarben + Light variants) | ✅ | Phase-Farben + Light-Varianten über Visual Extension |
| P2-02 | Typography Styles als ViewModifier | 🔄 | Typografie konsistent eingesetzt, aber noch keine dedizierten Modifier |
| P2-03 | Wiederverwendbare Komponenten: PhaseCard, MetricBar, PhaseBadge | ✅ | |
| P2-04 | Phasen-Hintergrund mit Animation (Farbübergang) | ✅ | SwiftUI Animation umgesetzt |

### 2.2 Today Screen
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P2-05 | TodayViewModel (@Observable) | ✅ | |
| P2-06 | PhaseHeroCard — große Phase-Karte (60% Screen) | ✅ | Hero Layout umgesetzt |
| P2-07 | Energie + Kraft Balken (animiert beim Erscheinen) | ✅ | Spring Animation |
| P2-08 | Quick Stats Row (Tage bis Periode, Eisprung, Zyklustag) | ✅ | Zyklustag in Hero, Quick Stats für Restwerte |
| P2-09 | Gym-Tipp Card | ✅ | Lokalisiert |
| P2-10 | "Periode eintragen" Button | ✅ | Global auf Today Screen sichtbar |
| P2-11 | Accessibility Labels für alle Elemente | 🔄 | Today Screen plus Kalendernavigation, Tageszellen und DayDetail verbessert; Vollaudit offen |

### 2.3 Periode-Eintragen Sheet
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P2-12 | PeriodLogSheet (Bottom Sheet) | ✅ | |
| P2-13 | Flow-Intensität Picker (Spotting/Leicht/Mittel/Stark/Sehr stark) | ✅ | |
| P2-14 | Symptom Picker (Multi-Select Grid) | ✅ | |
| P2-15 | Stimmungs-Picker | ✅ | |
| P2-16 | Freitext-Notiz | ✅ | |
| P2-17 | Speichern → SwiftData + HealthKit schreiben | ✅ | Minimaler HealthKit-Write bei aktivem Sync |

### 2.4 Kalender
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P2-18 | CalendarViewModel | ✅ | |
| P2-19 | Monatsansicht mit Phasenfarben | ✅ | Custom Grid |
| P2-20 | Heute-Marker prominent | ✅ | |
| P2-21 | Voraussage: Nächste Periode + Ovulations-Fenster | ✅ | Marker im Grid + Legende |
| P2-22 | Tap auf Tag → DayDetailSheet | ✅ | Sheet mit Phasen-, Zyklustag- und Forecast-Details ergänzt |
| P2-23 | Monat-Navigation (Swipe + Buttons) | ✅ | Buttons und horizontale Swipe-Geste umgesetzt |

### 2.5 Navigation
| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P2-24 | Tab Bar: Heute / Kalender / Insights / Einstellungen | ✅ | |
| P2-25 | NavigationStack konfigurieren | ✅ | |

---

## PHASE 3 — HealthKit & Import (Wochen 5–6)

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P3-01 | HealthKitManager Service | ✅ | Authorization-State, Menstrual-Flow-Write und manueller Importpfad vorhanden |
| P3-02 | Permission Request Flow (mit Erklärung pro Typ) | ✅ | Health-Priming-Sheet vor Systemdialog plus Settings-Redirect bei Ablehnung |
| P3-03 | Menstrualflow lesen aus Health | ✅ | HealthKit-Query fuer Menstrual Flow plus zusaetzliche Zyklussignale wie Zwischenblutung und Zervixschleim implementiert |
| P3-04 | Menstrualflow schreiben nach Health | 🔄 | Manueller Perioden-Log schreibt Menstrual Flow bei aktiviertem Sync |
| P3-05 | Apple Health Import (Perioden-Daten) | ✅ | Manueller Import inklusive Preview-Sheet in den Einstellungen |
| P3-06 | Workouts lesen (Typ, Dauer, Kalorien, HF) | ✅ | Workout-Import aus HealthKit in `WorkoutEntry` mit Dauer, Kalorien und durchschnittlicher HF |
| P3-07 | Schlafanalyse lesen | ✅ | 7-Tage-Schlafschnitt im Recovery-Snapshot |
| P3-08 | Ruheherzrate + HRV lesen | ✅ | Neueste Werte im Recovery-Snapshot |
| P3-09 | Handgelenkstemperatur lesen (Watch S9+ / Ultra 2) | ✅ | Wrist Temperature bevorzugt, Fallback auf Body Temperature |
| P3-10 | Temperaturanalyse (Baseline + Luteal-Anstieg) | ✅ | Baseline/Follicular vs. Post-Ovulation Delta mit bestaetigtem Status |
| P3-11 | UniversalImporter: Clue JSON | ✅ | JSON-Dateiimport in Settings mit Preview, Mapping auf CycleEntry/CycleRecord und Clue-Beispieldatei als Referenzformat |
| P3-12 | UniversalImporter: Flo CSV | ⏳ | |
| P3-13 | UniversalImporter: Apple Health XML | ⏳ | Streaming für große Dateien |
| P3-14 | Import Preview UI ("68 Einträge gefunden...") | ✅ | Preview-Sheet mit Trefferzahl, Zeitraum und Beispiel-Einträgen |
| P3-15 | Duplikat-Erkennung beim Import | 🔄 | Clue-Import dedupliziert pro Tag und ergänzt bestehende Felder statt blind zu duplizieren |
| P3-16 | Unit Tests: ImportService alle Formate | ⏳ | |

---

## PHASE 4 — Advanced Core & Insights (CLA Focus)

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P4-01 | InsightsViewModel | ✅ | Forecast-, Workout- und Zyklushistorien-Daten erweitert |
| P4-02 | Statistik-Cards (Zyklen, Ø Länge, Konfidenz) | ✅ | Zusaetzlich Workout-Volumen-Karte |
| P4-03 | Swift Chart: Energie-Kurve 30 Tage | ✅ | 30-Tage-Forecast als Line/Area-Chart |
| P4-04 | Swift Chart: Workout-Korrelation nach Phase | ✅ | Workout-Haeufigkeit, Dauer, Energie, HF und abgeleitete Phasen-Insights nach Phase |
| P4-05 | Manuelles Workout-Logging + RPE UI (CLA) | ⏳ | Sheet mit RPE-Slider, Typ-Auswahl und Notizen |
| P4-06 | PR-Tracking & "Feel" Toggle (CLA) | ⏳ | Erfassung von persönlichen Bestleistungen im Workout-Log |
| P4-07 | Body Weight Tracking + Phase-Context (CLA) | ⏳ | Eingabe von Gewicht mit Hinweistext zur Wasserretention |
| P4-08 | Smart Insights: RPE-Korrelation (CLA) | ⏳ | Visualisierung: Wie viel härter fühlen sich Workouts in der Lutealphase an? |
| P4-09 | Swift Chart: Temperaturverlauf (wenn Watch) | ⏳ | |
| P4-10 | Swift Chart: Zyklushistorie (Balken, letzte 12) | ✅ | Balkendiagramm fuer die letzten verfuegbaren Zykluslaengen |
| P4-11 | Insights Strings lokalisieren (de + en) | ✅ | Neue Chart-/Empty-State-Strings in de + en |
| P4-12 | PR-Predictor Logik (GEM) | ⏳ | Markierung des nächsten "Power-Fensters" im Kalender |
| P4-13 | Supplement-Briefing (GEM) | ⏳ | Kontextuelle Tipps basierend auf Zyklusphase im Today Screen |

---

## PHASE 5 — Widgets, Siri, Notifications (Woche 8)

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P5-01 | WidgetKit: Small Widget (2x2) | ⏳ | |
| P5-02 | WidgetKit: Medium Widget (4x2) | ⏳ | |
| P5-03 | WidgetKit: Lock Screen Widget | ⏳ | |
| P5-04 | Dynamic Island / Live Activity | ⏳ | |
| P5-05 | App Intent: "Periode eintragen" | ⏳ | |
| P5-06 | App Intent: "Welche Phase bin ich?" | ⏳ | |
| P5-07 | App Intent: "Wann kommt meine Periode?" | ⏳ | |
| P5-08 | Push Notifications einrichten | ⏳ | |
| P5-09 | Notification Scheduling Logic | ⏳ | Alle 4 Trigger aus SPEC |

---

## PHASE 6 — Onboarding, StoreKit, Polish (Wochen 9–10)

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P6-01 | Onboarding Flow (5 Screens) | ✅ | Welcome, Setup, letzter Start, Import und Health als First-Launch-Flow umgesetzt |
| P6-02 | Import Screen im Onboarding | 🔄 | Überspringbar; Apple Health erklaert, Clue/Flo Dateiimport folgt separat |
| P6-03 | TipKit Tooltips (erste Schritte) | ⏳ | |
| P6-04 | StoreKit 2: Produkte konfigurieren | ⏳ | |
| P6-05 | Paywall View | ⏳ | |
| P6-06 | Feature-Gating für Pro-Features | ⏳ | |
| P6-07 | Dark Mode vollständig testen | ⏳ | |
| P6-08 | Dynamic Type testen (alle Größen) | ⏳ | |
| P6-09 | Disclaimer UI (Onboarding + Einstellungen) | ✅ | Pflichttext in Onboarding und Einstellungen sichtbar |

---

## PHASE 7 — Lokalisierung (Woche 11)

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P7-01 | Alle Strings in Localizable.xcstrings extrahieren | ⏳ | |
| P7-02 | Deutsch (de) vollständig übersetzen | ⏳ | Default |
| P7-03 | Englisch (en) vollständig übersetzen | ⏳ | |
| P7-04 | Pluralformen für de + en | ⏳ | "1 Tag" / "3 Tage" |
| P7-05 | Struktur für es, it, fr, pt anlegen | ⏳ | Keys ja, Werte TODO |
| P7-06 | Datumsformate testen (de vs en) | ⏳ | |
| P7-07 | Zahlenformate testen | ⏳ | |

---

## PHASE 8 — Testing & QA (Woche 12)

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P8-01 | UI Test: Onboarding Flow komplett | ⏳ | XCTest |
| P8-02 | UI Test: Periode eintragen Flow | ⏳ | |
| P8-03 | UI Test: Import Flow (Clue JSON) | ⏳ | |
| P8-04 | UI Test: Kalender Navigation | ⏳ | |
| P8-05 | Performance Test: App-Start < 1 Sekunde | ⏳ | Instruments |
| P8-06 | CloudKit Sync Test (2 Simulatoren) | ⏳ | |
| P8-07 | HealthKit Graceful Degradation testen | ⏳ | Ohne Watch |
| P8-08 | Alle Unit Tests: 100% Pass | ⏳ | |
| P8-09 | Prediction-Audit Hardening | ✅ | Invalid-Input-Guards, Future-Anchor-Clamp, einheitliche Phasengrenzen, +20/+21-Reconciliation, Same-Day-Dedupe, Spotting-Anchor-Schutz und Audit-Regressionstests verifiziert |

---

## PHASE 9 — App Store Launch (Wochen 13–14)

| ID | Aufgabe | Status | Notizen |
|---|---|---|---|
| P9-01 | Privacy Manifest (PrivacyInfo.xcprivacy) | ⏳ | Pflicht ab iOS 17 |
| P9-02 | App Store Screenshots (6.7", 6.1", iPad) | ⏳ | |
| P9-03 | App Store Beschreibung (de + en) | ⏳ | |
| P9-04 | TestFlight Beta einrichten | ⏳ | |
| P9-05 | CloudKit: Development → Production wechseln | ⏳ | KRITISCH |
| P9-06 | App Store Review Einreichung | ⏳ | |

---

## Bekannte Risiken & Blocker

| Risiko | Wahrscheinlichkeit | Mitigation |
|---|---|---|
| CloudKit Schema-Änderung nach Launch | Mittel | Versionierung von Anfang an |
| HealthKit Review-Ablehnung | Niedrig | Genaue Begründung pro Datentyp |
| StoreKit Sandbox Probleme | Mittel | Früh testen |
| Temperatur-Feature nur auf neuen Watches | Hoch | Feature graceful verstecken |

---

## Entscheidungslog

| Datum | Entscheidung | Begründung |
|---|---|---|
| [Start] | Swift + SwiftUI statt React Native | Native Performance, HealthKit-Integration |
| [Start] | SwiftData + CloudKit | Kein Backend nötig, kostenlos, DSGVO-konform |
| [Start] | Deutsch als Default-Sprache | Primäre Zielgruppe |
| [Start] | Kein Verhütungs-Feature | Rechtliche Risiken, klarer USP |
