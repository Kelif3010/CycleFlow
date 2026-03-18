# Vorhersage-Audit

Datum: 2026-03-18

Gepruefter Umfang:
- `TASKS.md`
- `SPEC.md`
- `PRODUCT_DECISIONS.md`
- `CycleFlow2.0/Services/CycleCalculator.swift`
- `CycleFlow2.0/ViewModels/TodayViewModel.swift`
- `CycleFlow2.0/ViewModels/CalendarViewModel.swift`
- `CycleFlow2.0/ViewModels/InsightsViewModel.swift`
- `CycleFlow2.0/Services/HealthKitManager.swift`
- `CycleFlow2.0/Services/ClueDataImporter.swift`
- `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift`
- `CycleFlow2.0Tests/CycleFlow2_0Tests.swift`

Methode:
- Statisches Code-Audit
- Audit der bestehenden Tests
- Kritische Pruefung der Modellannahmen und der Vertrauenswuerdigkeit der Vorhersagen
- Gezielter `xcodebuild test` wurde versucht, lieferte in dieser Umgebung aber kein belastbares Ergebnis

## Bestaetigte Bugs

### 1. Kritisch: Ungueltige Zykluslaengen koennen die Berechnungen zum Absturz bringen
- Bereich: Zyklustag / Forecast / Phase
- Beleg: `CycleCalculator.swift:4-9`, `CycleCalculator.swift:28-45`
- Warum das wichtig ist:
  Der Code validiert `manualCycleLength` nicht konsequent. Wenn beschaedigte SwiftData-Daten oder fehlerhafte Imports `0` oder andere ungueltige Werte enthalten, kann `cycleDay()` durch Modulo mit `0` abstuerzen. Auch andere ungueltige Werte erzeugen unsinnige Prognosen.
- Reproduktion:
  `CycleSettings.manualCycleLength = 0` in persistierten Daten setzen und Today/Calendar/Insights oeffnen.
- Vorgeschlagener Fix:
  Eine zentrale Validierungsschicht einfuehren. `effectiveCycleLength` sollte nur gueltige Werte liefern und sonst auf sichere Defaults zurueckfallen. `cycleDay`, `phase`, `forecast` und die Countdown-Funktionen sollten zusaetzlich defensiv absichern.
- Vorgeschlagene Tests:
  Tests fuer `0`, `-1`, `20`, `46` und andere ungueltige Werte, mit Nachweis, dass kein Crash entsteht.

### 2. Hoch: Die Phasengrenze fuer Ovulation ist um einen Tag verschoben und widerspricht Tests/SPEC
- Bereich: Phasenberechnung / Ovulationsprognose
- Beleg: `CycleCalculator.swift:44-58`, `CycleFlow2_0Tests.swift:79-100`, `CycleFlow2_0Tests.swift:305-327`
- Warum das wichtig ist:
  `phase()` wechselt aktuell an Tag `cycleLength - 14` in `.ovulation`. Die vorhandenen Tests erwarten aber, dass dieser Tag noch follikulaer ist und die Ovulation erst einen Tag spaeter beginnt. Dadurch verschieben sich Phasenanzeige, Workout-Korrelationen und Forecasts an einer sehr sensiblen Grenze.
- Reproduktion:
  `phase(cycleDay: 14, periodDuration: 5, cycleLength: 28)` liefert aktuell `.ovulation`, waehrend die Tests `.follicular` erwarten.
- Vorgeschlagener Fix:
  Eine einzige fachliche Regel festlegen und Code, Tests und Texte darauf ausrichten. Wenn `cycleLength - 14` nur der Peak-Tag sein soll, darf der Phasenwechsel nicht implizit dieselbe Grenze verwenden.
- Vorgeschlagene Tests:
  Parametrisierte Grenztests fuer `21`, `28`, `45` Tage und mehrere Periodendauern.

### 3. Hoch: Ein Periodenstart in der Zukunft wird stillschweigend in einen scheinbar gueltigen Zyklustag umgerechnet
- Bereich: Zyklustag / Vertrauenswuerdigkeit
- Beleg: `CycleCalculator.swift:28-41`
- Warum das wichtig ist:
  Wenn `lastPeriodStartDate` in der Zukunft liegt, markiert die App das nicht als ungueltig. Stattdessen wird ein positiver Zyklustag berechnet, der glaubwuerdig aussieht, aber fachlich falsch ist.
- Reproduktion:
  `lastPeriodStartDate` auf morgen setzen. Today zeigt dann einen späten Zyklustag statt eines ungueltigen Zustands.
- Vorgeschlagener Fix:
  Zukunftsanker explizit abfangen: entweder clampen, als ungueltig behandeln oder Vorhersagen bis zur Korrektur ausblenden.
- Vorgeschlagene Tests:
  Tests fuer `morgen`, `deutlich in der Zukunft` und „Vorhersage deaktiviert bei Zukunftsdatum“.

### 4. Kritisch: Ein neuer Periodeneintrag unter 21 Tagen nach dem letzten Start verfaelscht den bestehenden Zyklus statt einen neuen anzulegen oder als fraglich zu markieren
- Bereich: Manuelles Logging / Lernlogik
- Beleg: `TodayViewModel.swift:78-130`
- Warum das wichtig ist:
  Der Code benutzt `gapToCurrentStart >= 21` als einziges Signal fuer einen neuen Zyklus. Wenn eine Nutzerin 20 Tage nach dem letzten Start erneut Blutung loggt, wird die alte Periode kuenstlich verlaengert, statt einen neuen Zyklus anzulegen oder den Fall als auffaellig zu markieren. Das verfaelscht Periodendauer, Confidence und Forecast.
- Reproduktion:
  Startdatum 1. Maerz, dann einen Periodentag am 21. Maerz loggen. Der bestehende Record wird zu einer 21-Tage-Periode gestreckt.
- Vorgeschlagener Fix:
  „Gleicher Blutungsblock“ und „neuer Zyklus“ fachlich trennen. Die Erweiterung einer Periode sollte sich am letzten `endDate` orientieren, nicht nur am Abstand zum letzten Start.
- Vorgeschlagene Tests:
  Faelle fuer `+6`, `+10`, `+20`, `+21` und `+45` Tage.

### 5. Hoch: Kalenderbasierte Perioden-Korrekturen halten `CycleRecord` nicht synchron
- Bereich: Korrekturen / adaptive Zykluslaenge / Confidence
- Beleg: `DayDetailSheet.swift:118-188`
- Warum das wichtig ist:
  Im Kalender werden Eintraege und teilweise `lastPeriodStartDate` geaendert, aber die `CycleRecord`-Historie wird nicht neu aufgebaut. Dadurch kann die UI einen korrigierten Start zeigen, waehrend adaptive Laenge, Periodendauer und Confidence noch auf alten Daten beruhen.
- Reproduktion:
  Im Kalender einen Periodentag hinzufuegen, der eigentlich einen neuen Zyklus starten muesste. `CycleEntry` aendert sich, `CycleRecord` bleibt alt.
- Vorgeschlagener Fix:
  Kalender-Aenderungen durch dieselbe Reconciliation wie beim Logging schicken oder `CycleRecord`s nach jeder relevanten Aenderung aus den Periodentagen neu ableiten.
- Vorgeschlagene Tests:
  Tests, die zeigen, dass Kalender-Hinzufuegen und Entfernen sowohl den Anker als auch die Record-Historie aktualisieren.

### 6. Hoch: Das Entfernen des letzten Periodentags laesst `lastPeriodStartDate` veraltet stehen
- Bereich: Korrekturen / Forecast-Anker
- Beleg: `DayDetailSheet.swift:156-188`
- Warum das wichtig ist:
  Wenn der letzte verbleibende Periodentag geloescht wird, endet `updateLastPeriodStart` frueh und behaelt den alten Anker. Danach rechnet die App weiter mit einem geloeschten Periodenstart.
- Reproduktion:
  Genau einen getrackten Blutungstag anlegen, diesen im Day Detail entfernen, danach Today erneut oeffnen.
- Vorgeschlagener Fix:
  Wenn keine Periodentage mehr existieren, Anker explizit zuruecksetzen oder in einen „Daten fehlen“-Zustand wechseln.
- Vorgeschlagene Tests:
  Regressionstest fuer das Entfernen des letzten Flow-Eintrags.

### 7. Hoch: Doppelte `CycleEntry`-Zeilen am selben Tag sind moeglich und fuehren spaeter zu Abstuerzen
- Bereich: Logging / Kalender / Import
- Beleg: `TodayViewModel.swift:53-63`, `CalendarViewModel.swift:55-59`, `HealthKitManager.swift:157-161`, `HealthKitManager.swift:234-238`, `ClueDataImporter.swift:107-111`, `ClueDataImporter.swift:145-149`, `CycleEntry.swift:4-14`
- Warum das wichtig ist:
  Das Perioden-Logging legt immer einen neuen `CycleEntry` an. Es gibt keine Eindeutigkeitsregel pro Tag. Mehrere spaetere Codepfade bauen dann `Dictionary(uniqueKeysWithValues:)`, was bei doppelten Schluesseln crasht.
- Reproduktion:
  Dasselbe Datum zweimal im Perioden-Sheet speichern und danach Kalender oder Import-Preview oeffnen.
- Vorgeschlagener Fix:
  Pro logischem Tag nur einen `CycleEntry` zulassen oder vor dem Insert denselben Tag gezielt mergen. Crash-anfaellige Dictionary-Erzeugung durch robuste Merge-Logik ersetzen.
- Vorgeschlagene Tests:
  Tests fuer doppeltes Speichern am selben Tag und dirty Store State mit doppelten Tagen.

### 8. Hoch: HealthKit-Import kann den Zyklusanker auf reines Spotting verschieben
- Bereich: HealthKit-Import / Zyklusanker
- Beleg: `HealthKitManager.swift:214-219`, `HealthKitManager.swift:271-274`, `HealthKitManager.swift:381-388`, `HealthKitManager.swift:668-702`, `HealthKitManager.swift:836-868`
- Warum das wichtig ist:
  `HKCategoryValueVaginalBleeding.unspecified` wird als `.spotting` gemappt. `latestPeriodStart(from:)` behandelt solche Samples aber als gueltigen Run-Start, waehrend `importCycleRecords()` Spotting explizit von der Zyklusrecord-Bildung ausschliesst. So kann `lastPeriodStartDate` auf einen Spotting-Tag springen, fuer den es gar keinen echten Zyklusrecord gibt.
- Reproduktion:
  HealthKit-Daten importieren, bei denen der neueste Blutungs-Run nur aus `unspecified`/Spotting besteht.
- Vorgeschlagener Fix:
  `lastPeriodStartDate` nur aus Nicht-Spotting-Runs aktualisieren, die auch wirklich als Record-Start qualifizieren.
- Vorgeschlagene Tests:
  Fall „letzter HealthKit-Run ist nur Spotting“.

### 9. Hoch: Tagesbasierte Menstruationsdaten werden timezone-empfindlich gespeichert und normalisiert
- Bereich: Import / Monatsgrenzen / `startOfDay`
- Beleg: `CycleEntry.swift:7`, `CycleRecord.swift:7`, `CycleCalculator.swift:29-34`, `HealthKitManager.swift:156-165`, `HealthKitManager.swift:233-238`, `ClueDataImporter.swift:80-92`, `ClueDataImporter.swift:107-111`
- Warum das wichtig ist:
  Menstruationsdaten sind fachlich Tagesdaten, werden hier aber als absolute `Date` gespeichert und immer wieder mit `Calendar.current.startOfDay(for:)` normalisiert. Nach Reisen oder Zeitzonenwechseln koennen Tage nach vorne oder hinten kippen.
- Reproduktion:
  Tagesdaten in einer Zeitzone importieren, danach in einer anderen Zeitzone dieselben Daten auswerten.
- Vorgeschlagener Fix:
  Tagesbasierte Zyklusdaten timezone-stabil speichern, z. B. als `DateComponents(year, month, day)` oder mit einer expliziten Local-Noon-Strategie.
- Vorgeschlagene Tests:
  Tests fuer Clue-Import, HealthKit-Import und Persistenz ueber Zeitzonenwechsel.

### 10. Hoch: Fallbacks fuer Periodendauer akzeptieren biologisch unplausible Werte aus kaputter Historie
- Bereich: Phasenberechnung / fehlerhafte Imports
- Beleg: `CycleCalculator.swift:13-25`, `CycleCalculator.swift:65-70`
- Warum das wichtig ist:
  `adaptivePeriodDuration()` filtert sauber auf `1...14`, aber `effectivePeriodDuration()` kann danach immer noch auf `settings.manualPeriodDuration` oder `records.first?.periodDuration` ohne Bereichscheck zurueckfallen. Ein kaputter Import kann so eine 20-Tage-Periode erzeugen.
- Reproduktion:
  Automatic Mode, keine gueltigen adaptiven Dauern, `records.first?.periodDuration = 20`.
- Vorgeschlagener Fix:
  Alle Pfade fuer Periodendauer validieren und ausserhalb des gueltigen Bereichs clampen oder verwerfen.
- Vorgeschlagene Tests:
  Tests fuer `0`, `15`, `20`.

## Riskante Annahmen

### 11. Hoch: Ovulation wird fuer alle Nutzerinnen als `cycleLength - 14` modelliert
- Bereich: Ovulationsprognose
- Beleg: `CycleCalculator.swift:46-47`, `CycleCalculator.swift:117`, `CycleCalculator.swift:152`, `CalendarViewModel.swift:90-91`
- Warum das wichtig ist:
  Das unterstellt eine starre Lutealphase und ignoriert individuelle Varianz, unregelmaessige Zyklen und duenne Datenlagen. Als grobe Heuristik ist das akzeptabel, aber nicht als exakte Ereignisprognose.
- Reproduktion:
  Zwei Nutzerinnen mit gleicher Durchschnittslaenge, aber sehr unterschiedlicher Schwankung, erhalten dieselbe exakte Ovulationsmarke.
- Vorgeschlagener Fix:
  Ovulation als Schaetzfenster statt als exakten Tag darstellen, mit breiterem Fenster bei niedriger Datenqualitaet.
- Vorgeschlagene Tests:
  Tests, bei denen hohe Varianz zu breiteren Fenstern fuehrt.

### 12. Hoch: Das Ovulationsfenster ist starr und naiv
- Bereich: Phasenmodell
- Beleg: `CycleCalculator.swift:46-55`
- Warum das wichtig ist:
  Das Modell benutzt fuer alle denselben festen Block. Bei kurzen Zyklen, langen Perioden oder unregelmaessigen Verlaeufen kann das fachlich unplausibel sein oder Sicherheit vortaeuschen.
- Reproduktion:
  Phasen fuer `21` oder `45` Tage Zykluslaenge und Periodendauer `10` oder `14` berechnen.
- Vorgeschlagener Fix:
  Fensterbreite an Datenqualitaet, Variabilitaet und optionale Signale koppeln. Wenn das ausserhalb des Scopes liegt, muss die App es klar als grobe Schaetzung kennzeichnen.
- Vorgeschlagene Tests:
  Parametrisierte Matrix ueber alle konfigurierbaren Extreme.

### 13. Hoch: Confidence ist zu optimistisch, weil nur die Varianz der Zykluslaengen betrachtet wird
- Bereich: Confidence-Schaetzung
- Beleg: `CycleCalculator.swift:73-95`
- Warum das wichtig ist:
  Die Confidence ignoriert Stichprobengroesse jenseits von „mindestens 3“, Datenquelle, fehlende Zyklen, Dirty Data, manuelle Korrekturen und die Frage, ob der aktuelle Anker ueberhaupt vertrauenswuerdig ist.
- Reproduktion:
  Drei Laengen wie `28, 29, 28` ergeben bereits „hoch“, obwohl die Datenbasis duenn ist.
- Vorgeschlagener Fix:
  Confidence aus mehreren Faktoren bilden: Anzahl, Streuung, Recency, Anker-Validitaet, Datenqualitaet und Luecken.
- Vorgeschlagene Tests:
  Tests, in denen gleiche Varianz bei unterschiedlicher Datenqualitaet zu unterschiedlicher Confidence fuehrt.

### 14. Hoch: Die Forecast-Ausgabe ist praeziser als das Modell rechtfertigt
- Bereich: Forecast-UI / False Precision
- Beleg: `TodayScreen.swift:77-93`, `CalendarScreen.swift:119-177`, `DayDetailSheet.swift:81-97`, `InsightsScreen.swift:40-75`, `InsightsScreen.swift:95-128`
- Warum das wichtig ist:
  Die App zeigt exakte Tage bis Ovulation, exakte Ovulationsmarken, exakte taegliche Phasen und exakte Energie-/Kraft-Prozentwerte, auch wenn die Confidence niedrig ist. Das sieht belastbarer aus, als die zugrunde liegende Heuristik ist.
- Reproduktion:
  Nur wenige stabile Zyklen eingeben. Die App zeigt trotzdem exakte Daten statt Fenster oder Unsicherheits-Hinweise.
- Vorgeschlagener Fix:
  Datumsfenster und Unsicherheitsstufen einfuehren. Bei niedriger Confidence keine exakten Ovulationsdaten und keine exakten Prozentwerte anzeigen.
- Vorgeschlagene Tests:
  Tests, die nachweisen, dass niedrige Confidence zu breiteren Fenstern und vorsichtigerer Darstellung fuehrt.

### 15. Mittel: „Temperatur bestaetigt Lutealphase“ ist zirkulaer und nutzt notfalls schwache Body-Temperature-Daten
- Bereich: HealthKit / Bestaetigungslogik
- Beleg: `HealthKitManager.swift:579-636`
- Warum das wichtig ist:
  Die Temperatur-Logik benutzt zuerst die bereits prognostizierte Ovulationsgrenze, um Follikel- und Lutealfenster zu definieren, und „bestaetigt“ dann Lutealphase, wenn das zweite Fenster waermer ist. Das ist keine unabhaengige Bestaetigung. Wenn Wrist Temperature fehlt, wird auf Body Temperature zurueckgefallen, die oft nicht als Basaltrend taugt.
- Reproduktion:
  Sparse Temperaturdaten oder nur manuelle Koerpertemperaturwerte verwenden.
- Vorgeschlagener Fix:
  Text abschwaechen, z. B. „Temperaturverlauf passt zur Lutealphase“, solange die Evidenz nicht wirklich unabhaengig ist.
- Vorgeschlagene Tests:
  Tests fuer Wrist Temperature fehlt, Body Temperature vorhanden, und fuer sparse Daten.

### 16. Mittel: Fehlende Apple-Watch-, HRV- oder Temperaturdaten reduzieren die Forecast-Spezifitaet nicht
- Bereich: Graceful Degradation / Vertrauenswuerdigkeit
- Beleg: `HealthKitManager.swift:591-635`, `TodayScreen.swift:77-93`, `CalendarScreen.swift:119-177`, `InsightsScreen.swift:40-75`
- Warum das wichtig ist:
  Technisch wird zwar auf `nil` degradiert, die Vorhersage bleibt aber gleich praezise. Nutzerinnen ohne biometrische Daten sehen dieselbe exakte Ovulationslogik wie Nutzerinnen mit besseren Signalen.
- Reproduktion:
  App ohne Temperatur- und HRV-Daten benutzen. Die Spezifitaet der Kernvorhersage aendert sich nicht.
- Vorgeschlagener Fix:
  Vorhersage-Verfuegbarkeit und Vorhersage-Sicherheit trennen. Fehlende Signale sollen die App nicht blockieren, aber die Genauigkeit sichtbar reduzieren.
- Vorgeschlagene Tests:
  Tests, in denen fehlende Watch-Daten die Confidence oder Fensterbreite sichtbar verschlechtern.

### 17. Mittel: Import-Heuristiken machen aus lueckenhaften Blutungstagen exakte Periodendauern
- Bereich: HealthKit / Clue-Import
- Beleg: `HealthKitManager.swift:394-428`, `ClueDataImporter.swift:322-369`
- Warum das wichtig ist:
  Beide Importpfade mergen Blutungstage bei einer Luecke `<= 2` zu einem Run und speichern dann die komplette Spannweite als exakte `periodDuration`. Sparse Daten sehen dadurch zu sauber und zu genau aus.
- Reproduktion:
  Nur den 1. und 3. Maerz als Nicht-Spotting importieren. Daraus wird effektiv eine 3-Tage-Periode.
- Vorgeschlagener Fix:
  Beobachtete und inferierte Periodendauer trennen oder einen Qualitaetsindikator speichern.
- Vorgeschlagene Tests:
  Tests fuer Luecken von `1`, `2` und `3` Tagen.

## Akzeptable Vereinfachungen

### 18. Niedrig: Neuere gueltige Zykluslaengen staerker zu gewichten ist als V1-Heuristik vertretbar
- Bereich: adaptive Zykluslaenge
- Beleg: `CycleCalculator.swift:157-183`
- Warum das vertretbar ist:
  Ein gewichteter Durchschnitt der letzten sechs gueltigen Zyklen ist einfach und nachvollziehbar. Das ist okay, solange Forecasts als Schaetzung und nicht als exakte Wahrheit praesentiert werden.
- Guardrail:
  Seed-Daten ausschliessen, Bereiche validieren, Forecasts bei irregulaeren Daten verbreitern.

### 19. Niedrig: `Calendar`-basierte Tagesdifferenzen sind fuer Schaltjahre und Monatsgrenzen an sich okay
- Bereich: Datumsarithmetik
- Beleg: `CycleCalculator.swift:28-34`, bestehende Tests in `CycleFlow2_0Tests.swift:51-77`
- Warum das vertretbar ist:
  Die reine Tagesdifferenz ueber `Calendar` ist fuer Leap Year und Month Boundaries im selben Zeitzonenkontext solide. Das eigentliche Problem liegt in der timezone-instabilen Speicherung der Tagesdaten.
- Guardrail:
  Datumsarithmetik behalten, aber die Repräsentation von Tagesdaten aendern.

## Fehlende Tests

### 20. Besonders wichtige Testluecken
- Ungueltige oder zukunftige Anker:
  `lastPeriodStartDate` in der Zukunft, `manualCycleLength = 0`, `manualCycleLength = 46`, ungueltige `periodDuration`
- Phasen-Grenzfaelle:
  Zykluslaengen `21`, `28`, `45`; Periodendauern `1`, `5`, `10`, `14`; Ueberlappungsfaelle
- Reconciliation beim Logging:
  Doppelter Save am selben Tag, neuer Start bei `+20` Tagen, Kalender-Hinzufuegen/Entfernen, Entfernen des letzten Periodentags
- Import-Korrektheit:
  letzter HealthKit-Run nur Spotting, doppelte Tage im Store, Zeitzonenwechsel, Gap-Merging bei `1`, `2`, `3` Tagen, unbekannte/malforme HealthKit-Werte
- Confidence-Grenzen:
  exakte Standardabweichungs-Grenzen `3` und `6`, plus Faelle mit schlechter Datenqualitaet
- Forecast-Vertrauen:
  Mid-Cycle- und Late-Cycle-Faelle, genau eine Periodenstart-Markierung pro Zyklus, genau eine Ovulationsmarkierung pro Zyklus, reduzierte Praezision bei niedriger Confidence

## Empfohlene Fixes

### Prioritaet: kritisch
1. Eine zentrale validierte Cycle-Profile-Schicht einfuehren, damit Zykluslaenge, Periodendauer und Ankerdatum nie ungueltig in die Berechnung gehen.
2. Die `>= 21`-Heuristik im `TodayViewModel` fuer neue Zyklen ersetzen.
3. Perioden-Eintraege und `CycleRecord`-Historie konsistent halten, idealerweise durch gemeinsame Ableitung statt verteilte Einzelupdates.

### Prioritaet: hoch
4. Die Ovulations- und Phasenregel einheitlich festlegen.
5. Doppelte `CycleEntry`s pro Tag verhindern und crash-anfaellige Dictionary-Annahmen entfernen.
6. `lastPeriodStartDate` nicht aus Spotting-only-HealthKit-Runs ableiten.
7. Tagesbasierte Zyklusdaten timezone-stabil speichern.
8. Implausible Periodendauern vor der Phasenlogik filtern oder clampen.

### Prioritaet: mittel
9. Exakte Ovulationsdaten durch Confidence-basierte Fenster ersetzen.
10. Confidence um Stichprobengroesse, Datenqualitaet, Recency und fehlende Signale erweitern.
11. Die Formulierung „Temperatur bestaetigt“ abschwaechen, solange die Evidenz nicht unabhaengig ist.
12. Beobachtete und inferierte Periodendauer in Imports trennen.

## Empfohlene neue Tests

1. Parametrisierte `phase()`-Matrix:
   erwartetes Verhalten fuer `(cycleLength, periodDuration, cycleDay)` ueber alle relevanten Extreme
2. Zukunftsanker:
   Nachweis, dass Forecasts bei `lastPeriodStartDate > heute` sicher deaktiviert oder abgefangen werden
3. Logging-Reconciliation:
   `+20`, `+21`, doppelte Tage, Backfill
4. Kalender-Korrekturen:
   Hinzufuegen und Entfernen aktualisieren Anker und Records
5. Import-Qualitaet:
   Spotting-only HealthKit, Dirty Store mit doppelten Tagen, Zeitzonenwechsel, Gap-Merging
6. Confidence:
   exakte SD-Grenzen, 3-vs-6 Zyklen, importierte Historie, sparse Historie
7. Forecast:
   Mid-Cycle und Late-Cycle, exakte Marker-Anzahl pro Zyklus, Fensterbreite je nach Confidence

## Fazit

CycleFlow hat einen kompakten Kernalgorithmus, ist aktuell aber praeziser dargestellt als fachlich gerechtfertigt.

Die groessten Probleme sind nicht nur einzelne Formeln. Kritischer sind:
- ungueltige Anker und ungueltige Laengen werden akzeptiert
- manuelle Korrekturen und Imports koennen die Lernbasis vergiften
- Ovulation und Forecast werden exakter praesentiert, als das Modell wirklich hergibt

Wenn diese Punkte zuerst behoben werden, steigt die Zuverlaessigkeit deutlich, ohne den Produktscope zu veraendern.
