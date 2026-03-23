# Design Bewertung CHA

## Audit-Setup

- Rolle: Senior Apple HIG Designer, kompromissloser Markt- und Systemblick.
- Verwendete Skill-Linsen: `apple-hig-designer`, `swiftui-animation`, `liquid-glass`, `ios-accessibility`.
- Grundlage: UI-Code-Audit der SwiftUI-App plus aktueller Marktbenchmark gegen `Flo`, `Clue`, `Natural Cycles`, `Cycles` und `Stardust`.
- Einschränkung: Kein Live-Simulator-Screenshot in dieser Session, weil `CoreSimulatorService` im Sandbox-Kontext nicht verfügbar war. Die Bewertung stützt sich deshalb auf den realen UI-Code und aktuelle Marktquellen.

## Gesamturteil

**Bewertung: 6.2/10**

Die App ist **klar besser als ein generischer Periodentracker**, aber **klar unter dem Niveau eines echten Premiumprodukts**. Sie hat einzelne starke 8/10-Momente in `Today` und im Onboarding, fällt aber in `Calendar`, `Insights`, `Settings` und den Companion-Surfaces wieder auf 5/10 zurück.

Im Marktvergleich ist die App aktuell:

- **hinter Flo und Clue** bei Systemreife, Vertrauen, Konsistenz und Produktklarheit,
- **hinter Natural Cycles** bei Glaubwürdigkeit und datengestützter Präzision,
- **hinter Cycles** bei Reduktion und zeitgemäßer iOS-Modernisierung,
- **hinter Stardust** bei kompromissloser visueller Identität.

Die App wirkt deshalb nicht wie ein fertiges Premiumprodukt, sondern wie eine **ambitionierte Indie-App mit sehr guten Ideen und ungleichmäßigem Finish**.

## Marktvergleich

- `Flo` operiert als breit polierte Health-&-Habit-Oberfläche mit Apple-Watch-Support, massivem Vertrauens- und Datenschutz-Framing und sehr hoher Marktakzeptanz.
- `Clue` gewinnt durch klinische Klarheit, wissenschaftliches Framing, Wearable-Anbindung und diszipliniertes Vertrauensdesign.
- `Natural Cycles` dominiert über regulatorische Glaubwürdigkeit, präzisionsorientierte Kommunikation und ein sehr sauberes Trust-Layer.
- `Cycles` positioniert sich explizit über Einfachheit, Partner-Fokus und hat laut aktuellen App-Store-Updates bereits einen „Liquid Look“ für iOS 26 ausgerollt.
- `Stardust` ist formal nicht immer HIG-pur, aber die Marke ist kompromisslos erkennbar und dadurch memorabler.
- `CycleFlow` hat die stärkste Chance dort, wo die anderen schwächer sind: **zyklusbasierte Trainingssteuerung**. Genau diese Nische wird aber gestalterisch noch nicht konsequent genug zu Ende geführt.

## Innovation vs. Altbacken

### Wo die App wirklich etwas Eigenes hat

- Die Übersetzung von Zyklusphase in **konkrete Trainingsentscheidung** ist stark. `TodayDecisionCard` und `BodyWeightContextCard` sind kein generischer Kalenderkram, sondern nutzbarer Mehrwert. Siehe `CycleFlow2.0/Views/Components/TodayDecisionCard.swift` und `CycleFlow2.0/Views/Components/BodyWeightContextCard.swift`.
- Die **phasengetriebene Farbdramaturgie** schafft Wiedererkennbarkeit. `CyclePhase+Visuals.swift` gibt der App ein klares semantisches Farbsystem statt beliebiger Accent-Color-Deko.
- `TodayHeroView` und `OnboardingView` zeigen Ambition. Die App will nicht wie ein Formular wirken, sondern wie ein Produkt mit Haltung.
- Die Kalenderansicht hat wenigstens einen echten Accessibility-Gedanken: Fokus-Rückgabe nach dem Day-Detail-Sheet über `@AccessibilityFocusState`. Das ist sauberer als bei vielen Indie-Apps. Siehe `CycleFlow2.0/Views/Screens/CalendarScreen.swift:13` und `CycleFlow2.0/Views/Screens/CalendarScreen.swift:176`.

### Wo die App alt, inkonsequent oder pseudo-modern wirkt

- Das „Glass“-System ist **kein Liquid Glass**, sondern ein 2021-Dribbble-Mix aus `.ultraThinMaterial`, weißem Overlay und Schatten. Siehe `CycleFlow2.0/Views/Components/GlassModifier.swift:3`.
- Die App setzt überall auf **Karten, runde Ecken, Schatten und Blur**, aber ohne klare Oberflächen-Hierarchie. Das ist nicht luxuriös, sondern visuelles Grundrauschen.
- `Settings` kippt von „custom premium“ sofort in **generische Utility-UI**. Oberste Ebene: custom cards. Unterseiten: Standard-`List` mit Standard-Form-Controls. Das ist ein Systembruch, kein Designsystem. Siehe `CycleFlow2.0/Views/Screens/SettingsScreen.swift:45`, `CycleFlow2.0/Views/Screens/SettingsScreen.swift:584`, `CycleFlow2.0/Views/Screens/SettingsScreen.swift:690`.
- Der Widget-/Live-Activity-Bereich ist aktuell **Template-Level**. Wenn das so ausgeliefert wird, zerstört es jede Premium-Wahrnehmung. Siehe `CycleFocusWidget/CycleFocusWidget.swift:11`, `CycleFocusWidget/CycleFocusWidgetLiveActivity.swift:12`, `CycleFocusWidget/CycleFocusWidgetControl.swift:12`.
- Die App hat moderne Ambition, aber **keine echte iOS-26-Modernisierung**. Im gesamten Code gibt es keine Nutzung von `.glassEffect(...)`, `GlassEffectContainer`, `buttonStyle(.glass)`, `@ScaledMetric`, `accessibilityReduceMotion` oder `accessibilityReduceTransparency`.

## Premium-Faktor

**Visuell: 6.5/10 im ersten Eindruck, 5/10 im Dauergebrauch.**

- Die erste Minute wirkt besser als der Durchschnitt. `TodayHeroView` und Onboarding verkaufen eine Richtung.
- Danach fällt die App in Standardkarten, Standardlisten und dekorative Charts zurück.
- Premium entsteht nicht aus Blur, sondern aus **Disziplin**. Genau diese Disziplin fehlt.

**Haptisch: 4.5/10.**

- Die App feuert Haptik zu oft und zu generisch. `ScaleButtonStyle` triggert schon beim Drücken ein Feedback, während einzelne Buttons zusätzlich im Action-Closure selbst Haptik auslösen. Das wirkt nicht edel, sondern hektisch. Siehe `CycleFlow2.0/Views/Components/SheetComponents.swift:140` plus z. B. `CycleFlow2.0/Views/Screens/TodayScreen.swift:87`, `CycleFlow2.0/Views/Screens/TodayScreen.swift:121`, `CycleFlow2.0/Views/Screens/TodayScreen.swift:138`.

**Vertrauen: 5/10.**

- Ein Zyklusprodukt muss visuell ehrlich und medizinisch vertrauenswürdig wirken.
- Aktuell gibt es zu viele Stellen, die nach Konzept oder Placeholder aussehen: generischer Profilkopf, Template-Widget, harte 28-Tage-Annahme im Hero-Ring, dekorative statt analytische Charts.

Fazit: **oberflächlich überdurchschnittlich, systemisch nicht premium**.

## Harte Befunde im Code

### 1. Das zentrale „Glass“-Versprechen ist formal veraltet

- `CycleFlow2.0/Views/Components/GlassModifier.swift:3-31` baut eine pseudo-gläserne Fläche aus weißem Overlay, `.ultraThinMaterial`, Stroke und Shadow.
- Das ist nicht die aktuelle Apple-Richtung. Es ist eine ältere Blur-Ästhetik.
- Weil dieselbe Faux-Glass-Sprache in `TodayHeroView`, `CalendarScreen` und mehreren Cards wiederholt wird, zieht sie die gesamte App in eine optische Zwischenepoche.

### 2. Der Hero lügt bei den Daten

- `CycleFlow2.0/Views/Components/TodayHeroView.swift:93` berechnet den Ring-Fortschritt als `CGFloat(cycleDay) / 28.0`.
- Für ein Produkt, das mit personalisiertem Zyklusverständnis arbeitet, ist das gestalterisch fatal.
- Das UI sieht präzise aus, ist aber dekorativ. Das untergräbt Vertrauen.

### 3. Die Kalendersteuerung ist custom, aber nicht hochwertig genug gelöst

- `CycleFlow2.0/Views/Screens/CalendarScreen.swift:45-67` baut einen eigenen Header-Trigger.
- `CycleFlow2.0/Views/Screens/CalendarScreen.swift:126-171` legt darauf einen eigenen Picker-Overlay.
- Das Ergebnis ist weder so klar wie ein natives Sheet/Popover noch so hochwertig wie eine echte maßgeschneiderte Interaktion.
- Zusätzlich fehlen Modal-Traits, Escape-Action und Fokusführung für den Overlay-Zustand.

### 4. Dynamic Type und Accessibility sind nicht systemisch mitgedacht

- Es gibt viele feste Größen über `.font(.system(size: ...))`, verteilt über Hero, Onboarding, Calendar, Insights, Sheets und Settings.
- Besonders kritisch: `TodayHeroView.swift`, `OnboardingView.swift`, `CalendarDayCell.swift`, `InsightsScreen.swift`, `SheetComponents.swift`.
- Projektweit fehlen `@ScaledMetric`, `dynamicTypeSize`, `accessibilityReduceMotion`, `accessibilityReduceTransparency`, `colorSchemeContrast` und `legibilityWeight`.
- Das heißt: Die App hat punktuelle VoiceOver-Verbesserungen, aber **kein belastbares Accessibility-System**.

### 5. Die Insights-Seite ist eher Dashboard-Suppe als kuratierte Intelligence

- `CycleFlow2.0/Views/Screens/InsightsScreen.swift:21-68` stapelt Hero, Forecast-Chart, Weight Context, Personal Insights, Performance, Blueprint, Events und Recommendation in einem einzigen langen Scroll-Stack.
- Es gibt keine harte Priorisierung oberhalb der Fold.
- Das wirkt nicht intelligent, sondern übererklärt.

### 6. Das zentrale Chart sieht gut aus, erklärt aber wenig

- `CycleFlow2.0/Views/Screens/InsightsScreen.swift:242-295` versteckt Achsen komplett und komprimiert die Visualisierung auf 100pt Höhe.
- Dadurch wird das Chart zur Illustration, nicht zum analytischen Werkzeug.
- Premium-Analytics müssen schneller lesbar sein als hübsch.

### 7. Die Settings sind visuell nicht auf Produktniveau

- `CycleFlow2.0/Views/Screens/SettingsScreen.swift:309-347` zeigt einen generischen Avatar-Kreis mit `person.fill`.
- Das ist Placeholder-Sprache. Für ein intimes Health-Produkt ist das zu austauschbar.
- Gleichzeitig fallen die Unterseiten in normale `List`-Formulare zurück. Das zeigt, dass die App noch kein konsistentes Utility-Design besitzt.

### 8. Die Haptik ist redundant statt präzise

- `ScaleButtonStyle` löst bei `isPressed` sofort Light-Haptik aus.
- Viele Buttons triggern zusätzlich in ihrer Action noch einmal manuell Haptik.
- Premium-Haptik ist selten, bewusst und bedeutungsvoll. Hier ist sie breit gestreut und dadurch entwertet.

### 9. Kleine visuelle Entscheidungen senken die Wertigkeit

- `CycleFlow2.0/Views/Components/CycleTimelineView.swift:172-173` nutzt Emojis statt SF-Symbol-/Typografie-System für die Mini-Badges.
- `CycleFlow2.0/Views/Screens/TodayScreen.swift:613` und mehrere ähnliche Cards arbeiten mit sehr ähnlichen Rounded-Rect/Material-Rezepten.
- `CycleFlow2.0/Views/Screens/TodayScreen.swift:428` und `CycleFlow2.0/Views/Screens/InsightsScreen.swift:365` liefern eher „mehr Boxen“ als hierarchisch geführte Information.

### 10. Wenn das Widget ausgeliefert wird, ist es ein Release-Blocker

- `CycleFocusWidget/CycleFocusWidget.swift` ist noch das Xcode-Template mit `emoji`, „My Widget“ und Dummy-Timeline.
- `CycleFocusWidget/CycleFocusWidgetLiveActivity.swift` ist ebenfalls Template-Inhalt.
- So etwas darf nicht im gleichen Produkt landen, das Premium und Zyklus-Coaching beansprucht.

## Wo die App heute schon über Standard liegt

- `TodayDecisionCard` ist konzeptionell stark und hebt sich vom Markt ab.
- `BodyWeightContextCard` ist ein guter Schritt Richtung „Coach statt Kalender“.
- Die Today-Oberfläche hat deutlich mehr Persönlichkeit als viele nüchterne Standardtracker.
- Das Onboarding hat im Gegensatz zu vielen Health-Apps wenigstens eine erkennbare visuelle These.

## Was die App aktuell von einer 9/10 trennt

- Kein echtes, belastbares **Designsystem**.
- Keine echte **iOS-26-Modernität**.
- Kein systemisches **Accessibility- und Motion-Modell**.
- Zu viel **visuelle Behauptung**, zu wenig **präzise Informationsführung**.
- Zu wenig **Trust-Layer** für ein sensibles Health-Produkt.

## Roadmap auf 9/10

### 1. Designsystem radikal vereinheitlichen

**Skill:** `apple-hig-designer`

- Definiere nur noch drei Surface-Typen: `Hero`, `Primary Card`, `Utility Row`.
- Reduziere die aktuelle Mischung aus `systemGroupedBackground`, `.thinMaterial`, Faux-Glass, Outline und Shadow auf ein einziges Regelwerk.
- Vereinheitliche Radius, Shadow, Stroke, Padding und Header-Verhalten zentral in `AppDesign.swift`.
- Betroffene Dateien: `AppDesign.swift`, `TodayScreen.swift`, `CalendarScreen.swift`, `InsightsScreen.swift`, `SettingsScreen.swift`, `SheetComponents.swift`.

### 2. Faux-Glass entfernen und echtes Liquid Glass sauber einführen

**Skill:** `liquid-glass`

- Ersetze `glassStyle` durch availability-gated echtes `.glassEffect(...)`.
- Nutze `GlassEffectContainer` dort, wo mehrere Glasflächen nebeneinander oder übereinander liegen.
- Nutze echte Glass-Buttons für Primäraktionen statt Material-Blobs mit Schatten.
- Fallback für ältere Systeme: dezente semantische Materials ohne Pseudo-Glass-Simulation.
- Betroffene Dateien: `GlassModifier.swift`, `TodayHeroView.swift`, `CalendarScreen.swift`, `SheetComponents.swift`.

### 3. Den Today-Hero von „schön“ auf „glaubwürdig“ heben

**Skill:** `apple-hig-designer`

- Mache den Progress-Ring datenwahr: `cycleDay / cycleLength`, nicht `/ 28`.
- Reduziere Headline, Subtitle und Message auf eine klarere Informationspyramide.
- Führe Phase-Detail als echten Hero-zu-Detail-Flow, nicht nur als generisches Sheet.
- Verankere den primären Nutzen: „Was soll ich heute konkret tun?“ statt nur „Wie sieht es aus?“
- Betroffene Dateien: `TodayHeroView.swift`, `TodayScreen.swift`.

### 4. Motion-Sprache professionalisieren

**Skill:** `swiftui-animation`

- Ersetze die breite Standard-Spring-Nutzung durch eine kleine, definierte Bewegungsgrammatik.
- Nutze `.smooth` für Hierarchie-Übergänge, `.snappy` für Interaktion, `contentTransition(.numericText())` konsequent für Werte.
- Entferne Daueranimationen ohne Informationsgewinn oder drossele sie massiv.
- Nutze Shared-Element- oder Zoom-Transitions für Phasenwechsel statt generischer Bottom-Sheets, wo es sinnvoll ist.
- Betroffene Dateien: `AppDesign.swift`, `TodayHeroView.swift`, `CycleTimelineView.swift`, `CalendarScreen.swift`, `OnboardingView.swift`.

### 5. Accessibility von punktuell auf systemisch heben

**Skill:** `ios-accessibility`

- Ersetze feste Typografie durch Text Styles und `@ScaledMetric` bei layoutkritischen Elementen.
- Reagiere auf `accessibilityReduceMotion` und `accessibilityReduceTransparency`.
- Gib dem Calendar-Overlay Modal-Traits, Escape-Action und Fokussteuerung oder ersetze ihn durch eine native Präsentation.
- Prüfe Kontrast auf allen weißen Texten über Verlauf/Glass-Flächen.
- Sichere 44x44-Minimum-Tap-Targets auch auf kleinen iPhones, besonders im Kalender.
- Betroffene Dateien: `CalendarScreen.swift`, `CalendarDayCell.swift`, `TodayHeroView.swift`, `OnboardingView.swift`, `SheetComponents.swift`, `TodayScreen.swift`.

### 6. Insights brutal kürzen und kuratieren

**Skill:** `apple-hig-designer`

- Oben nur drei Dinge: `primärer Coach-Insight`, `eine lesbare Visualisierung`, `eine konkrete Handlung`.
- Verschiebe Blueprint, Events und Secondary Insights in eine sekundäre Ebene oder in umschaltbare Segmente.
- Gib Charts wieder lesbare Achsen, Bezugspunkte und klare Annotationen.
- Ziel: 30-40 % weniger Card-Stack, dafür stärkere Priorität.
- Betroffene Dateien: `InsightsScreen.swift`.

### 7. Settings komplett neu denken

**Skill:** `apple-hig-designer`

- Entferne den generischen Profilkopf.
- Ersetze ihn durch einen echten Produktstatus: letzter Zyklus, Health-Sync-Status, Datenschutzstatus, Datenquellen, letzte Aktualisierung.
- Entscheide dich bewusst für eine Richtung: entweder vollständig natives Settings-Pattern im Apple-Stil oder vollständig custom, aber dann auch in allen Unterseiten, nicht nur auf Ebene 1.
- Betroffene Dateien: `SettingsScreen.swift`.

### 8. Haptik von „viel“ auf „präzise“ umstellen

**Skill:** `swiftui-animation`

- Entferne doppelte Haptik-Trigger.
- Definiere drei Klassen: Navigation, Commit, Erfolg.
- Keine Haptik auf jedem Press-State.
- Haptik nur dann, wenn eine Entscheidung bestätigt, ein Sheet abgeschlossen oder ein Zustand bedeutungsvoll gewechselt wird.
- Betroffene Dateien: `AppDesign.swift`, `SheetComponents.swift`, `TodayScreen.swift`, `CalendarScreen.swift`.

### 9. Companion-Surfaces nur fertig oder gar nicht

**Skill:** `apple-hig-designer`

- Widget und Live Activity entweder produktreif gestalten oder vor Release deaktivieren.
- Ein Premiumprodukt mit Template-Widget wirkt sofort unfertig.
- Der Widget-Content muss dieselbe Produktthese tragen: heutiger Fokus, Trainingssignal, nächste Phase, nicht Emoji-Dummytext.
- Betroffene Dateien: `CycleFocusWidget/*`.

### 10. Vertrauensdesign explizit ausbauen

**Skill:** `apple-hig-designer`, `ios-accessibility`

- Health-Produkte brauchen sichtbare Ernsthaftigkeit.
- Baue Datenherkunft, Aktualität, Prognose-Sicherheit und medizinische Einordnung in die UI ein.
- Entferne jede Stelle, an der die App präziser aussieht als sie tatsächlich ist.
- Das betrifft besonders Hero-Ring, Insights-Visuals, Recovery- und Importbereiche.

## Zielbild für 9/10

Eine 9/10-Version dieser App wäre:

- visuell sofort wiedererkennbar,
- in `Today` radikal klar,
- im `Calendar` nativ und mühelos,
- in `Insights` fokussiert statt vollgestapelt,
- in `Settings` vertrauenswürdig statt generisch,
- auf iOS 26 sichtbar modern,
- bei Motion und Accessibility ebenso präzise wie bei der Farbstimmung,
- auf jedem Surface frei von Template-, Dribbble- und Placeholder-Spuren.

Der Kern ist gut. Die Ausführung ist noch nicht auf Marktniveau.

## Marktquellen

- Flo: https://apps.apple.com/us/app/flo-cycle-period-tracker/id1038369065
- Clue: https://apps.apple.com/us/app/clue-period-cycle-tracker/id657189652
- Natural Cycles: https://apps.apple.com/us/app/natural-cycles-fertility-app/id765535549
- Cycles: https://apps.apple.com/us/app/cycles-period-cycle-tracker/id577187307
- Stardust: https://apps.apple.com/us/app/stardust-period-tracker/id1495829322
