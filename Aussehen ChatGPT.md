# Design-Audit CycleFlow 2.0

## Gesamtfazit

Das Projekt hat eine erkennbare visuelle Richtung: weiche Radien, phasenbasierte Farben, Glass-/Material-Flaechen, runde Typografie und ein generell modernes iOS-Vokabular. Das ist deutlich staerker als ein Standard-Template.

Trotzdem wirkt das Produkt visuell noch nicht wie aus einem Guss. Der aktuelle Eindruck ist eher `6/10` als hochwertiges `9/10`-Produkt. Der Hauptgrund ist nicht fehlender Stil, sondern fehlende Disziplin: zu viele feste Schriftgroessen, mehrere konkurrierende Card-/Hero-Sprachen, uneinheitliche Screen-Dichte und mehrere Stellen, an denen das UI eher "gebaut" als "kuratiert" wirkt.

Methodischer Hinweis: Dieses Audit basiert primaer auf Code-, Layout- und Komponentenpruefung. Ein belastbarer Live-Simulator-Check war lokal nicht moeglich, weil der Build in dieser Umgebung erneut an SwiftData-/Macro- und CoreSimulator-Problemen scheiterte. Fuer das Designurteil reicht die UI-Struktur trotzdem aus, um die wesentlichen Schwaechen klar zu benennen.

## Staerken des aktuellen Designs

- Die App hat einen klaren visuellen Kern aus `CyclePhase`-Farben, grossen Rundungen und weichen Materialflaechen. Das schafft Wiedererkennbarkeit.
- `TodayDecisionCard.swift` ist als Einzelkomponente stark: gute Hierarchie, klares Hauptlabel, nachvollziehbare Trust-Zeile, brauchbare visuelle Gewichtung.
- `SheetContainer` plus `PremiumSection` geben den Formular-Sheets ein halbwegs konsistentes Grundsystem. `WorkoutLogSheet` und Teile von `DayDetailSheet` profitieren davon.
- `CoachHeroCard` in `InsightsScreen.swift` ist visuell attraktiv und deutlich staerker als ein normales Statistik-Panel.
- `SelectionChip` ist eines der saubersten Micro-Patterns im Projekt: klar, wiederverwendbar, lesbar, beruehrbar.
- `NutritionTipCard` ist fuer sich genommen ruhig und lesbar. Das Problem ist weniger die Komponente als ihre prominente Platzierung im Gesamtlayout.

## Groesste visuelle Schwaechen

- Es gibt mindestens drei parallele Designsprachen:
  - grosse Premium-/Mesh-Heroes
  - klassische grouped-settings/list rows
  - halbtransparente Glass-/Dashboard-Cards
  Diese drei Ebenen fuehlen sich nicht sauber orchestriert an.
- Die App arbeitet zu oft mit harten Groessen statt mit einer robusten Typografie- und Layout-Logik. Der statische Scan zeigt `84` Stellen mit `.font(.system(size: ...))`, `33` mit `.fixedSize`, `16` mit `.lineLimit(...)` und `74` feste `width`-/`height`-Frames in `Views/`.
- `Today` ist immer noch visuell zu dicht. Hero, Check-in, Decision, Feedback, Nutrition, Action Buttons und weitere Sektionen liegen zu nah auf demselben Bedeutungsniveau.
- Der Kalender wirkt am unreifsten. Er hat die staerkste "Custom UI um ihrer selbst willen"-Anmutung und gleichzeitig die schwaechste Lesbarkeit.
- `Settings` wirkt nicht wie ein aufgeraeumter Konfigurationsort, sondern wie ein zweites Produktmodul mit Deko-Header, mehreren Untersystemen und vielen gleich aussehenden Rows.
- Das Onboarding ist visuell nicht fokussiert genug und im Code immer noch ein Mehrschritt-Flow mit sehr vielen Teilansichten statt eines klaren, ruhigen ersten Produkterlebnisses.

## Typografie / Texte / Zeilenumbrueche

- Die Typografie ist nicht systemisch genug. In `TodayHeroView.swift`, `TodayDecisionCard.swift`, `CalendarScreen.swift`, `OnboardingView.swift`, `SheetComponents.swift`, `HealthImportPreviewSheet.swift` und `ClueImportPreviewSheet.swift` werden viele feste Groessen benutzt, statt staerker ueber semantische Textstile zu arbeiten.
- `TodayHeroView.swift:91-105` und `TodayHeroView.swift:160-164` setzen mehrere feste Schriftgroessen und begrenzen den Gym-Tip auf drei Zeilen. Das ist fuer echte, laengere Inhalte fragil. Gerade deutschsprachige Empfehlungen koennen hier schnell gequetscht wirken.
- `TodayDecisionCard.swift:27-52` packt links grossen Titel und Headline, rechts zwei Badges. Das sieht bei kurzen Texten gut aus, ist aber fuer laengere `trainingGoal`-Labels oder spaetere Copy-Anpassungen eng.
- `TodayDecisionCard.swift:62-79` zwingt `supportingSignals` in eine horizontale Scroll-Leiste mit `lineLimit(1)`. Das ist formal sauber, aber inhaltlich oft zu knapp. Wichtige Kontexte werden hier sehr leicht abgeschnitten oder semantisch verkuerzt.
- `CalendarDayCell.swift:19-38` arbeitet mit `7-8pt` Symbolen. Das ist nicht hochwertig, sondern mikroskopisch. Die Information ist zwar "drin", aber nicht wirklich lesbar.
- `OnboardingView.swift:69-99` und `OnboardingView.swift:103-132` zeigen, dass das Onboarding immer noch mehrere Schrittarten mit jeweils eigener Typo-Logik hat. Das fuehrt zu unruhigem Eindruck statt zu einem klaren Einstiegsnarrativ.
- `SheetContainer.swift:68-75` setzt den Sheet-Titel fix auf `28pt`. Das wirkt markig, aber nicht robust. Bei langen Titeln oder kleineren Geraeten kann das schnell zu schwer und zu gross werden.
- `HealthImportPreviewSheet.swift` und `ClueImportPreviewSheet.swift` verwenden denselben grossen 30pt-Titelstil fuer utilitarische Datenvorschau-Sheets. Das ist visuell zu heroisch fuer einen funktionalen Import-Dialog.

## Layout / Abstaende / Alignment

- Das Projekt hat zwar `AppDesign`-Tokens, nutzt sie aber nicht konsequent. Neben `screenPadding = 20` und `cardPadding = 18` tauchen in den Screens laufend lokale Werte wie `12`, `14`, `16`, `20`, `22`, `24`, `28`, `32` auf. Das ist kein Drama fuer Einzelfaelle, aber in Summe fehlt die visuelle Rhythmik.
- `TodayHeroView.swift:175` setzt eine fixe Mindesthoehe von `440`. Das ist fuer ein Home-Screen-Hero sehr teuer. Auf kleineren iPhones oder bei groesseren Texten schiebt diese Flaeche zu viel weiteren Content unter den Fold.
- `TodayScreen.swift:30-75` stapelt viele Sektionen untereinander, ohne den Default-Weg stark genug zu verknappen. Visuell fuehlt sich das immer noch eher wie ein kuratiertes Dashboard als wie ein fokussierter Tages-Flow an.
- `CalendarScreen.swift:77-120` nutzt fast volle Breite, eine grosse Glass-Flaeche und eine separate horizontale Legende. Das nimmt viel Raum ein, ohne genug Orientierung zurueckzugeben.
- `CalendarScreen.swift:136-170` nutzt einen Overlay-Wheel-Picker fuer Monatsnavigation. Das ist visuell auffaellig, aber strukturell schwerer und weniger elegant als eine klarere, direktere Header-Navigation.
- `SettingsScreen.swift` arbeitet sauber mit Card-Gruppen, aber die Anzahl aehnlich gewichteter Gruppen erzeugt trotzdem Verwaltungs-Dichte statt Ruhe.
- `DayDetailSheet` ist funktional deutlich besser geworden, bleibt aber visuell sehr voll. Vier Chip-Sektionen plus Forecast plus Workout-Referenzen plus Full-Edit-Button ergeben schnell eine sehr lange, optisch kleinteilige Flaeche.

## Komponenten / Konsistenz

- `TodayHeroView`, `CoachHeroCard` und `PhaseHeroCard` sind drei sehr aehnliche, aber nicht identische Hero-Sprachen. Das ist zu viel Varianz fuer dieselbe App.
- `HealthImportPreviewSheet` und `ClueImportPreviewSheet` sind visuell und strukturell nahezu Duplikate. Hier fehlt ein gemeinsames Preview-Sheet-System.
- `SettingsIconLabel` ist ein eigenes Row-Muster, das formal okay ist, aber optisch nicht ganz mit `PremiumSection`, `SelectionChip` und den Material-Cards zusammengeht. `Settings` lebt in einer leicht anderen App als `Today`.
- `TodayLayoutSheet` in `SettingsScreen.swift:1433-1498` ist gestalterisch ein Fremdkoerper. Es fuehrt ein List-/Reorder-/Toggle-Muster ein, das nicht zur restlichen Premium-/Card-Sprache passt und das zugrunde liegende Layoutproblem eher verwaltet als loest.
- `CalendarDayCell` ist ueberladen: Tageszahl, Flow-Rahmen, Flow-Icon, PR-Icon, vier Vorhersagesymbole, Workout-Symbol und Today-State konkurrieren in einer kleinen Kachel.
- `WorkoutTypeButton` in `WorkoutLogSheet.swift:263-286` ist brauchbar, aber etwas spielerischer und leichter als der Rest des Sheet-Systems. Die Emojis machen die App weicher, aber auch leicht weniger premium.
- `MorningCheckinSheet` nutzt eine ganz andere Modal-Sprache als `WorkoutLogSheet` oder `DayDetailSheet`. Inhaltlich okay, gestalterisch aber nicht in derselben Familie.

## Screens mit den groessten Problemen

- `CalendarScreen.swift`
  - groesstes Problem des visuellen Systems
  - zu custom, zu viele Mini-Signale, zu kleine Symbole, zu wenig Ruhe
  - die Kombination aus Glass-Block, Hidden-Gesture-Swipe, Wheel-Overlay und horizontaler Legende wirkt eher experimentell als reif

- `SettingsScreen.swift`
  - wirkt aktuell am wenigsten hochwertig
  - der dekorative Profil-Header in `SettingsScreen.swift:688-727` ist gestalterisch leer und verwassert den Screen
  - der Screen ist funktional dicht, aber ohne klare visuelle Priorisierung

- `OnboardingView.swift`
  - visuell zu lang und zu variantenreich
  - laut Code immer noch ein Flow mit `welcome`, `setup`, `lastStart`, `health`, `preview`, `celebration`, `trainingGoal`
  - das fuehlt sich nicht wie ein scharfes Produkt-Onboarding an, sondern wie eine Sequenz aus Einzelscreens

- `TodayScreen.swift`
  - nicht haesslich, aber kompositorisch ueberambitioniert
  - `TodayHeroView` und `TodayDecisionCard` sind beide dominant und konkurrieren um die Hauptrolle
  - `NutritionTipCard` sitzt im Default-Flow zu sichtbar

- `InsightsScreen.swift`
  - deutlich besser als frueher, aber weiterhin card-lastig
  - `CoachHeroCard`, `PredictionAccuracyCard`, `WeightTrendSection`, `PerformanceMetricsView`, `CycleBlueprintView`, `RecommendationCard` usw. koennen sehr schnell wieder wie ein zweites Dashboard wirken

## Konkrete Verbesserungsvorschlaege

- Ein echtes Typografie-System durchziehen:
  - weniger feste `.system(size:)`
  - mehr `title`, `title2`, `headline`, `body`, `caption`
  - nur wenige grosse Display-Ausnahmen fuer Hero-Zahlen oder ganz zentrale Momente

- `TodayHeroView` deutlich entschlacken:
  - Mindesthoehe reduzieren
  - weniger dekorative Mesh-Energie
  - Gym-Tip nicht als zweite starke Unterkarte, sondern kleinerer Kontext oder nachgelagerte Information
  - Hero soll Orientierung geben, nicht noch einmal eine zweite Hauptkarte sein

- `TodayDecisionCard` straffen:
  - Badges rechts reduzieren oder unter den Titel ziehen
  - `supportingSignals` nicht nur als horizontale Einzeiler, sondern priorisierte 1-2 klare Signale
  - `Workout-Vorschlag` visuell leichter machen, damit die Karte nicht in mehrere gleich starke Unterbloecke zerfaellt

- Kalender komplett redesignen:
  - Header vereinfachen
  - Monatsnavigation direkter machen
  - Legende integrieren statt als extra Horizontal-Scroller
  - Zellzeichen drastisch reduzieren
  - statt vieler 7-8pt Icons lieber wenige, klar priorisierte Statusmarker

- `SettingsScreen` von Deko auf Funktion trimmen:
  - Profil-Header entfernen
  - Reihen thematisch enger buendeln
  - den Screen optisch kuerzer und ruhiger machen
  - `TodayLayoutSheet` nicht prominent als Design-Selbstverwaltung inszenieren

- Modal-System vereinheitlichen:
  - entweder mehr Sheets auf `SheetContainer` aufsetzen
  - oder ein gemeinsames Import-/Preview-Sheet-System extrahieren
  - aktuell sehen utilitarische Sheets, log-orientierte Sheets und kurze Check-ins zu verschieden aus

- Onboarding visuell neu ordnen:
  - weniger Schritte
  - weniger visuelle Themenwechsel
  - ein klares Hero-Moment am Anfang, ein kompakter Datenteil, ein optionaler Health-Teil
  - `Today` muss der erste echte Belohnungsmoment sein

- Insights staerker kuratieren:
  - pro Segment weniger "Hauptkarten"
  - Chart-, Hero- und KPI-Sprache angleichen
  - weniger kleine Einzelkarten mit jeweils eigener Mikro-Hierarchie

## Priorisierte Empfehlungen

### Sofort

- Alle dekorativen oder pseudo-sozialen Elemente entfernen, die keinen echten visuellen Wert liefern. Wichtigster Kandidat: Profil-Header in `SettingsScreen.swift:688-727`.
- `TodayHeroView` verkleinern und die visuelle Konkurrenz zur `TodayDecisionCard` reduzieren.
- `CalendarDayCell` radikal vereinfachen: weniger Marker, groessere Lesbarkeit, weniger Mikrosymbole.
- Die groebsten Typografie-Ausreisser bereinigen: Hero-, Calendar-, Onboarding- und Sheet-Titel weg von vielen festen Groessen.
- `HealthImportPreviewSheet` und `ClueImportPreviewSheet` auf eine gemeinsame visuelle Struktur bringen.

### Kurzfristig

- Ein verbindliches Komponentenraster definieren:
  - Hero
  - Primary Card
  - Secondary Card
  - Settings Row
  - Sheet Section
  Alles andere soll Varianten davon sein, nicht neue Muster.
- Onboarding auf einen visuell ruhigeren 3-Schritt-Flow umbauen.
- Kalender-Header und Monatsnavigation redesignen.
- `Today` auf klare visuelle Prioritaeten zuschneiden: Orientierung, Entscheidung, naechste Aktion.
- Insights pro Segment auf wenige starke Module begrenzen, damit der Screen nicht wieder in Card-Stapeln endet.

### Spaeter

- Die Glass-/Material-Sprache feiner kalibrieren. Im Moment ist sie oft stark sichtbar, statt nur Qualitaet zu transportieren.
- Fuer phasenbezogene Highlights eine ruhigere, charakteristischere Markenebene entwickeln, statt viel ueber Farbgradienten und Glow zu loesen.
- Einen echten Responsive-/Content-Stresstest fuer lange deutsche Texte, grosse Dynamic-Type-Groessen und leere wie volle Datensituationen machen.
- Wenn die Kernstruktur sauber ist, Motion verfeinern. Aktuell ist Bewegung vorhanden, aber nicht ueberall auf demselben Reifegrad.

## Abschlussurteil

CycleFlow hat kein schlechtes Design. Es hat eher zu viel Design an zu vielen Stellen gleichzeitig. Die beste Version dieser App ist nicht lauter, bunter oder glaesriger, sondern fokussierter, typografisch disziplinierter und konsequenter in ihrer Komponentenlogik.

Der groesste Hebel ist deshalb nicht "mehr Beauty", sondern "weniger konkurrierende Gestaltung". Sobald `Today`, Kalender, Settings und Onboarding dieselbe gestalterische Sprache sprechen, springt die App sofort spuerbar nach oben.
