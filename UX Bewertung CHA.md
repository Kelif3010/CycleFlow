# UX Bewertung CHA

Stand: 20.03.2026

Rolle: Senior UX Architect

Scope: Fokus auf User Psychology, Interaction Design, Cognitive Load, Feedback-Loops, Accessibility, Zero States und Retention. Visuelle Aesthetik wird nur dort betrachtet, wo sie Verhalten, Verstaendnis oder Reibung direkt beeinflusst.

Vergleichsbasis: offizielle Quellen von Flo, Clue, Natural Cycles und Stardust zum Stand 20.03.2026.

## Executive Verdict

**UX-Score: 5.6/10**

CycleFlow fuehlt sich an wie eine App mit guter Produktidee und brauchbarer Oberflaechenpolitur, aber noch ohne konsistente UX-Architektur. Das System weiss intern relativ viel. Es schafft es aber zu selten, dieses Wissen in antizipierende, leichtgewichtige und fehlertolerante Nutzerfuehrung zu uebersetzen.

Das Grundproblem ist nicht, dass die App haesslich oder chaotisch waere. Das Grundproblem ist: **Sie bleibt an zu vielen Stellen modellzentriert statt menschzentriert.** Der Nutzer soll Daten eingeben, Einstellungen oeffnen, Importpfade verstehen und versteckte Interaktionen entdecken. Marktführer 2026 nehmen ihm genau diese Arbeit ab.

Kurz gesagt:

- **Stark** bei komprimierter Tagesentscheidung, Permission-Primer, Import-Previews und einzelnen kontextuellen Hilfen.
- **Schwach** bei Time-to-Value, Dead Steps im Onboarding, Zero States, Error Handling, Accessibility-Haertefall, Discoverability und verhaltenspsychologisch sauberer Rueckmeldung.
- **Nicht manipulativ**, aber oft noch **2010-formularig**.

## 1. UX-Score (0/10): Intuition & Time-to-Value

**Urteil: 5.6/10**

### Wo die App intuitiv ist

- Die beste UX der App sitzt im `TodayScreen`: Hero, Entscheidungskarte und drei primaere Aktionen geben dem Nutzer schnell ein mentales Modell: *Was ist heute sinnvoll? Was kann ich jetzt tun?* (`CycleFlow2.0/Views/Screens/TodayScreen.swift:22-53`, `85-159`).
- `TodayDecisionCard` ist ein gutes Beispiel fuer Verdichtung. Statt Rohdaten bekommt der Nutzer eine Handlungsempfehlung mit Begruendung und Signalschicht (`CycleFlow2.0/Views/Components/TodayDecisionCard.swift:7-79`).
- `HealthPermissionPrimerSheet` framed eine heikle Systemfrage korrekt ueber Nutzen statt ueber Technik (`CycleFlow2.0/Views/Sheets/HealthPermissionPrimerSheet.swift:8-66`).
- Import-Previews senken Angst vor Datenuebernahme. Das ist gute UX-Hygiene (`CycleFlow2.0/Views/Sheets/HealthImportPreviewSheet.swift:8-144`; `CycleFlow2.0/Views/Sheets/ClueImportPreviewSheet.swift:8-198`).

### Wo Time-to-Value versagt

- **Onboarding braucht 5 Schritte, bevor der Nutzer echten Produktwert sieht.** Die Reihenfolge ist `welcome -> setup -> lastStart -> import -> health` (`CycleFlow2.0/ViewModels/OnboardingViewModel.swift:7-24`, `64-78`).
- **Der Import-Schritt ist ein Dead Step.** `ImportOnboardingStep` zeigt nur zwei Informationsreihen und einen Skip-Hinweis. Es gibt dort keine echte Aktion, keinen File-Import, keinen Health-Preview-Flow, keine Entscheidung mit Konsequenz (`CycleFlow2.0/Views/Screens/OnboardingView.swift:266-293`).
- **Die erste echte Produktleistung passiert erst nach Abschluss des Onboardings** auf dem Today-Tab. Vorher gibt es keine Vorschau auf den Hauptnutzen.
- **Health kommt zu spaet und zu passiv.** Die App erklaert Health-Nutzen im Onboarding, laesst den Nutzer aber auch ohne Verbindung durchlaufen und gibt danach keinen unmittelbaren Reward-Moment.

### Marktvergleich

Die Fuehrenden 2026 reduzieren die Angst vor der ersten Nutzung aggressiver:

- **Flo** framet Planung, Privacy und Assistenz frueh.
- **Clue** reduziert Privatsphaerenstress ueber diskrete Widgets und klare Privacy-Story.
- **Natural Cycles** nimmt Reibung ueber Wearables, taeglichen Status und Offline-Verhalten raus.

CycleFlow hat zwar einen guten Kernnutzen, aber die UX bringt ihn **zu spaet** und **zu indirekt** auf die Strasse.

## 2. Cognitive Load vs. Flow

**Urteil: 5.3/10**

### Wo die Nutzerfuehrung angenehm einfach ist

- `TodayDecisionCard` reduziert Komplexitaet statt sie auszustellen.
- `BodyWeightLogViewModel.phaseContextMessage` und die Gewichtseingabe uebersetzen Messdaten in Einordnung. Das ist psychologisch wertvoll, weil es Fehlinterpretationen senkt (`CycleFlow2.0/ViewModels/BodyWeightLogViewModel.swift:38-68`; `CycleFlow2.0/Views/Sheets/BodyWeightLogSheet.swift:29-126`).
- Die Import-Preview-Sheets arbeiten mit Range, Count und konkreten Beispielen. Das ist kognitiv sauberer als "Import starten und hoffen".

### Wo die App den Nutzer unnötig belastet

- **Onboarding ist ein klassischer starrer Wizard.** Jeder Nutzer bekommt dieselben Schritte, unabhaengig von Vorerfahrung, Datenlage oder Ziel. Das ist funktional sauber, psychologisch aber stumpf.
- **Setup fragt nach Modellparametern, bevor Nutzen spuerbar wird.** Zykluslaenge und Periodendauer mit Slidern sind kein katastrophaler UX-Fehler, aber sie fuehlen sich nach "erst konfigurieren, dann profitieren" an (`CycleFlow2.0/Views/Screens/OnboardingView.swift:211-238`).
- **Calendar-Navigation ist discoverability-schwach.** Der Nutzer muss Monat per horizontaler Wischgeste oder durch einen Header-Button mit Overlay-Wheel-Pickern wechseln (`CycleFlow2.0/Views/Screens/CalendarScreen.swift:46-67`, `113-170`, `197-208`). Das ist kein fluider, selbsterklaerender 2026-Flow.
- **TodayHero ist tappable, aber nicht als Interaktion markiert.** Der Detailzugang ist in einer `onTapGesture` versteckt (`CycleFlow2.0/Views/Screens/TodayScreen.swift:28-31`). Das ist ein klassischer Discoverability-Bruch.
- **Workout- und Period-Logging bleiben formularig.** Lange Sheets mit vielen Controls, aber ohne antizipierende Defaults oder progressive Vereinfachung (`CycleFlow2.0/Views/Sheets/PeriodLogSheet.swift:33-138`; `CycleFlow2.0/Views/Sheets/WorkoutLogSheet.swift:39-189`).

### Dark Patterns?

Keine ernsthaften Dark Patterns sichtbar. Das ist positiv.

Die App manipuliert nicht. Sie ueberfordert eher durch **operative Komplexitaet**:

- viele Einstellungen statt Vorwegnahme
- viele manuelle Eingaben statt Smart Defaults
- mehrere versteckte Interaktionen statt expliziter CTA-Architektur

### Wo sich die Logik nach 2010 anfühlt

- starre Next/Back-Wizard-Logik
- nicht-scrollbares Onboarding
- Overlay-Wheel-Picker fuer Monat/Jahr
- lange Formular-Sheets statt Quick Capture
- Zero States als Text statt als aktive Guidance

## 3. Friction & Retention: Kritische User Journeys

**Urteil: 5.0/10**

### Journey A: Onboarding

**Was funktioniert**

- Progress-Bar schafft Orientierung (`CycleFlow2.0/Views/Screens/OnboardingView.swift:46-77`).
- Health-Step erklaert den Systemnutzen verstaendlich.

**Wo Nutzer abspringen oder misstrauisch werden**

- **Onboarding ist nicht scrollbar.** Die Hauptstruktur ist ein `VStack` ohne `ScrollView` (`CycleFlow2.0/Views/Screens/OnboardingView.swift:24-35`). Auf kleineren Geraeten, bei grossem Text oder mit Software-Keyboard ist das riskant.
- **Import-Schritt ohne Aktion** ist UX-Schuld, weil er Erwartung erzeugt und dann nichts liefert.
- **Kein Quick Win im Onboarding.** Es gibt keinen Moment wie "Hier ist dein heutiger Fokus" oder "So wird deine App in 20 Sekunden aussehen".
- **Finish ist zu abstrakt.** Die App speichert Werte und laesst den Nutzer durch, ohne den erreichten Zustand zu feiern oder einen naechsten sinnvollen Schritt zu setzen.

### Journey B: Erster Kernnutzen auf Today

**Was funktioniert**

- Schneller Einstieg in den Kernwert: Hero plus Decision Card.
- Die drei Hauptaktionen sind prominent.

**Wo Reibung bleibt**

- **Recent Entries Zero State ist tot.** Es gibt nur Text, keinen CTA ("Ersten Eintrag loggen") (`CycleFlow2.0/Views/Screens/TodayScreen.swift:286-295`).
- **Die Aktionsebene ist noch zu breit.** Period, Workout und Gewicht sind gleichrangig sichtbar, aber die App priorisiert nicht intelligent, was heute wahrscheinlicher oder nuetzlicher ist.
- **Hero-Detailzugang ist versteckt.**
- **Sections muessen ueber Settings personalisiert werden.** Das ist Power-User-Funktionalitaet, aber keine gute First-Run-Entlastung.

### Journey C: Kalender

**Was funktioniert**

- Fokus-Rueckgabe fuer Accessibility beim Schliessen des Day-Detail-Sheets ist gut umgesetzt (`CycleFlow2.0/Views/Screens/CalendarScreen.swift:176-188`).
- Die Monatsnavigation hat Haptics und einfache Bewegungslogik.

**Wo Frust entsteht**

- **Month switch ist verborgen hinter Swipe und Overlay.**
- **Legend erklaert nur Status, aber nicht naechste Aktionen.**
- **DayDetailSheet ist halb offen, halb tot.** Period toggeln ja, alles andere nur anschauen (`CycleFlow2.0/Views/Sheets/DayDetailSheet.swift:62-150`).

Das ist psychologisch schlecht, weil der Nutzer eine Detailansicht oeffnet und dann merkt, dass sie kaum handeln laesst.

### Journey D: Settings / Health Data

**Was funktioniert**

- Health Primer + Import Preview sind gute Reibungsdämpfer.

**Wo UX falsch priorisiert**

- **Wichtige Aktivierungsjourneys sitzen im Settings-Keller.** Import, Workout-Import, Weight-Import und Recovery-Load sind nicht dort, wo das Nutzerbeduerfnis entsteht, sondern in einem technischen Nebenraum (`CycleFlow2.0/Views/Screens/SettingsScreen.swift:721-909`).
- **Recovery-Empty-State ist nur Text.**
- **Health Sync Toggle ohne kontextuelle Rueckfuehrung** bleibt abstrakt.

### Micro-Delights oder Standard-Baukasten?

Es gibt Micro-Delights:

- `premiumEntrance()`
- animierte Hintergruende
- Haptics
- Timeline-Transitions

Belege: `AppDesign.swift:23-53`, `56-77`; `TodayHeroView.swift:149-158`; `CycleTimelineView.swift:48-84`.

Aber:

- Die Delights sind **dekorativ stimmig**, nicht **journey-verstaerkend orchestriert**.
- Sie kompensieren keine stillen Fehler, keine Dead States und keine logischen Brueche.

Fazit: eher **gut gemeinte Politur** als echte Retention-Maschine.

## 4. Accessibility & Inclusivity

**Urteil: 4.7/10**

### Positiv

- Es gibt echte Accessibility-Arbeit:
  - `CalendarDayCell` hat Label, Value und Hint (`CycleFlow2.0/Views/Components/CalendarDayCell.swift:73-87`).
  - `TodayHeroView`, `TodayDecisionCard`, `BodyWeightContextCard`, Summary-Lines und RecoveryRows haben teils Accessibility-Labels.
  - `CalendarScreen` nutzt `@AccessibilityFocusState` und stellt Fokus nach Sheet-Dismiss sauber wieder her (`CycleFlow2.0/Views/Screens/CalendarScreen.swift:13`, `183-188`).

### Kritische Ausschluesse

- **Kein sichtbarer Umgang mit Dynamic Type.** Im Code finden sich keine `dynamicTypeSize`, keine `@ScaledMetric`, keine adaptiven Typo-Strategien. Stattdessen viele harte `.font(.system(size: ...))` und `lineLimit`/`minimumScaleFactor`-Konstrukte.
- **Kein Reduce-Motion-Handling.** Es gibt keine Nutzung von `accessibilityReduceMotion`, `accessibilityReduceTransparency`, `colorSchemeContrast` oder `legibilityWeight`. Die App animiert einfach (`CycleFlow2.0/Utilities/AppDesign.swift:45-53`; `AnimatedPhaseBackground.swift:8-35`; `TodayHeroView.swift:153-158`).
- **Onboarding ist nicht scrollbar.** Das schliesst Nutzer mit grossem Text oder kleineren Displays real aus.
- **Visuell wichtige Information wird fuer VoiceOver abgeschwaecht.** `TodayDecisionCard` blendet `sourceLabel` fuer Accessibility aus und nennt den Unterschied zwischen "persoenlicher Verlauf" und "phasenbasiert" im Accessibility-Label nicht (`CycleFlow2.0/Views/Components/TodayDecisionCard.swift:39-45`, `140-153`).
- **Gesture-only Interaktionen** wie das tappable Hero oder Swipe-Monatswechsel sind fuer viele Nutzer nicht selbsterklaerend.

### Fazit

Die App ist nicht accessibility-blind, aber noch weit weg von inklusiver Robustheit. Aktuell ist Accessibility eher **punktuelle Etikettierung** als **systemische Interaction-Strategie**.

## 5. Feedback-Loops: Haptics, Error Handling, Trust

**Urteil: 4.8/10**

### Was gut ist

- Buttons und Auswahlchips geben Haptik.
- Permission-Primer und Import-Preview liefern vorgelagerte Erklaerung statt kaltem Systemverhalten.

### Wo das System psychologisch falsch reagiert

- **Erfolg wird signalisiert, bevor Erfolg feststeht.** `SheetContainer` feuert `AppDesign.Haptics.success()` sofort beim Primary CTA, noch bevor die eigentliche Aktion abgeschlossen oder validiert ist (`CycleFlow2.0/Views/Components/SheetComponents.swift:72-99`).
- **Fehler verschwinden still.**
  - `TodayViewModel.save` faengt Fehler und `return`t ohne UI-Rueckmeldung (`CycleFlow2.0/ViewModels/TodayViewModel.swift:171-184`).
  - `WorkoutLogViewModel.save` nutzt `try? modelContext.save()` (`CycleFlow2.0/ViewModels/WorkoutLogViewModel.swift:50-51`).
  - `BodyWeightLogViewModel.save` ebenso (`CycleFlow2.0/ViewModels/BodyWeightLogViewModel.swift:81-82`).
- **Kein Alert- oder Recovery-System** fuer Save-, Sync- oder Importfehler in den Hauptjourneys. Die Codebasis zeigt praktisch keine `alert`- oder `confirmationDialog`-Strategie.
- **Haptics sind nicht orchestriert.** `ScaleButtonStyle` feuert bereits beim Press (`SheetComponents.swift:140-150`), viele Buttons loesen im Action-Block nochmal manuell Haptics aus, z. B. im `TodayScreen` (`CycleFlow2.0/Views/Screens/TodayScreen.swift:87-90`, `121-140`). Das kann zu noisiger Doppelrueckmeldung fuehren.
- **Notification-Permission-Flow ist stumm.** Wenn Autorisierung fehlschlaegt, wird der Toggle zurueckgesetzt, aber ohne echte Erklaerung (`CycleFlow2.0/Views/Screens/SettingsScreen.swift:139-149`).

### UX-Konsequenz

Die App fuehlt sich oft positiv an, ohne verifizierbar ehrlich zu sein. Das ist kein Dark Pattern, aber ein Trust-Problem.

## 6. Zero-State-Optimierung

**Urteil: 4.6/10**

### Aktueller Zustand

- `TodayScreen` zeigt bei fehlenden Eintraegen nur `today.noEntries` als Text (`CycleFlow2.0/Views/Screens/TodayScreen.swift:286-295`).
- `SettingsScreen` zeigt bei fehlendem Recovery-Snapshot nur `settings.recovery.empty` (`CycleFlow2.0/Views/Screens/SettingsScreen.swift:870-896`).
- Import-Preview-Sheets kennen leere Zustaende, aber nur als Erklärungstext (`HealthImportPreviewSheet.swift:96-106`; `ClueImportPreviewSheet.swift:94-106`).
- `InsightsScreen` blendet persoenliche Analyse-Sektionen bei fehlenden Daten einfach aus (`CycleFlow2.0/Views/Screens/InsightsScreen.swift:40-44`). Das ist UX-technisch verschenkt.

### Was fehlt

- kein "Logge 3 Workouts, um persoenliche Muster freizuschalten"
- kein "Noch keine Periodeneintraege? Starte hier"
- kein "Recovery leer, weil Health Sync aus ist"
- kein "Import brachte nichts, hier sind die naechsten Optionen"
- kein Demo- oder Beispielzustand fuer neue Nutzer

Ein guter Zero State reduziert nicht nur Leere. Er **verwandelt Leere in Motivation**. Das passiert hier kaum.

## 7. Roadmap zum UX-Benchmark (9/10)

Die Roadmap muss nicht "mehr Features" liefern. Sie muss **weniger mentale Arbeit pro Fortschritt** liefern.

### 1. Onboarding vom Wizard zum Quick-Win-Flow umbauen

- Import-Step direkt aktiv machen: Health importieren, Clue JSON waehlen oder bewusst ueberspringen.
- Vor Abschluss eine **Preview des Today-Mehrwerts** zeigen: "So sieht dein heutiger Fokus aus."
- Onboarding in `ScrollView` ueberfuehren, damit grosse Schrift und kleine Geraete nicht zerbrechen.
- Nicht jeden Nutzer durch denselben Flow zwingen: bestehende Health-Berechtigung und vorhandene Daten als Branch nutzen.

**Ziel:** erster echter Nutzen in unter 60 Sekunden.

### 2. Predictive UX in den Kernflows einbauen

- `TodayScreen` soll eine **naechstbeste Aktion** priorisieren: z. B. Workout loggen, wenn bereits Periodenbasis vorhanden ist.
- PeriodLog und WorkoutLog mit **Smart Defaults** starten:
  - Datum = heute
  - letzte Workout-Art vorbelegen
  - wahrscheinlichste Symptome nach Phase vorschlagen
  - PR-Felder nur zeigen, wenn Kontext passt
- Insights mit "Unlock"-Meldungen versehen, wenn Daten noch fehlen.

**Ziel:** weniger Nachdenken, mehr gefuehlte Assistenz.

### 3. Discoverability-Haertefaelle entfernen

- TodayHero als echten Button mit sichtbarer Sekundaeraktion statt verstecktem Tap modellieren.
- Kalender-Monatswechsel explizit ueber Pfeile/Segmented Control anbieten; Wischgeste nur als Zusatz.
- DayDetailSheet von Read-only-Karte zu editierbarer Tageszentrale umbauen.

**Ziel:** Interaktionen muessen sichtbar, nicht erraten sein.

### 4. Feedback-Loops ehrlich machen

- Press-Haptics und Success-Haptics entkoppeln.
- Erfolg erst melden, wenn Save/Import wirklich abgeschlossen ist.
- Inline-Fehler oder Toasts fuer:
  - Save fehlgeschlagen
  - Import leer
  - Health nicht verfuegbar
  - Notification Permission abgelehnt
- Undo fuer einfache reversible Aktionen wie Perioden-Toggle pruefen.

**Ziel:** das System soll verlässlich wirken, nicht nur lebendig.

### 5. Zero States in Activation States verwandeln

- `today.noEntries` durch Card mit CTA ersetzen:
  - "Ersten Zykluseintrag loggen"
  - "Workout aus Apple Health importieren"
- Recovery-Empty-State mit direkt sichtbarem CTA fuer Health-Verbindung.
- Insights ohne persoenliche Daten mit Progress-Metapher:
  - "Noch 2 Workout-Logs bis zu deinem ersten persoenlichen Muster"
- Import-Empty-State mit Alternativpfaden statt nur Statusmeldung.

**Ziel:** Leere Screens muessen handeln helfen.

### 6. Accessibility systemisch statt punktuell angehen

- Harte `.system(size:)`-Typografie in zentrale Textstile ueberfuehren.
- `@ScaledMetric`, adaptive Layouts und scrollbare Step-Container einsetzen.
- `reduceMotion` und `reduceTransparency` respektieren.
- `TodayDecisionCard` muss den `sourceLabel` auch fuer VoiceOver transportieren.
- Gesten immer mit sichtbarer Alternative versehen.

**Ziel:** gleiche UX-Qualitaet auch fuer grosse Schrift, VoiceOver und reduzierte Bewegung.

### 7. Formulare zu Guided Capture umbauen

- Period- und Workout-Sheets schrittweise vereinfachen:
  - erst Kernfrage
  - dann optionale Verfeinerung
- Symptome und Mood nicht als endlose Auswahlgitter, sondern als kontextuelle Vorschlagsgruppen.
- "Wie gestern", "leichte Blutung", "Recovery Day", "starkes Workout" als schnelle Presets.

**Ziel:** weniger 2010-Formular, mehr 2026-Assistenz.

### 8. Retention ueber sinnvolle Abschlussmomente verbessern

- Nach erstem Log ein klares "Done-State" mit naechster Erkenntnis anzeigen.
- Keine Gamification-Schreimaschine, sondern ruhige Fortschrittssignale:
  - "Deine Prognose ist jetzt praeziser"
  - "Power-Window wurde erkannt"
  - "Erste persoenliche Analyse freigeschaltet"

**Ziel:** Verhalten belohnen, ohne billig zu manipulieren.

### 9. Health- und Importjourneys aus Settings herausziehen

- Recovery, Health-Import und Workout-Import kontextuell in Today und Insights antriggern.
- Settings bleibt Kontrollraum, aber nicht primärer Aktivierungsort.

**Ziel:** Nutzerbeduerfnis und Systemaktion am gleichen Ort verbinden.

### 10. Meaningful Motion statt Dauerdeko

- Bestehende Animationen gezielter an Zustandswechsel koppeln.
- Nicht jede Karte braucht Entrance Motion; wichtiger sind:
  - State Change
  - Save bestaetigt
  - Insight freigeschaltet
  - Day selection bestaetigt
- Always-on Hintergrundanimationen bei Reduce Motion deaktivieren.

**Ziel:** Animation soll Verstehen unterstuetzen, nicht nur Atmosphaere liefern.

## Klare Endbewertung

CycleFlow hat kein UX-Problem vom Typ "unbrauchbar". Es hat ein UX-Problem vom Typ **"zu viel Produktlogik, zu wenig antizipierende Interaktion"**.

Die App zeigt:

- gutes inhaltliches Denken
- brauchbare Oberflaechenstruktur
- erste Politur

Sie zeigt aber auch:

- Dead Steps
- tote Zero States
- versteckte Interaktionen
- frueh gefeierten Erfolg ohne echte Validierung
- Accessibility ohne systemische Durcharbeitung

Deshalb bleibt die UX aktuell bei **5.6/10**.

Die 9/10 ist erreichbar, wenn die App aufhoert, den Nutzer wie einen Dateneingabebediener zu behandeln, und anfaengt, wie ein antizipierender Coach zu funktionieren.

## Marktquellen

- Flo App Store: https://apps.apple.com/us/app/id1038369065
- Clue App Store: https://apps.apple.com/us/app/clue-period-pms-tracker-health/id657189652
- Clue Widgets Support: https://support.helloclue.com/hc/id/articles/29216192829597-Bagaimana-cara-mengubah-widget-Clue-menjadi-tampilan-yang-lebih-tersembunyi-iOS
- Natural Cycles App Store: https://apps.apple.com/us/app/natural-cycles-fertility-app/id765535549
- Natural Cycles Offline Support: https://help.naturalcycles.com/hc/en-us/articles/360000304698-Can-I-use-the-app-offline
- Stardust App Store: https://apps.apple.com/us/app/stardust-period-tracker/id1495829322
