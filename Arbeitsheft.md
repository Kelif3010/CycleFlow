# Arbeitsheft — CycleFlow Premium Ausbau

**Projekt:** CycleFlow  
**Ziel:** Aus CycleFlow eine Premium-Performance-App fuer trainierende Frauen machen  
**Stand:** Phase A bis F umgesetzt, Phase G als naechstes offen  
**Letzte Aktualisierung:** 2026-03-17

---

## 1. Arbeitsregeln

- `⬜` = noch nicht begonnen
- `🟡` = in Arbeit
- `✅` = wirklich umgesetzt
- `⛔` = blockiert

**Wichtig:**
- Ein `✅` wird nur gesetzt, wenn die Aenderung im Code umgesetzt wurde.
- Wenn moeglich, wird vor dem `✅` mindestens ein kurzer Sanity-Check gemacht.
- Solange etwas nur analysiert, geplant oder angefangen ist, bleibt es `🟡` oder `⬜`.
- Dieses Dokument wird waehrend der Umsetzung laufend erweitert, damit nach einer Unterbrechung direkt weitergearbeitet werden kann.

---

## 2. Zielbild

CycleFlow soll nicht nur Zyklusdaten anzeigen, sondern taegliche Trainingsentscheidungen unterstuetzen:

- Was ist heute der richtige Trainingsfokus?
- Wie belastbar ist der Koerper heute?
- Wann ist das naechste starke Leistungsfenster?
- Wie fuehlt sich Training je nach Phase tatsaechlich an?
- Welche Veraenderungen sind biologisch normal und keine Rueckschritte?

Das Premium-Gefuehl entsteht aus drei Ebenen:

1. **Eigene Daten**
   Workout-Logging, RPE, Koerpergewicht, HealthKit-Werte
2. **Intelligenz**
   Phasenlogik, PR-Korrelation, Readiness Score, Zyklusnormalisierung
3. **Handlung**
   Tagesempfehlung, Trainingsfokus, Hinweise, Widget, Notifications

---

## 3. Umsetzungsstrategie

Wir bauen **nicht alles gleichzeitig**, sondern in klaren Stufen:

1. **Datengrundlage**
   Ohne eigene Trainingsdaten sind spaetere Premium-Insights zu schwach.
2. **Coaching-Nutzen**
   Erst wenn die App konkrete Antworten fuer heute gibt, wird sie unverzichtbar.
3. **Premium-Differenzierung**
   Readiness, PR-Predictor, Gewichtsnormalisierung und smarte Hinweise.
4. **Retention**
   Widget und Notifications, wenn die Kernlogik stabil ist.

---

## 4. Arbeitsphasen

### Phase A — Workout-Datenbasis
**Ziel:** Die App darf nicht nur von HealthKit-Import leben.

**Status:** `✅`

**Umsetzung:**
- `✅` Manuelles Workout-Logging ergaenzt
- `✅` Workout-Datenmodell um gym-relevante Daten erweitert
- `✅` RPE, subjektive Belastung und PR-Markierung speicherbar gemacht
- `✅` Uebungsname, Gewicht, Wiederholungen und Notiz als optionale Details ergaenzt

**Geplante Code-Bereiche:**
- `CycleFlow2.0/Models/WorkoutEntry.swift`
- neue Draft-Modelle fuer Workout-Logging
- neue Sheet-/Form-Views unter `CycleFlow2.0/Views/Sheets/`
- `TodayScreen.swift`
- `InsightsViewModel.swift`

**Warum zuerst:**
- RPE und PR-Daten sind die Grundlage fuer fast alle spaeteren Premium-Features.

**Ergebnis:**
- Workout-Logging ist jetzt direkt vom Today-Screen erreichbar.
- Manuelle Workouts werden in SwiftData gespeichert und automatisch Zyklustag und Phase zugeordnet.
- HealthKit-Importe und manuelle Workouts nutzen jetzt dieselbe Datenbasis.
- Erste manuelle Workout-Daten fliessen bereits in die Insights ein, inklusive durchschnittlicher wahrgenommener Anstrengung.
- String Catalog wurde fuer den neuen Flow in `de` und `en` erweitert.

**Validierung:**
- `✅` String Catalog als JSON validiert
- `✅` Quercheck aller neuen Referenzen und Integrationspunkte
- `⚠️` Voller Xcode-Build in dieser Umgebung weiterhin durch bestehende `SwiftData`-/`Observation`-Makroprobleme des lokalen Toolings blockiert, nicht durch einen klaren neuen Phase-A-Syntaxfehler

---

### Phase B — Tagesfokus & Trainings-Coaching
**Ziel:** Die App soll sagen, was heute sinnvoll ist.

**Status:** `✅`

**Umsetzung:**
- `✅` Konkrete Trainingsempfehlung pro Phase eingefuehrt
- `✅` Tagesfokus auf dem Today-Screen sichtbar gemacht
- `✅` Starre Energie-/Staerkewerte durch persoenlichere Guidance ergaenzt und relativiert
- `✅` Kontextnachrichten fuer Belastung, Technik, Deload und Recovery eingebaut

**Geplante Code-Bereiche:**
- `CycleFlow2.0/Services/CycleCalculator.swift`
- neue Empfehlungsschicht in `Services/` oder `ViewModels/`
- `TodayViewModel.swift`
- `TodayScreen.swift`

**Warum jetzt:**
- Das ist der schnellste Sprung von Tracker zu Coach.

**Ergebnis:**
- Der Today-Screen hat jetzt einen echten Coaching-Block statt nur abstrakter Metriken.
- Pro Zyklusphase gibt es einen klaren Tagesfokus mit Titel, Zusammenfassung, empfohlener Session und einem Watchout.
- Die Confidence des Zyklusmodells wird direkt in die taegliche Empfehlung uebersetzt.
- Die frueheren Profilwerte fuer Energie und Kraft bleiben sichtbar, sind jetzt aber als Phasenprofil gerahmt statt als harte Tageswahrheit.
- Die neuen Coaching-Inhalte sind in `de` und `en` im String Catalog hinterlegt.

**Validierung:**
- `✅` String Catalog als JSON validiert
- `✅` Quercheck der neuen Coaching-Keys und Referenzen in Service, ViewModel und Today-Screen
- `⚠️` Voller Xcode-Build in dieser Umgebung weiterhin durch bestehende `SwiftData`-/`Observation`-Makroprobleme des lokalen Toolings blockiert; kein isolierter neuer Phase-B-Fehler aus den neuen Dateien sichtbar

---

### Phase C — PR-Tracking & PR-Predictor
**Ziel:** Sichtbar machen, wann starke Leistungsfenster auftreten.

**Status:** `✅`

**Umsetzung:**
- `✅` PR-Markierung aus dem Workout-Log in die Insights uebernommen
- `✅` PR-Historie je Uebung sichtbar gemacht
- `✅` PR-Verteilung nach Zyklusphase ausgewertet und visualisiert
- `✅` Erstes starkes Leistungsfenster auf Basis von PR-Historie plus Forecast abgeleitet

**Geplante Code-Bereiche:**
- `WorkoutEntry.swift`
- `InsightsViewModel.swift`
- `InsightsScreen.swift`
- evtl. eigener `PerformanceInsightsService.swift`

**Warum wichtig:**
- Das ist ein echter Alleinstellungsfaktor fuer die Zielgruppe.

**Ergebnis:**
- Die Insights haben jetzt einen eigenen PR-Bereich mit Predictor, Phasenverteilung und PR-Historie je Uebung.
- Pro Phase werden PR-Anzahl und Workout-Muster gemeinsam sichtbar.
- Der Predictor priorisiert das naechste starke Fenster anhand der bisherigen PR-Verteilung und des aktuellen Forecasts.
- PRs sind auch in den Phasen-Detailkarten als eigene Kennzahl sichtbar.

**Validierung:**
- `✅` String Catalog als JSON validiert
- `✅` Quercheck der neuen PR-Referenzen in ViewModel, Screen und Localization
- `✅` Build-Spotcheck auf `InsightsViewModel.swift` und `InsightsScreen.swift` zeigte keinen isolierten neuen Dateifehler vor den bereits bestehenden `SwiftData`-/`Observation`-Makroproblemen
- `⚠️` Voller Xcode-Build in dieser Umgebung weiterhin durch bestehende lokale Tooling-/Makroprobleme blockiert

---

### Phase D — Readiness Score
**Ziel:** Aus Recovery-Daten und Zyklusphase eine belastbare Tagesempfehlung ableiten.

**Status:** `✅`

**Umsetzung:**
- `✅` Score aus Schlaf, HRV, Ruhepuls, Temperatur und Phase eingefuehrt
- `✅` Klare Score-Bedeutung fuer hoch, mittel und niedrig umgesetzt
- `✅` Score immer mit konkreter Belastungsempfehlung verknuepft
- `✅` Recovery-Faktoren transparent im Today-Screen sichtbar gemacht

**Geplante Code-Bereiche:**
- `HealthKitManager.swift`
- neuer Service fuer Score-Berechnung
- `TodayViewModel.swift`
- `TodayScreen.swift`
- `SettingsScreen.swift` fuer Debug/Erklaerung falls noetig

**Warum spaeter als B/C:**
- Das Feature ist Premium, aber ohne gute Erklaerung und Datenbasis schnell unglaubwuerdig.

**Ergebnis:**
- Der Today-Screen hat jetzt einen eigenen Readiness-Bereich mit Score, Tageseinschaetzung und klarer Handlung.
- Falls Apple-Health-Recovery-Daten verfuegbar sind, fliessen Schlaf, Ruhepuls, HRV und Temperatur direkt in die Tagesbewertung ein.
- Ohne Recovery-Daten faellt der Score sauber auf das Zyklusprofil zurueck, statt leer oder widerspruechlich zu werden.
- Die wichtigsten Einflussfaktoren werden als kompakte Signale auf der Karte angezeigt.

**Validierung:**
- `✅` String Catalog als JSON validiert
- `✅` Quercheck der neuen Readiness-Referenzen in Service, ViewModel, RootView und Today-Screen
- `✅` Build-Spotcheck auf `TodayReadinessService.swift`, `TodayViewModel.swift` und `TodayScreen.swift` zeigte keinen isolierten neuen Dateifehler vor den bereits bestehenden `SwiftData`-/`Observation`-Makroproblemen
- `⚠️` Voller Xcode-Build in dieser Umgebung weiterhin durch bestehende lokale Tooling-/Makroprobleme blockiert

---

### Phase E — Koerpergewicht mit Zyklusnormalisierung
**Ziel:** Gewichtsschwankungen in biologischen Kontext setzen.

**Status:** `✅`

**Umsetzung:**
- `✅` Gewicht kann jetzt manuell erfasst werden
- `✅` Gewicht kann aus Apple Health importiert werden
- `✅` Gewichtseintraege werden direkt Zyklustag und Phase zugeordnet
- `✅` Rohgewicht und zyklusnormalisierter Verlauf werden in den Insights gegenuebergestellt
- `✅` Hinweise fuer wahrscheinliche Wasserretention und zyklusbedingte Abweichungen werden abgeleitet

**Geplante Code-Bereiche:**
- neues Modell fuer Gewichtseintraege oder Erweiterung bestehender Datenstruktur
- `HealthKitManager.swift`
- `InsightsViewModel.swift`
- neuer Bereich in `InsightsScreen.swift`

**Warum wichtig:**
- Sehr hoher psychologischer Nutzen und starkes Weiterempfehlungspotenzial.

**Ergebnis:**
- Der Today-Screen bietet jetzt einen direkten Einstieg zum manuellen Gewicht-Logging.
- Gewichtsdaten werden in einer eigenen SwiftData-Struktur gespeichert und automatisch mit Zyklustag, Phase und Quelle verknuepft.
- Apple Health kann Koerpergewicht jetzt in dieselbe Datenbasis importieren, inklusive Deduplizierung ueber HealthKit-UUIDs.
- Die Insights zeigen Rohgewicht und zyklusnormalisierten Verlauf nebeneinander statt nur eine nackte Zahl.
- Erste Hinweise machen sichtbar, wenn aktuelle Schwankungen eher nach phasenbedingter Retention als nach echter Trendveraenderung aussehen.

**Validierung:**
- `✅` String Catalog als JSON validiert
- `✅` Quercheck der neuen Referenzen fuer Gewichtsdaten, Import, Sheet und Insights
- `✅` Build-Spotcheck zeigte keine isolierte neue Phase-E-Diagnose vor den bereits bestehenden `SwiftData`-/`Observation`-Makroproblemen des lokalen Toolings
- `⚠️` Voller Xcode-Build in dieser Umgebung weiterhin durch bestehende lokale Tooling-/Makroprobleme blockiert

---

### Phase F — Nutrition & Supplement Hints
**Ziel:** Kurze, hilfreiche Hinweise statt ueberladener Ernaehrungstracker.

**Status:** `✅`

**Umsetzung:**
- `✅` Phasenbasierte Nutrition-Hinweise eingefuehrt
- `✅` Kompakte Supplement-Hinweise pro Phase integriert
- `✅` Hinweise direkt in den Today-Coaching-Flow eingebettet
- `✅` Bewusst kompakt und alltagsnah statt als kompletter Ernaehrungstracker umgesetzt

**Geplante Code-Bereiche:**
- `CycleEnums.swift` oder neuer Content-/Recommendation-Layer
- `TodayViewModel.swift`
- `TodayScreen.swift`
- ggf. `SettingsScreen.swift` fuer Opt-in oder Hinweise

**Warum nicht frueher:**
- Nett und wertvoll, aber nicht die Kernbasis der App.

**Ergebnis:**
- Der Today-Screen hat jetzt einen eigenen `Fuel & Support`-Block unterhalb von Readiness und Trainings-Coaching.
- Pro Zyklusphase gibt es eine kompakte Tageszusammenfassung, einen Ernaehrungsfokus, einen Supplement-Hinweis und einen klaren Watchout.
- Die Hinweise sind direkt mit der bestehenden Tageslogik gekoppelt und wechseln automatisch mit der aktuellen Phase.
- Die Texte sind in `de` und `en` lokalisiert und bewusst vorsichtig formuliert, damit sie orientieren statt medizinisch ueberziehen.

**Validierung:**
- `✅` String Catalog als JSON validiert
- `✅` Quercheck der neuen Nutrition-Referenzen in Service, ViewModel, Today-Screen und Localization
- `✅` Build-Spotcheck auf `TodayNutritionService.swift`, `TodayViewModel.swift` und `TodayScreen.swift` zeigte keinen isolierten neuen Dateifehler vor den bereits bestehenden `SwiftData`-/`Observation`-Makroproblemen
- `⚠️` Voller Xcode-Build in dieser Umgebung weiterhin durch bestehende lokale Tooling-/Makroprobleme blockiert

---

### Phase G — Widget & Smart Notifications
**Ziel:** Daily Hook ohne App-Start.

**Status:** `⬜`

**Umsetzung:**
- Widget mit `Today's Focus`
- spaeter Lock Screen / evtl. interaktive Erweiterung
- Notifications:
  - starkes Fenster naht
  - Deload sinnvoll
  - Periode naht
  - Recovery niedrig

**Geplante Code-Bereiche:**
- neues Widget-Target
- Notification-Logik
- App Intents / WidgetKit spaeter

**Warum am Ende:**
- Erst sinnvoll, wenn die Entscheidungslogik im Kern stabil und glaubwuerdig ist.

---

### Phase H — UI/UX Premium Finish
**Ziel:** Die Funktionalitaet soll auch wie ein Premium-Produkt wirken.

**Status:** `⬜`

**Umsetzung:**
- Today Hero neu denken
- Timeline als echtes Herzstueck staerken
- weniger Kartenwiederholung
- bessere Empty States
- staerkere persoenliche Sprache
- gezielte Animationen statt reiner Deko

**Geplante Code-Bereiche:**
- `TodayScreen.swift`
- `InsightsScreen.swift`
- `CalendarScreen.swift`
- Komponenten unter `Views/Components/`
- `Localizable.xcstrings`

**Wichtig:**
- Kein bloeser Effekt-Look ohne bessere Inhaltslogik.
- Erst Funktion, dann Inszenierung.

---

## 5. Priorisierte Reihenfolge

### Unmittelbar nach dem Go
1. `Phase A` — Workout-Datenbasis
2. `Phase B` — Tagesfokus & Trainings-Coaching
3. `Phase C` — PR-Tracking & PR-Predictor

### Danach
4. `Phase D` — Readiness Score
5. `Phase E` — Gewichtsnormalisierung
6. `Phase F` — Nutrition & Supplement Hints

### Spaeter
7. `Phase G` — Widget & Notifications
8. `Phase H` — Premium Finish im UI

---

## 6. Definition von "wirklich erledigt"

Ein Punkt bekommt erst dann `✅`, wenn:

- Code implementiert ist
- die betroffenen Dateien im Arbeitsstand vorhanden sind
- der neue Flow logisch integriert ist
- offensichtliche Folgefehler bereinigt sind
- ein kurzer Check gemacht wurde

Falls etwas nur teilweise steht:
- Teilaufgabe aufsplitten
- Hauptpunkt nicht voreilig abhaken

---

## 7. Laufendes Arbeitslog

> Dieses Log wird waehrend der Umsetzung fortlaufend gepflegt.

| Datum | Status | Bereich | Was gerade gemacht wird | Notizen |
|---|---|---|---|---|
| 2026-03-17 | ✅ | Planung | Arbeitsheft erstellt und Premium-Roadmap strukturiert | Noch keine Feature-Umsetzung gestartet |
| 2026-03-17 | ✅ | Phase A | Workout-Datenmodell, Draft, Sheet, Today-Einstieg und erste Insights umgesetzt | Build-Check durch bestehende Makro-/Xcode-Umgebung eingeschraenkt |
| 2026-03-17 | ✅ | Phase B | Coaching-Service, Tagesfokus im Today-Screen und phasenbasierte Guidance umgesetzt | Build-Check weiterhin durch bestehende Makro-/Xcode-Umgebung eingeschraenkt |
| 2026-03-17 | ✅ | Phase C | PR-Auswertung je Uebung, PR-Verteilung nach Phase und erstes Leistungsfenster umgesetzt | Predictor und PR-Historie jetzt in den Insights sichtbar |
| 2026-03-17 | ✅ | Phase D | Readiness-Score aus Zyklusphase und Recovery-Snapshot umgesetzt | Today-Screen kombiniert jetzt Zyklusprofil und HealthKit-Recovery |
| 2026-03-17 | ✅ | Phase E | Gewichtsmodell, Logging/Import und zyklusnormalisierte Insights umgesetzt | Manuelles Logging, Apple-Health-Import und gewichtsbezogene Insights sind jetzt integriert |
| 2026-03-17 | ✅ | Phase F | Nutrition- und Supplement-Hinweise umgesetzt | Phasenbasierter Recommendation-Layer und Today-Integration sind jetzt im Produkt |

---

## 8. Naechster Startpunkt nach deinem Go

**Erste Umsetzung:** `Phase G — Widget & Smart Notifications`

**Start mit diesen konkreten Schritten:**
1. Notification-Logik fuer Tagesfokus, starkes Fenster und Deload-Hinweise vorbereiten
2. App-seitige Berechnung fuer widgettaugliche Tageszusammenfassung aufbereiten
3. Widget-Target und erste Timeline fuer `Today's Focus` anlegen
4. Deep-Link oder passenden Einstieg vom Widget in den Today-Screen vorbereiten
5. Arbeitsheft parallel zur Umsetzung fortschreiben

---

## 9. Design-Arbeitsplan

**Ziel:** Das bestehende Produkt soll nach Premium aussehen, ohne die fachliche Klarheit und Glaubwuerdigkeit zu verlieren.

**Design-Maxime:**
- Keine generische Karten-App
- Keine Effektshow ohne Nutzen
- Performance- und Coaching-Identitaet muss visuell sofort spuerrbar sein
- Design folgt Inhalt: erst Hierarchie, dann Inszenierung

### 9.1 Design-Richtung fuer CycleFlow

CycleFlow soll visuell wie ein `Performance-Coach fuer trainierende Frauen` wirken, nicht wie ein klassischer Periodentracker.

Das bedeutet:
- staerkere Spannung zwischen `Klarheit` und `Energie`
- weniger gleichartige Glas-Karten
- staerkere Today-Inszenierung als zentrales Produktversprechen
- mehr persoenliche, tagesbezogene Sprache
- Diagramme und Timeline sollen wie echte Kernfunktionen wirken, nicht wie Beiwerk

### 9.2 Was wir von wem uebernehmen

**Von Proband CL uebernehmen wir:**
- weniger Kartenwiederholung und mehr klare Informationshierarchie
- Timeline als Herzstueck statt als einfacher Farbbalken
- persoenlichere und waermere Sprache statt reines Dashboard-Gefuehl
- staerkere Empty States und emotionalere Inhalte
- kritischere Haltung gegenueber dekorativen Prozentwerten ohne echte Datenbasis

**Warum:**
- `CL` war staerker in echter Produktkritik und hat die jetzigen Schwaechen des Codes und Layouts praeziser getroffen.
- Diese Punkte machen die App glaubwuerdiger und hochwertiger, bevor wir visuell lauter werden.

**Von Proband G uebernehmen wir:**
- die Forderung nach einer unverwechselbaren Hero-Experience
- gezielte Micro-Interactions und Haptik bei wichtigen Aktionen
- mehr visuelle Tiefe und eine klarere Premium-Inszenierung
- ein staerker kuratiertes Icon- und Highlight-System statt nur Standardwirkung

**Warum:**
- `G` war besser darin, wie sich ein Premium-Produkt anfuehlen soll.
- Diese Punkte geben der App spaeter Wiedererkennungswert und App-Store-Wirkung.

**Von dir uebernehmen wir:**
- die App bleibt klar als Performance-Produkt fuer Gym- und Training-Kontext positioniert
- Features und Design muessen zusammenarbeiten, nicht getrennt entwickelt werden
- das Arbeitsheft bleibt die verbindliche Quelle fuer Fortschritt und Fortsetzung
- nur wirklich Umgesetztes bekommt einen grueneren Abschluss

**Warum:**
- Deine Richtung sorgt dafuer, dass die App nicht in ein beliebiges Wellness-Design kippt.
- Die staerkste Differenzierung liegt in deiner Performance-Nische, nicht in allgemeiner Schoenheit.

### 9.3 Was wir bewusst nicht direkt uebernehmen

- Keine reine `Liquid Glass ueberall`-Strategie
- Keine 3D- oder Mesh-Effekte nur um modern zu wirken
- Keine Custom Font als Pflicht, solange Hierarchie und Lesbarkeit nicht sauber geloest sind
- Keine dekorativen Energie-/Staerke-Zahlen als Premium-Ersatz

**Warum:**
- Diese Dinge koennen edel wirken, loesen aber nicht automatisch die eigentlichen UX-Probleme.
- Premium entsteht hier zuerst aus Struktur, Sprache, Fokus und Inszenierung der echten Kernfeatures.

### 9.4 Konkreter Design-Umsetzungsplan

#### Block D1 — Design-Fundament
**Status:** `⬜`

**Ziel:**
- visuelle Regeln festlegen, bevor einzelne Screens schoen gemacht werden

**Umsetzung:**
- Typografie-Hierarchie fuer Headlines, Daten, Labels und Coaching-Text definieren
- Kartenlogik reduzieren: weniger gleiche Container, klarere Ebenen
- Shadow-, Stroke- und Radius-System vereinheitlichen
- Rollen fuer Akzentfarbe, Sekundaerfarbe und neutrale Flaechen festlegen

**Quelle:**
- primaer `CL`, weil dort die strukturellen Probleme am klarsten benannt wurden
- ergaenzt durch deine Premium-Zielrichtung

#### Block D2 — Today Hero neu aufbauen
**Status:** `⬜`

**Ziel:**
- der erste Screen muss sofort zeigen, dass CycleFlow ein taeglicher Coach ist

**Umsetzung:**
- Hero-Bereich nicht nur als statische Karte, sondern als zentrales Steuerpanel gestalten
- Zyklustag, Phase und heutiger Fokus enger zusammenfuehren
- klarere visuelle Prioritaet fuer `Heute tun` statt `Heute lesen`
- Signaturmoment fuer CycleFlow definieren

**Quelle:**
- inhaltliche Prioritaet von `CL`
- Hero-Inszenierung und Wiedererkennungswert von `G`

#### Block D3 — Timeline und Phasenlogik sichtbar staerken
**Status:** `⬜`

**Ziel:**
- die Timeline soll wie ein echtes Kernfeature aussehen

**Umsetzung:**
- aktueller Tag markanter
- Perioden- und Ovulationsfenster klarer lesbar
- Tap-/Detailfaehigkeit spaeter vorbereiten
- visuelle Verbindung zwischen Timeline und Phasen-Details staerken

**Quelle:**
- fast komplett `CL`, weil dort die Timeline-Kritik am treffendsten war

#### Block D4 — Insights weniger austauschbar machen
**Status:** `⬜`

**Ziel:**
- Insights sollen nach `eigener Intelligenz` aussehen, nicht nach Standard-Charts in Karten

**Umsetzung:**
- wichtigere Metriken staerker gewichten
- Chart-Bloecke visuell differenzieren
- Insight-Texte persoenlicher und konkreter machen
- PR-, Readiness- und Gewichtsthemen als echte Kernmodule behandeln

**Quelle:**
- inhaltliche Schaerfe von `CL`
- Premium-Inszenierung von `G`
- deine Performance-Positionierung

#### Block D5 — Sprache, Empty States und Markencharakter
**Status:** `⬜`

**Ziel:**
- die App soll nicht nur korrekt, sondern persoenlich und einpraegsamer sprechen

**Umsetzung:**
- Today-, Insights- und Empty-State-Texte umschreiben
- mehr tagesbezogene Formulierungen
- weniger neutrale Dashboard-Sprache
- spaeter kleine Illustrations- oder Symbolmomente fuer leere Bereiche

**Quelle:**
- stark aus `CL`
- mit deiner Forderung nach einer unverzichtbaren Coach-Wirkung

#### Block D6 — Motion, Haptik und Premium-Polish
**Status:** `⬜`

**Ziel:**
- Interaktionen sollen sich hochwertig anfuehlen, ohne aufdringlich zu werden

**Umsetzung:**
- Haptik bei Logging, PR-Momenten und Sheet-Transitions
- sanfte Zahlen-/Content-Reveals
- gezielte Animationen an wichtigen Stellen statt flaechiger Dauerbewegung
- spaeter Signatur-Transition fuer Today-Elemente

**Quelle:**
- primaer `G`
- begrenzt durch `CL`-Prinzip: nur dort, wo es Nutzen und Qualitaet hebt

### 9.5 Reihenfolge fuer die Design-Arbeit

1. `D1 — Design-Fundament`
2. `D2 — Today Hero`
3. `D3 — Timeline`
4. `D4 — Insights`
5. `D5 — Sprache & Empty States`
6. `D6 — Motion & Haptik`

### 9.6 Definition von gutem Design-Fortschritt

Ein Design-Block bekommt erst dann `✅`, wenn:
- die Aenderung sichtbar im Code umgesetzt wurde
- sie auf echtem Inhalt basiert und nicht nur auf Deko
- sie die App klarer oder wertiger macht
- sie nicht nur einen Screen verschiebt, sondern eine echte Verbesserung bringt

---

## 10. Sitzungsfortsetzung

Wenn eine Verbindung abbricht, wird immer hier weitergemacht:

- zuerst `Arbeitsheft.md` lesen
- dann `Laufendes Arbeitslog` lesen
- dann den ersten `🟡` oder `⬜` Punkt in der priorisierten Phase fortsetzen
