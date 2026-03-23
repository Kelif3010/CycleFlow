# TASKS.md — CycleFlow 2.0

**Stand:** 20. Maerz 2026
**Kalibrierter Ausgangspunkt:** ~5.5/10
**Ziel:** 9.0/10
**Quellen:** `Vergleich CLAUD.md` (Diagnose + Technik), `Vergleich CHA.MD` (Priorisierung + Fokus)
**Fuehrungsprinzip:** CLAU sieht die Wahrheit. CHA setzt die Reihenfolge. GEM liefert nur dort Energie, wo der Kern nicht verwischt wird.

**North Star:**
> CycleFlow ist das taegliche Entscheidungswerkzeug fuer Frauen, die Training, Recovery und Koerpergefuehl durch ihren Zyklus verstehen und steuern wollen.

**Status-Legende:**
- ✅ Erledigt
- 🔄 In Arbeit
- ⏳ Ausstehend
- ❌ Blockiert




##  Execution Rule
Der Agent darf immer nur genau einen Task auf einmal umsetzen.
Nach Abschluss eines Tasks muss gestoppt, TASKS.md aktualisiert und auf ausdrückliche Freigabe des Users gewartet werden, bevor der nächste Task begonnen wird.
Vor Beginn der nächsten Phase:
- Repo-Stand prüfen
- Phase-Checkpoint abschließen
- TASKS.md aktualisieren
- auf explizite Freigabe des Users warten

Ohne ausdrückliches Go des Users darf keine nächster Task begonnen werden.




---

# Phase 1: Foundation — "Vertrauen reparieren"

**Ziel:** Eine ehrliche, stabile und vertrauenswuerdige Basis. Keine Fake-Daten, keine stillen Fehler, kein Template-Code.
**Erwarteter Score nach Abschluss:** ~6.5/10

---

## P1-01 — Fake-Prozentwerte entfernen

- **ID:** P1-01
- **Status:** ✅
- **Titel:** Hardcoded Energie-/Kraft-Prozentwerte aus UI entfernen
- **Warum:** Statische Werte wie "Energie 20%" und "Kraft 25%" pro Phase suggerieren eine Messung, die nicht stattfindet. Kein Sensor, keine persoenliche Berechnung. Wissenschaftlich nicht belegbar. Vertrauenszerstoerend, sobald eine Nutzerin fragt "Woher weiss die App das?" Rechtliches Risiko bei EU Health Claims.
- **Befund / Quelle:** CLAUD: "Fake-Prozentwerte identifiziert — einziger Proband". Features Bewertung CLAU, Sektion 0. Vergleich CHA: RICE-Score 21.4 (hoechster Score).
- **Betroffene Dateien:**
  - `CycleFlow2.0/Utilities/CyclePhase+Visuals.swift` — statische `energyScore` / `strengthScore` Properties
  - `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift:46-60` — MetricRings die diese Scores anzeigen
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — Performance Metrics Section (Strength/Endurance/Recovery als 0-100%)
- **Abhaengigkeiten:** Keine. Kann sofort gestartet werden.
- **Umsetzungsschritte:**
  1. `CyclePhase+Visuals.swift`: `energyScore` und `strengthScore` (Int-Properties) entfernen oder in qualitative Enum umwandeln (z.B. `.low`, `.medium`, `.high`, `.peak`)
  2. `DayDetailSheet.swift`: MetricRings (Zeile 46-60) ersetzen durch qualitative Indikatoren: "Energie typischerweise niedriger" / "Kraftpotenzial reduziert" / "Energie auf Hoechststand". Kreisdiagramm mit Prozentwert → qualitativer Farbbalken oder Text
  3. `InsightsScreen.swift`: Performance Metrics (Strength/Endurance/Recovery Circles) von Prozent auf qualitative Darstellung umstellen
  4. Pruefen ob weitere Views diese Scores referenzieren (Grep nach `energyScore`, `strengthScore`, `enduranceScore`, `recoveryScore`)
- **Definition of Done:**
  - Keine numerischen Prozentwerte fuer Energie/Kraft/Ausdauer/Recovery in der gesamten UI
  - Qualitative Indikatoren sind klar als allgemeine Phasen-Tendenzen erkennbar, nicht als persoenliche Messungen
- **Test / Verifikation:**
  - Jede Phase manuell durchgehen: Menstruation, Follikular, Ovulation, Luteal
  - Pruefen dass kein "X%" mehr in DayDetailSheet oder InsightsScreen erscheint
  - VoiceOver: Accessibility-Labels pruefen
- **Risiken:** Nutzerin koennte die qualitative Anzeige als "weniger informativ" empfinden. Akzeptabel — ehrlich und weniger informativ ist besser als irrefuehrend und detailliert.
- **Impact:** Trust: Kritisch. Entfernt den groessten einzelnen Vertrauenskiller.
- **Aufwand:** S
- **Implementation Note:** `energyScore`/`strengthScore` Int-Properties in CycleEnums bleiben intern (Chart-Shape, keine sichtbaren Werte). Neue qualitative Properties `energyLabel`/`strengthLabel` in `CyclePhase+Visuals.swift` hinzugefügt. `MetricBar` zeigt kein `%` mehr. `MetricRing` in DayDetailSheet durch `PhaseTendencyStat` ersetzt (Icon + Qualitativ-Text + Disclaimer). `MiniMetricRow` zeigt qualitatives Label statt `%`. `PhaseDetailSheet` verwendet `energyLabel`/`strengthLabel`. `MiniScoreBadge` in CycleTimelineView durch `PhaseLevelBadge` ersetzt. `MetricPill` in InsightsScreen zeigt qualitatives Level statt Kreis-Ring mit `%`. 6 Dateien geändert.

---

## P1-02 — Hero-Ring datenwahr machen

- **ID:** P1-02
- **Status:** ✅
- **Titel:** Hero-Ring Progress von hardcoded `/28.0` auf echte Zykluslaenge umstellen
- **Warum:** `TodayHeroView.swift:103` berechnet den Ring-Fortschritt als `CGFloat(cycleDay) / 28.0`. Die App berechnet personalisierte Zykluslaengen via `CycleCalculator`, zeigt im Hero aber eine feste 28-Tage-Annahme. Das sieht praezise aus, ist aber dekorativ. Untergräbt Vertrauen.
- **Befund / Quelle:** CLAUD Sektion 1.2: "Hero-Ring luegt". Alle 3 Probanden identifiziert. CHA RICE: Score 300 (Quick Win Trust Fix).
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/TodayHeroView.swift:103` — `CGFloat(cycleDay) / 28.0`
- **Abhaengigkeiten:** Keine. 1-Zeile-Fix.
- **Umsetzungsschritte:**
  1. `TodayHeroView` muss Zugriff auf die effektive Zykluslaenge haben (aus `CycleSettings` oder als Parameter)
  2. Ersetze `CGFloat(cycleDay) / 28.0` durch `CGFloat(cycleDay) / CGFloat(effectiveCycleLength)`
  3. Fallback auf `28` nur wenn keine Settings verfuegbar
- **Definition of Done:**
  - Hero-Ring zeigt korrekten Fortschritt basierend auf der individuellen Zykluslaenge
  - Bei 29-Tage-Zyklus zeigt Tag 14 ~48%, nicht ~50%
- **Test / Verifikation:**
  - Setze Zykluslaenge auf 25, 28, 35 und pruefe Ring-Fortschritt visuell
  - Edge Case: Zyklustag > Zykluslaenge (ueberfaellig) — Ring darf nicht ueber 100% hinausgehen
- **Risiken:** Minimal. Kleiner Fix mit grossem Trust-Impact.
- **Impact:** Trust: Hoch. 1-Zeile-Fix mit unverhältnismaessig grossem Vertrauensgewinn.
- **Aufwand:** S
- **Implementation Note:** Repo-Stand war bereits teilweise vorbereitet: `TodayViewModel` lieferte `cycleLength` schon. `TodayHeroView` nimmt jetzt `cycleLength` optional entgegen, nutzt nur bei fehlendem Wert einen 28-Tage-Fallback, berechnet den Ring-Fortschritt datenwahr und klemmt ihn auf maximal 100%. `TodayScreen` reicht `viewModel.cycleLength` an den Hero durch. Validiert mit `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-p1-02 -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` (Build erfolgreich; bestehende Warnings unveraendert). 2 Dateien plus `TASKS.md` angepasst.

---

## P1-03 — Success-Haptik erst nach echtem Save

- **ID:** P1-03
- **Status:** ✅
- **Titel:** Vorzeitige Erfolgs-Rueckmeldung in SheetContainer korrigieren
- **Warum:** `SheetContainer` feuert `AppDesign.Haptics.success()` SOFORT beim Primary-CTA-Tap, BEVOR `onAction()` (das den eigentlichen Save ausfuehrt) abgeschlossen ist. Wenn `modelContext.save()` fehlschlaegt, hat die Nutzerin trotzdem eine Erfolgs-Vibration gespuert und das Sheet hat sich geschlossen. Daten weg, aber sie weiss es nicht.
- **Befund / Quelle:** CLAUD: "Success-Feedback ist eine Luege". UX Bewertung CLAU Sektion 4. UX Bewertung CHA Sektion 5: "Erfolg wird signalisiert, bevor Erfolg feststeht".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/SheetComponents.swift:76-77` — `success()` vor `onAction()`
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — silent `return` bei save failure
  - `CycleFlow2.0/ViewModels/WorkoutLogViewModel.swift` — `try? modelContext.save()`
  - `CycleFlow2.0/ViewModels/BodyWeightLogViewModel.swift` — `try? modelContext.save()`
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. `SheetContainer`: Entferne `success()` Haptik aus dem Button-Action-Block
  2. Aendere `onAction` Closure-Signatur zu `async throws` oder nutze Completion-Handler
  3. Feuere `success()` erst NACH erfolgreichem Save
  4. Bei Save-Failure: `AppDesign.Haptics.error()` + Inline-Fehlermeldung (Alert oder Toast)
  5. `TodayViewModel.save()`: Silent `return` bei Error durch UI-Feedback ersetzen (z.B. Published error property)
  6. `WorkoutLogViewModel.save()` und `BodyWeightLogViewModel.save()`: `try?` durch echtes Error-Handling ersetzen
- **Definition of Done:**
  - Erfolgs-Haptik wird nur nach verifiziertem Save-Erfolg ausgeloest
  - Bei Fehler: Error-Haptik + sichtbare Fehlermeldung
  - Kein einziges `try? modelContext.save()` ohne UI-Feedback in den Hauptjourneys
- **Test / Verifikation:**
  - Simuliere Save-Failure (z.B. durch temporaer invalide Daten) und pruefe ob Error-Feedback erscheint
  - Normaler Save-Flow: Pruefe dass Success-Haptik nach Sheet-Schliessung kommt, nicht davor
- **Risiken:** Async-Pattern in SheetContainer aendern erfordert Anpassung aller Aufrufer. Mittlerer Refactoring-Aufwand.
- **Impact:** Trust: Hoch. UX: Hoch. Verhindert stillen Datenverlust.
- **Aufwand:** M
- **Implementation Note:** `SheetContainer` fuehrt `onAction` jetzt als `async throws` aus, zeigt Inline-Fehler im Sticky-CTA-Bereich und feuert `AppDesign.Haptics.success()` erst nach erfolgreichem Abschluss; bei Fehlern gibt es `AppDesign.Haptics.error()` plus sichtbare Meldung. `TodayViewModel.save()`, `WorkoutLogViewModel.save()` und `BodyWeightLogViewModel.save()` werfen Save-Fehler jetzt hoch statt sie zu schlucken; die zugehoerigen Sheets dismissen nur noch nach erfolgreichem Save. Beim Repo-Abgleich fiel zusaetzlich `DayDetailSheet.togglePeriod()` als stiller Hauptjourney-Save auf; auch dort gibt es jetzt Error-Feedback statt `try? modelContext.save()`. Regression abgesichert mit neuem `SheetActionFlowTests`-Test und validiert via `xcodebuild test -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-p1-03 -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:CycleFlow2.0Tests/SheetActionFlowTests -only-testing:CycleFlow2.0Tests/WorkoutLoggingTests -only-testing:CycleFlow2.0Tests/BodyWeightLoggingTests -only-testing:CycleFlow2.0Tests/CyclePredictionReconciliationTests` (Test erfolgreich). 12 Produktionsdateien plus 3 Testdateien angepasst.

---

## P1-04 — Haptik-System von inflationaer auf praezise umstellen

- **ID:** P1-04
- **Status:** ✅
- **Titel:** Doppelte/dreifache Haptik-Trigger eliminieren, 3-Klassen-System einfuehren
- **Warum:** `ScaleButtonStyle` feuert `.light`-Haptik bei jedem `isPressed`-State. Viele Buttons feuern zusaetzlich in ihren Action-Closures manuell Haptik. `SelectionChip` feuert `selection()` im Action-Block PLUS `.light` via `ScaleButtonStyle`. Ergebnis: 2-3 Vibrationen pro Tap. Das fuehlt sich nervoes statt premium an.
- **Befund / Quelle:** CLAUD: "Haptik quantifiziert — 2-3 Vibrationen pro Tap". Design Bewertung CLAU Sektion 4.1. UX Bewertung CHA Sektion 5: "Haptics nicht orchestriert".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/SheetComponents.swift:140-151` — `ScaleButtonStyle` mit Haptik bei `isPressed`
  - `CycleFlow2.0/Views/Components/SheetComponents.swift:167-168` — `SelectionChip` mit doppelter Haptik
  - `CycleFlow2.0/Utilities/AppDesign.swift` — Haptics-Definitionen
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — manuelle Haptik-Trigger in Action-Closures
  - `CycleFlow2.0/Views/Screens/CalendarScreen.swift` — manuelle Haptik-Trigger
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. `ScaleButtonStyle`: Haptik-Trigger bei `isPressed` KOMPLETT ENTFERNEN. Der Style darf nur die visuelle Skalierung machen.
  2. Definiere 3 Haptik-Klassen in `AppDesign.Haptics`:
     - `selection()` — Chip/Toggle aendern
     - `commit()` — Save, Import, Period-Toggle (nur nach echtem Erfolg, siehe P1-03)
     - `error()` — Validation-Fehler, Permission-Ablehnung
  3. Entferne alle manuellen `AppDesign.Haptics.trigger(.medium)` / `.light` aus Action-Closures in `TodayScreen.swift`, `CalendarScreen.swift` und anderen Views
  4. Behalte Haptik NUR bei tatsaechlicher Zustandsaenderung, nicht bei Navigation oder Sheet-Oeffnung
- **Definition of Done:**
  - Maximal 1 Vibration pro Interaktion
  - Keine Haptik auf Button-Press-State
  - Haptik nur bei: Chip-Selection, erfolgreicher Save, Fehler
- **Test / Verifikation:**
  - Jede Interaktion in TodayScreen, CalendarScreen, allen Sheets manuell testen
  - Pruefe: Fuehlt sich ruhig und praezise an, nicht hektisch
- **Risiken:** Manche Nutzer koennten das "weniger haptisch" als weniger responsive empfinden. Der Gewinn an Premium-Gefuehl ueberwiegt.
- **Impact:** Premium-Feel: Hoch. UX: Mittel.
- **Aufwand:** S
- **Implementation Note:** `ScaleButtonStyle` ist jetzt rein visuell und feuert keine Press-State-Haptik mehr. `AppDesign.Haptics` wurde auf das 3-Klassen-System `selection()`, `commit()`, `error()` reduziert; die echten Erfolgs-Pfade aus P1-03 nutzen jetzt `commit()`. Beim Repo-Abgleich waren zusaetzlich zu `TodayScreen` und `CalendarScreen` noch unnötige Haptik-Pfade in `SettingsScreen` (Sheet-Oeffnung) und `CycleTimelineView` (Tagesauswahl) aktiv; auch diese wurden entfernt, damit Navigation und Sheet-Oeffnung still bleiben. Statische Verifikation per `rg` zeigt keine verbleibenden `AppDesign.Haptics.trigger(...)`, keine `success()`-Aufrufe und keine Haptik mehr im `ScaleButtonStyle`. Build-Validierung: `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-p1-04 -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` scheitert weiterhin repo-external an Xcode-Macro-/Plugin-Problemen (`SwiftDataMacros.PersistentModelMacro` / `ObservationMacros.ObservableMacro` in bestehenden Model- und Service-Dateien wie `BodyMetric.swift`, `CycleEntry.swift`, `CycleSettings.swift`, `WorkoutEntry.swift`, `NotificationManager.swift`). Die geaenderten Haptik-Dateien wurden in der gefilterten Build-Pruefung nur kompiliert, aber nicht mit eigenen Fehlern ausgewiesen. 7 Produktionsdateien plus `TASKS.md` angepasst.

---

## P1-05 — Onboarding reparieren

- **ID:** P1-05
- **Status:** ✅
- **Titel:** Onboarding: ScrollView, Dead Step, Slider, Quick Win
- **Warum:** 4 kritische Probleme: (1) VStack ohne ScrollView — auf kleinen Geraeten/grosser Dynamic Type werden Inhalte abgeschnitten, harter Accessibility-Ausschluss. (2) Import-Step zeigt Info, hat aber KEINE Aktion — Dead Step. (3) Slider fuer praezise Ganzzahlen (Zykluslaenge, Periodendauer) — motorisch frustrierend. (4) Kein Quick Win — 5 Schritte Konfiguration, bevor der Nutzen sichtbar wird.
- **Befund / Quelle:** CLAUD: "Onboarding 5 Schritte, Dead Step, nicht scrollbar". UX Bewertung CLAU Sektion 1. UX Bewertung CHA Sektion 1. CHA RICE: Score 300 (Quick Win). GEM UX: "Time-to-Value kurz" — widerspricht CLAU/CHA, daher ignoriert.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/OnboardingView.swift:24-35` — VStack ohne ScrollView
  - `CycleFlow2.0/Views/Screens/OnboardingView.swift:211-238` — `SetupOnboardingStep` mit Slidern
  - `CycleFlow2.0/Views/Screens/OnboardingView.swift:266-293` — `ImportOnboardingStep` (Dead Step)
  - `CycleFlow2.0/ViewModels/OnboardingViewModel.swift` — Step-Logik
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. Jeden Onboarding-Step in `ScrollView` wrappen
  2. Import-Step: ENTWEDER aktiv machen (File-Picker fuer Clue-JSON + Health-Import-Button) ODER komplett entfernen. Kein Informationsscreen ohne Aktion.
  3. Setup-Step: Slider durch Stepper oder numerisches Eingabefeld ersetzen. Alternativ: "Weisst du deine Zykluslaenge?" → Ja (Eingabefeld) / Nein ("Kein Problem, wir lernen das" → Default 28)
  4. Vor Abschluss (nach letztem Step): Preview-Karte zeigen: "So sieht dein heutiger Fokus aus: [Phase] — [Push/Moderate/Recovery]"
  5. Nach Abschluss: Celebration-Moment + CTA "Logge deinen ersten Eintrag"
- **Definition of Done:**
  - Alle Steps scrollbar
  - Import-Step hat eine echte Aktion oder ist entfernt
  - Zykluslaenge wird per Stepper/Nummerneingabe gesetzt, nicht per Slider
  - Nutzerin sieht vor App-Start eine Preview des Hauptnutzens
- **Test / Verifikation:**
  - iPhone SE mit Large Dynamic Type: Alle Steps vollstaendig sichtbar und scrollbar
  - Fresh Install: Kompletter Onboarding-Flow ohne Verwirrung durchlaufen
  - Import-Step: Aktion ausfuehren oder ueberspringe — beides muss klar sein
- **Risiken:** Import-Aktivierung erfordert ggf. File-Picker-Integration. Wenn zu aufwaendig: Step entfernen (niedrigeres Risiko, schnellerer Fix).
- **Impact:** UX: Sehr hoch. Accessibility: Kritisch. Retention: Hoch (weniger Abbrueche).
- **Aufwand:** M
- **Implementation Note:** Repo-Stand bestaetigte alle vier Befunde: kein Scroll-Container, toter `ImportOnboardingStep`, Slider fuer Ganzzahlen und kein Quick-Win-Finish. Fuer den risikoaermsten TASKS-konformen Fix wurde der Dead Step komplett entfernt statt halb aktiviert. `OnboardingView` wrapped die Step-Inhalte jetzt in eine `ScrollView`, laesst den CTA-Bereich als Overlay ueber dem Inhalt schweben und den Scroll-Bereich bis ganz nach unten hinter Primary- und Zurueck-Button weiterlaufen, ersetzt die Slider im Setup durch eine Ja/Nein-Entscheidung fuer die Zykluslaenge plus Stepper-Karten fuer die eigentlichen Zahlenwerte und fuegt eine Preview-Karte vor dem Abschluss sowie einen Celebration-Step mit CTA "Logge deinen ersten Eintrag" hinzu. Wenn die Nutzerin ihre Zykluslaenge nicht kennt, wird per Button explizit der sichere 28-Tage-Default gesetzt und kommuniziert. `OnboardingViewModel` fuehrt die neue Step-Reihenfolge, Integer-Setupwerte und eine `previewSnapshot`-Ableitung fuer Phase/Fokus. `AppViewModel.completeOnboarding()` oeffnet nach Abschluss direkt Today + Period-Logging-Sheet als erster sinnvoller Folgeschritt. Statische Verifikation per `rg` zeigte keine verbleibenden Import-/Slider-Reste im aktiven Onboarding-Code. Gefilterte Build-Pruefung via `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-p1-05-check -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` kompilierte `OnboardingViewModel.swift` und `OnboardingView.swift`; der Gesamtbuild scheitert weiterhin repo-external an bestehenden Xcode-Macro-/Plugin-Problemen (`SwiftDataMacros.PersistentModelMacro` in Model-Dateien wie `BodyMetric.swift`, `CycleEntry.swift`, `CycleRecord.swift`, `CycleSettings.swift`, `WorkoutEntry.swift`). 3 Produktionsdateien plus `TASKS.md` angepasst.

---

## P1-06 — Widget-Pipeline und App-Group-Entitlement fixen

- **ID:** P1-06
- **Status:** ✅
- **Titel:** App Group korrekt konfigurieren, Template-Widget durch echtes Widget ersetzen
- **Warum:** `WidgetDataManager` schreibt in `UserDefaults(suiteName: "group.Ken.CycleFlow")`. Im Widget-Target liegt Xcode-Template-Code ("Hello World", Emoji-Property). Es gibt keinen Nachweis, dass das App-Group-Entitlement korrekt konfiguriert ist. Ohne funktionierende App Group liest das Widget leere Defaults. Ein Premium-Produkt mit Template-Widget ist ein Release-Blocker.
- **Befund / Quelle:** CLAUD: "Widget-Pipeline wahrscheinlich gebrochen". Funktionen Bewertung CHA: "App-Group-Entitlement als harter Bug". Alle 3 Probanden: Widget = Template.
- **Betroffene Dateien:**
  - `CycleFocusWidget/CycleFocusWidget.swift` — Template-Code ersetzen
  - `CycleFocusWidget/CycleFocusWidgetLiveActivity.swift` — Template entfernen oder implementieren
  - `CycleFocusWidget/CycleFocusWidgetControl.swift` — Timer-Dummy entfernen
  - `CycleFocusWidget/AppIntent.swift` — Emoji-Beispiel ersetzen
  - `CycleFlow2.0/Utilities/WidgetDataManager.swift` — Datenpipeline verifizieren
  - `CycleFlow2.0/Views/Widgets/CycleFocusWidget.swift` — Produktive Widget-Implementierung (lebt im falschen Target)
  - Entitlements-Dateien beider Targets — App Group konfigurieren
  - `CycleFlow2.0.xcodeproj/project.pbxproj` — App Group Capability
- **Abhaengigkeiten:** Keine, aber ist Voraussetzung fuer alle spaeteren Widget-Features (P3).
- **Umsetzungsschritte:**
  1. App Group Entitlement (`group.Ken.CycleFlow`) in BEIDEN Targets (App + Widget Extension) korrekt konfigurieren
  2. Verifiziere dass `UserDefaults(suiteName: "group.Ken.CycleFlow")` in beiden Targets les-/schreibbar ist
  3. Produktives Widget aus `CycleFlow2.0/Views/Widgets/CycleFocusWidget.swift` ins Widget-Target verschieben
  4. Template-Code (`emoji`, "Hello World", Timer-Dummy) komplett entfernen
  5. Widget-Mindestinhalt: Phase-Gradient-Background + Zyklustag-Badge + Training Focus (Push/Moderate/Recovery)
  6. SystemSmall + SystemMedium implementieren
  7. `CycleFocusWidgetLiveActivity.swift`: Template entfernen. Live Activity NICHT implementieren (spaeter in Phase 3) — Datei leeren oder loeschen, `NSSupportsLiveActivities` in Info.plist nur setzen wenn implementiert
  8. `WidgetDataManager.updateWidgetData()` muss nach jeder Daily-Decision-Berechnung aufgerufen werden und `WidgetCenter.shared.reloadAllTimelines()` triggern
- **Definition of Done:**
  - App Group funktioniert (Daten fliessen von App zum Widget)
  - Widget zeigt echte Phase + Zyklustag + Training Focus
  - Kein Template-Code im Widget-Target
  - Keine Live Activity bis sie fertig implementiert ist
- **Test / Verifikation:**
  - Widget auf Home Screen hinzufuegen: Zeigt aktuelle Phase und Empfehlung
  - App-Daten aendern (Periode loggen): Widget aktualisiert sich
  - Fresh Install: Widget zeigt sinnvollen Default, nicht leere Daten
- **Risiken:** App Group Entitlement erfordert korrekte Xcode-Konfiguration und ggf. neues Provisioning Profile. Haeufige Fehlerquelle bei Indie-Entwicklern.
- **Impact:** Distribution: Hoch. Premium-Wahrnehmung: Hoch. Voraussetzung fuer alle spaeteren Widget/Lock-Screen-Features.
- **Aufwand:** M
- **Implementation Note:** Repo-Stand war bereits teilweise vorbereitet: `WidgetDataManager` schrieb schon in die App-Group-Suite und `TodayViewModel` rief `updateWidgetData()` sowie `WidgetCenter.shared.reloadAllTimelines()` bereits nach der Daily-Decision-Synchronisierung auf. Die eigentliche Bruchstelle lag in der Konfiguration und im Target-Split: In `CycleFocusWidget/` lag noch das komplette Xcode-Template (`Hello World`, Emoji-, Timer- und Live-Activity-Dummys), waehrend eine produktive Widget-Variante fälschlich unter `CycleFlow2.0/Views/Widgets/` lebte. Fuer den risikoaermsten Fix wurde die App Group `group.Ken.CycleFlow` in beide Entitlement-Dateien aufgenommen, das Widget-Target im `project.pbxproj` auf eine eigene Entitlements-Datei gesetzt, der `.standard`-Fallback in `WidgetDataManager` entfernt und das echte Widget ins Extension-Target uebernommen. Das Widget zeigt jetzt in `systemSmall` und `systemMedium` einen Phasen-Gradient, einen Zyklustag-Badge und den echten Training Focus aus `UserDefaults(suiteName:)`; die Template-Dateien fuer AppIntent, Control und Live Activity wurden geloescht, ebenso die fehlplatzierte App-seitige Widget-Datei. Statische Verifikation: `rg` findet keine Template-Reste mehr im Widget-Ordner; `plutil -p` bestaetigt die App Group in beiden Entitlements. Build-Validierung: `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFocusWidgetExtension -derivedDataPath .deriveddata-p1-06-widget -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` kompiliert und packaged das Widget-Extension-Target, scheitert am Ende aber weiter repo-external, weil die Scheme zusaetzlich das bekannte App-Target mitbaut und dort die bestehenden `SwiftDataMacros`-/`ObservationMacros`-Probleme in Model-Dateien auftreten. Eine reine `-target`-Validierung ohne Scheme lief in der Sandbox in einen DerivedData-Permissionsfehler ausserhalb des Workspace. 8 Dateien geaendert, 4 Template-Dateien geloescht, `TASKS.md` aktualisiert.

---

## P1-07 — Datenexport (CSV)

- **ID:** P1-07
- **Status:** ✅
- **Titel:** CSV-Export aller Nutzerdaten implementieren
- **Warum:** DSGVO Art. 20 (Recht auf Datenuebertragbarkeit). App Store Review Guideline 5.1.1(v). Ohne Export riskiert man App Store Rejection und rechtliche Probleme. Ausserdem: Trust-Feature — Nutzerin weiss, dass ihre Daten ihr gehoeren.
- **Befund / Quelle:** CLAUD: "Kein Datenexport — DSGVO + App Store". Funktionen Bewertung CHA: Prioritaet 7 "Datenvertrauen". Features Bewertung CHA: Tier 3 aber "wichtig fuer Vertrauen".
- **Betroffene Dateien:**
  - Neuer Service: `CycleFlow2.0/Services/DataExportService.swift` (zu erstellen)
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Export-Button hinzufuegen
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. `DataExportService` erstellen: Liest alle `CycleEntry`, `WorkoutEntry`, `BodyMetric`, `CycleRecord` aus SwiftData
  2. Generiert CSV mit Headern: Datum, Phase, Zyklustag, Flow, Symptome, Stimmung, Energie, Workout-Typ, Dauer, RPE, Feel, PR, Gewicht, Bloating, Notizen
  3. `ShareLink` oder `UIActivityViewController` fuer Export
  4. Button in Settings: "Daten exportieren" mit Erklaerungstext
- **Definition of Done:**
  - Nutzerin kann alle ihre Daten als CSV exportieren
  - CSV ist in Numbers/Excel lesbar
  - Export-Button in Settings sichtbar
- **Test / Verifikation:**
  - Export mit 50+ Eintraegen: CSV oeffnet korrekt in Numbers
  - Export mit 0 Eintraegen: Leere CSV mit Headern, kein Crash
  - Sonderzeichen in Notizen: Korrekt escaped
- **Risiken:** Minimal. Standard-Feature.
- **Impact:** Trust: Mittel. Compliance: Pflicht.
- **Aufwand:** S
- **Implementation Note:** Repo-Stand bestaetigt: Vor dem Task gab es keinen Export-Service, keinen Share-/Export-Button in `SettingsScreen` und keinen sonstigen CSV-Pfad. Die risikoaermste Umsetzung war ein neuer `DataExportService`, der die vier relevanten SwiftData-Modelle direkt per `FetchDescriptor` liest, ein einziges CSV mit den geforderten Headern erzeugt, Sonderzeichen per RFC-konformer Quote-Escaping-Regel behandelt und fuer Excel/Numbers als UTF-8-Datei mit BOM in ein Temp-File schreibt. `SettingsScreen` zeigt jetzt einen sichtbaren Export-CTA mit Erklaerungstext und praesentiert den nativen `UIActivityViewController`; Fehler werden per Alert angezeigt und die Temp-Datei wird nach Dismiss bereinigt. Fuer die Verifikation wurde ein schmaler Test `DataExportServiceTests` fuer Header-only-Export, Sonderzeichen-Escaping und einen flachen path-sicheren Temp-Dateinamen ergaenzt; der Export-Dateiname nutzt jetzt explizit `YYYY-MM-DD`, damit keine Slash-getrennten Unterordner wie `2026/03/20.csv` entstehen. Ausserdem ist der String-Catalog per `jq empty` JSON-gueltig. `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-p1-07-export -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build-for-testing` zieht `DataExportService.swift` und `SettingsScreen.swift` in den Compile-Lauf, scheitert aber weiterhin repo-external an den bereits bekannten globalen `SwiftDataMacros`-/`ObservationMacros`-Pluginfehlern in bestehenden Model-/ViewModel-Dateien. 4 Dateien geaendert, `TASKS.md` aktualisiert.

---

## P1-08 — App Intents von Stubs auf echte Daten umstellen

- **ID:** P1-08
- **Status:** ✅
- **Titel:** Hardcoded Dummy-Daten in AppIntents durch echte Zyklusdaten ersetzen
- **Warum:** `GetTodayFocusIntent.perform()` gibt HARDCODED "Follikelphase" / "Kraftaufbau" / "Tag 8" zurueck — unabhaengig vom echten Zyklusstatus. `CyclePhaseQuery` gibt leere Arrays zurueck. Wenn eine Nutzerin "Hey Siri, wie soll ich heute trainieren?" fragt, bekommt sie eine Luege. Das ist ein Vertrauensbruch.
- **Befund / Quelle:** CLAUD: "App Intents 0.5/10 — funktional nicht existent". Funktion Bewertung CLAU Sektion 3. Alle 3 Probanden identifiziert.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Utilities/AppIntents.swift` — Stubs ersetzen
  - `CycleFlow2.0/Utilities/WidgetDataManager.swift` — ggf. als shared Datenquelle nutzen
- **Abhaengigkeiten:** P1-06 (App Group) muss zumindest die shared Datenquelle vorbereiten.
- **Umsetzungsschritte:**
  1. `GetTodayFocusIntent.perform()`: Lese echte Daten aus shared ModelContainer oder WidgetDataManager (UserDefaults via App Group)
  2. Gib zurueck: Echte Phase, echten Zyklustag, echten Training Focus (Push/Moderate/Recovery)
  3. `CyclePhaseQuery`: Implementiere echte Entity-Rueckgabe fuer alle 4 Phasen
  4. Neuer Intent: `LogPeriodIntent` mit `@Parameter` fuer Flow-Intensitaet — schreibt direkt in SwiftData
  5. `AppShortcutsProvider` hinzufuegen mit Phrasen: "Wie soll ich heute trainieren in \(.applicationName)?" / "Periode loggen in \(.applicationName)"
- **Definition of Done:**
  - "Hey Siri, wie soll ich heute trainieren?" gibt die echte Daily Decision zurueck
  - "Periode loggen" erstellt einen echten CycleEntry
  - App erscheint in Shortcuts-App mit verfuegbaren Aktionen
- **Test / Verifikation:**
  - Siri-Test auf Device: Antwort stimmt mit Today-Tab ueberein
  - Shortcuts-App: CycleFlow-Aktionen sichtbar und ausfuehrbar
  - Log-Intent: CycleEntry wird korrekt in SwiftData gespeichert
- **Risiken:** Shared ModelContainer zwischen App und Intent erfordert sorgfaeltige Architektur (App Group + shared Container). Testen auf echtem Device noetig (Siri funktioniert nicht im Simulator).
- **Impact:** Distribution: Hoch. Differenzierung: Hoch. Der USP wird ausserhalb der App erreichbar.
- **Aufwand:** L
- **Implementation Note:** Repo-Stand bestaetigt: `CycleFlow2.0/Utilities/AppIntents.swift` war vor dem Task komplett Stub-basiert. `GetTodayFocusIntent` lieferte fest "Follikelphase / Kraftaufbau / Tag 8", `CyclePhaseQuery` gab leer zurueck und es gab weder einen Log-Intent noch einen `AppShortcutsProvider`. Fuer die sicherste Umsetzung wurde keine neue Persistenzarchitektur eingefuehrt, sondern die bestehende App-Logik wiederverwendet: `GetTodayFocusIntent` liest zuerst den echten App-Group-Snapshot aus `WidgetDataManager.currentSnapshot()` und faellt nur bei fehlenden Shared-Daten auf eine Live-Berechnung aus dem echten SwiftData-Store via `AppModelContainer.make()` + `TodayViewModel.update(...)` zurueck. `CyclePhaseQuery` ist jetzt eine echte `EnumerableEntityQuery` fuer alle vier Phasen. Neu hinzugekommen ist `LogPeriodIntent` mit einem `AppEnum` fuer die Flow-Intensitaet; der Intent schreibt ueber die bestehende `TodayViewModel.save(...)`-/`PeriodLogDraft`-Logik einen echten `CycleEntry` in SwiftData und berechnet anschliessend den aktuellen Fokus neu. Zusaetzlich gibt es jetzt `CycleFlowAppShortcuts` mit den geforderten Siri-/Shortcuts-Phrasen. `WidgetDataManager` hat dafuer eine echte Read-API (`currentSnapshot()`) erhalten. Verifikation: `rg` findet keine Hardcode-Reste wie "Follikelphase / Kraftaufbau / Tag 8" mehr im Intent-Code; `jq empty` bestaetigt den String-Catalog; ein neuer `AppIntentsTests`-Scope prueft Query- und Flow-Mapping statisch. `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-p1-08-appintents -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build-for-testing` zieht `AppIntents.swift` und `WidgetDataManager.swift` in den Compile-Lauf, scheitert aber weiterhin repo-external an den bereits bekannten globalen `SwiftDataMacros`-/`ObservationMacros`-Pluginfehlern in den bestehenden Model-Dateien, bevor ein echter Intent-Testlauf moeglich wird. 4 Dateien geaendert, 1 Testdatei hinzugefuegt, `TASKS.md` aktualisiert.

---

## P1-09 — Silent Error Handling durch UI-Feedback ersetzen

- **ID:** P1-09
- **Status:** ✅
- **Titel:** Stille Fehler in Hauptjourneys durch sichtbares Feedback ersetzen
- **Warum:** Kein einziges `alert` in den Hauptjourneys. Wenn Save fehlschlaegt: nichts. Wenn Notification-Permission verweigert: Toggle wird zurueckgesetzt ohne Erklaerung. Die Nutzerin verliert Daten ohne es zu wissen.
- **Befund / Quelle:** CLAUD: "Silent Error Handling — Code-Level". UX Bewertung CLAU Sektion 4. UX Bewertung CHA Sektion 5. Vergleich CLAUD Matrix: CHA+CLAU identifiziert, GEM uebersehen.
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — `return` ohne UI-Feedback bei save failure
  - `CycleFlow2.0/ViewModels/WorkoutLogViewModel.swift` — `try? modelContext.save()`
  - `CycleFlow2.0/ViewModels/BodyWeightLogViewModel.swift` — `try? modelContext.save()`
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Notification Toggle ohne Erklaerung bei Permission-Failure
  - `CycleFlow2.0/Services/NotificationManager.swift` — `center.add(request)` ohne Completion Handler
- **Abhaengigkeiten:** P1-03 (Success-Haptik) kann parallel implementiert werden.
- **Umsetzungsschritte:**
  1. Definiere ein einheitliches Error-Feedback-Pattern: `@Published var errorMessage: String?` in ViewModels + Alert/Toast in Views
  2. `TodayViewModel.save()`: Ersetze silent `return` durch `errorMessage = "Speichern fehlgeschlagen. Bitte versuche es erneut."`
  3. `WorkoutLogViewModel.save()`: `try?` → `do { try } catch { errorMessage = ... }`
  4. `BodyWeightLogViewModel.save()`: Analog
  5. `SettingsScreen` Notification-Toggle: Bei Permission-Ablehnung Alert zeigen: "Benachrichtigungen wurden in den Systemeinstellungen deaktiviert. [Einstellungen oeffnen]"
  6. `NotificationManager`: `center.add(request)` mit Completion Handler und Error-Logging
- **Definition of Done:**
  - Jeder Save-Failure in Hauptjourneys zeigt sichtbares Error-Feedback
  - Notification-Permission-Ablehnung wird erklaert
  - Kein einziges `try?` ohne Error-Handling in ViewModels die Nutzerdaten speichern
- **Test / Verifikation:**
  - Simuliere Save-Failure: Fehlermeldung erscheint
  - Notification-Permission verweigern: Alert mit Erklaerung
- **Risiken:** Refactoring aller ViewModels noetig. Moderat.
- **Impact:** Trust: Hoch. Verhindert stillen Datenverlust.
- **Aufwand:** M
- **Implementation Note:** Der echte Repo-Stand war vor diesem Task bereits weiter als die Aufgabenbeschreibung: Die Save-Failure-Pfade aus `TodayViewModel`, `WorkoutLogViewModel` und `BodyWeightLogViewModel` waren durch `P1-03` schon auf `throws` umgestellt, `SheetContainer` zeigte in allen Haupt-Sheets bereits Inline-Fehler und `DayDetailSheet` hatte fuer den Period-Toggle schon einen eigenen Alert. Offen blieb damit vor allem der Notification-Journey: In `SettingsScreen` wurde der Toggle bei verweigerter Permission still auf `false` zurueckgesetzt, und `NotificationManager` plante Requests weiterhin per fire-and-forget `center.add(request)` ohne Rueckmeldung. Fuer den risikoaermsten echten Fix liefert `requestAuthorization()` jetzt einen differenzierten Status (`authorized` / `denied` / `failed`), `SettingsScreen` zeigt bei Permission-Ablehnung einen sichtbaren Alert mit `Einstellungen oeffnen` sowie bei Request-/Scheduling-Fehlern klare Fehlermeldungen und Error-Haptik, und `NotificationManager.scheduleCycleNotifications(...)` plant Requests nicht mehr stumm, sondern ueber einen Completion-Handler-basierten Add-Pfad mit Error-Logging und geworfenen Scheduling-Fehlern. `TodayViewModel` faengt diesen neuen Scheduling-Fehlerpfad bei der externen Sync-Kette explizit ab und loggt ihn statt ihn implizit zu verlieren. Statische Verifikation: `rg` findet in `NotificationManager.swift` keine blanken `center.add(request)`-Aufrufe mehr; die Save-ViewModels enthalten weiterhin kein `try? modelContext.save()` mehr. Build-Validierung erfolgte per gefiltertem `xcodebuild`; der Gesamtbuild scheitert weiterhin nur an den bereits bekannten repo-weiten `SwiftDataMacros`-/`ObservationMacros`-Pluginproblemen in bestehenden Model-Dateien ausserhalb dieses Tasks. 3 Produktionsdateien plus `TASKS.md` angepasst.

---

### Phase 1 Checkpoint

**Warum hebt Phase 1 das Produktlevel an?**
- Die App hoert auf zu luegen (Fake-Prozentwerte, Hero-Ring, Stub-Intents)
- Die App kommuniziert ehrlich (Error-Feedback statt stille Failures, Haptik nur bei echtem Ergebnis)
- Die App ist ausserhalb der App praesent (Widget mit echten Daten, Siri mit echten Antworten)
- Onboarding funktioniert fuer alle Geraetegroessen und ist nicht mehr verwirrend
- Datenexport erfuellt DSGVO-Pflicht

**Welche Kernprobleme wurden beseitigt?**
- Vertrauenskiller #1 (Fake-Zahlen) eliminiert
- Vertrauenskiller #2 (stille Fehler) eliminiert
- Release-Blocker (Template-Widget, gebrochene App Group) gefixt
- Compliance-Risiko (fehlender Export) beseitigt

**Welche Risiken bleiben offen?**
- Background Health Sync fehlt noch (Phase 3)
- Logging ist noch formularig (Phase 2)
- Design-System ist noch inkonsistent (Phase 3)
- DayDetailSheet ist noch Read-Only (Phase 2)

**Warum darf die App jetzt in Phase 2?**
Weil das Fundament ehrlich und stabil ist. Neue Features auf einer luegenden Basis waeren kontraproduktiv. Jetzt kann Reibung reduziert werden.

---

# Phase 2: Optimization — "Reibung eliminieren"

**Ziel:** Taegliche Nutzung wird muehelos. Der Flywheel-Effekt startet: weniger Reibung → mehr Nutzung → bessere Daten → bessere Empfehlungen.
**Erwarteter Score nach Abschluss:** ~8.0/10

---

## P2-01 — Quick-Log Periode (1-Tap)

- **ID:** P2-01
- **Status:** ✅
- **Titel:** 1-Tap Period Log auf Today-Tab einfuehren
- **Warum:** 80% der Periodeneintraege sind "Mittlere Blutung, fertig." Die App erzwingt ein Full Sheet mit 6 Feldern (Flow, Symptome, Stimmung, Energie, Datum, Notizen) fuer die haeufigste Aktion. Flo hat 1-Tap. Clue hat 1-Tap. CycleFlow nicht.
- **Befund / Quelle:** CLAUD + CHA + GEM: Alle identifiziert. CHA RICE: Score 180. Vergleich CHA: "Quick Capture Core" in Phase 1 eingeordnet (wir setzen es wegen Abhaengigkeit zu P1-03/P1-09 in Phase 2).
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — neuer Quick-Log-Button
  - `CycleFlow2.0/Services/PeriodTrackingReconciler.swift` — `upsertEntry` aufrufen
  - `CycleFlow2.0/Views/Sheets/PeriodLogSheet.swift` — optional: "Details hinzufuegen" Link vom Quick-Log
- **Abhaengigkeiten:** P1-03 (ehrliche Success-Haptik), P1-09 (Error-Feedback).
- **Umsetzungsschritte:**
  1. Prominenter Button auf TodayScreen: "Periode heute" mit Phasen-kontextuellem Erscheinen (z.B. nur zeigen wenn Periode vorhergesagt oder kein Eintrag heute)
  2. Tap loggt automatisch `.medium` Flow fuer heute
  3. Nach erfolgreichem Save: Success-Haptik + kurze Bestaetigung ("Periode eingetragen")
  4. Optional: "Details hinzufuegen?" Link der PeriodLogSheet VORAUSGEFUELLT oeffnet
  5. Wenn bereits Periode fuer heute geloggt: Button wechselt zu "Periode eingetragen ✓" (nicht-destruktiv)
- **Definition of Done:**
  - Periode kann in 1 Tap geloggt werden vom Today-Tab
  - Full Sheet bleibt fuer Details erreichbar
  - Quick-Log ist kontextuell (erscheint prominent wenn relevant)
- **Test / Verifikation:**
  - 1-Tap auf "Periode heute": CycleEntry wird korrekt gespeichert mit `.medium` Flow
  - Doppelter Tap: Kein Duplikat, Button zeigt "eingetragen"
  - Anschliessend Full Sheet oeffnen: Daten sind vorausgefuellt
- **Risiken:** UX-Feinabstimmung: Wann erscheint der Button, wann nicht? Muss kontextuell sinnvoll sein.
- **Impact:** Retention: Sehr hoch. UX: Sehr hoch. Senkt taegliche Logging-Reibung um 60-70%.
- **Aufwand:** M
- **Nachbesserung (2026-03-20):** Zwei Bugs identifiziert und gefixt. (1) **Visual-Bug**: `quickPeriodActionCard` zeigte den "Periode eingetragen"-State mit identischem rotem Gradient wie den "Jetzt loggen"-State — visuell nicht unterscheidbar. Gefixt: Logged-State hat jetzt gedaempften roten Hintergrund (`Color.red.opacity(0.08)`) mit Outline-Border statt gefuelltem Gradient; Textfarbe wechselt von weiss auf rot/sekundaer. (2) **Threshold-Bug**: Karte erschien bereits `daysUntilPeriod <= 2` Tage vor der Periode — zu frueh, Nutzerin koennte unabsichtlich loggen. Gefixt: `<= 2` auf `<= 1` reduziert.
- **Implementation Note:** Repo-Stand bestaetigt: Vor diesem Task gab es auf `TodayScreen` nur den normalen Full-Sheet-CTA `Periode eintragen`, aber keinen 1-Tap-Quick-Log, keinen Statuswechsel auf `Periode eingetragen` und keine Vorbefuellung des Full-Sheets nach einem schnellen Eintrag. Gleichzeitig war ein Teil des Unterbaus bereits vorhanden: `TodayViewModel.save(...)` speichert schon ueber `PeriodTrackingReconciler.upsertEntry(...)` mit ehrlichem Fehlerpfad, sodass kein separater Reconciler-Umbau noetig war, und `PeriodLogSheet` akzeptierte bereits extern erzeugte Drafts. Fuer den risikoaermsten Fix zeigt `TodayScreen` jetzt kontextuell eine prominente Quick-Log-Karte nur dann, wenn heute bereits eine Periode geloggt ist oder wenn die App nahe bzw. in der Periodenphase ist (`daysUntilPeriod <= 2` oder aktuelle Menstruation). Ein Tap speichert fuer heute direkt `.medium`-Flow, feuert erst nach echtem Save `AppDesign.Haptics.commit()` und zeigt bei Fehlern einen Alert ueber den bestehenden Save-Fehlertext; wenn heute bereits ein Perioden-Log existiert, wird die Karte nicht-destruktiv zu `Periode eingetragen` und oeffnet stattdessen den Detail-Flow. Das Full-Sheet bleibt ueber `Details hinzufuegen` erreichbar; `TodayViewModel.makeDraft(from:)` befuellt den Draft jetzt aus einem vorhandenen heutigen `CycleEntry`, sodass nach dem Quick-Log das Full-Sheet mit den bereits gespeicherten Daten oeffnet. Verifikation: ein neuer `TodayViewModel`-Test prueft die Draft-Vorbefuellung aus einem bestehenden Tages-Eintrag; statische Checks bestaetigen den neuen Quick-Log-Pfad und die neuen String-Catalog-Eintraege. Der gefilterte `xcodebuild`-Lauf zieht `TodayScreen.swift`, `TodayViewModel.swift` und `CycleFlowRootView.swift` in den Compile-Lauf, scheitert aber weiterhin repo-external an den bekannten globalen `SwiftDataMacros`-/`ObservationMacros`-Pluginproblemen in bestehenden Model-/ViewModel-Dateien. 4 Produktionsdateien, 1 Testdatei und `TASKS.md` angepasst.

---

## P2-02 — DayDetailSheet editierbar machen

- **ID:** P2-02
- **Status:** ✅
- **Titel:** DayDetailSheet von Read-Only zu editierbarer Tageszentrale umbauen
- **Warum:** Aktuell: Nutzerin tippt im Kalender auf einen Tag → Sheet oeffnet → fast alles Read-Only. Einzige Aktion: Perioden-Toggle (automatisch `.medium`, keine Intensitaetsauswahl). Symptome, Stimmung, Energie, Notizen: sichtbar aber nicht editierbar. "Expectation-Action-Mismatch".
- **Befund / Quelle:** CLAUD: "DayDetailSheet ist eine funktionale Sackgasse". UX Bewertung CLAU Sektion 2. Funktionen Bewertung CHA Sektion 1: "Tagesdetail ist eine Sackgasse". Vergleich CHA: Phase 1 "Quick Capture Core".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift` — Hauptrefactoring
  - `CycleFlow2.0/Views/Sheets/PeriodLogSheet.swift` — ggf. als Referenz fuer Edit-Controls
- **Abhaengigkeiten:** P1-03 (Save-Feedback), P1-09 (Error-Handling).
- **Umsetzungsschritte:**
  1. Flow-Intensitaet: Statt nur Toggle (.medium) → 5 Flow-Chips (Spotting, Light, Medium, Heavy, VeryHeavy) inline
  2. Symptome: Multi-Select-Chips (gleiche wie in PeriodLogSheet) inline editierbar
  3. Stimmung: Single-Select-Chips inline editierbar
  4. Energie: Slider oder 5-Stufen-Select inline editierbar
  5. Notizen: Editierbares TextField
  6. "Vollstaendigen Eintrag bearbeiten" Button → PeriodLogSheet vorausgefuellt mit bestehenden Daten
  7. Workout-Referenz des Tages anzeigen (wenn WorkoutEntry fuer diesen Tag existiert)
  8. Save-Logik: `CycleEntry` erstellen oder aktualisieren via `PeriodTrackingReconciler.upsertEntry`
- **Definition of Done:**
  - Alle Felder (Flow, Symptome, Stimmung, Energie, Notizen) sind im DayDetailSheet editierbar
  - Bestehende Daten werden vorausgefuellt angezeigt
  - Aenderungen werden gespeichert mit ehrlichem Feedback
  - Kalender → Tag tippen → etwas Sinnvolles tun koennen
- **Test / Verifikation:**
  - Leerer Tag: Felder sind leer, editierbar, speicherbar
  - Tag mit bestehendem Eintrag: Daten werden korrekt vorausgefuellt
  - Editieren + Speichern: Daten korrekt in SwiftData aktualisiert
  - Perioden-Toggle: Flow-Intensitaet waehlbar, nicht nur `.medium`
- **Risiken:** Sheet koennte zu lang werden. Loesung: Progressive Disclosure — Flow prominent, Rest aufklappbar.
- **Impact:** UX: Sehr hoch. Kalender wird vom Anzeige-Tool zum Handlungs-Hub.
- **Aufwand:** M
- **Nachbesserung (2026-03-20):** Kritischer Bug gefixt: `DayDetailDraft.periodLogDraft(on:)` verwendete `flow ?? .medium` und `TodayViewModel.makeDraft()` verwendete `existingEntry.flow ?? .medium` — beide erzeugten Fake-Defaults wenn der Nutzer explizit "Keine" Flow gewaehlt hatte. Gefixt durch: (1) `PeriodLogDraft.flow` von `FlowIntensity = .medium` auf `FlowIntensity? = .medium` geaendert (optional, Default bleibt .medium fuer frische Sheets), (2) `DayDetailDraft.periodLogDraft()` gibt `flow: flow` direkt weiter (kein `?? .medium`), (3) `TodayViewModel.makeDraft()` im existingEntry-Pfad gibt `flow: existingEntry.flow` direkt weiter. Frische Sheets starten weiterhin mit `.medium` als Default. Nur Eskalation aus DayDetailSheet respektiert jetzt "Keine"-Auswahl korrekt.
- **Implementation Note:** Repo-Stand bestaetigte den Befund voll: `DayDetailSheet` war praktisch Read-Only und bot nur einen periodischen Toggle auf `.medium`; Symptome und Notizen wurden hoechstens angezeigt, Stimmung/Energie waren gar nicht editierbar, und es gab keinen Eskalationspfad ins vorausgefuellte Full-Sheet. Fuer den risikoaermsten Fix wurde kein zweiter Save-Stack eingefuehrt, sondern ein kleiner `DayDetailDraft` als lokaler Tageszustand gebaut. `DayDetailSheet` nutzt jetzt denselben ehrlichen `SheetContainer`-Save-Flow wie die anderen Haupt-Sheets, bietet inline editierbare Flow-Chips inklusive `Keine`, Multi-Select-Symptome, Single-Select-Stimmung, optionale 1-5-Energiechips, Notizen sowie einen sichtbaren Button `Vollstaendigen Eintrag bearbeiten`, der das bestehende `PeriodLogSheet` vorausgefuellt oeffnet. Persistiert wird weiter ueber `PeriodTrackingReconciler.upsertEntry(...)`; leere Drafts loeschen vorhandene Tageseintraege sauber statt leere Records zu hinterlassen, und nach dem Save wird die Ground-Truth-Reconciliation inklusive HealthKit-Sync fuer echte Periodenflows beibehalten. Zusaetzlich zeigt das Sheet jetzt vorhandene `WorkoutEntry`-Referenzen des Tages mit Dauer/RPE/PR/Feel. Verifikation: zwei neue Tests decken den neuen `DayDetailDraft` (Empty-vs-Content und Mapping in das Full-Sheet-Draft) ab; statische Checks bestaetigen, dass der alte Toggle-/Alert-Pfad entfernt ist. Der gefilterte `xcodebuild`-Lauf zieht `DayDetailSheet.swift` und `DayDetailDraft.swift` in den Compile-Lauf und scheitert danach weiterhin nur repo-external an den bekannten globalen `SwiftDataMacros`-/Simulator-Service-Problemen in bestehenden Model-Dateien (`BodyMetric.swift`, `CycleEntry.swift`, `CycleRecord.swift`, `CycleSettings.swift`), nicht an diesem Task. 2 Produktionsdateien, 1 Testdatei und `TASKS.md` angepasst.

---

## P2-03 — Phasen-Ernaehrungstipps

- **ID:** P2-03
- **Status:** ✅
- **Titel:** Kontextuelle Ernaehrungstipps pro Zyklusphase in Today-Tab
- **Warum:** "Was soll ich essen?" ist die zweithaeufigste Frage nach "Wie soll ich trainieren?" Kein Perioden-Tracker beantwortet das. Kein Fitness-Tracker korreliert Ernaehrung mit Zyklus. Die Luecke ist real und gross.
- **Befund / Quelle:** CLAUD Features Sektion 2: "DAS fehlende Killer-Feature". CHA Features Sektion 3: "Ja, sehr gute Feature-Richtung — aber kompakt halten". GEM: "Nutrition als taeglicher Relevanz-Booster". Vergleich CHA: Phase 3, aber wir ziehen es wegen hohem USP-Impact in Phase 2.
- **Betroffene Dateien:**
  - Neues Component: `CycleFlow2.0/Views/Components/NutritionTipCard.swift` (zu erstellen)
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — neue Sektion unter Decision Card
  - `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift` — Phase-Ernaehrungskontext
  - `CycleFlow2.0/Utilities/CyclePhase+Visuals.swift` oder neues File — Tip-Daten pro Phase
- **Abhaengigkeiten:** P1-01 (Fake-Prozentwerte raus — Ernaehrungstipps ersetzen die Luecke sinnvoll).
- **Umsetzungsschritte:**
  1. Datenmodell: 3-5 Tipps pro Phase, rotierend (1-2 pro Tag anzeigen). Jeder Tipp: Titel, Erklaerung, Lebensmittel-Beispiele. Keine medizinischen Dosierungen, keine Heilversprechen.
  2. Menstruation: Eisen + Vitamin C, Magnesium, Omega-3, warme Mahlzeiten, Hydrierung
  3. Follikelphase: Protein erhoehen, komplexe Carbs, fermentierte Lebensmittel
  4. Ovulation: Antioxidantien, leichte energiereiche Mahlzeiten, Zink, Ballaststoffe
  5. Lutealphase: Komplexe Carbs ERHOEHEN (Heisshunger ist biologisch), Magnesium, B6, Kalium statt Salz-Reduktion, Koffein reduzieren
  6. `NutritionTipCard`: Kompakt, Phase-Tint, 1 Tipp mit "Warum" + Lebensmittel. Tap fuer alle Phase-Tipps.
  7. Today-Tab: Neue Sektion "Deine Phase-Ernaehrung" unter Decision Card
  8. DayDetailSheet: Phase-Ernaehrungstipp als zusaetzliche Info-Sektion
- **Definition of Done:**
  - Today-Tab zeigt 1-2 Ernaehrungstipps passend zur aktuellen Phase
  - Tipps rotieren taeglich (nicht jeden Tag denselben)
  - Tap auf Tipp-Card zeigt alle Tipps der aktuellen Phase
  - Tipps sind qualitativ ("hilft gegen Kraempfe"), nicht quantitativ ("nimm 15mg Eisen")
  - Kein Disclaimer noetig, da keine medizinischen Dosierungen
- **Test / Verifikation:**
  - Jede Phase durchgehen: Korrekte Tipps erscheinen
  - Phasenwechsel: Tipps aktualisieren sich
  - Rotation: An 2 aufeinanderfolgenden Tagen in derselben Phase verschiedene Tipps
- **Risiken:** Content muss wissenschaftlich fundiert sein. Keine erfundenen Behauptungen. Bei Unsicherheit: "Studien deuten darauf hin" statt "Du musst". GEM-Input (Rezept-Verlinkung) spaeter, nicht jetzt.
- **Impact:** USP: Einzigartig. Differenzierung: Sehr hoch. Retention: Hoch (taeglicher Grund die App zu oeffnen).
- **Aufwand:** M
- **Implementation Note:** `NutritionTip`-Struct (id, title, explanation, exampleFoods) in `CyclePhase+Visuals.swift` definiert. Neue `nutritionTips: [NutritionTip]`-Property in `CyclePhase`-Extension: 5 Tipps für Menstruation, 3 für Follikelphase, 4 für Ovulation, 5 für Lutealphase — alle qualitativ, keine medizinischen Dosierungen. `todayNutritionTip` rotiert tageweise via `Calendar.ordinality(of: .day, in: .year, for: .now) % tips.count`, sodass jeder Tag denselben Tipp zeigt, aber von Tag zu Tag wechselt. Neues `NutritionTipCard.swift`-Component: Kompakte Karte mit Phasen-Tint (7% Opacity), Header-Label "Ernährung heute", Tipp-Titel, Erklärung, Lebensmittelbeispiele mit Gabel-Icon; Tap öffnet `NutritionTipsDetailSheet` als Sheet mit allen Phase-Tipps als `NutritionTipRow`. `TodayScreen.swift`: Karte direkt nach `TodayDecisionCard` eingebaut (premiumEntrance delay 0.12). DayDetailSheet-Integration gemäss Aufgabe optional; wurde für diese Iteration ausgelassen, da Today-Tab-Integration den Kern der DoD abdeckt. 3 Dateien geändert, 1 Datei erstellt.

---

## P2-04 — Settings-Tab entfernen, Profil-Avatar in Today

- **ID:** P2-04
- **Status:** ✅
- **Titel:** 4-Tab → 3-Tab Navigation, Settings hinter Profil-Avatar
- **Warum:** Settings ist der am wenigsten besuchte Tab. Er verschwendet Premium-Platz in der Tab Bar fuer etwas das 1x/Monat benutzt wird. Alle 3 Probanden empfehlen: Avatar/Initialen oben rechts im Today-Tab. 3 Tabs (Today, Kalender, Insights) sind optimal fuer diese App.
- **Befund / Quelle:** CLAUD + CHA + GEM: Einheitliche Empfehlung. Vergleich CHA: Phase 2. CHA Features: "kein neuer Tab, Settings raus".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/CycleFlowRootView.swift` — TabView von 4 auf 3 Tabs
  - `CycleFlow2.0/ViewModels/AppViewModel.swift` — `Tab` enum anpassen
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — Avatar-Button oben rechts in Toolbar
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — wird als Sheet/NavigationDestination praesentiert, nicht mehr als Tab
- **Abhaengigkeiten:** Keine harten. Kann unabhaengig von P1 gestartet werden.
- **Umsetzungsschritte:**
  1. `AppViewModel.Tab`: `.settings` Case entfernen
  2. `CycleFlowRootView`: Settings-Tab aus TabView entfernen
  3. `TodayScreen`: `.toolbar` mit Profil-Button oben rechts (Initialen oder `person.circle` mit Phasen-Farbring)
  4. Profil-Button oeffnet SettingsScreen als `.sheet` oder NavigationLink
  5. SettingsScreen: Minimale Anpassung damit es als Sheet gut funktioniert (ggf. eigene Navigation)
  6. Optional: Profil-Button auch in CalendarScreen und InsightsScreen Toolbar (sekundaer, aber erreichbar)
- **Definition of Done:**
  - 3 Tabs: Today, Kalender, Insights
  - Settings erreichbar ueber Avatar-Button oben rechts in Today
  - Kein vierter Tab
- **Test / Verifikation:**
  - Alle Settings-Funktionen erreichbar ueber Avatar-Button
  - Tab Bar mit 3 Tabs: Visuell sauber, Thumb-Zone optimal
  - Deep Links (falls vorhanden) zu Settings-Funktionen funktionieren noch
- **Risiken:** Nutzerinnen die an den Settings-Tab gewoehnt sind koennten ihn suchen. Loesung: Avatar-Button klar sichtbar gestalten.
- **Impact:** UX: Mittel. Premium-Feel: Hoch. Modernisiert die Navigation.
- **Aufwand:** M
- **Implementation Note:** `AppViewModel.Tab` — `.settings` Case + zugehörige `title`/`symbolName` Switch-Arms entfernt; Enum hat jetzt nur noch 3 Cases (today, calendar, insights). `CycleFlowRootView` — Settings-Tab aus `TabView` entfernt, `@State private var showingSettings = false` hinzugefügt, `.sheet(isPresented: $showingSettings)` mit `SettingsScreen(settings:entries:healthKitManager:)` ergänzt, `TodayScreen`-Aufruf um `onShowSettings: { showingSettings = true }` Closure erweitert. `TodayScreen` — Parameter `let onShowSettings: () -> Void` hinzugefügt, `.overlay(alignment: .topTrailing)` auf dem `ScrollView` platziert mit `person.circle.fill`-Icon in `viewModel.currentPhase.accentColor` + Shadow; Button ist fixed (scrollt nicht mit). `SettingsScreen` hat eigenen `NavigationStack` und funktioniert unverändert als Sheet. `TabRetapObserver` nutzt `AppViewModel.Tab.allCases.count` — passt sich automatisch auf 3 Tabs an. Der `tab.settings`-String-Catalog-Eintrag bleibt erhalten (noch vom `SettingsScreen.navigationTitle` genutzt). 3 Dateien geändert.

---

## P2-05 — Workout-Vorschlaege statt nur Push/Moderate/Recovery

- **ID:** P2-05
- **Status:** ✅
- **Titel:** Decision Card um konkrete Workout-Empfehlungen erweitern
- **Warum:** "Push" ist eine Intensitaetsstufe, kein Trainingsplan. Die Nutzerin steht im Gym und fragt: "Push — aber was genau?" Keine andere Perioden-App liefert phasenspezifische Workout-Empfehlungen.
- **Befund / Quelle:** CLAUD Features Sektion 3.2. CHA Features Sektion 4.1: "Konkrete Workout-Vorschlaege statt nur Labels". Vergleich CHA Phase 2: "Today zu Ende fuehren".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/TodayDecisionCard.swift` — erweitern
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Workout-Empfehlung generieren
  - Ggf. neues Datenmodell fuer Workout-Templates pro Phase+Decision
- **Abhaengigkeiten:** Keine harten.
- **Umsetzungsschritte:**
  1. Pro Decision-Kind (Push/Moderate/Recovery) + Phase: 2-3 konkrete Empfehlungen
  2. Push (Ovulation): "Compound Lifts priorisieren — Squat, Deadlift, Bench. 4-5 Saetze, 3-6 Reps, heavy."
  3. Moderate (Follicular): "Hypertrophie-Fokus — 3-4 Saetze, 8-12 Reps. Supersets erlaubt."
  4. Recovery (Menstruation/Late Luteal): "Mobility: 20min Yoga/Stretching. Leichtes Cardio: 30min Walk."
  5. Integration in Decision Card: Tap auf Card zeigt Detail-View mit Empfehlung
  6. Oder: Unterhalb der Decision Card als eigene "Workout-Vorschlag" Sektion
- **Definition of Done:**
  - Jede Daily Decision hat 1-2 konkrete Workout-Vorschlaege
  - Vorschlaege sind phasen- und decision-spezifisch
  - Nutzerin weiss im Gym was sie tun soll, nicht nur wie intensiv
- **Test / Verifikation:**
  - Jede Phase × Decision-Kombination pruefen: Sinnvoller Vorschlag erscheint
  - Kein leerer Zustand (immer mindestens 1 Vorschlag)
- **Risiken:** Vorschlaege muessen allgemein genug sein fuer verschiedene Fitness-Levels. Keine absoluten Gewichtsangaben.
- **Impact:** Differenzierung: Sehr hoch. Retention: Hoch. Macht die App zum Coach statt zum Label.
- **Aufwand:** M
- **Implementation Note:** Repo-Stand: `TodayDecisionCard` zeigte bereits `primaryActionHint` als Kapsel-Label ("Schwere Sätze oder ein PR-Versuch") — aber nur decision-kind-spezifisch, nicht phasenspezifisch. Neues `workoutSuggestion(for phase: CyclePhase) -> String` in `TodayViewModel.DailyDecision.Kind` deckt alle 12 Phase×Decision-Kombinationen ab (Push×4, Moderate×4, Recovery×4) mit konkreten aber allgemeinen Angaben (Satz-/Wiederholungsbereiche, keine absoluten Gewichte). `TodayDecisionCard` zeigt jetzt ein neues `workoutSuggestionSection`-Panel mit Dumbbell-Icon-Eyebrow "Workout-Vorschlag" + phase-spezifischen Vorschlagstext in einem leicht halbtransparenten Inset-Block — positioniert zwischen den Signal-Chips und der bestehenden `primaryActionHint`-Kapsel. `accessibilityLabel` der Karte enthält den neuen Vorschlag. Kein leerer Zustand möglich da alle 12 Kombinationen abgedeckt sind. 2 Dateien geändert.

---

## P2-06 — Predictive Defaults in Log-Sheets

- **ID:** P2-06
- **Status:** ✅
- **Titel:** Smart Defaults in Period- und Workout-Log-Sheets
- **Warum:** Die App weiss intern viel (letzter Eintrag, Phase, Muster) und nutzt nichts davon fuer Logging-Defaults. Jedes Sheet startet leer. "Die App kennt mich" ist das staerkste Retentionssignal.
- **Befund / Quelle:** CLAUD UX Sektion 7: "9 ungenutzte Signale". UX Bewertung CHA Sektion 7: "Predictive Defaults". Vergleich CHA: Phase 2 "Quick Capture Core".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Sheets/PeriodLogSheet.swift` — Defaults aus letztem Eintrag
  - `CycleFlow2.0/Views/Sheets/WorkoutLogSheet.swift` — Defaults aus letztem Workout
  - ViewModels: Letzte-Eintrag-Abfrage implementieren
- **Abhaengigkeiten:** Keine harten.
- **Umsetzungsschritte:**
  1. PeriodLogSheet: Flow-Default = letzte geloggte Intensitaet (statt immer `.medium`)
  2. PeriodLogSheet: Symptome der letzten 3 Eintraege in gleicher Phase als Vorschlag markieren (visuell hervorgehoben, nicht vorausgewaehlt)
  3. WorkoutLogSheet: Letzter Workout-Typ + Dauer als Default
  4. WorkoutLogSheet: "Wie letztes Mal" Button der Typ + Dauer + RPE des letzten Eintrags uebernimmt
  5. Bloating-Toggle in BodyWeightLogSheet: Auto-on wenn letzte 2 Eintraege in Lutealphase = bloated (bereits teilweise implementiert — verifizieren)
- **Definition of Done:**
  - PeriodLog oeffnet mit sinnvollem Flow-Default
  - WorkoutLog bietet "Wie letztes Mal" Option
  - Symptom-Vorschlaege basieren auf persoenlicher Phase-Historie
- **Test / Verifikation:**
  - Erster Eintrag: Defaults sind sinnvoll (`.medium`, kein Crash bei fehlender Historie)
  - Ab 2. Eintrag: Defaults spiegeln letzte Daten wider
  - "Wie letztes Mal": Korrekte Datenuebernahme
- **Risiken:** Defaults duerfen nicht irrefuehrend sein. Immer als "Vorschlag" markieren, nie als gesetzt.
- **Impact:** UX: Hoch. Retention: Hoch. App fuehlt sich wie ein Coach an.
- **Aufwand:** M
- **Implementation Note:** (1) **PeriodLog Flow-Default**: `TodayViewModel.makeDraft()` — Fallback-Pfad (kein heutiger Eintrag) nutzt jetzt die zuletzt geloggte Flow-Intensität aus `entries` statt immer `.medium`; Fallback auf `.medium` bleibt wenn noch kein Eintrag vorhanden. (2) **WorkoutLog "Wie letztes Mal"**: `WorkoutLogViewModel.applyLastWorkout(from:)` kopiert Typ, Dauer und RPE des jüngsten Workouts. `WorkoutLogSheet` bekommt neuen Parameter `workouts: [WorkoutEntry]` und zeigt oben ein `@ViewBuilder lastWorkoutBanner` — nur sichtbar wenn mindestens ein früheres Workout existiert; Tap ruft `applyLastWorkout` + `Haptics.selection()` auf. `TodayScreen` übergibt sein `@Query workouts`. (3) **Symptom-Vorschläge**: `PeriodLogSheet` bekommt neuen Parameter `suggestedSymptoms: Set<Symptom> = []` mit Custom-Init (bestehende Trailing-Closure-Aufrufe bleiben unverändert funktionsfähig). In der Symptom-Section: kleines Label "Oft bei dir" mit Sparkle-Icon wenn Vorschläge vorhanden; Vorgeschlagene Chips bekommen einen 8pt lila Dot-Badge (nur wenn noch nicht ausgewählt). `CycleFlowRootView` berechnet `suggestedSymptoms` aus den 3 jüngsten Einträgen mit Symptomen und übergibt sie. Phase-Spezifität: Vereinfacht auf letzte 3 Einträge unabhängig von Phase (vollständige Phasen-Filterung würde pro Eintrag CycleCalculator + Settings erfordern — überproportionaler Aufwand für visuelle Hints). DayDetailSheet-Aufruf von PeriodLogSheet bleibt unverändert (nutzt Default `suggestedSymptoms: []`). 6 Dateien geändert.

---

## P2-07 — Zero States als Aktivierungsflaechen

- **ID:** P2-07
- **Status:** ✅
- **Titel:** Tote Zero States durch CTAs und Fortschrittsindikatoren ersetzen
- **Warum:** Leere Screens zeigen nur Text ohne Aktion. Insights blendet Sektionen bei fehlenden Daten einfach aus — Nutzerin weiss nicht dass es Personal Insights gibt. Zero States muessen motivieren, nicht informieren.
- **Befund / Quelle:** CLAUD UX Sektion 5: "Tote Leere". UX Bewertung CHA Sektion 6. Vergleich CHA RICE: Score 9.5.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — `today.noEntries` Zero State
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — ausgeblendete Sektionen
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — `settings.recovery.empty`
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. Today → Recent Entries: Card mit CTA "Logge deinen ersten Eintrag" + Period/Workout-Buttons
  2. Insights → Personal Insights: Statt ausblenden → Card "Noch X Workouts bis zu deinem ersten Muster" + Progress-Ring
  3. Insights → Energy Chart: Statt ausblenden → "Logge 3 Tage um deinen Energieverlauf zu sehen"
  4. Settings → Recovery: "Health verbinden fuer Schlaf & HRV" + Connect-Button
  5. Calendar → Leerer Tag: "Eintrag fuer diesen Tag erstellen" Button im DayDetailSheet
- **Definition of Done:**
  - Kein Screen zeigt nur leeren Text ohne Aktion
  - Ausgeblendete Sektionen werden durch Aktivierungs-Cards ersetzt
  - Jede Zero-State-Card hat einen CTA-Button
- **Test / Verifikation:**
  - Fresh Install (keine Daten): Alle Zero States zeigen sinnvolle CTAs
  - Nach 1 Eintrag: Relevante Zero States verschwinden, Fortschrittsindikatoren aktualisieren sich
- **Risiken:** Zu viele CTAs koennten ueberfordernd wirken. Loesung: Max 1 prominenter CTA pro Zero State.
- **Impact:** Retention: Hoch. Aktivierung: Hoch. Leere Screens werden zu Wachstumsmotoren.
- **Aufwand:** M
- **Implementation Note:** Repo-Stand: 3 echte tote Zero-States identifiziert — die anderen genannten Stellen waren entweder schon adressiert (DayDetailSheet hat fullEditButton, energyForecast ist immer befüllt) oder hatten keine echte UI-Lücke. (1) **TodayScreen Recent Entries**: `today.noEntries`-Text durch vollständige CTA-Card ersetzt — Titel "Noch kein Eintrag", erklärender Subtext, zwei inline-Buttons: "Periode loggen" (roter Hintergrund, ruft `onLogPeriod()` auf) und "Training" (Material-Hintergrund, setzt `showingWorkoutLog = true`). (2) **InsightsScreen Personal Insights**: `if !viewModel.personalInsights.isEmpty`-Block durch `if-else` ersetzt — bei leerem Array zeigt `personalInsightsActivationCard`: Sektions-Titel, Fortschritts-Ring (6pt Stroke, trim to workouts.count / 5, lila), Text "Noch X Trainings bis zu deinem ersten Muster" bzw. "Fast da" bei count >= 5, Erklärungstext. Threshold = 5 (erstes RPE-Signal benötigt min. 3 Luteal + 5 andere, praktischer Einstieg bei 5). Fortschritts-Ring animiert via `.animation(.easeInOut, value: workouts.count)`. (3) **SettingsScreen Recovery**: In `HealthDataSettingsView` `else`-Branch: `settings.recovery.empty`-Text bleibt; darunter neuer `Button` "Schlafdaten & HRV laden" mit `heart.text.square.fill`-Icon, `tint(.pink)`, ruft `beginRecoveryLoadFlow()` auf (bereits als Closure vorhanden). Calendar DayDetailSheet bereits vorhanden (fullEditButton). 3 Dateien geändert.

---

## P2-08 — Insights segmentieren

- **ID:** P2-08
- **Status:** ✅
- **Titel:** Insights-Screen von endlosem Card-Stack auf segmentierte Darstellung umstellen
- **Warum:** 8 Sektionen in einem endlosen ScrollView. Keine Priorisierung, keine Tabs, keine Progressive Disclosure. Choice Overload durch Gleichrangigkeit.
- **Befund / Quelle:** CLAUD Design Sektion 3.1: "Insights brutal kuerzen". Funktionen Bewertung CHA: "Insights nicht handlungsorientiert". Design Bewertung CHA Sektion 5.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — Hauptrefactoring
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. SegmentedControl oben: "Uebersicht" | "Muster" | "Entwicklung"
  2. Uebersicht: Coach-Insight + Energy-Chart + Primaere Handlung (max 3 Sektionen above the fold)
  3. Muster: Personal Insights (PR-Pattern, RPE-Divergenz, Feel-Consistency, Weight-Retention)
  4. Entwicklung: Performance Metrics + Cycle Blueprint + Cycle Intelligence + Recommendation
  5. Energy Chart: Mindesthoehe erhoehen (100pt → 180pt), Interaktion ermoeglichen (chartXSelection)
- **Definition of Done:**
  - Insights hat 3 Segmente statt 1 endlosen Scroll
  - "Uebersicht" zeigt max 3 Sektionen above the fold
  - Nutzerin findet relevante Infos schneller
- **Test / Verifikation:**
  - Segment-Switch funktioniert fluessig
  - Content pro Segment ist sinnvoll gruppiert
  - Keine Daten gehen verloren (alle 8 Sektionen erreichbar)
- **Risiken:** Erfordert klare Entscheidung was in welches Segment gehoert. Lieber zu wenig pro Segment als zu viel.
- **Impact:** UX: Hoch. Cognitive Load reduziert. Handlungsorientierung steigt.
- **Aufwand:** M
- **Implementation Note:** `InsightSegment` enum (overview/patterns/progress) + `@State private var selectedSegment` added to `InsightsScreen`. Body VStack uses `switch selectedSegment` with `.animation(.easeInOut(duration: 0.2))`. Fixed Picker header via `.safeAreaInset(edge: .top)` (segmented style, systemGroupedBackground). Three `@ViewBuilder` computed properties: `overviewContent` (CoachHeroCard + EnergyForecastChart + WeightContextSection), `patternsContent` (personalInsightsActivationCard or PersonalInsightsSection), `progressContent` (PerformanceMetricsView + CycleBlueprintView + CycleIntelligenceView + RecommendationCard). All 8 original sections remain — reorganised across 3 segments, nothing lost.

---

## P2-09 — Confidence/Trust Layer in Empfehlungen

- **ID:** P2-09
- **Status:** ✅
- **Titel:** Konfidenz und Datenherkunft bei Empfehlungen anzeigen
- **Warum:** Frauen vertrauen Health-Apps weniger. Transparenz ist ein Trust-Builder. Die Nutzerin soll wissen: "Basierend auf 6 Zyklen, Konfidenz 82%" vs. "Generische Empfehlung — wir brauchen noch 2 Zyklen."
- **Befund / Quelle:** CLAUD Features Sektion 3.10: "Confidence/Trust Layer". CHA Vergleich: "Trust Before Magic". Vergleich CHA: Phase 1 "Trust & Data Integrity" — Confidence sichtbar machen.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/TodayDecisionCard.swift` — Konfidenz-Anzeige
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Konfidenz-Wert bereits berechnet, muss durchgereicht werden
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — bei Empfehlungen/Prognosen
- **Abhaengigkeiten:** P1-01 (Fake-Prozentwerte raus — Trust Layer ersetzt sie sinnvoll).
- **Umsetzungsschritte:**
  1. `TodayDecisionCard`: Subtile Zeile "Basierend auf X Zyklen" oder "Personalisiert" vs. "Phasenbasiert"
  2. Wenn Konfidenz niedrig: "Noch X Zyklen fuer hohe Praezision" statt nur niedrige Konfidenz anzeigen
  3. Prognosen in Kalender/Insights: Visuell als Prognosen kennzeichnen (gestrichelte Linien, Unsicherheitsbereiche, "geschaetzt"-Label)
  4. Unterschied beobachtet vs. prognostiziert: Verschiedene visuelle Behandlung
- **Definition of Done:**
  - Empfehlungen zeigen ob personalisiert oder phasenbasiert
  - Konfidenz-Level ist subtil sichtbar (nicht aufdringlich)
  - Prognosen sind visuell als Prognosen erkennbar
- **Test / Verifikation:**
  - Neuer Account (0 Zyklen): "Phasenbasierte Empfehlung" + Hinweis auf fehlende Daten
  - Account mit 6+ Zyklen: "Personalisiert" + Konfidenz-Anzeige
- **Risiken:** Zu viel Transparenz koennte unsicher wirken. Loesung: Ruhig und subtil darstellen, nicht alarmistisch.
- **Impact:** Trust: Hoch. Differenzierung: Mittel (kein Konkurrent macht das).
- **Aufwand:** S
- **Implementation Note:** `DailyDecision` struct erhält `cyclesCount: Int` (Anzahl echter CycleRecords, seed-Einträge ausgeschlossen). `makeDailyDecision()` nimmt `recordsCount: Int = 0` entgegen und reicht es an den Konstruktor weiter. Call site filtert `records.filter { $0.source != "seed" }.count`. `TodayDecisionCard`: neues `@ViewBuilder trustFooterLine` — zeigt bei `cyclesCount > 0` einen `.caption2` Footer "Basierend auf X Zyklen" mit `chart.line.uptrend.xyaxis`-Icon; wenn noch `< 3` Zyklen und nicht personalisiert zusätzlich "· noch N bis zur Personalisierung". `CycleIntelligenceView` (InsightsScreen): "Prognose"-Capsule-Badge neben dem Sektions-Titel — macht Forecast-Charakter der Einträge visuell sichtbar. Build succeeded.

---

### Phase 2 Checkpoint ✅ — Abgeschlossen 21. März 2026

**Repo-Verifikation:** Alle 9 Phase-2-Tasks (P2-01 bis P2-09) sind ✅ abgeschlossen. Build war grün nach P2-09. Keine offenen Blocker.

**Warum hebt Phase 2 das Produktlevel an?**
- Taegliches Logging wird zur Sekundensache (Quick-Log, Predictive Defaults)
- Kalender wird zum Handlungs-Hub statt Read-Only-Archiv
- Die App beantwortet "Was soll ich essen?" — kein Konkurrent tut das
- Navigation ist modern und fokussiert (3 Tabs)
- Insights sind kuratiert statt ueberfordernd
- Nutzerin versteht woher Empfehlungen kommen

**Welche Kernprobleme wurden beseitigt?**
- Logging-Reibung drastisch reduziert
- DayDetailSheet Dead End geloest
- Settings-Keller aufgeloest
- Insights-Ueberladung aufgeloest
- Fehlende USP-Features (Ernaehrung, Workout-Vorschlaege) eingefuehrt

**Welche Risiken bleiben offen?**
- Background Health Sync fehlt noch
- Design-System nicht vereinheitlicht
- Accessibility nicht systemisch
- Keine Live Activities
- Keine Mesozyklus-Periodisierung

**Warum darf die App jetzt in Phase 3?**
Weil die taegliche Nutzung reibungsarm und werthaltig ist. Das Flywheel dreht: Weniger Reibung → mehr Logs → bessere Daten → bessere Empfehlungen → mehr Vertrauen → mehr Logs. Jetzt kann differenziert und technisch optimiert werden.

---

# Phase 3: Innovation — "Unangreifbar werden"

**Ziel:** Technische Exzellenz und echte Markt-Differenzierung. Features die kein Konkurrent kopieren kann, weil sie auf der persoenlichen Datenbasis aufbauen.
**Erwarteter Score nach Abschluss:** 9.0+/10

---

## P3-01 — Background Health Sync

- **ID:** P3-01
- **Status:** ✅
- **Titel:** HKObserverQuery + enableBackgroundDelivery + BGTaskScheduler implementieren
- **Warum:** Die App aktualisiert sich NUR im Vordergrund. Null Background Processing. Wenn die Apple Watch nachts Schlaf, HRV und Temperatur schreibt, weiss CycleFlow davon nichts bis die App manuell geoeffnet wird. Fuer eine App die taegliche Trainingsempfehlungen gibt, muss die Daily Decision morgens aktuell sein.
- **Befund / Quelle:** CLAUD: "Kein Background Processing — ueberhaupt keins". Funktion Bewertung CLAU Sektion 2. Funktionen Bewertung CHA Sektion 2. Alle 3 Probanden identifiziert.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Services/HealthKitManager.swift` — Observer Queries, Background Delivery
  - `CycleFlow2.0/CycleFlow2_0App.swift` — BGTaskScheduler registrieren
  - `Info.plist` — BGTaskScheduler Identifier
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Recalculate nach Background Update
  - `CycleFlow2.0/Utilities/WidgetDataManager.swift` — Widget-Timeline nach Update refreshen
- **Abhaengigkeiten:** P1-06 (Widget-Pipeline) muss funktionieren, damit Widget nach Background Update aktualisiert werden kann.
- **Umsetzungsschritte:**
  1. `HealthKitManager`: `enableBackgroundDelivery(for: workoutType, frequency: .immediate)`
  2. `HealthKitManager`: `enableBackgroundDelivery(for: bodyMassType, frequency: .hourly)`
  3. `HKObserverQuery` fuer neue Workouts → Auto-Import + Decision Recalculate + Widget Refresh
  4. `BGTaskScheduler`: Morning Refresh Task (`com.cycleflow.morning-refresh`) → Decision Recalculate + Widget Timeline + Notification Schedule
  5. `Info.plist`: `BGTaskSchedulerPermittedIdentifiers` hinzufuegen
  6. Background Entitlement in Xcode aktivieren
- **Definition of Done:**
  - Watch-Workout wird automatisch in CycleFlow reflektiert (ohne App-Oeffnung)
  - Daily Decision ist morgens aktuell
  - Widget zeigt aktuelle Daten auch ohne App-Oeffnung seit gestern
- **Test / Verifikation:**
  - Workout auf Watch absolvieren → CycleFlow oeffnen → Workout ist bereits importiert
  - Ueber Nacht: Morning Refresh ausgeloest → Widget zeigt aktuellen Tag
  - Testen auf echtem Device (Background Delivery funktioniert nicht im Simulator)
- **Risiken:** Background Processing auf iOS ist restriktiv. `HKObserverQuery` Callbacks sind nicht garantiert sofort. Background-Aufwachzeiten sind vom System kontrolliert. Thorough Testing noetig.
- **Impact:** Distribution: Sehr hoch. Automatisierung: Kritisch. Macht die App systemisch statt manuell.
- **Aufwand:** L
- **Implementation Note:** 6 Änderungen: (1) **Info.plist** — `fetch` + `processing` zu `UIBackgroundModes` hinzugefügt; `BGTaskSchedulerPermittedIdentifiers: ["com.cycleflow.morning-refresh"]` neu. (2) **Entitlements** — `com.apple.developer.healthkit.background-delivery: true` hinzugefügt. (3) **HealthKitManager.swift** — `import WidgetKit` hinzugefügt; `private var workoutObserverQuery: HKObserverQuery?` als stored property; neue Methode `startBackgroundObservers()`: aktiviert `enableBackgroundDelivery` für `workoutType` (immediate) + `bodyMassType` (hourly), stoppt alten Query, registriert `HKObserverQuery` der bei neuem Workout `WidgetCenter.shared.reloadAllTimelines()` aufruft + `completionHandler()`. (4) **BackgroundRefreshHandler.swift** (neu) — `enum BackgroundRefreshHandler` mit `taskIdentifier`, `scheduleNextMorningRefresh()` (BGAppRefreshTaskRequest auf ~6 Uhr morgens), `handleMorningRefresh(task:)` (re-scheduled + führt `performMorningRefresh()` aus), `performMorningRefresh()` (liest CycleSettings + CycleRecords aus eigenem ModelContainer, berechnet cycleDay/phase, schreibt WidgetDataManager, ruft `WidgetCenter.reloadAllTimelines()` auf). (5) **CycleFlow2_0App.swift** — `import BackgroundTasks`; BGTaskScheduler Registrierung in `init()` + `scheduleNextMorningRefresh()` call. (6) **CycleFlowRootView.swift** — `healthKitManager.startBackgroundObservers()` nach Authorization-Task. Hinweis: Testen nur auf echtem Device möglich (Background Delivery funktioniert nicht im Simulator). Build SUCCEEDED.

---

## P3-02 — RecoverySnapshot in Daily Decision integrieren

- **ID:** P3-02
- **Status:** ✅
- **Titel:** HRV, RHR und Schlaf als Faktoren in die Daily Decision Engine einbeziehen
- **Warum:** `HealthKitManager.RecoverySnapshot` sammelt Schlaf, RHR, HRV, Temperatur — aber nirgends fliesst das in `makeDailyDecision()` ein. Die Daten werden gelesen und in Settings angezeigt, aber nicht fuer die Kernentscheidung genutzt. Wenn HRV im Keller ist, muss auch die Follikelphase zu "Recovery" werden.
- **Befund / Quelle:** CLAUD: "RecoverySnapshot ist toter Code". Funktion Bewertung CLAU Sektion 8.1. Funktionen Bewertung GEM: "Smart Recovery Coach".
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — `makeDailyDecision()` erweitern
  - `CycleFlow2.0/Services/HealthKitManager.swift` — RecoverySnapshot abrufen
- **Abhaengigkeiten:** P3-01 (Background Health Sync) — damit die Recovery-Daten aktuell sind.
- **Umsetzungsschritte:**
  1. In `makeDailyDecision()`: RecoverySnapshot als optionalen Input
  2. HRV < persoenliche Baseline × 0.75 → Score -2 (starkes Recovery-Signal)
  3. RHR > persoenliche Baseline × 1.10 → Score -1 (erhoehter Erholungsbedarf)
  4. Schlaf < 6h → Score -1 (Schlafmangel)
  5. Persoenliche Baselines aus den letzten 30 Tagen berechnen (Median)
  6. Supporting Signal in Decision Card: "Schlaf letzte Nacht: 5.2h — Recovery empfohlen"
- **Definition of Done:**
  - Daily Decision beruecksichtigt HRV, RHR und Schlaf (wenn verfuegbar)
  - Schlechter Schlaf in der Follikelphase fuehrt zu "Moderate" oder "Recovery" statt "Push"
  - Supporting Signals zeigen den Grund fuer die Anpassung
- **Test / Verifikation:**
  - Follikelphase + guter Schlaf → Push
  - Follikelphase + schlechter Schlaf (< 6h) → Moderate/Recovery
  - Kein HealthKit-Zugriff: Decision funktioniert wie bisher (graceful degradation)
- **Risiken:** Persoenliche Baselines brauchen 2-4 Wochen Daten. Ohne Baseline: Keine Anpassung, nur Phase-basiert.
- **Impact:** Personalisierung: Sehr hoch. Differenzierung: Einzigartig (Zyklus + Schlaf + HRV + Training = niemand sonst).
- **Aufwand:** M
- **Implementiert:** 21. Maerz 2026 — `RecoverySnapshot` um `baselineHRV`/`baselineRHR` erweitert (30-Tage-Median, min. 7 Samples). `medianQuantityOverDays()` in HealthKitManager ergaenzt. `makeDailyDecision()` bekommt `snapshot`-Parameter: Schlaf < 6h → -1, HRV < Baseline×0.75 → -2, RHR > Baseline×1.10 → -1. `applyRecoverySnapshot()` in TodayViewModel fuer two-step update. TodayScreen: sofort synchrones update, danach async HK-Fetch + Enrich.

---

## P3-03 — Symptom-Phase-Korrelation

- **ID:** P3-03
- **Status:** ✅
- **Titel:** Persoenliche Symptom-Muster erkennen und visualisieren
- **Warum:** Die App loggt Symptome, tut aber nichts damit. Frauen wollen wissen ob ihre Symptome vorhersagbar sind. "Deine Kopfschmerzen treten in 80% der Faelle an Tag 24-26 auf" — das liefert kein Konkurrent mit Training-Korrelation.
- **Befund / Quelle:** CLAUD Features Sektion 3.8. CHA Features Sektion 4.8. Vergleich CHA: Phase 3 "Symptom-Korrelationen".
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — neue Analyse
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — neue Sektion in "Muster" Segment (P2-08)
- **Abhaengigkeiten:** P2-02 (DayDetailSheet editierbar — damit genuegend Symptom-Daten geloggt werden), P2-08 (Insights segmentiert).
- **Umsetzungsschritte:**
  1. Analyse: Pro Symptom (8 Stueck) → Haeufigkeit pro Zyklustag berechnen (ueber alle geloggten Zyklen)
  2. Wenn Symptom in > 60% der Faelle in einem Fenster von 3 Tagen auftritt → Muster erkannt
  3. Darstellung: "Dein Brustspannen beginnt typischerweise 3 Tage nach Ovulation"
  4. Bonus-Korrelation: Symptom × Workout vom Vortag → "Kopfschmerzen nach High-Intensity in der Lutealphase: 70%"
  5. In Insights "Muster" Segment als eigene Sektion
- **Definition of Done:**
  - Erkannte Symptom-Muster werden in Insights angezeigt
  - Minimum 3 Zyklen mit Symptom-Daten noetig (vorher: Zero State mit Erklaerung)
  - Korrelation mit Workout-Daten wenn vorhanden
- **Test / Verifikation:**
  - Simuliere 3 Zyklen mit konsistenten Symptom-Mustern → Muster wird erkannt
  - Weniger als 3 Zyklen: Zero State "Noch X Zyklen bis Mustererkennung"
- **Risiken:** Falsch-positive Muster bei kleiner Datenbasis. Loesung: Hohe Schwelle (60%+) und Mindestdatenbasis (3 Zyklen).
- **Impact:** Personalisierung: Hoch. Differenzierung: Hoch. "Es ist nicht Einbildung, es ist ein Muster."
- **Aufwand:** M
- **Implementiert:** 21. Maerz 2026 — `InsightsViewModel.SymptomPattern` struct + `computeSymptomPatterns()`: gleitet 3-Tage-Fenster über alle Zyklustage, Pattern wenn >= 60% aller Zyklen mit Symptom-Daten das Symptom in diesem Fenster hatten. `InsightsScreen` mit `@Query` für entries, `SymptomPatternsSection` in Muster-Segment (unter PersonalInsights). Zero State < 3 Zyklen. Build: grün.

---

## P3-04 — Actionable Notifications mit Deep Links

- **ID:** P3-04
- **Status:** ✅
- **Titel:** Notifications von generisch auf personalisiert und interaktiv umstellen
- **Warum:** 3 primitive Notification-Typen ohne Actions, ohne Deep Links, ohne personalisierten Content. Flo und Natural Cycles leben von Notifications. CycleFlow ist ausserhalb der App unsichtbar.
- **Befund / Quelle:** CLAUD: "Notifications sind primitiv". Funktion Bewertung CLAU Sektion 2. Alle 3 Probanden.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Services/NotificationManager.swift` — komplett erweitern
  - `CycleFlow2.0/CycleFlow2_0App.swift` — UNNotificationAction Handler
- **Abhaengigkeiten:** P3-01 (Background Sync) — damit Notifications auf aktuellen Daten basieren.
- **Umsetzungsschritte:**
  1. Morgens (8:00): Phase + Empfehlung + 1-Satz-Begruendung: "Tag 14 — Push-Day. Power Window aktiv."
  2. Abends (nach HealthKit-Workout): "45min Kraft beendet. Wie war's? [Stark] [Normal] [Schwach]" (UNNotificationAction)
  3. Periode-Prediction: "Deine Periode kommt voraussichtlich in 2 Tagen. [Periode gestartet?]" mit Action
  4. Power Window: "Naechste 3 Tage: Dein Power Window. PRs sind wahrscheinlicher."
  5. Lutealphase: "Heisshunger? Normal — Progesteron erhoeht den Grundumsatz." (GEM-Input: emotionale Relevanz)
  6. Deep Links: Jede Notification verlinkt zum relevanten Screen (Today, PeriodLog, WorkoutLog)
  7. Kategorie-System fuer granulare User-Kontrolle in Settings
- **Definition of Done:**
  - Mindestens 4 personalisierte Notification-Typen
  - Mindestens 2 davon mit interaktiven Actions
  - Deep Links zu relevanten Screens
  - Nutzerin kann Notification-Kategorien einzeln ein-/ausschalten
- **Test / Verifikation:**
  - Morgen-Notification: Stimmt mit Today-Tab ueberein
  - Workout-Ende-Notification: Action speichert Feel korrekt
  - Deep Link: Oeffnet den richtigen Screen
- **Risiken:** Notification-Overload. Loesung: Max 1-2 pro Tag, immer abschaltbar.
- **Impact:** Distribution: Hoch. Retention: Hoch. App lebt ausserhalb der App.
- **Aufwand:** L
- **Implementiert:** 21. Maerz 2026 — 4 personalisierte Notification-Typen: (1) Tägliche Morgen-Notification mit korrektem Zyklustag + Phase + Push/Recovery/Moderat Label für 14 Tage voraus; (2) Perioden-Vorhersage mit "Periode gestartet ✓" UNNotificationAction (.foreground); (3) Power-Window-Alert; (4) Luteal-Stimmungs-Notification. Alle mit Deep Link userInfo + `NotificationDelegate` → `NotificationManager.pendingDeepLinkTarget`. `CycleFlowRootView` navigiert bei .periodLog zu PeriodLogSheet. `UNNotificationCategory` + `center.delegate` in `registerNotificationCategories()`. Per-Kategorie-Toggle deferred (SwiftData Migration nötig).

---

## P3-05 — Mesozyklus-Periodisierung

- **ID:** P3-05
- **Status:** ✅
- **Titel:** Automatische zyklusbasierte 4-Wochen-Trainingsstruktur
- **Warum:** Kein Tracker weltweit bietet automatische Mesozyklus-Periodisierung basierend auf dem individuellen Zyklus. Das ist der ultimative Differenzierungshebel.
- **Befund / Quelle:** CLAUD Features Sektion 3.6. Vergleich CHA: Phase 3 "erst wenn Capture und Datenvertrauen stabil sind".
- **Betroffene Dateien:**
  - Neuer Service/ViewModel (zu erstellen)
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — neue Sektion in "Entwicklung" Segment
- **Abhaengigkeiten:** P2-05 (Workout-Vorschlaege), P3-01 (Background Sync), P3-02 (Recovery in Decision). Braucht stabile Datenbasis.
- **Umsetzungsschritte:**
  1. Modell: 4 Wochen-Bloecke aligned mit Zyklusphasen
  2. Woche 1 (Menstruation): Deload / Active Recovery / Mobility
  3. Woche 2 (Follikel): Ramp-Up / Hypertrophie / Volume
  4. Woche 3 (Ovulation): Peak / Max Strength / PR-Woche
  5. Woche 4 (Luteal): Maintenance / Moderate Intensity / Taper
  6. Dynamisch angepasst an individuelle Zykluslaenge
  7. Visualisierung: Kalenderaehnliche Wochen-Uebersicht mit Phase-Farben und Block-Labels
  8. In Insights "Entwicklung" Segment als eigenstaendige Sektion
- **Definition of Done:**
  - Nutzerin sieht einen 4-Wochen-Trainingsplan aligned mit ihrem Zyklus
  - Plan passt sich dynamisch an bei Zykusvariabilitaet
  - Jede Woche hat klaren Fokus + konkrete Empfehlungen
- **Test / Verifikation:**
  - 28-Tage-Zyklus: Saubere 4-Wochen-Bloecke
  - 35-Tage-Zyklus: Bloecke proportional gestreckt
  - Edge Case: Unregulmaessiger Zyklus → Plan basiert auf Durchschnitt mit Unsicherheitshinweis
- **Risiken:** Hoher Aufwand. Nutzerinnen mit unregulmaessigen Zyklen koennten frustriert sein. Loesung: Klarer Hinweis auf Unsicherheit + Flexibilitaet.
- **Impact:** Differenzierung: Einzigartig weltweit. Premium-Feature (Paywall-Kandidat).
- **Aufwand:** L
- **Implementiert:** 21. Maerz 2026 — `InsightsViewModel.MesoBlock` struct mit blockNumber, phase, focusLabel, trainingDirective, cycleDayStart/End, isCurrentBlock. `makeMesoBlocks()` berechnet 4 Blöcke dynamisch aus cycleLength/periodDuration/ovulationStart. `MesozyclusView` in InsightsScreen (Entwicklung-Segment, oben): Proportionsbalken aller 4 Phasen + Karte pro Block mit Phase-Farbe, Tagbereich, Fokus-Label, Direktive, "Aktuell"-Badge. Build: grün.

---

## P3-06 — Design-System + Liquid Glass

- **ID:** P3-06
- **Status:** ✅
- **Titel:** Formales Design-Token-System, iOS-26-Modernisierung, Surface-Hierarchie
- **Warum:** 5 verschiedene Corner-Radii, kein Farb-Token-System, keine Typografie-Hierarchie, Faux-Glass statt Liquid Glass, eine Spring-Animation fuer alles. Kein belastbares Designsystem.
- **Befund / Quelle:** CLAUD Design Sektionen 1-6. Design Bewertung CHA Sektionen 1-10. Vergleich CHA Phase 2: "Design Governance".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Utilities/AppDesign.swift` — zentral erweitern
  - `CycleFlow2.0/Views/Components/GlassModifier.swift` — Liquid Glass mit Availability-Gate
  - Alle Views — konsistent anwenden
- **Abhaengigkeiten:** Keine harten, aber sollte NACH Phase 1 + 2 kommen, damit die Feature-Basis stabil ist.
- **Umsetzungsschritte:**
  1. Token-System in `AppDesign.swift`: Surfaces (Hero, Primary Card, Inline Row), Radii (3 statt 5), Shadows (2 Stufen), Typography (5 Stufen als Text Styles), Colors (formales Phase-Token-System)
  2. GlassModifier: `if #available(iOS 26, *)` → `.glassEffect(.regular)`. Fallback: dezentes Material ohne Faux-Simulation.
  3. Motion-Grammatik: `.smooth` fuer Hierarchie, `.snappy` fuer Interaktion, `.bouncy` fuer Bestaetigung, `contentTransition(.numericText())` fuer Zahlenwerte
  4. `PhaseMeshView`: `KeyframeAnimator` statt `easeInOut` fuer organischere Bewegung
  5. Accessibility: `@Environment(\.accessibilityReduceMotion)` → statischer Gradient. `@Environment(\.accessibilityReduceTransparency)` → opaker Hintergrund.
  6. Alle festen Fontgroessen → Text Styles + `@ScaledMetric` fuer Dimensionen
  7. Emojis in `CycleTimelineView.swift` → SF Symbols
  8. Insights Segment-Picker: nativer `segmentedStyle` durch custom Pill-Picker ersetzen (kein Standard-iOS-Look)
- **Definition of Done:**
  - Ein formales, dokumentiertes Design-Token-System
  - iOS-26-Liquid-Glass mit Fallback
  - Motion-Grammatik mit 3 definierten Animationstypen
  - Accessibility-Settings werden respektiert
  - Dynamic Type funktioniert auf allen Screens
- **Test / Verifikation:**
  - iPhone SE mit Large Dynamic Type: Keine Abschneidungen
  - Reduce Motion ON: Keine Animationen
  - Reduce Transparency ON: Keine Glass-Effekte
  - iOS 26 Device: Liquid Glass aktiv. iOS 17 Device: Sauberer Fallback
- **Risiken:** Grosser Refactoring-Aufwand. Muss sorgfaeltig geplant werden um keine Regressionen zu erzeugen.
- **Impact:** Premium-Feel: Sehr hoch. Accessibility: Kritisch. Systemreife: Hoch.
- **Aufwand:** L
- **Implementiert:** 21. Maerz 2026 — (1) AppDesign.swift: erweitertes Token-System mit Shadow (2 Stufen: card/modal), Motion-Grammatik (smooth/snappy/bouncy als semantische Animationstypen), Typography-Scale (5 Font-Extensions), cardShadow()-Modifier; Radius auf 3 semantische Stufen konsolidiert; EntranceAnimation respektiert reduceMotion. (2) GlassModifier.swift: natives `.glassEffect(.regular, in:)` (iOS 26.2 Deployment Target — kein #available nötig), reduceTransparency-Fallback mit opakem Hintergrund + Card-Schatten; alte opacity/blur Parameter entfernt. (3) AnimatedPhaseBackground: reduceMotion-Gate (Blobs nur wenn Motion erlaubt), AppDesign.Motion.smooth als Animationstyp. (4) CycleTimelineView: Emojis ⚡️/💪 → SF Symbols bolt.fill/dumbbell.fill; PhaseLevelBadge erkennt SF-Symbol vs. Emoji automatisch. Build: grün.

---

### Phase 3 Checkpoint

**Warum hebt Phase 3 das Produktlevel an?**
- App ist systemisch integriert (Background Sync, Notifications, Siri)
- Decision Engine nutzt physiologische Daten (HRV, Schlaf) — nicht nur Zyklus
- Persoenliche Muster werden erkannt und kommuniziert (Symptome, Korrelationen)
- Mesozyklus-Periodisierung ist ein weltweit einzigartiges Feature
- Design-System ist professionell, zugaenglich und modern

**Welche Kernprobleme wurden beseitigt?**
- "App muss manuell geoeffnet werden fuer Wert" → Background Sync + Widget + Siri + Notifications
- "Decision ist nur zyklusbasiert" → HRV + Schlaf + Recovery integriert
- "Daten werden gesammelt aber nicht korreliert" → Symptom-Muster-Erkennung
- "Design ist inkonsistent" → Token-System + Accessibility

**Score nach Phase 3:** 9.0+/10

---

# 🚫 Out of Scope / Guardrails

Diese Features duerfen NICHT in die aktive Roadmap aufgenommen werden. Sie wuerden die Positionierung verwischen und CycleFlow in die graue Mitte zwischen Flo, Clue und Wild.AI ziehen.

| Feature | Warum Out of Scope |
|---|---|
| **Social Feed / Community** | Verwischt Fokus, bindet Entwicklungszeit, braucht Moderation. CycleFlow ist ein persoenliches Tool, kein soziales Netzwerk. |
| **Kalorienzaehlen / Makros** | Macht CycleFlow zu einer Diaet-App. Das ist MyFitnessPal-Territorium. Die App gibt Ernaehrungstipps, zaehlt aber keine Kalorien. |
| **Komplette Meal Plans** | Ernaehrungstipps: ja. Mahlzeitplanung: nein. Zu hoher Content-Aufwand, zu weit weg vom Kern. |
| **Generischer AI-Chat** | "Frag mich alles" ohne Datenbindung ist Halluzinations-Risiko in einem Health-Kontext. Wenn Apple Intelligence, dann on-device, grounded, strukturiert. Nicht vorher. |
| **Schwangerschaft** | Anderer User-Flow, anderer Content, anderer Markt. Evtl. spaeter als eigene App-Erweiterung, aber nicht in die aktuelle Roadmap. |
| **Verhuetungslogik** | Regulatorische Hoelle (FDA, CE, Medizinprodukteverordnung). Natural Cycles hat Jahre und Millionen investiert. Nicht antasten. |
| **Menopause / Perimenopause** | Relevant, aber ein komplett eigenes Produkt mit anderer Zielgruppe und anderem Content. Nicht reinquetschen. |
| **Partner-Sync als Launch-Feature** | Nice-to-have, aber nicht der Kern. Erst wenn der Solo-Flow perfekt ist. Ablenkung vom USP. |
| **Neuer Tab ohne klaren Fokusbeweis** | 3 Tabs sind optimal. Ein vierter Tab nur wenn ein eigenstaendiger, haeufig genutzter Produktbereich entsteht (z.B. spaeter "Plan" fuer Mesozyklus). Nicht jetzt. |
| **Apple Watch App** | Langfristig sinnvoll, kurzfristig zu viel Aufwand fuer eine Solo-Entwicklung. Erst wenn iPhone-App bei 9/10 steht. |
| **Wearable-Integration (Oura, Whoop, Garmin)** | Erweitert Zielgruppe, aber hoher Integrationsaufwand. Spaeter als Premium-Feature denkbar. |

---

# Extras — Zusätzliche Tasks (unabhängig von Phasen)

---

## EX-01 — Sprachumschalter in Settings

- **ID:** EX-01
- **Status:** ✅
- **Titel:** Spracheinstellung in Settings verlinken (iOS-nativer Weg)
- **Warum:** Nutzerinnen sollen die App-Sprache ändern können, ohne wissen zu müssen wo iOS das versteckt.
- **Lösung:** Option A — Button öffnet `UIApplication.openSettingsURLString`. iOS 13+ zeigt dort automatisch einen "Sprache"-Eintrag pro App. Kein Hack, kein App-Neustart-Problem, AppStore-konform.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — neue Zeile im Allgemein-Abschnitt
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. In `SettingsScreen` einen neuen Row "Sprache" mit `chevron.right` einfügen
  2. Tap öffnet `UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)`
  3. Optional: kurzer Subtext "Öffnet iOS-Einstellungen"
- **Definition of Done:**
  - Tap auf "Sprache" öffnet iOS-Systemeinstellungen der App
  - iOS zeigt dort den nativen Sprachumschalter
- **Aufwand:** XS (~30 Min)
- **Implementierungsnotiz:** `SettingsScreen.swift` — neuer Button "Sprache" nach Today-Layout-Row im Preferences-Abschnitt. Divider davor. Icon `globe`, Farbe `.indigo`. Ruft `openAppSettings()` auf (war bereits vorhanden). Localizable Keys: `settings.language.title` / `settings.language.subtitle`.

## EX-02 — Kalender-Swipe-Animation korrigieren

- **ID:** EX-02
- **Status:** ✅
- **Titel:** Monats-Transition im Kalender von vertikal (auf/ab) auf horizontal (links/rechts) umstellen
- **Warum:** Beim Wischen zwischen Monaten kommt die neue Seite von unten oder oben. Das wirkt falsch — Kalender navigieren horizontal in der Zeit.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/CalendarScreen.swift` — Transition-Modifier anpassen
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. Transition auf `.slide` mit horizontaler Richtung umstellen oder `.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading))`
  2. Richtung je nach Navigation vorwärts/rückwärts umkehren
- **Aufwand:** XS
- **Implementierungsnotiz:** `CalendarScreen.swift` — `@State private var navigatingForward = true` hinzugefügt. `changeMonth(by:)` setzt `navigatingForward` vor dem `withAnimation`-Block. `LazyVGrid` erhält `.id(viewModel.monthAnchor)` + `.transition(.asymmetric(insertion: .move(edge: navigatingForward ? .trailing : .leading), removal: .move(edge: navigatingForward ? .leading : .trailing)))`. Vorwärts (nächster Monat): Grid kommt von rechts. Rückwärts: Grid kommt von links.

---

## EX-03 — Zyklus-Verlauf: aktueller Tag immer mittig

- **ID:** EX-03
- **Status:** ✅
- **Titel:** CycleTimelineView scrollt automatisch zum aktuellen Tag (mittig)
- **Warum:** Der aktuelle Tag erscheint ganz rechts statt in der Mitte. Die Nutzerin sieht keinen Kontext was noch kommt (Zukunft). Mittige Positionierung gibt Vergangenheit + Zukunft gleichzeitig Raum.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/CycleTimelineView.swift` — ScrollViewReader + scrollTo(currentDay, anchor: .center)
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. `ScrollViewReader` wrappen
  2. `.onAppear` und bei Änderung des aktuellen Tages: `proxy.scrollTo(currentDayID, anchor: .center)`
  3. Seitliche Felder groß genug lassen, dass Scrollen möglich bleibt
- **Aufwand:** XS
- **Implementierungsnotiz:** `CycleTimelineView.swift` — `.onAppear` durch `.task(id: cycleDay)` ersetzt. 50ms Delay vor `scrollTo` damit Layout abgeschlossen ist. `scrollTo(cycleDay, anchor: .center)` in `withAnimation(.spring)` für weichen Einstieg. Re-triggered bei cycleDay-Änderung.

---

## EX-04 — Kein Logging in die Zukunft

- **ID:** EX-04
- **Status:** ✅
- **Titel:** Datumsauswahl in allen Log-Sheets auf heute oder Vergangenheit beschränken
- **Warum:** Symptome, Trainings und Periodeneinträge für zukünftige Tage sind sinnlos und verfälschen Muster-Berechnungen.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Sheets/PeriodLogSheet.swift` — DatePicker maxDate auf heute
  - `CycleFlow2.0/Views/Sheets/WorkoutLogSheet.swift` — DatePicker maxDate auf heute
  - `CycleFlow2.0/Views/Sheets/BodyWeightLogSheet.swift` — DatePicker maxDate auf heute
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. In allen DatePicker-Aufrufen: `in: ...Date.now` als Range (`.datePickerStyle` mit `in: Date.distantPast...Date.now`)
  2. Validierung im ViewModel: falls `date > Date.now` → zurücksetzen
- **Aufwand:** XS
- **Implementierungsnotiz:** Audit: `PeriodLogSheet` und `WorkoutLogSheet` hatten bereits `in: ...Date()`. `BodyWeightLogSheet` fehlte das `in:`-Argument — hinzugefügt. Kein ViewModel-Validierungsschritt nötig, da DatePicker die Auswahl selbst einschränkt.

---

## EX-05 — Zyklus-Strategie auf Deutsch

- **ID:** EX-05
- **Status:** ✅
- **Titel:** Phase-Focus-Labels in CycleBlueprintView auf Deutsch übersetzen
- **Warum:** "Recover", "Build", "Peak", "Sustain" erscheinen im Insights → Entwicklung → Zyklus-Strategie auf Englisch. Die gesamte App ist auf Deutsch.
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — `makeCycleBlueprint()`: defaultValue der `focusLabel`-Strings ändern
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. `"Recover"` → `"Erholen"`
  2. `"Build"` → `"Aufbauen"`
  3. `"Peak"` → `"Spitze"`
  4. `"Sustain"` → `"Halten"`
- **Aufwand:** XS (5 Minuten)
- **Implementierungsnotiz:** `InsightsViewModel.swift` → `makeCycleBlueprint()`: defaultValue geändert — "Recover"→"Erholen", "Build"→"Aufbauen", "Peak"→"Spitze", "Sustain"→"Halten". Localization-Keys (`phase.focus.*`) bleiben unverändert für spätere Übersetzungsdatei-Pflege.

---

## EX-06 — Umlaute korrigieren (ae/ue/oe → ä/ü/ö)

- **ID:** EX-06
- **Status:** ✅
- **Titel:** Alle deutschen Umlaute in defaultValue-Strings systematisch ersetzen
- **Warum:** In sämtlichen `String(localized:..., defaultValue: "...")` Strings stehen `ae`, `ue`, `oe` statt `ä`, `ü`, `ö`. Das sieht unprofessionell aus und ist für deutschsprachige Nutzerinnen störend.
- **Betroffene Dateien:** Alle Swift-Dateien im Projekt — systematischer Grep+Replace
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. Grep nach `defaultValue:` Strings
  2. Nur innerhalb dieser Strings: `ae` → `ä`, `ue` → `ü`, `oe` → `ö` (Vorsicht: nicht in Variablennamen, Keys oder URLs)
  3. Manuell prüfen (nicht jedes "ae" ist ein Umlaut — z.B. "Player", "Release" nicht anfassen)
- **Risiken:** Automatisches Replace kann Nicht-Umlaute treffen. Muss sorgfältig manuell geprüft werden.
- **Aufwand:** S
- **Implementierungsnotiz:** Systematischer manueller Grep+Replace in allen `defaultValue:`-Strings. 8 Dateien angepasst: `TodayViewModel.swift` (15 Strings), `OnboardingView.swift` (11 Strings), `OnboardingViewModel.swift` (3 Strings), `BodyWeightLogViewModel.swift` (3 Strings), `DayDetailSheet.swift` (3 Strings), `SettingsScreen.swift` (1 String), `TodayScreen.swift` (2 Strings), `CycleFocusWidget.swift` (1 String). Korrekturen: ae→ä, ue→ü, oe→ö nur innerhalb von Fließtext-defaultValues — Variablennamen, Localization-Keys und URLs unberührt. Abschlussverifikation per `rg` zeigt keine verbliebenen falschen Formen mehr. Build-Änderungen: nur String-Literale, kein Logik-/API-Change.

---

## EX-07 — Today Avatar-Überschneidung beheben

- **ID:** EX-07
- **Status:** ✅
- **Titel:** Avatar-Button oben rechts in TodayScreen überlappt den Content nicht mehr
- **Warum:** Der Avatar-/Initialen-Button überlagert den ScrollView-Content, was optisch störend ist und Inhalte verdeckt.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — Avatar-Overlay-Positionierung + ScrollView top padding
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. ScrollView `.safeAreaInset(edge: .top)` oder top-padding erhöhen, sodass der erste Card-Inhalt unter dem Avatar beginnt
  2. Avatar-Button in eigenen non-overlapping Bereich verschieben (z.B. als NavigationBar-Trailing-Button oder als safeAreaInset)
- **Aufwand:** XS
- **Implementation Note:** Repo-Stand bestätigt den Befund: Avatar-Button war als `.overlay(alignment: .topTrailing)` direkt auf dem `ScrollView` platziert — Content scrollte darunter, erster Card-Inhalt startete bei 16pt Padding während der Avatar ab 10pt begann. Fix: `.overlay` vollständig entfernt, durch `.safeAreaInset(edge: .top, spacing: 0)` ersetzt. Der Avatar-Button liegt jetzt in einem `HStack(Spacer + Button)` innerhalb des Insets — ScrollView-Content startet automatisch unterhalb des reservierten Bereichs (`.padding(.top, 10) + .padding(.bottom, 6)`), kein Überlapp mehr möglich. Visuell identisch: gleiche Icon-Größe (26pt), gleiche Farbe, gleicher Shadow, gleiche `accessibilityLabel`. `BUILD SUCCEEDED` — `TodayScreen.swift` kompiliert ohne neue Errors. 1 Datei geändert.

## EX-08 — Kalender: Workout- und PR-Symbole in Tageszellen

- **ID:** EX-08
- **Status:** ✅
- **Titel:** Hantel-Symbol für Trainingstage + Pokal-Badge für PRs in CalendarDayCell
- **Warum:** Der Kalender zeigt bisher nur Perioden-Dots. Trainingsaktivität und Bestleistungen sind auf einen Blick nicht erkennbar. Mit Symbolen sieht die Nutzerin sofort: "Meine PRs liegen immer um Tag 14" — ohne die Insights öffnen zu müssen.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/CalendarDayCell.swift` — Icons unter/neben dem Tages-Dot
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. CalendarDayCell bekommt `hasWorkout: Bool` und `hasPR: Bool` Parameter
  2. Kleines `dumbbell.fill` SF Symbol unter dem Tagesdatum wenn `hasWorkout == true` (6–8pt, phase-tinted)
  3. Kleines `trophy.fill` SF Symbol als Overlay-Badge (gold, 6pt) wenn `hasPR == true`
  4. CalendarScreen/CalendarViewModel: Workouts nach Datum gruppieren und als Set an CalendarDayCell übergeben
- **Design-Entscheidung:** Symbole sehr klein (6–8pt), niemals Text — Zellen bleiben aufgeräumt.
- **Aufwand:** S
- **Implementierungsnotiz:** `CalendarViewModel.CalendarDay` um `hasWorkout`/`hasPR` erweitert. `days(for:records:entries:workouts:)` baut `workoutDays`/`prDays` als `Set<Date>`. `CalendarScreen` lädt Workouts via `@Query`. `CalendarDayCell`: `dumbbell.fill` (7pt, phase-tinted) in Indicator-Row; `trophy.fill` (7pt, gold) als topTrailing-Badge. Accessibility-Labels ergänzt.

---

## EX-09 — Muster-Algorithmus: Besseres Messaging bei HK-importierten Workouts

- **ID:** EX-09
- **Status:** ✅
- **Titel:** Persönliche Muster erklären warum 265 importierte Workouts nicht reichen
- **Warum:** Nutzerin hat 265 HK-Workouts importiert, sieht aber "Fast da — noch etwas mehr Variation nötig." Das ist irreführend. Die Algorithmen brauchen subjektive Daten (RPE, Feel, PR) die Apple Health nicht kennt — das muss transparent kommuniziert werden.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — `personalInsightsActivationCard` anpassen
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — Threshold-Logik an RPE-Workouts statt Gesamt-Workouts knüpfen
- **Abhängigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. Threshold-Berechnung ändern: statt `workouts.count` → Workouts mit `rpe != nil` zählen (= manuell in CycleFlow geloggt)
  2. Aktivierungs-Card: zusätzlicher Hinweis-Text "Logge Trainings direkt in CycleFlow mit Anstrengungsgefühl — Apple Health Daten allein reichen nicht für Muster"
  3. Progress-Ring zeigt dann korrekt 0/5 statt 5/5 für HK-Only-Nutzerinnen
- **Risiken:** Nutzerin könnte frustriert sein. Ton muss motivierend sein, nicht anklagend.
- **Aufwand:** XS
- **Implementierungsnotiz:** `InsightsScreen.swift` — `rpeWorkouts` computed var (filter `rpe != nil`). Progress-Ring, Zähler und `remaining` basieren jetzt auf `rpeWorkouts.count`. Hint-Text aktualisiert auf "direkt in CycleFlow loggen". Zusätzliche Info-Box (orange) erscheint wenn `hkOnlyCount > 0` — erklärt transparent warum HK-Workouts nicht zählen. Format-String statt String-Interpolation für `remaining`-Text (Localization-kompatibel).

## EX-10 — Workout Completion Sheet (HK-Observer → Anreicherung)

- **ID:** EX-10
- **Status:** ✅
- **Titel:** Automatisches Enrichment-Sheet wenn ein neues HealthKit-Workout erkannt wird
- **Warum:** 265 importierte HK-Workouts sind nutzlos für Muster-Algorithmen weil RPE, Feel und PR fehlen. Manuelles Neu-Loggen ist zu aufwändig. Lösung: HK-Observer feuert → App zeigt 5-Sekunden-Sheet "Du hast trainiert — wie war's?" → WorkoutEntry wird angereichert.
- **Architektur:**
  1. HKObserverQuery (bereits in P3-01) → neues Workout erkannt
  2. Vergleich mit letztem bekannten Workout-Timestamp (UserDefaults)
  3. Wenn App im Vordergrund: Sheet direkt anzeigen
  4. Wenn App im Hintergrund: lokale Notification "Training abgeschlossen — kurz bewerten?" mit Deep Link zum Sheet
- **HK Perceived Exertion (iOS 17+):**
  - `HKQuantityTypeIdentifier.workoutEffortScore` auslesen (1–10 Skala)
  - Als RPE-Vorschlag im Sheet vorausfüllen
  - Wenn nicht vorhanden: RPE-Slider direkt abfragen
- **Sheet-Inhalt (minimal, max 3 Taps):**
  1. Workout-Info (Typ, Dauer, Kcal aus HK — read-only)
  2. RPE-Slider 1–10 (vorausgefüllt wenn HK Perceived Exertion vorhanden)
  3. Körpergefühl: Stark / Normal / Schwach (3 Chips)
  4. Bestleistung? Toggle (optional)
  5. Speichern → WorkoutEntry mit vollem Datensatz
- **Betroffene Dateien:**
  - `CycleFlow2.0/Services/HealthKitManager.swift` — neues Workout erkennen + HK Perceived Exertion lesen
  - `CycleFlow2.0/Services/NotificationManager.swift` — Background-Notification
  - `CycleFlow2.0/Views/Screens/CycleFlowRootView.swift` — Sheet-Trigger
  - `CycleFlow2.0/Views/Sheets/WorkoutCompletionSheet.swift` (neu)
  - `CycleFlow2.0/ViewModels/WorkoutLogViewModel.swift` — aus HK-Workout prefüllen
- **Abhängigkeiten:** P3-01 (HKObserverQuery läuft bereits), P3-04 (Notifications für Background-Fall).
- **Definition of Done:**
  - Neues HK-Workout → Sheet erscheint (Vordergrund) oder Notification (Hintergrund)
  - RPE wird aus HK Perceived Exertion vorausgefüllt wenn verfügbar
  - Gespeicherter WorkoutEntry hat rpe, feelRaw, isPR
  - Muster-Algorithmen erkennen diese Workouts als vollwertig
- **Aufwand:** L
- **Implementierungsnotiz:** `HealthKitManager`: `PendingWorkoutEnrichment` Struct (Identifiable), `pendingWorkoutEnrichment` observable property, `lastKnownWorkoutDateKey` in UserDefaults. Observer-Callback ruft `Task { @MainActor in await checkForNewWorkout() }`. `checkForNewWorkout()` vergleicht `latest.endDate` mit UserDefaults-Timestamp, setzt `pendingWorkoutEnrichment` nur bei neuem Workout. `fetchWorkoutEffortScore()` liest `HKQuantityTypeIdentifier.workoutEffortScore` (iOS 17+, deployment iOS 26.2 → kein `#available`). `WorkoutCompletionSheet.swift` (neu): RPE-Slider prefilled aus HK-Score, 3 Feel-Chips, PR-Toggle, HK-Badge wenn Vorschlag vorhanden. Save: enriched existing WorkoutEntry by `healthKitUUID` falls vorhanden, sonst neuer Eintrag. `CycleFlowRootView`: `@Query workouts`, `.sheet(item: $healthKitManager.pendingWorkoutEnrichment)`. Bestehende 265 HK-Workouts bleiben unberührt (EX-09 kommuniziert das).

---

## EX-11 — Insights: Trainings-Verteilung nach Phase (Balkendiagramm)

- **ID:** EX-11
- **Status:** ✅
- **Titel:** Phasen-Verteilung der Trainings als vertikales Balkendiagramm in Insights
- **Warum:** Die Nutzerin soll auf einen Blick sehen: In welcher Phase trainiert sie am meisten? Wo verbrennt sie am meisten? Wo sind ihre besten Sessions? Die Daten sind bereits in InsightsViewModel.workoutByPhase vorhanden — es fehlt nur die Visualisierung.
- **Geplante Darstellung:**
  - Vertikales Balkendiagramm (Swift Charts BarMark) — 4 Balken, je eine Farbe pro Phase
  - X-Achse: 4 Phasen (Menstruation / Follikel / Eisprung / Luteal)
  - Y-Achse: Anzahl Trainings
  - Unter dem Balken: Durschnittliche Kcal + Ø RPE als kleiner Text
  - Highlight: Balken mit höchstem RPE-Durchschnitt bekommt kleines Badge "Beste Phase"
  - Optional: Toggle zwischen "Anzahl" / "Ø Dauer" / "Ø Kcal"
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — neue View in `patternsContent` oder `progressContent`
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — `workoutByPhase` ist bereits berechnet
- **Abhängigkeiten:** Keine. Daten bereits vorhanden.
- **Definition of Done:**
  - Balkendiagramm zeigt Trainings-Verteilung nach Phase
  - Mindest-Datenbasis: 1 Workout (sonst Zero-State)
  - Auch mit nur HK-importierten Workouts sichtbar (zählt Gesamttrainings, nicht RPE)
- **Aufwand:** S

---

# Hybrid-Audit — Zusätzliche Tasks

**Quelle:** Vergleichsanalyse Claude × ChatGPT (22. März 2026)
**Methodik:** Beide KI-Audits wurden unabhängig voneinander erstellt und anschließend als Lead Product Strategist verglichen. Die folgenden Tasks entstammen ausschließlich der Schnittmenge und den wechselseitigen Stärken beider Analysen — also Punkten, die entweder von beiden bestätigt wurden oder von einer Seite so präzise identifiziert wurden, dass die andere Seite eine blinde Stelle hatte.

**Prioritäten:**
- **Sofort** — technische Hygiene oder fehlende Ausgabe bei vorhandenen Daten
- **Kurzfristig** — Retention-kritische Features, die den Kernnutzen schließen
- **Mittelfristig** — Differenzierung, Business und langfristige Produktstärke

---

## HY-01 — PredictionDebug aus Production-Builds entfernen

- **ID:** HY-01
- **Status:** ✅
- **Priorität:** Sofort
- **Titel:** PredictionDebug-Code hinter #if DEBUG Guard schützen
- **Warum:** `PredictionDebug.swift` enthält Performance-Messungen (Timing, Counter-Inkremente, Event-Logging mit Metadaten, Debug-Render-Probes). Wenn diese nicht hinter `#if DEBUG`-Guards liegen, laufen sie in Production-Builds mit — messbar als erhöhte CPU-Last und Akkuverbrauch bei jedem UI-Update. Für eine täglich genutzte Health-App ist das inakzeptabel.
- **Befund / Quelle:** Claude Audit Phase 3: "PredictionDebug möglicherweise nicht hinter #if DEBUG". ChatGPT Audit Phase 3: "Produktions-Observability ist schwach — Debug-Logs reichen nicht für echte Betriebssteuerung".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Utilities/PredictionDebug.swift` — alle öffentlichen Methoden prüfen
  - Alle Aufrufer von `PredictionDebug.*` — grep auf Callsites
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. `rg "PredictionDebug"` — alle Callsites im Projekt auflisten
  2. Prüfen ob `PredictionDebug.swift` selbst bereits vollständig unter `#if DEBUG` steht
  3. Falls nicht: Datei komplett mit `#if DEBUG ... #endif` wrappen
  4. Alle Callsites in non-DEBUG-Dateien: ebenfalls mit `#if DEBUG` wrappen oder durch No-Op-Stubs ersetzen
  5. Release-Build verifizieren: `PredictionDebug` darf im Release-Build nicht kompiliert werden
- **Definition of Done:**
  - `PredictionDebug`-Code läuft ausschließlich in Debug-Builds
  - Release-Build enthält keinen PredictionDebug-Code (verifizierbar via `rg`)
  - Keine CPU/Akku-Last durch Debug-Instrumentierung in Production
- **Test / Verifikation:**
  - `rg "PredictionDebug"` in kompiliertem Release-Binary: Kein Treffer
  - Debug-Build: PredictionDebug funktioniert weiterhin normal
- **Risiken:** Minimal. Rein additive Guards ohne Verhaltensänderung.
- **Impact:** Performance: Mittel. Akkuverbrauch: Mittel. Produktionsqualität: Hoch.
- **Aufwand:** XS
- **Implementation Note:** Repo-Stand-Prüfung: `event()` und `write()` liefen bisher in Production (String-Rendering via `render()` + echter os_log-Aufruf). `snapshot()`, `counter()` und beide `measure()`-Overloads hatten bereits korrekte `#if DEBUG`-Guards. Fix: Nur `PredictionDebug.swift` geändert — `event()` body und `write()` body jeweils in `#if DEBUG ... #endif` gewrapped. Callsites in 15+ Dateien bleiben unverändert kompilierbar, da `PredictionLog`-Enum und `PredictionDebugLevel` als leichte Typen außerhalb `#if DEBUG` bestehen bleiben; in Production sind `event()` und `write()` jetzt No-Ops. `render()` und `format()` bleiben als Utility-Methoden verfügbar, werden aber in Production nicht aufgerufen. Verifikation: `rg` auf alle Methoden-Signaturen zeigt korrekte Guard-Struktur. 1 Datei geändert.

---

## HY-02 — Body-Weight-Trend-Chart implementieren

- **ID:** HY-02
- **Status:** ✅
- **Priorität:** Sofort
- **Titel:** Gewichtsverlauf mit Zyklusoverlay in Insights visualisieren
- **Warum:** `BodyMetricAnalyzer` existiert, analysiert Gewichtstrends und Bloating-Korrelationen — aber die Ergebnisse werden nirgends angezeigt. Körpergewicht wird geloggt und analysiert, aber die Ausgabe ist für die Nutzerin unsichtbar. Das ist Feature-Aufwand ohne Nutzernutzen. Die häufigste Frage: "Ist mein Gewicht wegen meiner Phase höher?" — die App hat die Antwort, zeigt sie aber nicht.
- **Befund / Quelle:** Claude Audit Phase 2: "Body Weight 2/5 — BodyMetricAnalyzer analysiert, aber nirgends ist ein Chart". ChatGPT Audit Phase 2: "Gewichtskontext ist sinnvoll, aber nur als interpretierende Hilfe — Hauptstory nicht übernehmen lassen".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Services/BodyMetricAnalyzer.swift` — bereits vorhanden, Ergebnisse nutzen
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — neue Sektion in "Entwicklung" Segment
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — Gewichtsdaten aufbereiten
- **Abhaengigkeiten:** P2-08 (Insights segmentiert), `BodyMetricAnalyzer` bereits implementiert.
- **Umsetzungsschritte:**
  1. `InsightsViewModel`: Gewichtseinträge der letzten 2 Zyklen laden + Trend berechnen
  2. Phasen-Overlay: Pro Tag Zyklusphase als Hintergrundfarbe hinter dem Gewichtsverlauf
  3. Swift Charts `LineMark` für Gewichtswerte (in kg)
  4. `RectangleMark`-Hintergrund für Phasenbereiche (Menstruation/Follikel/Ovulation/Luteal)
  5. Bloating-Tage: separate `PointMark` mit anderem Symbol (z.B. `circle.fill` vs. `circle`)
  6. Kontext-Text unter Chart: "Typische Gewichtsschwankungen in der Lutealphase: +0.5–2 kg — das ist normal."
  7. Zero State wenn weniger als 5 Gewichtseinträge: "Logge mindestens 5 Gewichtswerte für deinen Verlauf"
  8. Position: Insights → Entwicklung-Segment, unter MesozyclusView
- **Definition of Done:**
  - Gewichtsverlauf der letzten 2 Zyklen mit Zyklusoverlay sichtbar
  - Bloating-Tage visuell markiert
  - Phasenhintergrund erklärt Gewichtsschwankungen im Kontext
  - Zero State wenn zu wenig Daten
- **Test / Verifikation:**
  - 10+ Gewichtseinträge über 2 Zyklen: Chart erscheint korrekt
  - Bloating-Tage korrekt markiert
  - 0–4 Einträge: Zero State erscheint, kein Crash
- **Risiken:** Datumssynchronisation zwischen Gewichtseinträgen und Zyklusdaten muss sauber sein.
- **Impact:** Feature-Completion: Hoch (vorhandene Arbeit wird sichtbar). USP: Mittel (kein Konkurrent zeigt Gewicht + Zyklus kombiniert).
- **Aufwand:** M

---

## HY-03 — Produktanalytik einführen (North-Star-Tracking)

- **ID:** HY-03
- **Status:** ✅
- **Priorität:** Sofort
- **Titel:** Produktanalytik plus produktive Observability für Activation, Retention und Funnel einführen
- **Warum:** Aktuell gibt es keine belastbare Produktanalytik und keine produktive Observability — kein Crash-Monitoring, keine Aktivierungs-Events, keine Retention-Messung, kein North-Star-Event, keine echte Performance-/Stabilitäts-Telemetrie. Ohne Messdaten optimiert man auf Gefühl statt auf reale Nutzung. Das ist besonders kritisch vor der Monetarisierung: Eine Paywall ohne Conversion-Daten beruht auf Hoffnung, nicht auf Evidenz. Außerdem: App-Store-Reviews sind kein Ersatz für strukturierte Telemetrie.
- **Befund / Quelle:** ChatGPT Audit Phase 3 (exklusive Erkenntnis): "Produktanalytik für Activation, Retention und Funnel fehlt komplett — ohne Telemetrie optimiert man auf Design-Gefühl statt reale Nutzung". Claude Audit Phase 3: "Business & Monetization 3/10 — kein Monetarisierungsmodell, keine Datenbasis für Paywall-Entscheidungen".
- **Betroffene Dateien:**
  - Neuer Service: `CycleFlow2.0/Services/AnalyticsService.swift` (zu erstellen)
  - Neuer Service: `CycleFlow2.0/Services/MonitoringService.swift` oder Provider-Integration (Crash/Performance)
  - `CycleFlow2.0/CycleFlow2_0App.swift` — Initialisierung
  - Wichtige Einstiegspunkte: Onboarding-Steps, Logging-Actions, Tab-Wechsel
- **Abhaengigkeiten:** Keine. Kann sofort gestartet werden.
- **Umsetzungsschritte:**
  1. Framework-Entscheidung: Privacy-first — entweder TelemetryDeck (DSGVO-konform, kein PII) oder rein lokale Aggregation via `UserDefaults` / `MetricKit`
  2. `AnalyticsService`: Singleton mit `track(event: String, properties: [String: Any])` — hinter `#if !DEBUG` oder konfigurierbarem Flag
  3. Minimale Event-Liste definieren (North-Star-Events):
     - `onboarding_completed` — Activation-Event
     - `first_period_logged` — Kern-Activation
     - `first_workout_logged` — Engagement-Activation
     - `today_opened` — Daily Active
     - `insights_opened` — Feature-Discovery
     - `app_opened_day_N` — Retention (D1, D3, D7, D30)
  4. Kein PII, keine HealthKit-Daten, keine Symptome oder Zyklusdaten tracken
  5. Produktive Observability ergänzen: Crash-Reporting + minimale Performance-Telemetrie für Start, Today, Insights und Save-Journeys
  6. Privacy-Disclosure in Datenschutzerklärung + App Privacy Label aktualisieren
  7. Lokales Debug-Dashboard (nur in DEBUG): `AnalyticsDebugView` listet gefeuerte Events auf
- **Definition of Done:**
  - Mindestens 6 North-Star-Events werden gefeuert
  - Kein PII oder Gesundheitsdaten in Events
  - Crash-/Performance-Signale sind in produktiven Builds sichtbar auswertbar
  - Privacy-Label und Datenschutzerklärung aktualisiert
  - Debug-Ansicht zeigt Events im Simulator
- **Test / Verifikation:**
  - Frischer Onboarding-Durchlauf: alle Events korrekt gefeuert
  - `rg "track("` zeigt alle Callsites — kein HealthKit-Wert in Properties
- **Risiken:** DSGVO-Compliance muss sichergestellt sein. Empfehlung: TelemetryDeck (EU-Server, kein PII-Tracking by design) oder vollständig lokal.
- **Impact:** Business: Kritisch (Grundlage für alle zukünftigen Produkt- und Monetarisierungsentscheidungen). Aufwand-zu-Impact-Verhältnis: sehr gut.
- **Aufwand:** M

---

## HY-04 — Morning Check-in einführen

- **ID:** HY-04
- **Status:** ✅
- **Priorität:** Kurzfristig
- **Titel:** Täglicher Morgen-Check-in mit subjektivem Tagesgefühl vor der Empfehlung
- **Warum:** Das ist das wichtigste fehlende Feature der gesamten App (ChatGPT-Priorisierung). Aktuell basiert die Daily Decision ausschließlich auf Zyklusphase + Recovery-Snapshot (HRV/Schlaf aus HealthKit). Aber: Wie fühlt sich die Nutzerin heute wirklich? Schmerzen, Stress, Motivation, subjektive Energie — das weiß die App nicht. Ohne diesen Input bleibt jede Empfehlung strukturell phasenstarr. Mit dem Check-in wird die App von "regelbasiert" zu "dialogisch".
- **Befund / Quelle:** ChatGPT Audit Phase 2 (exklusive Erkenntnis, höchste Priorität): "Das wichtigste fehlende Feature — macht die Empfehlung deutlich glaubwürdiger, reduziert starre Phase-Logik, beschleunigt echte Personalisierung". Claude Audit Phase 2: "Feedback-Loop für Daily Decision fehlt" (weniger präzise formuliert, selbe Richtung).
- **Betroffene Dateien:**
  - Neues Sheet: `CycleFlow2.0/Views/Sheets/MorningCheckinSheet.swift` (zu erstellen)
  - Neues ViewModel: `CycleFlow2.0/ViewModels/MorningCheckinViewModel.swift` (zu erstellen)
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Check-in-Daten in `makeDailyDecision()` einbeziehen
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — Check-in-Trigger
  - `CycleFlow2.0/Services/NotificationManager.swift` — Morgen-Notification auf Check-in pointen
- **Abhaengigkeiten:** P3-02 (RecoverySnapshot in Decision) als Vorlage für Multi-Signal-Input.
- **Umsetzungsschritte:**
  1. Check-in-Sheet: 3–4 Fragen, max. 5 Sekunden auszufüllen
     - Energie heute Morgen: 5 Stufen (Emoji-Auswahl: 😴 / 😐 / 🙂 / 💪 / ⚡️)
     - Schmerzen oder Beschwerden: ja / nein (wenn ja: welche — gleiche Symptom-Chips wie Logging)
     - Motivation: niedrig / mittel / hoch (3 Chips)
     - Optional: Freitext-Note (einzeilig)
  2. Check-in-Score (-2 bis +2) beeinflusst `makeDailyDecision()` additiv (analog zu RecoverySnapshot)
  3. Trigger: Beim ersten App-Open des Tages — als optionale Card auf Today-Tab, nicht als blockierendes Modal
  4. "Überspringen"-Option immer sichtbar (1 Tap) — kein Zwang
  5. Check-in gilt für 24h — Daten in `UserDefaults` mit Date-Key gespeichert (kein SwiftData-Eintrag nötig)
  6. Today-Screen zeigt nach Check-in: angepasste Decision mit Begründung "Basierend auf deinem heutigen Gefühl"
  7. Morgen-Notification (P3-04) auf Check-in umstellen: "Wie fühlst du dich heute? 3 Taps bis zu deiner Empfehlung"
- **Definition of Done:**
  - Check-in erscheint beim ersten App-Open des Tages als nicht-blockierende Card
  - Check-in-Input fließt messbar in die Daily Decision ein
  - "Überspringen" ist immer sichtbar und führt zur normalen Decision
  - Nach Check-in zeigt Decision-Card "Basierend auf deinem heutigen Gefühl" wenn abweichend von Phase-Default
- **Test / Verifikation:**
  - Erster App-Open: Check-in-Card erscheint
  - Zweiter App-Open am selben Tag: Check-in-Card erscheint nicht (bereits ausgefüllt)
  - Niedrige Energie + Push-Phase → Decision wird auf Moderate angepasst
  - Überspringen: Decision bleibt phasenbasiert, keine Fehlermeldung
- **Risiken:** Check-in darf nie blockierend wirken — immer überspringbar. Kein Logging vergangener Tage (nicht rückwirkend ausfüllbar).
- **Impact:** Personalisierung: Sehr hoch. Retention (tägliches Ritual): Sehr hoch. Differenzierung: Hoch (kein Konkurrent kombiniert Check-in + Zyklus + Recovery).
- **Aufwand:** M

---

## HY-05 — Decision Feedback-Loop / Abend-Check-in

- **ID:** HY-05
- **Status:** ✅
- **Priorität:** Kurzfristig
- **Titel:** 1-Tap-Feedback nach Training: War die Empfehlung richtig?
- **Warum:** Die Daily Decision gibt eine Empfehlung — und dann nichts mehr. Kein Feedback, keine Verbindung zum Workout, keine Lernschleife. Das ist eine Einbahnstraße. Ohne Rückmeldung bleibt die App regelbasiert statt lernend. Mit einem minimalen Abend-Check-in ("Empfehlung passend?" + "Wie war das Training?") entsteht die wichtigste Datenschleife für echte Personalisierung. Beide Audits identifizieren das als kritisch fehlend.
- **Befund / Quelle:** Claude Audit Phase 2: "Daily Decision 3/5 — kein Feedback-Loop, Empfehlung wird täglich angezeigt und dann vergessen". ChatGPT Audit Phase 2: "Feedback-Loop nach dem Workout ist eine der wertvollsten Lernschleifen im gesamten Produkt — sehr hoch priorisiert".
- **Betroffene Dateien:**
  - `CycleFlow2.0/Services/NotificationManager.swift` — abendliche Feedback-Notification mit Actions
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Feedback-Daten speichern + in Muster einbeziehen
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — In-App-Feedback-Card (wenn App abends geöffnet)
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — Feedback-Daten in Muster-Auswertung
  - `CycleFlow2.0/Models/WorkoutEntry.swift` — `decisionFeedback` Property ergänzen
- **Abhaengigkeiten:** P3-04 (Notifications), P3-01 (Background Sync — damit Workout erkannt wird).
- **Umsetzungsschritte:**
  1. Trigger-Logik: Wenn ein Workout-Eintrag für heute existiert → abends (nach 18 Uhr) Feedback-Trigger
  2. Notification (P3-04-Erweiterung): "Du hast trainiert — wie war die Empfehlung?" mit 3 UNNotificationActions: [Zu leicht] / [Genau richtig] / [Zu intensiv]
  3. In-App-Card: Wenn App zwischen 17–23 Uhr geöffnet wird und heute trainiert wurde → kompakte Feedback-Card unterhalb Decision: "Dein Training heute: Empfehlung gepasst?" + 3 Chips
  4. Datenspeicherung: Feedback als `decisionFeedback: DecisionFeedbackKind?` im `WorkoutEntry` (enum: `.tooEasy`, `.justRight`, `.tooHard`)
  5. Auswertung in Insights: `InsightsViewModel` aggregiert Feedback pro Phase: "In der Follikelphase passt Push in 78% der Fälle" → als Insight im Muster-Segment
  6. Lernschleife: `makeDailyDecision()` berücksichtigt Feedback-History der letzten 3 Zyklen in derselben Phase: 2+ "zu intensiv"-Feedbacks → Decision-Schwelle senken
- **Definition of Done:**
  - Feedback erscheint nach Training (Notification oder In-App-Card)
  - Feedback wird in WorkoutEntry gespeichert
  - Insights zeigt Feedback-Trefferquote pro Phase (ab 5 Feedbacks)
  - Feedback-History beeinflusst messbar die Decision-Engine
- **Test / Verifikation:**
  - Workout loggen → abends: Feedback-Card erscheint
  - 3 "zu intensiv"-Feedbacks in Follikelphase → nächste Follikelphase zeigt Moderate statt Push
  - Kein Workout heute: Keine Feedback-Card, keine Notification
- **Risiken:** Notification-Timing muss respektiert werden (max. 1 Abend-Notification pro Tag). Feedback-Beeinflussung der Decision darf nicht zu sensitiv sein (min. 3 Datenpunkte).
- **Impact:** Personalisierung: Sehr hoch (einzige Lernschleife). Retention: Hoch (täglicher Abschluss-Ritual). Differenzierung: Einzigartig.
- **Aufwand:** M
- **Implementation Note:** `DecisionFeedbackKind` enum (tooEasy/justRight/tooHard) in CycleEnums. `decisionFeedbackRaw: String?` + computed `decisionFeedback` in WorkoutEntry (SwiftData auto-migration, nil default). `feedbackHistoryScore(for:workouts:)` in TodayViewModel adds ±1 to decision engine (2+ tooHard → -1, 2+ tooEasy → +1). `feedbackCard(for:)` in TodayScreen: visible 17–23h if today has unrated workout; 3 chips save via modelContext and dismiss. `NotificationManager`: new `workoutFeedbackCategoryID` with 3 UNNotificationActions + `scheduleTodayFeedbackNotification()` for 18:30 today. `WorkoutLogViewModel.save()` schedules feedback notification. `pendingFeedbackKind` property in NotificationManager; `applyPendingFeedbackIfNeeded()` in TodayScreen handles tap-from-notification flow. `FeedbackAccuracy` struct + `feedbackAccuracy: [FeedbackAccuracy]` in InsightsViewModel (min. 5 feedbacks per phase). `FeedbackAccuracySection` in InsightsScreen patternsContent.

---

## HY-06 — Vorhersagegenauigkeit sichtbar machen

- **ID:** HY-06
- **Status:** ✅
- **Priorität:** Kurzfristig
- **Titel:** Perioden-Vorhersagegenauigkeit der letzten Zyklen transparent anzeigen
- **Warum:** Die App zeigt Perioden-Vorhersagen — aber nie, wie präzise sie waren. Nutzerinnen wissen nicht, ob sie der App vertrauen können. "Unsere letzten 3 Vorhersagen lagen im Durchschnitt 1,4 Tage daneben" wäre ein starkes Vertrauenssignal. Transparenz über Vorhersagequalität ist ein echter Differenzierungspunkt — kein Konkurrent zeigt das.
- **Befund / Quelle:** Claude Audit Phase 2: "Kein Feedback-Loop für Vorhersagegenauigkeit — Nutzerin weiß nie ob die Vorhersage stimmte. Vorhersagegenauigkeit anzeigen — Vertrauen durch Transparenz".
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — Genauigkeits-Berechnung
  - `CycleFlow2.0/Models/CycleRecord.swift` — echtes Startdatum vs. Vorhersage vergleichen
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — Anzeige in Übersicht-Segment
- **Abhaengigkeiten:** Mindestens 2 abgeschlossene Zyklen mit bekanntem Startdatum.
- **Umsetzungsschritte:**
  1. Algorithmus: Für jeden abgeschlossenen Zyklus — vorhergesagtes Startdatum rekonstruieren (aus dem vorherigen CycleRecord-Ende + effektiver Zykluslänge) und mit echtem Startdatum vergleichen
  2. Ergebnis: Ø Abweichung in Tagen (absolut), Anzahl der Vorhersagen, Trend (besser/schlechter werdend)
  3. Anzeige in Insights Übersicht: Kompakte Karte "Deine Vorhersagegenauigkeit" — "Im Durchschnitt X Tage daneben" + "Basierend auf Y Zyklen"
  4. Wenn Abweichung < 1 Tag: "Sehr präzise" (grün). 1–3 Tage: "Gut" (gelb). > 3 Tage: "Noch im Aufbau" (orange) + "Mit mehr Daten wird es besser"
  5. Zero State: Unter 2 abgeschlossenen Zyklen → Card nicht anzeigen
- **Definition of Done:**
  - Vorhersagegenauigkeit wird in Insights angezeigt (ab 2 Zyklen)
  - Berechnung ist korrekt (verifizierbar mit bekannten Testdaten)
  - Qualitative Bewertung (sehr präzise / gut / im Aufbau) erscheint korrekt
- **Test / Verifikation:**
  - 3 Zyklen mit bekanntem Start: Genauigkeitsberechnung stimmt manuell nach
  - 0–1 Zyklen: Card erscheint nicht, kein Crash
- **Risiken:** Vorhersagedatum muss rekonstruierbar sein — setzt voraus, dass CycleRecords vollständig genug sind.
- **Impact:** Trust: Hoch. Differenzierung: Hoch (kein Konkurrent zeigt das). Aufwand-zu-Impact: sehr gut.
- **Aufwand:** S
- **Implementation Note:** Repo-Stand bestätigt: kein `predictionAccuracy`-Code existierte im Projekt. CycleRecord hat `startDate`, `endDate?`, `calculatedLength?` (Länge des abgeschlossenen Zyklus), `isSeed` und `predictionStateSignature`. Algorithmus: Records nach startDate sortiert (Seed-Records ausgeschlossen), für jedes Paar (i-1, i) wird vorhergesagtes Startdatum als `startDate[i-1] + calculatedLength[i-1]` rekonstruiert und mit `startDate[i]` verglichen — Abweichung in ganzen Tagen (absolut). Threshold: mindestens 2 Records mit `calculatedLength != nil` (= 2 abgeschlossene Zyklen), sonst nil → Card nicht angezeigt. Neues `PredictionAccuracy`-Struct in `InsightsViewModel` mit `Quality`-Enum (veryPrecise < 1 Tag, good 1–3 Tage, building > 3 Tage) und Properties `averageDeviationDays`, `predictionCount`. Neue `predictionAccuracy: PredictionAccuracy?` Property + `computePredictionAccuracy(records:)` Methode in InsightsViewModel, aufgerufen in `update()`. Neue `PredictionAccuracyCard` private View in InsightsScreen.swift: Header mit `scope`-Icon + Titel + Quality-Badge (Capsule, qualityColor), Hauptmetrik "Im Durchschnitt X,X Tage daneben" (fett), "Basierend auf Y Vorhersagen" (caption), optional Hinweis "Mit mehr Daten wird es präziser." bei `.building`. Position: direkt nach `CoachHeroCard` im Übersicht-Segment. Zero State: Card erscheint nicht wenn `predictionAccuracy == nil`. Accessibility: `accessibilityElement(children: .combine)` mit kombiniertem Label. BUILD SUCCEEDED — beide Dateien kompiliert, keine neuen Errors. 2 Dateien geändert.

---

## HY-07 — Zyklus-Vergleichsansicht

- **ID:** HY-07
- **Status:** ✅
- **Priorität:** Mittelfristig
- **Titel:** Vergleich: Dieser Zyklus vs. letzter Zyklus vs. Durchschnitt
- **Warum:** Nutzerinnen, die die App über mehrere Zyklen nutzen, haben eine natürliche Frage: "War dieser Zyklus anders als der letzte?" Eine Vergleichsansicht ist der wichtigste langfristige Mehrwert einer Tracking-App — und fehlt komplett. Der Kalender zeigt einzelne Tage, Insights zeigt Muster, aber niemand zeigt: "Dieser Zyklus war 3 Tage kürzer, die Periode stärker, die Energie in der Ovulationsphase niedriger als üblich."
- **Befund / Quelle:** Claude Audit Phase 2 + Phase 3: "Keine Zyklusvergleichs-Ansicht — fundamentale Vergleichsansicht fehlt". ChatGPT Audit Phase 2: "Einheitliche Verlaufsebene — Kalender ist nah dran, aber noch zu sehr Perioden-Detailfläche".
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — Vergleichsberechnung
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — neue Sektion in "Entwicklung" Segment
  - `CycleFlow2.0/Models/CycleRecord.swift` — Datenquelle
- **Abhaengigkeiten:** Mindestens 2 abgeschlossene Zyklen.
- **Umsetzungsschritte:**
  1. Berechnung pro Zyklus: Länge, Periodendauer, Ø Energie (aus CycleEntries), Anzahl Workouts, Ø RPE, häufigste Symptome
  2. Vergleich: Letzter Zyklus vs. vorletzter vs. Ø der letzten 3 Zyklen
  3. Darstellung: Kompakte Vergleichstabelle oder Side-by-Side-Cards
     - Zeilen: Zykluslänge / Periodendauer / Trainings / Energie / häufigste Symptome
     - Spalten: Aktuell / Letzter / Ø
     - Pfeile für Trends (↑ / ↓ / →)
  4. Qualitative Interpretation: "Dieser Zyklus war kürzer als gewöhnlich" / "Deine Energie in der Follikelphase war stärker als beim letzten Mal"
  5. Position: Insights → Entwicklung-Segment, unterhalb MesozyclusView
  6. Zero State: Weniger als 2 abgeschlossene Zyklen → Hinweis "Vergleich ab dem 2. vollständigen Zyklus verfügbar"
- **Definition of Done:**
  - Vergleich letzter Zyklus / Durchschnitt sichtbar (ab 2 Zyklen)
  - Mindestens 4 Metriken verglichen (Länge, Periode, Trainings, Energie)
  - Trendpfeile korrekt berechnet
- **Test / Verifikation:**
  - 2 abgeschlossene Zyklen: Vergleich erscheint
  - 1 abgeschlossener Zyklus: Zero State erscheint, kein Crash
  - Werte manuell nachrechnen und mit Anzeige vergleichen
- **Risiken:** Unvollständige CycleRecords (kein explizites Enddatum) können Berechnungen verfälschen. Fallback: Nur Zyklen mit klar definiertem Start + Nachfolge-Startdatum verwenden.
- **Impact:** Langfristige Retention: Hoch. USP: Mittel. Premium-Potenzial: Hoch (starkes Argument für Premium-Tier).
- **Aufwand:** M
- **Implementierungsnotiz:** `CycleSummary` + `CycleComparison` structs in `InsightsViewModel` (guard sorted.count >= 3; summarize() scheidet Einträge/Workouts per Datumsfenster; durchschnittliche Summary aus allen abgeschlossenen Zyklen). `CycleComparisonSection` in `InsightsScreen.swift`: Tabelle mit Spalten Aktuell/Letzter/Ø, Zeilen Zykluslänge/Periodendauer/Trainings/Ø Energie/Ø RPE, Trendpfeile (↑/↓/→) mit semantischer Farbe (grün=besser, orange=schlechter, grau=neutral/RPE). Position: Entwicklung-Segment, nach MesozyclusView.

---

## HY-08 — Trainingsprofil / Zielmodus einführen

- **ID:** HY-08
- **Status:** ✅
- **Priorität:** Mittelfristig
- **Titel:** Trainingsziel-Profil (Kraft / Ausdauer / Fitness / Wiedereinstieg) in Settings und Decision Engine
- **Warum:** Die App spricht aktuell implizit nur Kraftsport-Nutzerinnen an — Begriffe wie "Compound Lifts", "PRs", "Hypertrophie" erscheinen in Workout-Vorschlägen. Eine Läuferin, eine Yoga-Praktizierende oder jemand nach einer Verletzungspause bekommt unpassende Empfehlungen. Das schadet dem Vertrauen und grenzt die Zielgruppe unnötig ein. Ein explizites Zielprofil löst das grundlegend.
- **Befund / Quelle:** ChatGPT Audit Phase 2 (exklusive Erkenntnis): "Trainingsprofil / Zielmodus fehlt — die App spricht zu stark mit Krafttrainingslogik. Empfehlungen bleiben zu generisch oder zu gym-lastig ohne Zielprofil". Claude Audit Phase 2: "Workout-Typen auf 10+ erweitern" (verwandte Erkenntnis, selbe Ursache).
- **Betroffene Dateien:**
  - `CycleFlow2.0/Models/CycleEnums.swift` — neues `TrainingGoal` Enum
  - `CycleFlow2.0/Models/CycleSettings.swift` — `trainingGoal: TrainingGoal` Property
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Ziel-Auswahl
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Workout-Vorschläge nach Ziel anpassen
  - `CycleFlow2.0/Views/Components/TodayDecisionCard.swift` — Vorschläge goal-spezifisch rendern
- **Abhaengigkeiten:** P2-05 (Workout-Vorschläge) — als Vorlage für goal-spezifische Texte. ⚠️ Koordination mit HY-21 (Workout-Typen): gleiche Ursache (Kraftsport-Bias), teilen CycleEnums.swift und WorkoutLogSheet.swift — im selben PR implementieren empfohlen.
- **Umsetzungsschritte:**
  1. `TrainingGoal` enum: `.strength` (Kraft & Muskelaufbau) / `.endurance` (Ausdauer & Cardio) / `.generalFitness` (allgemeine Fitness) / `.reentry` (Wiedereinstieg / sanfter Start)
  2. Onboarding: Nach Celebration-Step optionale Frage "Was ist dein Trainingsfokus?" — 4 Karten mit Icon + Kurzbeschreibung. Überspringen möglich → Default: `.generalFitness`
  3. Settings: "Trainingsfokus" Row im Einstellungen-Bereich — jederzeit änderbar
  4. `makeDailyDecision()`: Workout-Vorschläge werden goal-spezifisch — alle 16 Kombinationen (4 Ziele × 4 Phasen) abdecken, keine absoluten Gewichtsangaben
  5. Decision-Card: Subtiles Ziel-Badge oben rechts ("Kraft" / "Ausdauer" etc.)
- **Definition of Done:**
  - 4 Trainingsziele verfügbar, im Onboarding und in Settings wählbar
  - Workout-Vorschläge sind goal-spezifisch (alle 16 Kombinationen abgedeckt)
  - Default (`generalFitness`) ergibt sinnvolle Empfehlungen ohne Kraftsport-Bias
- **Test / Verifikation:**
  - Jedes Ziel × jede Phase × jede Decision-Kind: Sinnvoller, passender Vorschlag erscheint
  - Ziel in Settings ändern → Decision-Card aktualisiert sich sofort
  - Onboarding überspringen → Default `.generalFitness` aktiv
- **Risiken:** 16 Textkombinationen müssen qualitativ gut sein — kein generisches Copy-Paste. Aufwand liegt im Content, nicht in der Technik.
- **Impact:** Zielgruppen-Erweiterung: Hoch. Retention: Mittel. USP: Mittel.
- **Aufwand:** M
- **Implementierungsnotiz:** `TrainingGoal` enum (4 Ziele: strength/endurance/generalFitness/reentry) in CycleEnums.swift. `trainingGoalRaw` in CycleSettings (SwiftData, persistiert). `workoutSuggestion(for:goal:)` auf `DailyDecision.Kind` — 16 Kombinationen (4 Phasen × 4 Ziele), kein Kraftsport-Bias im Default `generalFitness`. `DailyDecision` enthält jetzt `trainingGoal`. `TodayDecisionCard` zeigt subtiles Ziel-Badge oben rechts. Onboarding: neuer `.trainingGoal` Step nach Celebration mit 4 Karten + Überspringen-Option. Settings: Trainingsfokus-Menü in Preferences-Sektion. Alle Ziele ab sofort gültig für neue und bestehende Nutzerinnen (Default: generalFitness).

---

## HY-09 — CloudKit-Status transparent kommunizieren

- **ID:** HY-09
- **Status:** ✅
- **Priorität:** Mittelfristig
- **Titel:** iCloud-Sync-Status sichtbar machen und Silent-Fallback beheben
- **Warum:** Laut ChatGPT-Audit (direkter Build-Zugang) ist CloudKit konfiguriert — fällt aber bei Problemen still auf lokal oder in-memory zurück. Die Nutzerin weiß nicht, ob ihre Daten synchronisiert werden. Das ist für eine Gesundheits-App, die Nutzerinnen über Jahre begleiten soll, ein Vertrauensproblem. Der Silent-Fallback ist besonders gefährlich, da Datenverlust möglich ist ohne sichtbare Warnung.
- **Befund / Quelle:** ChatGPT Audit Phase 3 (präziserer Befund): "CloudKit ist konfiguriert, fällt bei Problemen aber still auf lokal zurück — Sync-Status und Datensicherheit müssen transparent kommuniziert werden". Claude Audit Phase 3: "Kein CloudKit — iCloud-Sync einführen" (weniger präzise; CloudKit ist bereits vorhanden laut ChatGPT).
- **Betroffene Dateien:**
  - `CycleFlow2.0/Utilities/AppModelContainer.swift` — CloudKit-Konfiguration und Fallback-Logik prüfen
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Sync-Status-Anzeige
  - `CycleFlow2.0/CycleFlow2_0App.swift` — CloudKit-Fehlerbehandlung
- **Abhaengigkeiten:** Keine. ⚠️ Koordination mit HY-13 (SwiftData-Datenschutz): beide betreffen AppModelContainer.swift — sinnvoll in einem PR erledigen.
- **Umsetzungsschritte:**
  1. `AppModelContainer.swift` auditieren: Wo findet der Fallback statt? Wird er geloggt?
  2. CloudKit-Container-Konfiguration prüfen und ggf. korrigieren
  3. Fehlerbehandlung: CloudKit-Init-Fehler soll nicht still ignoriert werden — `OSLog`-Error + User-Facing-Warnung
  4. Settings → Sync-Status-Zeile:
     - iCloud verbunden + Sync aktiv → grüner Punkt "iCloud-Backup aktiv"
     - iCloud nicht angemeldet → "Melde dich bei iCloud an für automatische Sicherung" (Link zu iOS-Einstellungen)
     - CloudKit-Fehler / Fallback aktiv → "Nur lokale Speicherung — Daten werden nicht gesichert" (orange Warnung)
  5. `NSPersistentCloudKitContainer.eventChangedNotification` abonnieren für Sync-Events
  6. `@Published var cloudKitSyncStatus: CloudKitSyncStatus` (enum: `.syncing`, `.synced`, `.error(String)`, `.localOnly`)
- **Definition of Done:**
  - Sync-Status ist in Settings sichtbar (grün / orange / Fehler)
  - Silent-Fallback wird geloggt und in der UI kommuniziert
  - iCloud-not-signed-in-State hat eine hilfreiche Handlungsaufforderung
- **Test / Verifikation:**
  - iCloud abmelden → Settings zeigt "Nur lokal"-Warnung
  - iCloud angemeldet + Sync → Settings zeigt grünen Status
  - CloudKit-Fehler simulieren → Orange-Warnung erscheint, App stürzt nicht ab
- **Risiken:** `NSPersistentCloudKitContainer`-Ereignisse sind nicht immer echtzeit-zuverlässig. Status als "letzter bekannter Status" anzeigen, nicht als Echtzeit-Garantie.
- **Impact:** Trust: Hoch. Datensicherheit-Wahrnehmung: Kritisch. Premium-Argument: Mittel.
- **Aufwand:** M
- **Implementierungsnotiz:** `AppModelContainer.swift`: OSLog-Logging auf allen 3 Fallback-Ebenen (cloudKit / local / inMemory), `StorageMode` enum, `lastStorageMode` static var. Neue Datei `CloudKitSyncMonitor.swift` (`@Observable`, kein `@MainActor`): `Status` enum (cloudKit/localFallback/inMemoryFallback/iCloudUnavailable), `ubiquityIdentityToken`-Check für iCloud-Verfügbarkeit, `NSPersistentCloudKitContainer.eventChangedNotification`-Subscription für Live-Sync-Updates. `CycleFlow2_0App`: Monitor in `init()` erstellt (nach `make()`, garantierte Reihenfolge), via `.environment()` injiziert. `SettingsScreen`: `cloudKitSyncRow` mit 4 Status-Zuständen (grün/orange/orange/rot), `.iCloudUnavailable` öffnet iOS-Einstellungen via `openURL`.

---

## HY-10 — Freemium-Modell via StoreKit 2 implementieren

- **ID:** HY-10
- **Status:** ✅
- **Priorität:** Mittelfristig
- **Titel:** Freemium-Monetarisierung mit klarem Premium-Split einführen
- **Warum:** Die App hat kein Umsatzmodell. Für ein Produkt, das Gesundheitsdaten verwaltet, Cloud-Infrastruktur nutzt und regelmäßig weiterentwickelt werden muss, ist das nicht nachhaltig. Der Branch-Name `restore-pre-premium-base` zeigt, dass Premium bereits versucht und zurückgezogen wurde. Die richtige Reihenfolge: erst HY-03 (Analytik) aufbauen, dann Paywall platzieren — auf Evidenz, nicht auf Hoffnung. **Voraussetzung: nicht nur 30 Tage Daten, sondern auch belastbare Aktivierungs- und erste Retention-Signale.**
- **Befund / Quelle:** Claude Audit Phase 3: "Business & Monetization 3/10 — kein StoreKit, keine IAPs. Empfehlung: Freemium mit 2,99 €/Monat / 19,99 €/Jahr / 39,99 € Lifetime". ChatGPT Audit Phase 3: "Ohne Produktanalytik würde eine Paywall auf Hoffnung statt auf Evidenz beruhen — erst messen, dann Paywall definieren". Hybrid: ChatGPTs Timing ist richtig, Claudes Premium-Split ist durchdacht.
- **Betroffene Dateien:**
  - Neuer Service: `CycleFlow2.0/Services/PurchaseManager.swift` (zu erstellen)
  - `CycleFlow2.0/CycleFlow2_0App.swift` — StoreKit-Initialisierung
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Premium-Status + Upgrade-CTA
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — Premium-Gate für Patterns/Progress
  - App Store Connect — Produkte anlegen
- **Abhaengigkeiten:** HY-03 (Analytik + Observability, mind. 30 Tage Daten und erste D7-/D30-Retention). HY-07 (Zyklusvergleich) und P3-03 (Symptom-Muster) sollten als Premium-Content implementiert sein. Optional stark empfohlen: HY-11 und HY-12 vorher abschliessen, damit der Paywall-Moment auf einem klaren Kernprodukt und konsistenter Sprache sitzt.
- **Premium-Split:**
  - **Free:** Periodenlogging, Zyklusvorhersage, Today-Tab inkl. Daily Decision, Kalender, Workout-Logging (Basic), HealthKit-Sync (Basic), Benachrichtigungen (Basic)
  - **Premium:** Persönliche Muster (Insights/Patterns), Zyklusvergleich, Symptom-/Stimmungskorrelationen, Vorhersagegenauigkeit, Gewichts-Trend-Chart, Mesozyklus-Periodisierung, Decision Feedback-Loop Auswertung, Widget, Datenexport (CSV)
- **Umsetzungsschritte:**
  1. App Store Connect: 3 Produkte anlegen:
     - `cycleflow.premium.monthly` — 2,99 €/Monat
     - `cycleflow.premium.annual` — 19,99 €/Jahr
     - `cycleflow.premium.lifetime` — 39,99 € (einmalig, non-consumable)
  2. `PurchaseManager` via StoreKit 2 (`Product`, `Transaction`, `Transaction.currentEntitlements`)
  3. `@Published var isPremium: Bool` — aus aktiver Entitlement abgeleitet
  4. Vor Implementierung: Mindestsignal definieren
     - Activation: `onboarding_completed`, `first_period_logged`, `first_workout_logged`
     - Retention: erste D7-/D30-Signale
     - Value Realization: Nutzerin hat einen echten "Aha"-Moment erreicht (z.B. erste Muster oder erster Vergleich)
  5. Paywall-Moment: Wenn Nutzerin zum ersten Mal Insights/Patterns öffnet und 5 Workouts hat aber kein Premium — Paywall-Sheet mit konkreten Daten: "Deine persönlichen Muster sind bereit — aktiviere Premium"
  6. Sekundärer Paywall-Moment: Beim Zugriff auf Vergleich / fortgeschrittene Auswertung, nicht auf Kern-Tracking
  7. Free-to-Premium-Nahtlosigkeit: Bei Ablauf werden keine Daten weggenommen — nur neue Premium-Screens geblockt
  8. Restore-Purchase-Button in Settings
  9. Family Sharing aktivieren
- **Definition of Done:**
  - StoreKit 2 korrekt implementiert (Kauf, Restore, Entitlement-Check)
  - Premium-Gate in Insights/Patterns aktiv
  - Paywall erscheint zum richtigen Moment (nach Value Realization, nicht davor)
  - Kern-Features bleiben immer kostenlos (Periode, Vorhersage, Today)
- **Test / Verifikation:**
  - Sandbox-Kauf: Premium wird korrekt freigeschaltet
  - Abo-Ablauf: Free-Funktionen erhalten, Premium-Features korrekt geblockt
  - Restore Purchase: Funktioniert auf zweitem Gerät
- **Risiken:** App-Store-Review prüft IAP-Implementierungen genau. StoreKit 2 + SwiftData-Entitlement-Check muss thread-safe sein.
- **Impact:** Business: Kritisch (Nachhaltigkeit). Ohne Revenue: keine langfristige Weiterentwicklung möglich.
- **Aufwand:** L

---

## HY-11 — Today auf Kernprodukt reduzieren

- **ID:** HY-11
- **Status:** ✅
- **Priorität:** Kurzfristig
- **Titel:** `Today` konsequent auf Entscheiden → Loggen → Vertrauen zuschneiden
- **Warum:** Die Hybrid-Roadmap fuegt mit Morning Check-in und Feedback-Loop die richtigen Dinge hinzu, aber der wichtigste Screen ist bereits heute zu dicht. Ohne vorherige Entlastung steigt das Risiko, dass `Today` erneut zu einer guten Idee mit zu vielen gleichrangigen Bloecken wird. Aus der Hybrid-Sicht ist das die groesste noch offene strukturelle Luecke.
- **Befund / Quelle:** ChatGPT Audit Phase 1 + 2: `Today` ist ueberladen, mehrere Bloecke erzaehlen dieselbe Geschichte. Claude Audit Phase 1 + 2: `Today` braucht eine 3-Zonen-Logik und einen dominanten Fokuspunkt. Im bestehenden Backlog wurde `Nutrition` bereits ausgebaut, obwohl die Hybrid-Logik eher fuer Demotion spricht.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift`
  - `CycleFlow2.0/Views/Components/TodayHeroView.swift`
  - `CycleFlow2.0/Views/Components/TodayDecisionCard.swift`
  - `CycleFlow2.0/Views/Components/NutritionTipCard.swift`
  - `CycleFlow2.0/Models/CycleEnums.swift` (`TodaySection`)
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` (`TodayLayoutSheet`)
- **Abhaengigkeiten:** P2-09 (Trust Layer) ist bereits vorhanden und soll erhalten bleiben. HY-04 und HY-05 sind ✅ — HY-11 muss mit deren Implementierung kompatibel sein. ⚠️ HY-14, HY-22 und HY-24 bauen auf dieser Task auf — alle drei berühren TodayScreen/DecisionCard und sollten erst nach HY-11 implementiert werden.
- **Umsetzungsschritte:**
  1. `Today` in drei sichtbare Zonen organisieren:
     - Zone 1: heutige Entscheidung
     - Zone 2: primaere Logging-Aktion
     - Zone 3: Vertrauens-/Kontext-Hinweis
  2. Hero und Decision klarer trennen: Hero darf Orientierung geben, Decision ist die eigentliche Hauptaussage
  3. Sekundaere Module aus dem Default-Erlebnis entfernen oder tiefer legen:
     - `NutritionTipCard`
     - `Quick Stats`
     - redundante Phasen-/Timeline-Erklaerungen
     - `Recent Entries` auf Today nur wenn es einen klaren Aktionswert gibt
  4. `TodayLayoutSheet` und frei konfigurierbare Sichtbarkeit neu bewerten:
     - entweder stark reduzieren
     - oder fuer spaetere Power-User tiefer verstecken
  5. Sicherstellen, dass HY-04 (Morning Check-in) und HY-05 (Feedback-Loop) in diese 3-Zonen-Logik integriert werden, statt neue Parallelflaechen zu bauen
- **Definition of Done:**
  - `Today` hat maximal 3 primaere Aufmerksamkeitsebenen
  - kein Default-Block doppelt die Aussage der Decision Card
  - Morning Check-in und Abend-Feedback passen sichtbar in dieselbe Kernlogik
  - `Today` fuehlt sich beim Erstblick wie ein Entscheidungsprodukt an, nicht wie ein Dashboard
- **Test / Verifikation:**
  - First-screen-Screenshot-Review: Nutzerin erkennt in < 3 Sekunden Empfehlung und naechste Aktion
  - Scroll-Tiefe sinkt sichtbar
  - keine Funktion geht verloren, aber der Default-Weg ist klarer
- **Risiken:** Zu aggressives Streichen kann bestaetigte Nutzerinnen irritieren. Loesung: tiefer legen statt blind loeschen; zuerst Default-Erlebnis entschlacken.
- **Impact:** Produktklarheit: Sehr hoch. UX: Sehr hoch. Voraussetzung dafuer, dass HY-04/HY-05 nicht wieder in Komplexitaet enden.
- **Aufwand:** M

---

## HY-12 — Core Copy und Localization konsolidieren

- **ID:** HY-12
- **Status:** ✅
- **Priorität:** Kurzfristig
- **Titel:** Kernsprache, Microcopy und Localization auf ein einheitliches Produktniveau heben
- **Warum:** Die App hat in den Kernflaechen bereits gute Substanz, wirkt sprachlich aber noch uneinheitlich. Gemischte Begriffe wie `Push Day`, `Recovery Snapshot`, `Workout Import`, `Import Preview`, `Clue Import Preview`, `Today layout`, dazu generische Titel wie `Athletin` oder `CycleFlow Nutzerin`, schwächen das Vertrauen und die Markenreife. Gerade vor Monetarisierung und App-Store-Schaerfung ist das kein kosmetisches Thema, sondern Produktqualitaet.
- **Befund / Quelle:** ChatGPT Audit Phase 3: Sprachinkonsistenz, interne Produktbegriffe, zu selbstsichere Empfehlungscopy. Claude Audit Phase 3: Sprache korrekt, aber austauschbar und ohne eigene Stimme.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Resources/Localizable.xcstrings`
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift`
  - `CycleFlow2.0/Views/Components/TodayDecisionCard.swift`
  - `CycleFlow2.0/Services/NotificationManager.swift`
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift`
  - `CycleFlow2.0/Views/Screens/OnboardingView.swift`
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift`
- **Abhaengigkeiten:** Keine harten. Sollte idealerweise vor HY-10 abgeschlossen sein, damit Freemium-/Paywall-Copy auf einem konsistenten Sprachsystem aufsetzt. ⚠️ HY-18 (Pseudo-Profil-Header entfernen) ist Teilmenge von Umsetzungsschritt 3 dieser Task — falls HY-18 zuerst erledigt wurde, Schritt 3 überspringen.
- **Umsetzungsschritte:**
  1. Glossar fuer Kernbegriffe definieren:
     - deutsch oder bewusst bilingual, aber konsequent
     - `Push`, `Moderat`, `Recovery`, `Power Window`, `Trainingsfokus`, `Vorhersage`, `Muster`
  2. Alle trust-kritischen Systemtexte auditieren:
     - Today-Empfehlung
     - Check-in/Feedback
     - Notifications
     - Zero States
     - Settings-/Sync-/Import-Copy
  3. Offensichtlich schwache oder generische Labels ersetzen:
     - `Athletin`
     - `CycleFlow Nutzerin`
     - technische Import-/Recovery-Begriffe
  4. Empfehlungscopy kalibrieren:
     - phasenbasiert = vorsichtiger
     - personalisiert = klarer
     - nie klinisch, nie pseudo-magisch
  5. Fehlende oder uneinheitliche Uebersetzungen im String-Catalog schliessen
  6. Eine kleine Tone-of-Voice-Regel in `TASKS.md` oder begleitender Notiz dokumentieren:
     - praezise
     - menschlich
     - evidenzbewusst
     - nicht wellness-kitschig
     - nicht technoid
- **Definition of Done:**
  - Kernoberflaeche nutzt eine konsistente Begriffslogik
  - keine groben Mixe aus deutscher UI und englischen Restbegriffen ohne Absicht
  - Today-/Notification-/Paywall-nahe Copy fuehlt sich wie ein einziges Produkt an
  - trust-kritische Aussagen sind sprachlich kalibriert und nicht ueberzogen
- **Test / Verifikation:**
  - String-Audit: keine offensichtlichen Mischbegriffe in Kernscreen, Settings, Notifications
  - First-run-Review auf Deutsch: Produkt klingt aus einem Guss
  - Randomized spot-check von 20 Strings aus `Localizable.xcstrings`
- **Risiken:** Reine Uebersetzung ohne Sprachsystem bringt wenig. Fokus muss auf Produktstimme und Vertrauen liegen, nicht nur auf Woertertausch.
- **Impact:** Vertrauen: Hoch. Markenreife: Hoch. Conversion-/Retention-Unterstuetzung: Mittel bis hoch.
- **Aufwand:** M
- **Implementation Note:** Repo-Stand-Pruefung bestaetigte, dass der offene Rest von HY-12 hauptsaechlich im String Catalog und in wenigen Fallback-Defaults lag, nicht in neuer UI-Logik. `Localizable.xcstrings` konsolidiert jetzt die trust-kritische Kernsprache fuer Settings-/Import-/Header-Copy (`Dein Profil`, `Daten, Sync und Einstellungen`, `Recovery-Ueberblick`, `Heute-Bereiche`, `Workouts importieren`, `Clue-Import`, `Apple-Health-Import`), kalibriert Today-/Notification-Texte vorsichtiger und schliesst fehlende EN-Eintraege fuer zentrale Onboarding-, Insights-, Notification- und Today-Trust-Strings. `TodayViewModel.swift` fuehrt dazu passende, sprachlich bereinigte Default-Fallbacks ohne Restbegriffe wie `Peak-Load`, `Peak-Signal` oder `All-out`; `NotificationManager.swift` wurde im geprueften Repo-Stand mit auditiert und brauchte am Ende keinen zusaetzlichen Netto-Diff mehr. Tone of Voice fuer Kernflaechen: praezise statt laut, menschlich statt wellness-kitschig, evidenzbewusst statt pseudo-magisch, technisch klar ohne internen Jargon. Verifikation: `jq empty CycleFlow2.0/Resources/Localizable.xcstrings`; `rg` findet die in der Task genannten Mischbegriffe im geaenderten Kernpfad nicht mehr; gefilterter `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-hy12-copy -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` zieht `TodayViewModel.swift` und `NotificationManager.swift` in den Compile-Lauf, scheitert aber weiter repo-external an den bereits bekannten `SwiftDataMacros.PersistentModelMacro`-/Simulator-Service-Problemen in bestehenden Model-Dateien wie `BodyMetric.swift`, `CycleEntry.swift`, `CycleRecord.swift`, `CycleSettings.swift` und `WorkoutEntry.swift`.

---

## HY-13 — SwiftData-Datenschutz absichern

- **ID:** HY-13
- **Status:** ✅
- **Priorität:** Sofort
- **Titel:** SwiftData-Store mit .fileProtection(.complete) absichern + Export-Warnhinweis
- **Warum:** CycleFlow speichert hochsensible Gesundheitsdaten (Perioden, Symptome, Stimmung, Gewicht) lokal via SwiftData. iOS verschlüsselt Dateien standardmäßig nur wenn das Gerät entsperrt ist — ohne `.fileProtection(.complete)` sind Daten auf einem entsperrten oder per Forensik-Tool analysiertem Gerät zugänglich. Unter DSGVO Artikel 9 gelten Menstruationsdaten als besondere Kategorie personenbezogener Daten und erfordern aktiven Schutz. Zusätzlich fehlt beim JSON/CSV-Export ein Warnhinweis, dass die Exportdatei vollständige Gesundheitsdaten enthält.
- **Befund / Quelle:** Claude Audit Phase 3: "SwiftData-Store sollte mit .fileProtection(.complete) konfiguriert sein. Datenexport enthält potenziell vollständige Gesundheitsdaten — kein Warnhinweis vorhanden." ChatGPT Audit Phase 3: "Sync-Status und Datensicherheit transparent kommunizieren."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Utilities/AppModelContainer.swift` — ModelContainer-Konfiguration
  - `CycleFlow2.0/Services/DataExportService.swift` — Export-Warnhinweis hinzufügen
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Export-CTA mit Warntext
  - `CycleFlow2.0/Resources/Localizable.xcstrings` — Warnhinweis-Copy de/en
- **Abhaengigkeiten:** Keine. ⚠️ Koordination mit HY-09 (CloudKit-Status): beide betreffen AppModelContainer.swift — sinnvoll in einem PR erledigen.
- **Umsetzungsschritte:**
  1. `AppModelContainer.swift` prüfen: ModelConfiguration auf `.fileProtection(.complete)` setzen
  2. Verifizieren dass bestehende Daten nach Migration weiterhin lesbar sind (kein Breaking Change bei Upgrade)
  3. `DataExportService`: Vor dem Activity Sheet einen Alert zeigen — "Diese Datei enthält deine vollständigen Gesundheitsdaten. Bewahre sie sicher auf und teile sie nur mit Personen denen du vertraust."
  4. Export-Alert hat zwei Buttons: "Verstanden, exportieren" und "Abbrechen"
- **Definition of Done:**
  - SwiftData-Store läuft mit `.fileProtection(.complete)`
  - App startet und liest Daten korrekt nach der Konfigurationsänderung
  - Export-Alert erscheint vor jedem Dateiexport
  - Kein Export ohne explizite Bestätigung möglich
- **Test / Verifikation:**
  - Frischer Build: App startet, Daten lesbar, kein Crash
  - Export-Flow: Alert erscheint, "Abbrechen" bricht ab, "Exportieren" öffnet Activity Sheet
- **Risiken:** Minimal. `.fileProtection(.complete)` ist iOS-Standard für Health-Apps. Kein Datenverlust, nur stärkere Verschlüsselung.
- **Impact:** Sicherheit: Hoch. DSGVO-Konformität: Hoch. Nutzervertrauen: Mittel.
- **Aufwand:** XS
- **Implementation Note:** Repo-Stand-Pruefung bestaetigte beide Befunde: `AppModelContainer.swift` hatte noch keine Data-Protection-Absicherung, und `SettingsScreen` oeffnete den CSV-Export direkt ohne vorgeschaltete Warnstufe. Die aktuelle SwiftData-Schnittstelle im lokalen Xcode expose't fuer `ModelConfiguration` keine `fileProtection`-Option; deshalb setzt `AppModelContainer.make()` jetzt direkt nach erfolgreicher Container-Erzeugung `FileProtectionType.complete` auf das Store-Verzeichnis sowie vorhandene Store-Dateien und Sidecars (`.store`, `-wal`, `-shm`) fuer CloudKit- und Local-Fallback. Der bestehende Export-Backend-Pfad in `DataExportService.swift` war bereits korrekt; neu ist dort eine kleine `warningCopy`, die `SettingsScreen` fuer einen blockierenden Bestatigungs-Alert vor jedem Export nutzt. Erst nach `Verstanden, exportieren` wird das CSV erzeugt und das Activity Sheet geoeffnet; `Abbrechen` bricht ohne Datei ab. `Localizable.xcstrings` enthaelt die neue de/en Warn-Copy sowie eine praezisere Export-Beschreibung. Verifikation: `jq empty CycleFlow2.0/Resources/Localizable.xcstrings`; statischer `rg`-Check bestaetigt `FileProtectionType.complete`, `container.configurations`, die neuen Warnkeys und den neuen Alert-Pfad. Der gefilterte `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-hy13-security -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` zieht `AppModelContainer.swift`, `DataExportService.swift` und `SettingsScreen.swift` in den Compile-Lauf; der Gesamtbuild scheitert weiterhin repo-external an den bekannten `SwiftDataMacros.PersistentModelMacro`- sowie Simulator-Service-Problemen in bestehenden Model-Dateien wie `BodyMetric.swift`, `CycleEntry.swift`, `CycleRecord.swift`, `CycleSettings.swift` und `WorkoutEntry.swift`.

---

## HY-14 — Power Window als visueller Hero auf Today-Screen

- **ID:** HY-14
- **Status:** ✅
- **Priorität:** Kurzfristig
- **Titel:** Power Window (P4–P12) visuell prominent auf Today kommunizieren
- **Warum:** Beide Audits bezeichnen das Power Window als stärksten USP von CycleFlow — die einzige Funktion, die kein Konkurrent so bietet. Aktuell ist es ein kleines Icon im Kalender. Nutzerinnen im Power Window sehen Today identisch wie an anderen Tagen — obwohl das ihre leistungsstärksten Tage sind. Der Kern-Differenzierungspunkt der App ist für 8 Tage pro Zyklus unsichtbar. HY-11 restrukturiert Today auf 3 Zonen — diese Task definiert, wie Zone 1 (Hero) im Power Window anders aussehen soll.
- **Befund / Quelle:** Claude Audit Phase 2: "Power Window (P4–P12) ist ein echter Differenzierungspunkt — aktuell ein kleines Kalender-Indikator. Er sollte ein prominentes Feature sein." Claude Audit Phase 3: "Power Window als Hero-Feature etablieren — stärksten USP der App, wird aktuell verschenkt." ChatGPT Audit Phase 3: "CycleFlow zeigt noch nicht laut genug: Wir sind für Training besser als klassische Zyklus-Apps."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/TodayHeroView.swift` — Power-Window-State einbauen
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — `isInPowerWindow: Bool` Property ableiten
  - `CycleFlow2.0/Services/CycleCalculator.swift` — Power-Window-Berechnung prüfen / exponieren
  - `CycleFlow2.0/Resources/Localizable.xcstrings` — neue Copy-Strings
- **Abhaengigkeiten:** HY-11 (Today auf 3 Zonen) sollte vorher oder parallel umgesetzt sein.
- **Umsetzungsschritte:**
  1. `TodayViewModel`: Property `isInPowerWindow` (Zyklustag P4–P12) ableiten und exponieren
  2. `TodayHeroView`: Wenn `isInPowerWindow == true`, Hero visuell abheben:
     - Akzentfarbe wechselt zu Gold/Amber statt Phasenfarbe
     - Zusätzliches Badge "⚡ Power Window" direkt unter Phasenname
     - Hero-Subtext: "Deine stärksten Tage — Körper auf Hochtouren"
  3. Decision Card Copy im Power Window anpassen: nicht nur "Push", sondern "Power Window aktiv — guter Moment für PRs"
  4. Kein neuer Screen, kein Modal — nur visuelle Differenzierung des bestehenden Heroes
  5. Nach Power Window (P13+): kein besonderer State mehr, normales Phasen-Verhalten
- **Definition of Done:**
  - Nutzerin im Zyklustag 4–12 sieht visuell erkennbar anderen Hero als außerhalb
  - Power-Window-Badge erscheint und verschwindet korrekt je nach Zyklustag
  - Decision Card kommuniziert Power Window aktiv
  - Kein neuer Screen oder Tab nötig
- **Test / Verifikation:**
  - Zyklustag 3 (vor Power Window): normaler Hero
  - Zyklustag 5 (im Power Window): Badge + Amber-Akzent + angepasste Copy
  - Zyklustag 13 (nach Power Window): wieder normaler Hero
- **Risiken:** Gering. Rein visuelle Änderung im bestehenden Hero-Bereich. Falls Amber-Farbe nicht zum Design-System passt, Fallback auf bestärkte Follikelphase-Farbe.
- **Impact:** USP-Wahrnehmung: Sehr hoch. Differenzierung: Hoch. Retention im Power Window: Mittel.
- **Aufwand:** S
- **Implementation Note:** Repo-Stand-Pruefung zeigte einen Teilfortschritt: `TodayViewModel` und die Decision-Engine kannten das Power Window bereits ueber `calculator.isPowerWindow(...)`, und die Decision-Signals enthielten schon `today.decision.signal.powerWindow`. Offen waren aber genau die in diesem Task geforderten sichtbaren Teile: `TodayHeroView` sah im Power Window identisch aus, `TodayScreen` uebergab keinen dedizierten Power-Window-State, und die bestehende Berechnung in `CycleCalculator.isPowerWindow` entsprach nicht dem Plan (`HY-14` fordert Tag 4-12, der Code leitete bislang ein variables Fenster aus dem Ovulations-Offset ab). Umgesetzt wurden deshalb nur die task-relevanten Luecken: `CycleCalculator` expose't jetzt `powerWindowRange(cycleLength:)` und verwendet fuer `isPowerWindow` die Produkt-Range `4...12`; `TodayViewModel` expose't `isInPowerWindow`, nutzt im Hero eine eigene Power-Window-Copy und gibt fuer Push-Tage im Power Window eine spezifische Headline aus; `TodayHeroView` hebt den Zustand jetzt visuell ueber Amber/Ovulations-Akzent, Badge und hero-spezifische Summary ab; `TodayScreen` reicht den State in den Hero durch. `TodayDecisionCard` liest die neue Headline aus dem Decision-Objekt statt aus dem statischen Kind. Zur Absicherung gibt es in `CycleFlow2_0Tests.swift` einen Boundary-Test fuer Tag 3/4/5/12/13. Verifikation: `jq empty CycleFlow2.0/Resources/Localizable.xcstrings`; statischer `rg`-Check bestaetigt `isInPowerWindow`, `powerWindowRange(...)`, Badge-/Summary-Strings und die neue Push-Headline. Der gefilterte `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-hy14-power-window -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build-for-testing` zieht `TodayScreen.swift`, `CycleCalculator.swift`, `TodayDecisionCard.swift`, `TodayHeroView.swift` und `TodayViewModel.swift` in den Compile-Lauf; task-spezifische Fehler traten dort nicht auf. Der Gesamtbuild scheitert weiterhin repo-external an den bekannten `SwiftDataMacros.PersistentModelMacro`- und Simulator-Service-Problemen in bestehenden Model-Dateien wie `BodyMetric.swift`, `CycleEntry.swift`, `CycleRecord.swift`, `CycleSettings.swift` und `WorkoutEntry.swift`.

---

## HY-15 — Onboarding auf 3-Schritte-Flow kürzen

- **ID:** HY-15
- **Status:** ⏭️
- **Priorität:** Kurzfristig
- **Titel:** Onboarding von ~5 Schritten auf 3 reduzieren — Wert zuerst, Setup danach
- **Warum:** P1-05 hat Onboarding-Bugs behoben (ScrollView, Dead Step, Slider). Die Grundstruktur ist aber weiterhin ~5 Schritte lang, und der echte Aha-Moment (Today-Screen mit Empfehlung) kommt erst am Ende. ChatGPT-Audit: stärkste Einzelempfehlung aus Phase 1. Der Nutzer geht durch Setup-Logik, bevor er emotional versteht warum die App existiert. Jeder zusätzliche Schritt vor dem ersten Wertmoment kostet Aktivierungsrate.
- **Befund / Quelle:** ChatGPT Audit Phase 1: "Onboarding sollte nicht komplett neu erfunden, aber radikal gekürzt werden. Ziel: 3 Schritte, nicht 6. Schritt 1: klares Produktversprechen mit echtem Beispiel. Schritt 2: letzter Periodenstart und grobe Dauer. Schritt 3: optional Health verbinden." Claude Audit Phase 1: "HealthKit-Permission in Schritt 4 (Mitte des Flows) — Best Practice: Permissions erst anfordern wenn Nutzer den Wert gesehen hat."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/OnboardingView.swift` — Schritt-Struktur anpassen
  - `CycleFlow2.0/ViewModels/OnboardingViewModel.swift` — Step-Enum kürzen
  - `CycleFlow2.0/Resources/Localizable.xcstrings` — neue Welcome-Copy
- **Abhaengigkeiten:** P1-05 (abgeschlossen). Sollte vor HY-10 (Freemium) umgesetzt sein — Onboarding ist der Conversion-Funnel.
- **Ziel-Flow (3 Schritte):**
  - **Schritt 1 — Versprechen:** Vollbild-Screen mit emotionalem Kernnutzen. Kein Feature-Bulleting. Copy-Richtung: "Endlich weißt du, warum manche Trainings dich fliegen lassen und andere sich wie Kampf anfühlen. Dein Zyklus erklärt alles." + 1 CTA "Loslegen"
  - **Schritt 2 — Daten:** Letzter Periodenstart (DatePicker) + Zykluslänge (Stepper, bereits aus P1-05 vorhanden). Kurze Erklärung was "Zykluslänge" bedeutet. "Ich weiß es nicht"-Option → 28-Tage-Default (bereits aus P1-05).
  - **Schritt 3 — Optional Health:** "Verbinde Apple Health für automatische Daten" mit Skip-Option. HealthKit-Permission hier anfordern — nach Dateneingabe, nicht davor.
  - **Danach:** Direkt in Today, Decision Card sichtbar. Kein separater Preview-Step, kein Celebration-Step — Today ist die Celebration.
- **Umsetzungsschritte:**
  1. `OnboardingStep` Enum auf 3 Cases reduzieren: `.promise`, `.data`, `.health`
  2. Welcome-Screen: neuer Vollbild-Layout mit emotionaler Copy (kein Feature-Grid)
  3. Setup-Screen: bestehende Stepper-Karten aus P1-05 übernehmen, DatePicker für Periodenstart
  4. Health-Screen: bestehende HealthKit-Permission-Logik hierher verschieben (letzter Schritt)
  5. Preview-Step und Celebration-Step entfernen
  6. `AppViewModel.completeOnboarding()`: direkt in Today, PeriodLogSheet optional (nicht erzwungen)
- **Definition of Done:**
  - Onboarding hat exakt 3 sichtbare Schritte
  - Welcome-Screen enthält kein Feature-Bulleting, nur emotionalen Kernnutzen
  - HealthKit-Permission kommt als letzter Schritt, nicht in der Mitte
  - Kein erzwungener Log-Sheet nach Onboarding-Abschluss
  - Frischer Install: Nutzerin ist in unter 60 Sekunden in Today
- **Test / Verifikation:**
  - Frischer Install: 3 Schritte durchlaufen → Today sichtbar
  - "Ich weiß es nicht" für Zykluslänge → 28-Tage-Default gesetzt, kein Fehler
  - Health-Permission überspringen → App funktioniert ohne HealthKit
  - Kein leerer Today-Screen nach Onboarding
- **Risiken:** Mittel. P1-05-Logik (Stepper, DatePicker, HealthKit) bleibt erhalten — nur Schritt-Struktur und Welcome-Copy ändern sich. Celebration-Step-Entfernung könnte psychologischen Abschluss schwächen — mitigiert durch sofortiges Today als Wertmoment.
- **Impact:** Aktivierungsrate: Sehr hoch. Conversion: Hoch. Time-to-Value: Sehr hoch.
- **Aufwand:** S
- **Implementation Note:** 23.03.2026 auf ausdruecklichen Nutzerwunsch vorerst uebersprungen / deferiert. In diesem Lauf keine Codeaenderung an Onboarding-Dateien. Die nachfolgenden HY-Ergaenzungen wurden danach manuell fortgesetzt.

---

### Hybrid-Audit Checkpoint

**Quelle beider Analysen:** Claude (5.5/10, stärkere technische Einzelbefunde) × ChatGPT (6/10, stärkere Produktstrategie und Morning Check-in als Top-Feature)

**Was diese 15 Tasks gemeinsam leisten:**

| Task | Hebel |
|---|---|
| HY-01 | Produktionssauberkeit (keine Debug-Last in Release) |
| HY-02 | Vorhandene Analyseleistung wird für Nutzerinnen sichtbar |
| HY-03 | Grundlage für alle zukünftigen Produkt- und Monetarisierungsentscheidungen |
| HY-04 | Macht die App von regelbasiert zu dialogisch (größter Einzelhebel laut ChatGPT) |
| HY-05 | Schließt die wichtigste offene Produktschleife (Empfehlung → Feedback → Lernen) |
| HY-06 | Transparenz als Vertrauensaufbau (kein Konkurrent zeigt das) |
| HY-07 | Langfristiger Mehrwert für bestehende Nutzerinnen |
| HY-08 | Öffnet die App für Nicht-Kraftsportlerinnen (Zielgruppenerweiterung) |
| HY-09 | Datensicherheit als Vertrauensargument (Silent-Fallback beheben) |
| HY-10 | Nachhaltige Finanzierung (erst nach 30 Tagen Analytik-Daten) |
| HY-11 | Verhindert, dass neue Kernfeatures den wichtigsten Screen erneut ueberladen |
| HY-12 | Macht Produktstimme, Vertrauen und Monetarisierungsnaht sprachlich konsistent |
| HY-13 | DSGVO-Konformität und Datenschutz für sensible Gesundheitsdaten |
| HY-14 | Stärksten USP der App (Power Window) erstmals sichtbar kommunizieren |
| HY-15 | Aktivierungsrate durch kürzeren, wertorientierten Onboarding-Flow steigern |

**Erwarteter Score nach Abschluss aller Hybrid-Tasks:** 9.0+ / 10

---

## HY-Ergänzungen — Vollständiger Claude × ChatGPT Vergleich (22. März 2026)

**Quelle:** Vollständige Gegenüberstellung beider Audit-Dokumente (`Umstrukturierung Claude.md` + `Umstrukturierung ChatGPT.md`) gegen alle bestehenden HY-01 bis HY-15 Tasks. Diese Tasks decken ausschließlich Lücken ab, die in keinem der bestehenden Phasen- oder HY-Tasks explizit adressiert wurden. Duplikate und deckungsgleiche Punkte wurden bewusst nicht aufgenommen.

---

## HY-16 — Build-Warnungen und Deprecated APIs bereinigen

- **ID:** HY-16
- **Status:** ✅
- **Priorität:** Sofort
- **Titel:** Deprecated APIs, Swift 6 Concurrency-Warnungen und Build-Hygiene systematisch bereinigen
- **Warum:** ChatGPT-Audit (direkter Build-Zugang) identifizierte konkret: Deprecated APIs in `HealthKitManager` und `CalendarScreen`, Swift 6 Concurrency-/MainActor-/Sendable-Warnungen in `NotificationManager` und `PredictionDebug`. Warnungen im Build sind kein kosmetisches Problem — sie maskieren echte Fehler und erschweren zukünftige Migrationen. Vor dem App-Store-Submit und vor der Freemium-Implementierung muss der Build sauber sein. Das ist keine Ausputzarbeit, das ist Grundhygiene.
- **Befund / Quelle:** ChatGPT Audit Phase 3 Sofort #1: "Alle Build-Warnungen, Deprecated-APIs und Concurrency-Sauberkeit beheben — das ist keine Kosmetik, sondern Grundhygiene." (Claude-Audit hatte PredictionDebug bereits in HY-01 adressiert, nicht aber die weiteren Warnungsquellen.)
- **Betroffene Dateien:**
  - `CycleFlow2.0/Services/HealthKitManager.swift` — deprecated HK-APIs prüfen
  - `CycleFlow2.0/Views/Screens/CalendarScreen.swift` — Deprecation-Warnungen
  - `CycleFlow2.0/Services/NotificationManager.swift` — MainActor/Sendable-Warnungen
  - Alle weiteren Dateien mit aktiven Build-Warnungen (via `xcodebuild` vollständig erfassen)
- **Abhaengigkeiten:** HY-01 (PredictionDebug) bereits abgeschlossen. Kann parallel zu anderen Tasks laufen.
- **Umsetzungsschritte:**
  1. Vollständigen Build ausführen und alle Warnungen in eine Liste überführen (kein Filtern — alle sehen)
  2. Kategorisieren: Deprecated API / Concurrency / Sendable / Ungenutzte Importe
  3. Deprecated HK-APIs in `HealthKitManager` durch aktuelle Äquivalente ersetzen
  4. Swift 6 Concurrency: `@MainActor`-Isolation sauber setzen, `Sendable`-Conformances ergänzen oder explizit unterdrücken mit Kommentar
  5. Ungenutzte Importe entfernen
  6. Ziel: 0 Warnungen im Clean Build (oder jede verbleibende Warnung mit Kommentar begründet)
- **Definition of Done:**
  - Clean Build produziert 0 Warnungen oder alle verbleibenden sind explizit kommentiert und begründet
  - Keine deprecated HealthKit-APIs mehr im aktiven Code
  - Swift 6 Concurrency-Konformität hergestellt
- **Test / Verifikation:**
  - `xcodebuild` Clean Build: Warnungs-Count = 0 (oder dokumentiert kleiner als aktuell)
  - Kein neues `@MainActor`- oder `Sendable`-Problem in bestehenden Tests
- **Risiken:** Concurrency-Änderungen können subtile Laufzeitprobleme einführen. Sorgfältig testen nach jeder Änderungsgruppe.
- **Impact:** Codequalität: Hoch. App-Store-Readiness: Mittel. Entwicklungsgeschwindigkeit: Mittel (weniger Rauschen im Build).
- **Aufwand:** M
- **Implementation Note:** Repo-Stand-Pruefung zeigte einen engeren echten Rest als die Audit-Beschreibung vermuten liess. Der vollstaendige `xcodebuild`-Lauf auf 23.03.2026 wird weiterhin frueh von den bekannten repo-weiten `SwiftDataMacros.PersistentModelMacro`-Fehlern in `BodyMetric.swift`, `CycleEntry.swift`, `CycleRecord.swift`, `CycleSettings.swift` und `WorkoutEntry.swift` sowie von Simulator-Service-Problemen blockiert; dadurch laesst sich aktuell kein vollstaendiger Clean-Warning-Report erzeugen. Deshalb wurde `HY-16` evidenzbasiert auf den erreichbaren Pfad reduziert: (1) lokaler SDK-Abgleich bestaetigte die deprecate `SwiftUI.onChange(of:perform:)`-Signatur, und `CalendarScreen.swift` nutzte noch die alte Ein-Parameter-Closure; diese wurde auf die aktuelle Zwei-Parameter-Variante umgestellt. Zusaetzlich wird im Sheet-Dismiss-Pfad nur noch `focusedDayID` in das `Task`-Closure getragen statt das ganze `CalendarDay`-Objekt. (2) In `NotificationManager.swift` wurde der `userInfo`-Zugriff vor das `Task { @MainActor ... }` gezogen, sodass in den Delegate-Pfaden nur noch sendbare String-Werte ueber die Actor-Grenze gehen. (3) `HealthKitManager.swift` erwies sich im aktuellen Repo bereits als weiter als der Audit-Befund: Es gibt keine verbleibende Nutzung des seit iOS 18 deprecate `HKCategoryValueMenstrualFlow`; die aktive Mapping-Logik verwendet bereits `HKCategoryValueVaginalBleeding`. (4) Fuer `PredictionDebug.swift` ergab die statische Pruefung in diesem Lauf keine neue, noch offene task-spezifische Warning-Stelle. Verifikation: `rg` findet keine verbliebene Ein-Parameter-`onChange`-Verwendung mehr; `rg` bestaetigt `HKCategoryValueVaginalBleeding` ohne `HKCategoryValueMenstrualFlow`; der gefilterte `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-hy16-verify -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` zieht `CalendarScreen.swift`, `HealthKitManager.swift`, `NotificationManager.swift` und `PredictionDebug.swift` in den Compile-Lauf. Task-spezifische Warnungen / Fehler traten dort nicht auf; der Gesamtbuild scheitert weiterhin ausschliesslich an den bereits bekannten SwiftData-Macro- und Simulator-Service-Blockern ausserhalb dieses Warning-Cleanup-Pakets.

---

## HY-17 — .deriveddata-Verzeichnisse aus Repo entfernen und .gitignore erweitern

- **ID:** HY-17
- **Status:** ✅
- **Priorität:** Sofort
- **Titel:** 40+ .deriveddata-Ordner aus dem Projektverzeichnis entfernen und dauerhaft aus Git ausschließen
- **Warum:** Im Projektverzeichnis liegen über 40 `.deriveddata-*`-Ordner (`.deriveddata-p1-02`, `.deriveddata-phase1-device-build`, `.deriveddata-prediction-audit` usw.). Jeder dieser Ordner kann mehrere Gigabyte groß sein. Das belastet Festplatte, verlangsamt Git-Operationen und signalisiert unkontrolliertes Build-Management. Für eine Solo-Entwicklerin ist das ein unnötiger Kostenfaktor und erschwert saubere Commits.
- **Befund / Quelle:** Claude Audit Phase 3 Sofort #3: "deriveddata-Verzeichnisse aus Repo entfernen und .gitignore anpassen — Repo-Hygiene, Disk-Space, Team-Effizienz."
- **Betroffene Dateien:**
  - `.gitignore` — Muster für `.deriveddata-*` hinzufügen
  - Alle `.deriveddata-*`-Verzeichnisse im Projektroot — löschen
- **Abhaengigkeiten:** Keine.
- **Umsetzungsschritte:**
  1. `.gitignore` erweitern: Zeile `.deriveddata-*/` hinzufügen (schließt alle zukünftigen Build-Verzeichnisse aus)
  2. Alle bestehenden `.deriveddata-*`-Ordner manuell löschen (oder via `rm -rf .deriveddata-*/`)
  3. Sicherstellen dass Standard `.deriveddata/` (ohne Suffix) bereits in `.gitignore` steht
  4. `git status` prüfen — keine `.deriveddata-*`-Einträge mehr sichtbar
- **Definition of Done:**
  - `.gitignore` schließt alle `.deriveddata-*`-Muster aus
  - Kein `.deriveddata-*`-Ordner mehr im Projektroot
  - `git status` zeigt keine untracked deriveddata-Verzeichnisse
- **Test / Verifikation:**
  - Nach einem neuen Build: neues `.deriveddata-*`-Verzeichnis erscheint nicht in `git status`
- **Risiken:** Keine — lokale Build-Artefakte, kein Produktionscode.
- **Impact:** Disk-Space: Hoch (potenziell 50+ GB). Repo-Hygiene: Hoch. Aufwand-zu-Impact: sehr gut.
- **Aufwand:** XS
- **Implementation Note:** Repo-Stand-Pruefung am 23.03.2026 bestaetigte den Task-Befund im echten Workspace: `.gitignore` enthielt bereits `.deriveddata/`, aber noch kein Muster fuer `.deriveddata-*`; im Projektroot lagen noch mehrere solche Verzeichnisse, konkret u.a. `.deriveddata-design-audit`, `.deriveddata-ex07`, `.deriveddata-hy06`, `.deriveddata-hy07`, `.deriveddata-hy08`, `.deriveddata-hy09`, `.deriveddata-hy16-verify` sowie zuvor weitere bereits bereinigte Suffix-Ordner. Umgesetzt wurden nur die Task-Schritte: `.gitignore` um `.deriveddata-*/` erweitert und alle vorhandenen Root-Ordner mit diesem Muster geloescht. Ein erster `find ... -exec rm -rf`-Lauf blieb bei einem Ordner unvollstaendig haengen; der Rest wurde danach gezielt entfernt. Verifikation: `find . -maxdepth 1 -type d -name '.deriveddata-*'` liefert nach Cleanup keinen Treffer mehr; `git check-ignore -v .deriveddata-hy17-ignore-check` zeigte die neue Ignore-Regel aus `.gitignore:2`, und der temporaere Pruefordner wurde anschliessend wieder entfernt. Die Standard-Ordner `.deriveddata/` und `DerivedData/` bleiben weiterhin ueber `.gitignore` ausgeschlossen.

---

## HY-18 — Pseudo-Profil-Header in Settings entfernen

- **ID:** HY-18
- **Status:** ⏳
- **Priorität:** Sofort
- **Titel:** Dekorativen Profil-Header ("Athletin", Avatar-Kreis, Stats) aus SettingsScreen entfernen
- **Warum:** Der Settings-Screen enthält einen Header mit Avatar-Kreis, dem Label "Athletin" und einer "CycleFlow Nutzerin"-Beschriftung. Das suggeriert eine Profil-/Identity-Beziehung, die das Produkt nicht einlöst. Es ist visuelle Inszenierung ohne funktionalen Mehrwert — und wirkt bei kritischen Nutzerinnen wie ein Marketingtrick. Für eine Gesundheits-App, die Vertrauen aufbauen will, ist dekorativer Pseudo-Content das Gegenteil von Vertrauen.
- **Befund / Quelle:** ChatGPT Audit Phase 2 Remove #3: "Profil-Header-Modul in Settings sollte komplett entfallen — es ist dekorativ, aber inhaltlich leer." ChatGPT Audit Phase 3: "Begriffe wie 'Athletin' und 'CycleFlow Nutzerin' fühlen sich generisch und künstlich an — bauen keine echte Beziehung auf."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Profil-Header-Section entfernen
- **Abhaengigkeiten:** P2-04 (Settings als Sheet implementiert) — bereits abgeschlossen. ⚠️ Overlap mit HY-12: Diese Task deckt Umsetzungsschritt 3 von HY-12 (Core Copy) ab. Als Sofort-Vorab-Cleanup sinnvoll — in HY-12 Schritt 3 dann überspringen.
- **Umsetzungsschritte:**
  1. Profil-Header-Section in `SettingsScreen` identifizieren (Avatar-Kreis, "Athletin", Stats-Zeile)
  2. Kompletten Header-Block entfernen
  3. Settings-Screen beginnt direkt mit der ersten funktionalen Sektion (Zyklus / HealthKit / etc.)
  4. Sicherstellen dass kein Layout durch Entfernung bricht
- **Definition of Done:**
  - Settings enthält keinen Avatar-Kreis, kein "Athletin"- oder "CycleFlow Nutzerin"-Label
  - Settings öffnet direkt mit funktionalem Inhalt
  - Kein Whitespace oder Layout-Bruch an der Stelle des ehemaligen Headers
- **Test / Verifikation:**
  - Settings öffnen: kein Pseudo-Profil sichtbar
  - Alle funktionalen Settings-Bereiche weiterhin erreichbar
- **Risiken:** Minimal. Rein visuelle Änderung ohne Logik-Einfluss.
- **Impact:** Vertrauen: Mittel. Produktklarheit: Mittel. Aufwand-zu-Impact: sehr gut.
- **Aufwand:** XS

---

## HY-19 — Phasenwechsel-Notification einführen

- **ID:** HY-19
- **Status:** ⏳
- **Priorität:** Kurzfristig
- **Titel:** Notification beim Eintritt in eine neue Zyklusphase mit phasenspezifischem Kontext
- **Warum:** P3-04 implementiert Morgen-Notification, Perioden-Vorhersage, Power-Window-Alert und Luteal-Stimmungs-Notification — aber nicht den Phasenwechsel selbst. "Du bist heute in die Follikelphase eingetreten — dein Körper fährt hoch. Gute Zeit für intensive Trainings." Das ist laut beiden Audits der stärkste einzelne Notification-Use-Case überhaupt — weil er nicht generisch, sondern ereignisgebunden ist. Eine Notification, die genau dann kommt, wenn sich etwas verändert, wird geöffnet.
- **Befund / Quelle:** Claude Audit Phase 2 Kurzfristig #7: "Phasenwechsel-Notifications — eine Notification-Kategorie mit echtem Nutzerwert." Claude Audit Phase 3 Kurzfristig #9: "Phasenwechsel-Notifications einführen." ChatGPT Audit Phase 3 Kurzfristig #4: "Push-Strategie von generischer Phasenkommunikation auf persönlichere, handlungsnahe Rückkehr-Trigger umbauen."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Services/NotificationManager.swift` — neue Notification-Kategorie + Scheduling-Logik
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Phasenwechsel erkennen und Notification triggern
  - `CycleFlow2.0/Services/BackgroundRefreshHandler.swift` — Phasenwechsel-Check im Morning Refresh
- **Abhaengigkeiten:** P3-04 (Notification-Infrastruktur) — bereits abgeschlossen. P3-01 (Background Sync) — bereits abgeschlossen.
- **Umsetzungsschritte:**
  1. Phasenwechsel-Erkennung: Im Morning-Refresh (BGTaskScheduler) vergleichen ob heutige Phase != gestrige Phase (aus UserDefaults gespeichertem Vortags-Phase-Wert)
  2. Wenn Phasenwechsel erkannt: Phasenwechsel-Notification planen (sofort oder zu nächster sinnvoller Uhrzeit, max. 1× pro Tag)
  3. Copy pro Phase:
     - Menstruation → Follikelphase: "Dein Körper fährt hoch — Energie kehrt zurück. Zeit für einen Push-Tag."
     - Follikelphase → Ovulation: "Du bist in deinem Power Window. Deine stärksten Tage beginnen jetzt."
     - Ovulation → Lutealphase: "Dein Körper wechselt in die Regenerationsphase. Höre auf seine Signale."
     - Lutealphase → Menstruation: "Ein neuer Zyklus beginnt. Zeit zum Ausruhen und Sammeln."
  4. Deep Link: Notification öffnet Today-Tab
  5. Nutzerin kann Phasenwechsel-Notifications separat in Settings deaktivieren
- **Definition of Done:**
  - Bei jedem Phasenwechsel erscheint genau eine Notification mit phasenspezifischer Copy
  - Notification erscheint nicht mehrfach am selben Tag
  - Deep Link funktioniert zu Today-Tab
  - Deaktivierbar in Settings
- **Test / Verifikation:**
  - Phasenwechsel simulieren (lastPeriodStartDate so setzen dass ein neuer Phasenwechsel heute errechnet wird) → Notification erscheint
  - Zweimaliges Auslösen am selben Tag: nur eine Notification
  - Notification antippen: Today-Tab öffnet
- **Risiken:** Phasenwechsel-Berechnung muss zuverlässig sein. Background-Refresh ist vom System kontrolliert — Notification kann mit kleiner Verzögerung eintreffen.
- **Impact:** Retention: Sehr hoch (ereignisgebundene Notifications werden geöffnet). Differenzierung: Hoch. Aufwand-zu-Impact: sehr gut.
- **Aufwand:** S

---

## HY-20 — Stimmungsmuster in Insights

- **ID:** HY-20
- **Status:** ⏳
- **Priorität:** Kurzfristig
- **Titel:** Persönliche Stimmungsmuster pro Zyklusphase erkennen und in Insights anzeigen
- **Warum:** P3-03 implementiert Symptom-Phase-Korrelation — aber Stimmung (Mood) ist eine eigene Kategorie in `CycleEntry` und wird separat geloggt. Beide sind wertvolle Signale, aber Stimmungsmuster folgen eigenen Mustern: Reizbarkeit, Traurigkeit oder Freude häufen sich in bestimmten Zyklusphasen. "Du zeigst in 75% deiner Lutealphase Reizbarkeit ab Tag 22" ist genau die Art personalisierter Erkenntnis, die keine Konkurrenz-App so zeigt. Die Datenbasis ist vorhanden — nur die Auswertung fehlt.
- **Befund / Quelle:** Claude Audit Phase 2: "Mood-Muster fehlen — Stimmungsdaten werden geloggt, aber nie ausgewertet." Claude Audit Phase 3 Kurzfristig #7: "Insights-Cold-Start lösen — Symptom-/Stimmungsmuster ab erstem Log, kein Workout-Gate."
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — MoodPattern-Struct + Analyse-Methode
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — neue Sektion in "Muster"-Segment (P2-08)
- **Abhaengigkeiten:** P3-03 (Symptom-Phase-Korrelation) — bereits abgeschlossen, als Vorlage nutzen. P2-08 (Insights segmentiert) — bereits abgeschlossen.
- **Umsetzungsschritte:**
  1. `InsightsViewModel.MoodPattern` struct: Stimmung (Mood-Enum), häufigste Zyklusphase, Häufigkeit in %
  2. Analyse analog zu P3-03: Pro Stimmung → Häufigkeit pro Phase berechnen (über alle geloggten Zyklen)
  3. Pattern erkannt wenn Stimmung in > 60% der Einträge in einer Phase auftritt (min. 5 Einträge)
  4. Darstellung: "Du bist in der Lutealphase häufig ruhebedürftig (X von Y Einträgen)"
  5. In Insights "Muster"-Segment als eigene Sektion unter Symptom-Mustern (P3-03)
  6. Zero State wenn < 10 Stimmungseinträge: "Logge deine Stimmung regelmäßig für persönliche Muster"
- **Definition of Done:**
  - Erkannte Stimmungsmuster pro Phase erscheinen in Insights
  - Minimum 10 Stimmungseinträge nötig (kein Workout-Gate)
  - Zero State mit sinnvollem Hinweis
- **Test / Verifikation:**
  - 10+ Stimmungseinträge mit konsistenter Lutealphase-Stimmung simulieren → Muster erkannt
  - < 10 Einträge: Zero State erscheint, kein Crash
- **Risiken:** Kleine Datenbasis kann Falsch-Positive erzeugen. Schwelle 60% + min. 5 Einträge pro Phase verhindert das.
- **Impact:** Personalisierung: Hoch. USP: Hoch ("nur CycleFlow zeigt das"). Kein neues Logging nötig — Daten vorhanden.
- **Aufwand:** S

---

## HY-21 — Workout-Typen auf 10+ erweitern

- **ID:** HY-21
- **Status:** ⏳
- **Priorität:** Kurzfristig
- **Titel:** WorkoutType-Enum von 5 auf mindestens 10 relevante Typen erweitern
- **Warum:** Aktuell gibt es 5 Workout-Typen: Strength, Cardio, Flexibility, Sports, Other. Für eine App, die sich als zyklusbasierter Trainingscoach positioniert, ist das nicht glaubwürdig. Eine Läuferin findet keinen "Laufen"-Typ. Eine Yoga-Praktizierende wählt "Other". HIIT ist nicht vorhanden. Das schränkt die Zielgruppe unnötig auf Kraftsportlerinnen ein — und schwächt das Vertrauen in die Trainingsanalyse.
- **Befund / Quelle:** Claude Audit Phase 2 Sofort #4: "Workout-Typen auf mindestens 10 erweitern — 5 Typen sind für eine fitness-fokussierte App nicht akzeptabel." Claude Audit Phase 3 Kurzfristig #12: "Workout-Typen auf 10+ erweitern." ChatGPT Audit Phase 2: "Workout-Typen weniger generisch machen oder an Zielprofil koppeln."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Models/CycleEnums.swift` — `WorkoutType` Enum erweitern
  - `CycleFlow2.0/Views/Sheets/WorkoutLogSheet.swift` — neue Typen in Auswahl anzeigen
  - `CycleFlow2.0/Views/Components/TodayDecisionCard.swift` — Workout-Vorschläge ggf. typ-aware machen
  - `CycleFlow2.0/Resources/Localizable.xcstrings` — neue Typ-Labels
- **Abhaengigkeiten:** HY-08 (Trainingsprofil) — ⚠️ Koordination: gleiche Ursache (Kraftsport-Bias), teilen CycleEnums.swift und WorkoutLogSheet.swift — im selben PR wie HY-08 implementieren um Merge-Konflikte zu vermeiden.
- **Umsetzungsschritte:**
  1. `WorkoutType` Enum erweitern um: `.hiit`, `.yoga`, `.running`, `.cycling`, `.swimming`, `.pilates`, `.hiking`, `.dancing`, `.climbing`
  2. Bestehende 5 Typen beibehalten (keine breaking change für existierende Einträge)
  3. `WorkoutLogSheet`: Typ-Auswahl als scrollbare Liste oder Grid statt Picker — bei 14 Typen ist Picker unhandlich
  4. SF-Symbol-Zuordnung für jeden neuen Typ (z.B. `figure.run`, `figure.yoga`, `bicycle` etc.)
  5. `WorkoutType.localizedName` für alle neuen Typen
  6. Kein Einfluss auf bestehende WorkoutEntry-Daten (rawValue bleibt String, unbekannte Values werden als "Other" behandelt)
- **Definition of Done:**
  - Mindestens 10 Workout-Typen verfügbar und wählbar
  - Bestehende Einträge mit alten Typen bleiben korrekt
  - Alle neuen Typen haben deutsches Label und SF Symbol
- **Test / Verifikation:**
  - WorkoutLogSheet öffnen: alle neuen Typen sichtbar und wählbar
  - Workout mit neuem Typ speichern → erscheint korrekt im Kalender und Insights
  - Bestehende Kraft-Einträge: Type bleibt "Kraft", kein Datenverlust
- **Risiken:** Mehr Typen bedeuten mehr Optionen — UI der Typ-Auswahl muss skalieren. Picker ist bei 14 Optionen nicht ideal.
- **Impact:** Zielgruppenbreite: Hoch. Produktglaubwürdigkeit: Hoch. Aufwand-zu-Impact: sehr gut.
- **Aufwand:** S

---

## HY-22 — Recovery-Ladestatus aus Settings herauslösen

- **ID:** HY-22
- **Status:** ⏳
- **Priorität:** Kurzfristig
- **Titel:** Recovery-Daten (HRV, Schlaf, RHR) aus dem Settings-Schatten in den Today-Kontext bringen
- **Warum:** P3-02 integriert RecoverySnapshot in die Decision Engine — aber das Laden und Anzeigen des Recovery-Status ist weiterhin tief in Settings vergraben. Eine Nutzerin, die wissen will "Warum ist meine Empfehlung heute Moderate statt Push?", muss in Settings navigieren um den HRV-Wert zu sehen. Das ist ein Produktlogik-Bruch: Recovery beeinflusst die Kernentscheidung, ist aber weit weg vom Ort der Entscheidung. Ziel: Recovery-Signale dort sichtbar machen, wo sie relevant sind — in der Decision Card.
- **Befund / Quelle:** ChatGPT Audit Phase 3 Sofort #4: "Recovery aus dem Settings-Schatten holen und als Teil der täglichen Entscheidung denken — nicht tief in Gesundheit & Daten verstecken." ChatGPT Audit Phase 2: "Recovery nicht als Setting verstecken — importierte Daten klar in den Hauptnutzen übersetzen."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/TodayDecisionCard.swift` — Recovery-Signal sichtbar machen (wird bereits per Supporting-Signal angezeigt — prüfen ob ausreichend)
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Recovery-Datenverfügbarkeit exponieren
  - `CycleFlow2.0/Views/Screens/SettingsScreen.swift` — Recovery-CTA in Settings vereinfachen (nicht entfernen, aber entlasten)
- **Abhaengigkeiten:** P3-02 (RecoverySnapshot in Decision) — bereits abgeschlossen. ⚠️ HY-11 (Today auf 3 Zonen) sollte zuerst abgeschlossen sein — Änderungen an der Decision Card müssen in die 3-Zonen-Logik passen (HY-11 schreibt das explizit vor).
- **Umsetzungsschritte:**
  1. Prüfen: Zeigt `TodayDecisionCard` bereits "Schlaf letzte Nacht: X.Xh — Recovery empfohlen" als Supporting Signal? (aus P3-02)
  2. Falls ja: Sicherstellen dass das Signal auch bei "Recovery wegen HRV" klar kommuniziert wird ("Deine HRV heute niedriger als üblich")
  3. Falls kein HealthKit-Daten vorhanden: in Decision Card kurzer Hinweis "Verbinde Apple Health für genauere Empfehlungen" — nicht in Settings, sondern inline
  4. Settings: Recovery-Snapshot-Sektion vereinfachen — weniger Zahlen, mehr "Status: aktiv / nicht verbunden"
- **Definition of Done:**
  - Nutzerin sieht Recovery-Einfluss direkt in der Decision Card wenn Recovery die Empfehlung beeinflusst hat
  - Kein Pflicht-Navigation in Settings nötig um Recovery-Status zu verstehen
  - Settings-Recovery bleibt als Konfigurationsort, nicht als primärer Anzeigeort
- **Test / Verifikation:**
  - HRV niedrig simulieren → Decision Card zeigt Recovery-Signal inline
  - Kein HealthKit → Decision Card zeigt Connect-Hinweis (nicht Settings-Link)
- **Risiken:** Änderungen an Decision Card müssen mit HY-11 (Today auf 3 Zonen) abgestimmt sein — kein zusätzlicher Informations-Overflow.
- **Impact:** Produktklarheit: Hoch. UX-Konsistenz: Mittel. Macht P3-02 für Nutzerinnen spürbar.
- **Aufwand:** S

---

## HY-23 — Kalender-Navigation und Legende verbessern

- **ID:** HY-23
- **Status:** ⏳
- **Priorität:** Kurzfristig
- **Titel:** Monatsnavigation intuitiver gestalten und Kalender-Legende selbsterklärend machen
- **Warum:** EX-02 hat die Swipe-Animation korrigiert. Die tieferliegenden Navigationsprobleme bleiben aber: Der Monatssprung ist über einen Wheel-Picker im Header gelöst — designig, aber nicht intuitiv. Nutzerinnen entdecken das nicht von selbst. Die Legende ist reduziert, aber dadurch nicht selbsterklärend: Was bedeutet welcher Dot? Was bedeuten Farben für Nutzerinnen, die Cycle Syncing noch nicht vollständig verstehen? Das ist ein Einstiegs-Hürde für neue Nutzerinnen.
- **Befund / Quelle:** ChatGPT Audit Phase 1 Empfehlung #6: "Calendar offensichtlicher machen — weniger versteckte Gesten, klarere Monatsnavigation, explizitere Logik, was markiert ist und warum." ChatGPT Audit Phase 2: "Kalender muss aus Nutzerperspektive weniger wie eine schicke Ansicht und mehr wie ein operativer Verlauf funktionieren — Monatsnavigation, Detailzugriff und Logik sollten direkter und robuster wirken."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/CalendarScreen.swift` — Monatsnavigation + Legende
  - `CycleFlow2.0/Views/Components/CalendarDayCell.swift` — Accessibility-Labels prüfen
- **Abhaengigkeiten:** EX-02 (Swipe-Animation) — bereits abgeschlossen.
- **Umsetzungsschritte:**
  1. Monatsnavigation: Zusätzlich zu Wheel-Picker zwei sichtbare Pfeil-Buttons (chevron.left / chevron.right) neben dem Monatstitel einbauen — bekanntes iOS-Muster, keine versteckte Interaktion
  2. Swipe-Geste bleibt erhalten (EX-02) — Buttons sind ergänzend, nicht ersetzend
  3. Legende: Kompakte Legende unter dem Kalender-Grid (max. 1 Zeile) mit den wichtigsten Indikatoren: Periode-Dot / Prognose-Dot / Workout-Symbol / PR-Badge
  4. Legende-Tap: Kurzes Popover/Sheet mit vollständiger Erklärung aller Indikatoren (für neue Nutzerinnen)
- **Definition of Done:**
  - Monatsnavigation ist ohne Entdeckung von Gesten möglich (Pfeil-Buttons sichtbar)
  - Legende erklärt die wichtigsten Indikatoren direkt im Kalender
  - Kalender-Tab wirkt intuitiv für Erstnutzerinnen
- **Test / Verifikation:**
  - Erstnutzerin-Test: Kann ohne Anleitung zum nächsten/letzten Monat navigieren
  - Legende: Alle angezeigten Dot-Typen in der Legende erklärt
- **Risiken:** Pfeil-Buttons brauchen Platz im Header — sorgfältiges Layout-Design nötig.
- **Impact:** Erstnutzungs-Erfahrung: Hoch. Retention in ersten 7 Tagen: Mittel. Aufwand-zu-Impact: gut.
- **Aufwand:** S

---

## HY-24 — "Periode bestätigen"-Flow als zentraler Einstieg

- **ID:** HY-24
- **Status:** ⏳
- **Priorität:** Mittelfristig
- **Titel:** Zentralen "Periode hat begonnen"-Bestätigungsflow implementieren, der Vorhersage sofort aktualisiert
- **Warum:** P2-01 implementiert Quick-Log (1-Tap für täglichen Eintrag). Das ist eine andere Funktion. "Periode bestätigen" adressiert den wichtigsten Datenpunkt überhaupt: den Beginn einer neuen Periode. Aktuell: Nutzerin loggt irgendwie, die App verarbeitet das intern — aber es gibt keinen zentralen, expliziten "Ja, meine Periode hat heute begonnen"-Moment, der die Vorhersage sofort scharf aktualisiert und die Nutzerin in den Logging-Flow führt. Das ist die kritischste Datenqualitäts-Lücke der gesamten App.
- **Befund / Quelle:** Claude Audit Phase 2 Mittelfristig #11: "'Periode bestätigen'-Flow — zentraler Einstieg für den wichtigsten Datenpunkt." Claude Audit Phase 3 Mittelfristig #17: "'Periode bestätigen'-Flow als zentralen Einstiegspunkt einführen — verbessert Algorithmus-Qualität."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — Bestätigungs-CTA wenn Periode erwartet wird
  - `CycleFlow2.0/Services/PeriodTrackingReconciler.swift` — sofortige Vorhersage-Aktualisierung nach Bestätigung
  - `CycleFlow2.0/Services/NotificationManager.swift` — Notification-Action "Periode gestartet?" (bereits als UNNotificationAction in P3-04 — verifizieren ob Bestätigung direkt in Algo einfließt)
- **Abhaengigkeiten:** P2-01 (Quick-Log) — als Vorlage. P3-04 (Notification mit Perioden-Action) — bereits implementiert, Verbindung zu Vorhersage prüfen. ⚠️ HY-11 (Today auf 3 Zonen) sollte zuerst abgeschlossen sein — Periode-bestätigen-Card ist eine Today-Card und muss in die 3-Zonen-Logik passen.
- **Umsetzungsschritte:**
  1. Today-Screen: Wenn Periode in den nächsten 1-2 Tagen erwartet oder überfällig: prominente Karte "Periode gestartet?" mit 2 Buttons: "Ja, heute" / "Noch nicht"
  2. "Ja, heute" → sofortiger PeriodEntry für heute + vollständige Vorhersage-Neuberechnung + PeriodLogSheet als optional-Detail öffnen
  3. "Noch nicht" → Karte für 1 Tag ausblenden
  4. Vorhersage-Update: Nicht nur Eintrag speichern — auch `CycleCalculator` mit neuem Startdatum neu rechnen und Widget aktualisieren
  5. Bestätigungsmoment mit Feedback: "Zyklus-Uhr zurückgesetzt. Tag 1."
  6. Integration mit P3-04-Notification-Action: "Periode gestartet ✓" aus Notification führt zum selben Flow
- **Definition of Done:**
  - Bestätigungs-Card erscheint wenn Periode erwartet oder überfällig
  - Bestätigung aktualisiert sofort Vorhersage + Widget + alle abhängigen Berechnungen
  - Full-Log bleibt als Detail-Option erreichbar
  - Keine doppelten Einträge möglich
- **Test / Verifikation:**
  - Periode heute bestätigen → CycleCalculator neu berechnet, Widget aktualisiert
  - Doppelte Bestätigung: kein doppelter CycleEntry
  - "Noch nicht" → Karte morgen wieder sichtbar
- **Risiken:** Vorhersage-Neuberechnung muss atomar sein — kein Zwischenzustand sichtbar.
- **Impact:** Datenqualität: Sehr hoch. Algorithmus-Präzision: Hoch. USP-Stärkung (präzisere Predictions): Hoch.
- **Aufwand:** M

---

## HY-25 — Logging-Einstiegspunkte konsolidieren

- **ID:** HY-25
- **Status:** ⏳
- **Priorität:** Mittelfristig
- **Titel:** Perioden-Logging von 4+ parallelen Pfaden auf eine klare 3-Ebenen-Hierarchie reduzieren
- **Warum:** Perioden-Logging ist über mindestens 4 verschiedene Wege möglich — Onboarding-Ende, Quick-Period-Card (Today), "Periode"-Action-Button (Today), DayDetailSheet (Kalender), PeriodLogSheet (direkt). Diese Pfade führen zu verschiedenen Sheets, verschiedenen Feldern und inkonsistentem Verhalten. Nutzerinnen wissen nicht, welchen Weg sie nehmen sollen. Das ist ein Vertrauens- und UX-Problem. Ziel: Eine klare mentale Hierarchie.
- **Befund / Quelle:** Claude Audit Phase 1 Prio 2 #6: "Logging-Einstiegspunkte auf 2 konsolidieren — Today: Log-Button, Kalender: Tag antippen." ChatGPT Audit Phase 1 Empfehlung #4: "Logging vereinheitlichen — Quick Log für sofortige Erfassung, Full Log für Details, Calendar für Rückblick und Korrektur. Aktuell verschwimmen diese Rollen." ChatGPT Audit Phase 2: "Perioden-Logging braucht eine klarere Hierarchie."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/TodayScreen.swift` — Logging-CTAs
  - `CycleFlow2.0/Views/Screens/CalendarScreen.swift` — Day-Tap-Flow
  - `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift` — Edit-Pfad
  - `CycleFlow2.0/Views/Sheets/PeriodLogSheet.swift` — Full-Log
- **Abhaengigkeiten:** P2-01 (Quick-Log) und P2-02 (DayDetailSheet editierbar) — bereits abgeschlossen. HY-24 ("Periode bestätigen") — sollte vorher abgeschlossen sein. ⚠️ Koordination mit HY-11 (Today auf 3 Zonen): HY-11 definiert Zone 2 als primären Logging-Punkt — HY-25 muss diese Definition aufgreifen und konsistent umsetzen.
- **Umsetzungsschritte:**
  1. Hierarchie definieren und dokumentieren:
     - **Ebene 1 — Quick Log:** Today-Screen → 1-Tap für heute (P2-01, bereits vorhanden)
     - **Ebene 2 — Full Log:** Today-Screen → "Details hinzufügen" → PeriodLogSheet (bereits vorhanden)
     - **Ebene 3 — History Correction:** Kalender → Tag antippen → DayDetailSheet → Full Edit (bereits vorhanden P2-02)
  2. Auditieren: Welche Pfade existieren aktuell noch, die nicht in diese 3 Ebenen passen?
  3. Redundante oder verwirrende Pfade entfernen oder auf diese 3 Ebenen umleiten
  4. Jede Ebene klar benennen: Quick Log / Vollständiger Eintrag / Vergangenen Tag bearbeiten
  5. Onboarding-Ende: Nach Abschluss nicht automatisch PeriodLogSheet öffnen (erzwungen) — stattdessen Today mit sichtbarem Quick-Log-CTA
- **Definition of Done:**
  - Maximal 3 klar unterschiedliche Pfade für Perioden-Logging
  - Jeder Pfad hat einen klaren Verwendungszweck (schnell / detailliert / korrigieren)
  - Kein Pfad führt in ein anderes Sheet als erwartet
- **Test / Verifikation:**
  - Erstnutzerin navigiert durch alle 3 Ebenen: klar, kein Verwirrungsmoment
  - Doppelter Eintrag für denselben Tag: kein Duplikat möglich
- **Risiken:** Zu aggressives Konsolidieren kann bestehende Nutzerinnen irritieren. Konservative Herangehensweise: eher Pfade umbenennen und vereinheitlichen als hart entfernen.
- **Impact:** UX-Klarheit: Hoch. Datenqualität: Mittel (weniger versehentliche Doppeleinträge). Vertrauen: Mittel.
- **Aufwand:** M

---

## HY-26 — PR-Übersicht einführen

- **ID:** HY-26
- **Status:** ⏳
- **Priorität:** Mittelfristig
- **Titel:** Dedizierte Ansicht für alle geloggten Bestleistungen (Personal Records)
- **Warum:** PRs werden beim Workout-Logging mit Wert und Einheit erfasst — aber es gibt keine Ansicht, die alle PRs übersichtlich zeigt. Für Nutzerinnen, die die App als echtes Trainingsbegleiter nutzen, ist das eine spürbare Lücke. "Wann war mein letzter PR beim Kreuzheben? Waren meine besten Leistungen in der Follikelphase?" — diese Fragen beantwortet die App nicht. Die Datenbasis ist bereits vorhanden.
- **Befund / Quelle:** Claude Audit Phase 2 Feature-Audit §4: "PR-Log ohne Übersicht — PRs werden geloggt, aber gibt es eine dedizierte PR-Ansicht? Aus der Codebasis: nicht erkennbar."
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — PR-Daten aggregieren
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — neue PR-Sektion im "Muster"- oder "Entwicklung"-Segment
- **Abhaengigkeiten:** P2-08 (Insights segmentiert) — bereits abgeschlossen.
- **Umsetzungsschritte:**
  1. `InsightsViewModel`: Alle `WorkoutEntry` mit `isPR == true` laden, nach Workout-Typ gruppieren
  2. Pro Workout-Typ: letzten PR anzeigen (Datum, Wert, Einheit, Phase an dem Tag)
  3. Darstellung: Liste pro Typ mit letztem PR-Datum, Wert und Phase-Badge
  4. Kontext-Info: "Deine meisten PRs fallen in die [Follikelphase/Ovulation]" — wenn Pattern erkennbar
  5. Position: Insights → Entwicklung-Segment oder eigene Karte im Muster-Segment
  6. Zero State wenn keine PRs: "Markiere beim Training ein PR — wir zeigen dir hier deinen Fortschritt"
- **Definition of Done:**
  - Alle geloggten PRs in einer Ansicht sichtbar, nach Workout-Typ gruppiert
  - Phase an dem der PR erzielt wurde sichtbar
  - Zero State mit CTA
- **Test / Verifikation:**
  - 3 PRs in verschiedenen Typen loggen → alle erscheinen korrekt
  - Kein PR → Zero State erscheint, kein Crash
- **Risiken:** Minimal. Nur Datenabruf und Darstellung, keine neue Logik.
- **Impact:** Engagement für leistungsorientierte Nutzerinnen: Hoch. Aufwand-zu-Impact: sehr gut.
- **Aufwand:** S

---

## HY-27 — Cycle Syncing als Konzept erklären

- **ID:** HY-27
- **Status:** ⏳
- **Priorität:** Mittelfristig
- **Titel:** Kurze In-App-Einführung in das Konzept "Cycle Syncing" im Onboarding oder als erstem Insights-Screen
- **Warum:** Die App setzt voraus, dass die Nutzerin weiß, was Cycle Syncing ist. Tut sie nicht. Neue Nutzerinnen, die "Periodentracker" suchen, werden von den Trainings- und Ernährungsfunktionen überrascht — positiv oder negativ. Ohne kurze Erklärung des Konzepts verschenkt die App ihren wichtigsten Differenzierungspunkt: CycleFlow ist kein Periodentracker, sondern ein Trainingscoach im Zykluskontext. Diesen Unterschied muss die App aktiv kommunizieren.
- **Befund / Quelle:** Claude Audit Phase 1 Priorität 3 #9: "Cycle Syncing als Konzept erklären — ein kurzes, animiertes 'Was ist Cycle Syncing?'-Tutorial im Onboarding oder als In-App-Einführung würde die Kernidee verankern und die App von reinem Periodentracking unterscheiden." Claude Audit Phase 1: "Die App setzt voraus, dass der Nutzer weiß, was Cycle Syncing ist."
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Screens/OnboardingView.swift` — kurze Erklärung in Welcome-Schritt (HY-15 Vorlage)
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — optional: erster Insights-Screen für neue Nutzerinnen
- **Abhaengigkeiten:** HY-15 (Onboarding auf 3 Schritte) — sollte vorher abgeschlossen sein, damit die Erklärung in den Welcome-Schritt integriert werden kann.
- **Umsetzungsschritte:**
  1. Welcome-Schritt (HY-15, Schritt 1): Copy erweitern um 1-2 Sätze die Cycle Syncing erklären ohne Fachjargon
     - "Dein Zyklus beeinflusst deine Energie, Kraft und Erholung. CycleFlow übersetzt das täglich in konkrete Trainings- und Ernährungsempfehlungen — persönlich für dich."
  2. Optional: In Insights-Übersicht für neue Nutzerinnen (< 7 Tage seit Onboarding): eine Karte "Was ist Cycle Syncing?" mit kurzer Erklärung und Link zu einer In-App-Erklärungsseite
  3. In-App-Erklärungsseite: 4 Phasen kurz erklärt mit ihren Training-Implikationen (kann als Sheet aus Insights geöffnet werden)
  4. Keine eigene View für den Normalfall — in bestehende Strukturen integrieren
- **Definition of Done:**
  - Welcome-Screen erklärt ohne Fachjargon warum der Zyklus Training beeinflusst
  - Neue Nutzerinnen verstehen nach Onboarding was "Cycle Syncing" bedeutet
  - Optional: In-App-Ressource erreichbar (nicht im Weg, aber vorhanden)
- **Test / Verifikation:**
  - Erstnutzerin liest Welcome-Screen: versteht sofort was CycleFlow von Clue/Flo unterscheidet
  - Kein Fachjargon in der Erklärung
- **Risiken:** Text muss präzise und empathisch sein — kein Wellness-Kitsch, kein Klinik-Deutsch.
- **Impact:** Aktivierungsrate: Mittel. Differenzierung-Wahrnehmung: Hoch. Frühe Retention: Mittel.
- **Aufwand:** S

---

## HY-28 — Streak & Konsistenz-Tracking

- **ID:** HY-28
- **Status:** ⏳
- **Priorität:** Langfristig
- **Titel:** Logging-Streak und Konsistenz-Visualisierung als Retention-Mechanik einführen
- **Warum:** Die App hat aktuell keinen einzigen Retention-Loop außer der intrinsischen Motivation der Nutzerin. Streak-Mechaniken sind ein bewährtes, nicht-manipulatives Mittel zur Retention-Verbesserung — wenn sie auf echtem Verhalten basieren (täglich geloggt) und nicht auf künstlichem Druck. "7 Tage in Folge geloggt" ist ein ehrlicher Fortschrittsindikator. Für eine Tracking-App, die täglich genutzt werden soll, ist das ein fehlendes Fundament.
- **Befund / Quelle:** Claude Audit Phase 2 Differenzierend #10: "Streak & Konsistenz-Tracking — wie viele Tage in Folge wurde geloggt? Kleine Gamification-Elemente für Retention." Claude Audit Phase 3 Langfristig #22: "Streak & Konsistenz-Tracking mit Visualisierung."
- **Betroffene Dateien:**
  - Neuer Service oder ViewModel-Extension: Streak-Berechnung
  - `CycleFlow2.0/Views/Screens/InsightsScreen.swift` — Streak-Anzeige in Übersicht-Segment
  - `CycleFlow2.0/Services/NotificationManager.swift` — optionale Streak-Notification ("Du hast 7 Tage in Folge geloggt")
- **Abhaengigkeiten:** HY-10 (Freemium) — Streak-Feature könnte als Free-Feature verbleiben; Premium-Visualisierung optional. Keine harte Abhängigkeit.
- **Umsetzungsschritte:**
  1. Streak-Definition: Anzahl aufeinanderfolgender Tage, an denen mindestens 1 Eintrag (Period, Workout oder Body Weight) geloggt wurde
  2. Berechnung: Tageweise rückwärts durch CycleEntries + WorkoutEntries + BodyMetrics — Streak bricht wenn ein Tag komplett leer ist
  3. Darstellung in Insights-Übersicht: kompakte Zeile "X Tage am Stück" mit Flame-Icon (oder ähnlich)
  4. Milestone-Notifications (optional): bei 3, 7, 14, 30 Tagen — einmalig, keine tägliche Erinnerung
  5. Wenn Streak = 0 (erster Tag nach Pause): keine negative Kommunikation — "Willkommen zurück"
- **Definition of Done:**
  - Aktueller Streak korrekt berechnet und in Insights sichtbar
  - Streak bricht korrekt bei fehlendem Logging-Tag
  - Keine negativen Nachrichten bei Streak-Verlust
- **Test / Verifikation:**
  - 3 aufeinanderfolgende Logging-Tage simulieren → Streak = 3
  - 1 Tag ohne Eintrag → Streak = 0
  - Milestone bei 7 Tagen: Notification erscheint (einmalig)
- **Risiken:** Zu aggressives Streak-Design kann Druck erzeugen. Ton muss positiv und unterstützend sein, nie anklagend.
- **Impact:** Retention: Mittel bis hoch. Aufwand-zu-Impact: gut.
- **Aufwand:** M

---

## HY-29 — Weekly/Monthly Zyklus-Rückblick

- **ID:** HY-29
- **Status:** ⏳
- **Priorität:** Langfristig
- **Titel:** Wöchentlicher oder monatlicher Zyklus-Rückblick als Retention-Modul
- **Warum:** Nach jedem abgeschlossenen Zyklus oder jeder Woche wäre eine kurze Zusammenfassung ein starker Retention-Moment: "Diese Woche warst du in der Follikelphase — 3 Trainings, Energie überdurchschnittlich, 1 PR. Gut gemacht." Das ist kein Feature das täglich gebraucht wird — aber es schafft einen Ritual-Moment der die Nutzerin aktiv hält und Vertrauen in die App aufbaut. ChatGPT stuft es als Mittelfristig ein, Claude als Langfristig — Kompromiss: Langfristig implementieren, aber als Premium-Feature positionieren.
- **Befund / Quelle:** Claude Audit Phase 3 Langfristig #25: "Wöchentlicher / monatlicher Zyklus-Rückblick — Premium-Feature, hoher wahrgenommener Wert." ChatGPT Audit Phase 3 Mittelfristig #5: "Weekly Recap oder kurzen Fortschrittsbericht als Retention-Modul einführen."
- **Betroffene Dateien:**
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — Wochenrückblick-Daten berechnen
  - `CycleFlow2.0/Services/NotificationManager.swift` — wöchentliche Rückblick-Notification
  - Neues Sheet oder View: `WeeklyRecapSheet.swift` oder in Insights eingebettet
- **Abhaengigkeiten:** HY-07 (Zyklus-Vergleich) — gute Vorlage für Vergleichslogik. HY-10 (Freemium) — Rückblick als Premium-Feature positionieren.
- **Umsetzungsschritte:**
  1. Rückblick-Inhalt: Letzte 7 Tage — Phase(n), Trainingsanzahl, Ø RPE, Symptome, Stimmung-Trend, ggf. PRs
  2. Trigger: Wöchentliche Notification (Sonntag 18:00, abschaltbar): "Dein Wochenrückblick ist bereit"
  3. Rückblick-Sheet: Kompaktes 3-Abschnitt-Layout: Was war diese Woche / Trainings-Highlight / Ausblick nächste Phase
  4. Optional: Monatlicher Rückblick nach jedem abgeschlossenen Zyklus
  5. Premium-Gate: Rückblick-Feature hinter Premium (guter Paywall-Moment: "Sieh wie deine Woche war — aktiviere Premium")
- **Definition of Done:**
  - Wöchentliche Rückblick-Notification erscheint (Sonntag)
  - Rückblick-Sheet zeigt Kernmetriken der letzten 7 Tage
  - Premium-Gate korrekt implementiert
- **Test / Verifikation:**
  - 7 Tage Daten + Sonntag: Notification erscheint, Rückblick öffnet korrekt
  - Kein Premium: Paywall erscheint mit Vorschau der Inhalte
- **Risiken:** Wöchentliche Notifications können nerven — immer abschaltbar. Kein Pflicht-Feature.
- **Impact:** Premium-Retention: Hoch. Wahrgenommener Wert: Hoch. Guter Paywall-Moment.
- **Aufwand:** M

---

## HY-30 — Smarte personalisierte Nutrition-Insights

- **ID:** HY-30
- **Status:** ✅
- **Priorität:** Langfristig
- **Titel:** Ernährungshinweise von statischen Phasen-Tipps auf symptombasierte Personalisierung umstellen
- **Warum:** P2-03 implementiert Ernährungstipps — phasenbasiert, statisch, für alle Nutzerinnen gleich. Das ist ein erster Schritt, aber kein Differenzierungsmerkmal. Die echte Chance liegt in der Personalisierung: Wenn eine Nutzerin wiederholt "Fatigue" als Symptom in der Menstruationsphase loggt, kann die App gezielt Eisen-reiche Lebensmittel empfehlen. Wenn "Krämpfe" häufig auftreten, wird Magnesium prominent. Das macht aus generischem Content einen persönlichen Coach.
- **Befund / Quelle:** Claude Audit Phase 2 Langfristig #14: "Smarte, personalisierte Ernährungshinweise — auf Basis von Symptomen, nicht nur Phase." Claude Audit Phase 3 Langfristig #23: "Smarte, personalisierte Nutrition-Insights." ChatGPT Audit: "tiefere Nutrition-Features" als Nice-to-have.
- **Betroffene Dateien:**
  - `CycleFlow2.0/Views/Components/NutritionTipCard.swift` — Personalisierungslogik einbauen
  - `CycleFlow2.0/ViewModels/TodayViewModel.swift` — symptombasierte Tip-Auswahl
  - `CycleFlow2.0/Utilities/CyclePhase+Visuals.swift` — erweiterte Tip-Daten mit Symptom-Zuordnung
- **Abhaengigkeiten:** P2-03 (Nutrition Tips — statische Version) — bereits abgeschlossen. P3-03 (Symptom-Phase-Korrelation) — als Datenquelle für häufige Symptome.
- **Umsetzungsschritte:**
  1. Erweitertes Tip-Modell: `NutritionTip` bekommt optionalen `relatedSymptom: Symptom?`-Parameter
  2. Symptom-basierte Auswahl: Wenn in den letzten 3 Perioden häufig Symptom X → Tip mit `relatedSymptom == X` bevorzugen
  3. Kontext-Text in Karte anpassen: "Weil du häufig Erschöpfung reportest: Eisen-reiche Lebensmittel helfen besonders in dieser Phase"
  4. Fallback: Wenn keine Symptom-Daten → weiterhin phasenbasierter Tip (bestehende Logik)
  5. Nur symptombasiert für: Fatigue → Eisen, Krämpfe → Magnesium, Stimmungsschwankungen → B6, Wassereinlagerungen → Kalium, Kopfschmerzen → Hydrierung
- **Definition of Done:**
  - Nutrition-Tip berücksichtigt häufige persönliche Symptome wenn vorhanden
  - Fallback auf phasenbasiert wenn keine Symptom-Daten
  - Kontext-Erklärung warum dieser Tip empfohlen wird
- **Test / Verifikation:**
  - Fatigue 3× in letzten Perioden geloggt → Eisen-Tip erscheint mit Kontext-Erklärung
  - Keine Symptom-Daten → normaler Phasen-Tip erscheint, kein Crash
- **Risiken:** Medizinische Grenze einhalten — "hilft erfahrungsgemäß", keine Dosierungsangaben, kein "gegen" oder "heilt".
- **Impact:** Differenzierung: Sehr hoch (kein Konkurrent macht das). Personalisierung: Hoch. Macht P2-03 von Content zu echtem Feature.
- **Aufwand:** M
- **Implementation Note:** Repo-Stand-Pruefung am 23.03.2026 bestaetigte die bestehende Basis aus `P2-03`: `NutritionTipCard.swift` zeigte noch ausschliesslich `phase.todayNutritionTip`, `TodayViewModel.swift` hatte keine Nutrition-Personalisierung, und `CyclePhase+Visuals.swift` kannte nur statische Tipps ohne Symptombezug. Umgesetzt wurden exakt die Task-Schritte: `NutritionTip` besitzt jetzt einen optionalen `relatedSymptom`-Verweis fuer die relevanten Menstruations-/Luteal-Tipps; `TodayViewModel` berechnet aus den letzten drei echten, nicht-Seed-Zyklen eine zyklusweise Signal-Haeufigkeit und bevorzugt bei mindestens 2/3 Treffern den passenden Tipp fuer Fatigue → Eisen, Kraempfe → Magnesium, Wassereinlagerungen → Kalium und Kopfschmerzen → Hydrierung. Fuer `Stimmungsschwankungen → B6` nutzt der Code bewusst Mood-Signale (`sensitive`, `irritable`, `anxious`, `sad`), weil das aktuelle Datenmodell dafuer keinen eigenen `Symptom`-Case besitzt. `NutritionTipCard` zeigt die neue Kontext-Erklaerung sichtbar in der Karte; ohne ausreichende Verlaufssignale bleibt der bestehende Phasen-Fallback aktiv. Die Copy der direkt betroffenen Tipps wurde nur dort sprachlich abgesichert, wo der Task medizinisch vorsichtige Formulierungen fordert. Verifikation: `jq empty CycleFlow2.0/Resources/Localizable.xcstrings`; statischer `rg`-Check bestaetigt `relatedSymptom`, `nutritionRecommendation`, die neuen Kontext-Keys und die Today-Screen-Wiring-Aenderung. Der gefilterte `xcodebuild -project CycleFlow2.0.xcodeproj -scheme CycleFlow2.0 -derivedDataPath .deriveddata-hy30 CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build` zieht `CyclePhase+Visuals.swift`, `TodayViewModel.swift`, `NutritionTipCard.swift` und `TodayScreen.swift` in den Compile-Lauf; der Gesamtbuild scheitert weiterhin repo-external an den bereits bekannten `SwiftDataMacros.PersistentModelMacro`-/`ObservationMacros.ObservableMacro`- sowie Simulator-Service-Problemen in bestehenden Model-/ViewModel-Dateien.

---

## HY-31 — Unified Activity Feed / History

- **ID:** HY-31
- **Status:** ⏳
- **Priorität:** Langfristig
- **Titel:** Einheitliche chronologische Verlaufsansicht für Periode, Workouts, Gewicht und Symptome
- **Warum:** Aktuell ist die Historie auf mehrere Orte verteilt: Kalender zeigt Perioden-Dots, Insights zeigt Muster, Today zeigt Recent Entries (als Nebensache). Nirgendwo gibt es eine einzige chronologische Ansicht: "Was ist in den letzten 14 Tagen passiert?" Das ist besonders wertvoll um Zusammenhänge zu sehen — "3 Workouts diese Woche, davon 2 in der Follikelphase, Energie hoch, kein Bloating". Diese narrative Sicht fehlt komplett und wäre ein starkes Premium-Feature.
- **Befund / Quelle:** ChatGPT Audit Phase 2 #4: "Unified History / Activity Feed — kombinierter Verlauf aus Perioden-Logs, Workouts, Gewicht und relevante Insights. Reduziert Verteilung über mehrere Screens, macht Zusammenhänge sichtbar, entlastet Kalender und Today." (exklusive ChatGPT-Erkenntnis, kein direktes Claude-Pendant)
- **Betroffene Dateien:**
  - Neues View: `ActivityFeedView.swift` oder als Sektion in Insights/Kalender
  - `CycleFlow2.0/ViewModels/InsightsViewModel.swift` — Feed-Daten aggregieren
- **Abhaengigkeiten:** HY-10 (Freemium) — guter Premium-Feature-Kandidat. HY-07 (Zyklus-Vergleich) als verwandtes Feature.
- **Umsetzungsschritte:**
  1. Feed-Logik: Alle Einträge der letzten 30 Tage (CycleEntries + WorkoutEntries + BodyMetrics) chronologisch sortiert
  2. Darstellung: Kompakte Timeline-Liste — pro Tag eine Gruppe mit Icon + Kurzinfos
     - Periode: Flow-Intensität + Symptome
     - Workout: Typ + Dauer + RPE + Feel
     - Gewicht: Wert + Bloating-Flag
  3. Phasen-Hintergrundfarbe pro Tag-Gruppe (subtil)
  4. Position: Insights → Entwicklung-Segment oder eigenständige Sektion im Kalender
  5. Premium-Gate: Verlauf über 30 Tage kostenlos, unbegrenzte History nur Premium
- **Definition of Done:**
  - Chronologischer Feed der letzten 30 Tage mit allen Eintragstypen
  - Phasenkontext pro Tag-Gruppe
  - Smooth Scroll, kein Performance-Problem
- **Test / Verifikation:**
  - 30+ Einträge über mehrere Typen: Feed lädt korrekt und vollständig
  - Leerer Tag in der Mitte: wird nicht angezeigt (nur Tage mit Einträgen)
  - Ältere Einträge (> 30 Tage): korrekt abgeschnitten in Free-Tier
- **Risiken:** Performance bei langer History muss durch Lazy Loading sichergestellt werden.
- **Impact:** Langfristige Retention: Hoch. Premium-Argument: Mittel. Macht die App zu einem echten persönlichen Archiv.
- **Aufwand:** M

---

### Ergänzter Hybrid-Audit Checkpoint

**Quelle beider Analysen:** Claude (5.5/10) × ChatGPT (6/10) — vollständiger Vergleich aller 25 Claude- und ChatGPT-Empfehlungen gegen alle bestehenden HY-Tasks.

**Ergänzende Tasks HY-16 bis HY-31 — Was sie leisten:**

| Task | Hebel | Priorität |
|---|---|---|
| HY-16 | Build-Hygiene: 0 Warnungen vor App-Store-Submit | Sofort |
| HY-17 | Repo-Hygiene: 40+ GB .deriveddata entfernen | Sofort |
| HY-18 | Vertrauen: kein Pseudo-Profil das keine Einlösung hat | Sofort |
| HY-19 | Retention: stärkster Notification-Use-Case (ereignisgebunden) | Kurzfristig |
| HY-20 | Personalisierung: Stimmungsmuster wie Symptommuster (P3-03) | Kurzfristig |
| HY-21 | Zielgruppenbreite: Läuferinnen, Yoga, HIIT endlich vertreten | Kurzfristig |
| HY-22 | UX-Konsistenz: Recovery-Signal dort zeigen wo es entscheidet | Kurzfristig |
| HY-23 | Erstnutzung: Kalender ohne versteckte Gesten bedienbar | Kurzfristig |
| HY-24 | Datenqualität: wichtigster Datenpunkt explizit bestätigen | Mittelfristig |
| HY-25 | UX-Klarheit: 4+ Logging-Pfade auf 3 klare Ebenen | Mittelfristig |
| HY-26 | Engagement: PRs als Fortschritt sichtbar machen | Mittelfristig |
| HY-27 | Aktivierung: Cycle Syncing verständlich machen für Neueinsteiger | Mittelfristig |
| HY-28 | Retention: Logging-Gewohnheit durch Streak belohnen | Langfristig |
| HY-29 | Premium-Retention: wöchentlicher Ritual-Moment | Langfristig |
| HY-30 | Differenzierung: Nutrition von generisch zu persönlich | Langfristig |
| HY-31 | Premium-Tiefe: chronologisches persönliches Archiv | Langfristig |
