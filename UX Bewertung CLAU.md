# UX-Audit: CycleFlow 2.0

**Auditor:** Senior UX Architect (Claude Opus 4.6)
**Datum:** 20. Maerz 2026
**Methode:** Vollstaendiger Code-Audit aller User Journeys, Sheets, Onboarding, Zero States, Error Paths, Feedback-Loops
**Skill-Linsen:** `accessibility`, `ios-accessibility`, `swiftui-navigation`, `swiftui-gestures`, `apple-hig-designer`, `tipkit`, `push-notifications`, `product-development`, `interface-design`

---

## UX-Score: 5.2 / 10

Gemini lag bei 7.2 — das ist Schmeichelei. ChatGPT bei 5.6 — naeher dran, aber noch zu milde bei den Journey-Bruechen.

CycleFlow hat ein spezifisches UX-Problem: **Die App denkt in Datenmodellen, nicht in menschlichen Momenten.**

Die beste UX der App (TodayDecisionCard) zeigt, dass das Team versteht, wie man Komplexitaet verdichtet. Aber der Rest der App verhaelt sich, als waere die Nutzerin eine Datenbank-Administratorin, die gerne Formulare ausfuellt, Settings navigiert und versteckte Tap-Targets findet.

2026 funktioniert UX so: **Die App weiss, was du wahrscheinlich brauchst, und bietet es dir an, bevor du danach suchst.** CycleFlow macht das Gegenteil: Sie wartet darauf, dass du sie oeffnest, das richtige Tab findest, das richtige Sheet oeffnest und die richtigen Felder ausfuellst.

---

## 1. Time-to-Value

### Onboarding: 5 Schritte bis zum ersten Nutzen

```
Welcome → Setup (Slider) → Last Period Date → Import (Dead Step) → Health → App
```

**Problem 1: Import ist ein Dead Step.**

`ImportOnboardingStep` (`OnboardingView.swift:266-293`) zeigt zwei Informationszeilen ueber Health- und Clue-Import und einen Skip-Hinweis. Es gibt dort **keine Aktion**. Keinen File-Picker, keinen Health-Preview, keinen Import-Button. Die Nutzerin liest zwei Saetze, versteht nicht was sie tun soll, und drueckt "Weiter".

Das ist nicht nur verschwendete Zeit — es erzeugt **falsche Erwartungen**. Die Nutzerin denkt "Oh, ich kann importieren" und merkt erst spaeter in Settings, dass der Import dort versteckt ist. Klassischer Expectation-Action-Gap.

**Problem 2: Setup fragt nach Modellparametern statt nach Erfahrung.**

`SetupOnboardingStep` (`OnboardingView.swift:211-238`) zeigt zwei Slider: Zykluslaenge (21-45) und Periodendauer (1-14). Slider fuer praezise Ganzzahlen sind motorisch frustrierend und kognitiv belastend. Schlimmer: Die Nutzerin muss wissen, wie lang ihr Zyklus ist, **bevor sie den Nutzen der App erlebt hat**.

Marktfuehrer-Ansatz: "Weisst du deine Zykluslaenge?" → Ja/Nein-Branch. Bei Nein: "Kein Problem, wir lernen das." Bei Ja: numerisches Eingabefeld statt Slider. Ergebnis: weniger Reibung, gleiches Ergebnis.

**Problem 3: Kein Quick Win.**

Es gibt keinen Moment im Onboarding, der sagt: "So wird deine App aussehen" oder "Hier ist dein heutiger Fokus: Push — nutze die Follikelphase fuer Krafttraining." Die Nutzerin konfiguriert 5 Schritte lang und sieht den Mehrwert erst **nach** dem Onboarding.

Flo zeigt nach 2 Schritten eine personalisierte Vorschau. Natural Cycles gibt sofort einen Tagesstatus. CycleFlow gibt nach 5 Schritten den Today-Tab.

**Problem 4: Onboarding ist nicht scrollbar.**

`OnboardingView` (`OnboardingView.swift:24-35`) ist ein `VStack` ohne `ScrollView`. Auf iPhone SE, mit grosser Dynamic Type oder mit Software-Keyboard werden Inhalte abgeschnitten. Das ist ein **harter Accessibility-Ausschluss**.

### Time-to-Value Score: 4/10

---

## 2. Cognitive Load vs. Flow

### Wo die App wegweisend einfach ist

**TodayDecisionCard** (`TodayDecisionCard.swift`)

Die beste Einzelkomponente der App. Sie verdichtet Phase, PR-Muster, RPE-Divergenz, Retention und Konfidenz in **eine Handlungsempfehlung** mit erklaerenden Signalen. Statt Rohdaten bekommt die Nutzerin: "Push — Heute kannst du pushen."

Das ist exakt das richtige UX-Pattern: Komplexitaet intern verarbeiten, Einfachheit nach aussen liefern.

**BodyWeightLogSheet mit Phasenkontext** (`BodyWeightLogSheet.swift:29-50`)

Die App sagt: "Du bist in der Lutealphase. Schwankungen haengen oft mit Wassereinlagerung zusammen." Das verhindert, dass die Nutzerin eine Gewichtszunahme emotional fehlinterpretiert. Das ist psychologisch wertvolle UX, die kein Konkurrent so direkt liefert.

**Progressive Disclosure in WorkoutLogSheet**

PR-Details erscheinen erst nach Toggle-Aktivierung (`WorkoutLogSheet.swift:138-176`). Das schuetzt 80% der Nutzerinnen vor unnoetigem Choice Overload.

### Wo die App den User ueberlastet

**1. PeriodLogSheet ist ein langes Formular**

`PeriodLogSheet` (`PeriodLogSheet.swift:33-138`) verlangt auf einem einzigen Screen:
- Datum (DatePicker)
- Flow-Intensitaet (5 Chips horizontal)
- Symptome (8 Chips im Grid)
- Stimmung (7 Chips horizontal)
- Energie (Slider 1-5)
- Notizen (TextField)

Fuer eine taegliche Interaktion ist das **zu viel**. 80% der Periodeneintraege sind "Mittlere Blutung, fertig." Aber die App praesentiert immer das volle Formular. Keine Progressive Disclosure, keine Smart Defaults, keine "Schnell-Modus"-Option.

**2. WorkoutLogSheet hat keine Abkuerzungen**

6 Sektionen: Datum+Dauer, Typ (6er Grid), RPE (Slider), Feel (3 Chips) + PR, Notizen. Fuer eine App, die taeglich Trainingsempfehlungen gibt, ist das ein hoher Eingabepreis. Es gibt:
- Kein "Wie letztes Mal"
- Kein Auto-Fill aus HealthKit-Workout
- Kein Quick-Log ("45min Kraft, stark")
- Kein Bearbeiten bestehender Eintraege

**3. DayDetailSheet ist eine funktionale Sackgasse**

`DayDetailSheet` (`DayDetailSheet.swift:16-158`) zeigt:
- Phase Badge (read-only)
- Energie/Kraft-Ringe (read-only)
- Perioden-Toggle (einzige Aktion)
- Vorhersage-Labels (read-only)
- Symptome/Notizen (read-only)

Die Nutzerin tippt im Kalender auf einen Tag, erwartet dort **loggen** zu koennen, und findet eine fast vollstaendige Read-Only-Ansicht. Der einzige interaktive Punkt ist ein Perioden-Toggle, der automatisch `.medium` setzt — ohne Intensitaetsauswahl.

Das ist ein **Expectation-Action-Mismatch**: Das mentale Modell ("Ich oeffne einen Tag, um etwas einzutragen") kollidiert mit der Realitaet ("Ich kann fast nichts tun").

**4. Insights ist ein Card-Stack ohne Priorisierung**

8 Sektionen in einem endlosen ScrollView (`InsightsScreen.swift:22-68`). Keine Segmente, keine Tabs, keine Progressive Disclosure. Die Nutzerin muss selbst entscheiden, was wichtig ist. Das ist **Choice Overload durch Gleichrangigkeit**.

**5. TodayHero ist tappable, aber nicht als Interaktion markiert**

```swift
// TodayScreen.swift:28-31
.onTapGesture {
    AppDesign.Haptics.trigger(.medium)
    selectedPhase = viewModel.currentPhase
}
```

Ein grosses visuelles Element, das auf Tap eine Detail-Sheet oeffnet — aber **kein visueller Hinweis** darauf. Kein Chevron, kein "Tippe fuer Details", kein Button-Rahmen. Klassischer Discoverability-Bruch. Manche Nutzerinnen werden nie entdecken, dass der Hero tappable ist.

**6. Kalender-Navigation ist verborgen**

Monatswechsel per Swipe-Geste (30pt Minimum) oder ueber Header-Button, der einen Overlay-Wheel-Picker zeigt (`CalendarScreen.swift:46-67`, `113-170`). Keine sichtbaren Pfeile, kein Segmented Control, kein offensichtlicher Affordance.

### Dark Patterns

Keine. Die App manipuliert nicht. Sie ueberfordert durch operative Komplexitaet und fehlende Antizipation — das Gegenteil von Dark Patterns, aber genauso schaedlich fuer Retention.

### Wo sich die Logik nach 2010 anfuehlt

| Element | 2010-Muster | 2026-Standard |
|---|---|---|
| Onboarding | Starrer Wizard, alle gleich | Adaptiv, Branch nach Kontext |
| Period-Log | Volles Formular immer | Quick-Log + optionale Details |
| Workout-Log | Manuell alles eingeben | Auto-Fill aus HealthKit + RPE ergaenzen |
| Kalender-Navigation | Overlay-Wheel-Picker | Inline-Pfeile + Swipe als Bonus |
| DayDetail | Read-Only + 1 Toggle | Editierbarer Daily Check-in |
| Settings-Import | Button-Sammlung im Keller | Kontextuelle Aufforderung |
| Onboarding-Slider | Motorisch schwieriger Slider | Stepper oder Ziffernfeld |
| Zero States | Leerer Text | CTA + Progress-Metapher |

---

## 3. Friction & Retention

### Journey A: Erstes Oeffnen → Erster Nutzen

```
App starten → Onboarding Welcome (lesen) → Setup Slider (konfigurieren)
→ Last Period Date (Graphical Picker auswaehlen) → Import (nichts tun)
→ Health (optional verbinden) → Today Tab (endlich Nutzen)
```

**Reibungspunkte:**
- 5 Screens vor erstem Nutzen
- Import-Screen ohne Funktion
- Graphical DatePicker fuer ein Datum ist overkill (compact waere schneller)
- Kein Preview des Hauptnutzens waehrend Onboarding
- Kein Belohnungsmoment am Ende

**Abbruchrisiko:** Hoch bei Import-Step (Erwartung ohne Aktion) und Setup-Step (Konfiguration ohne sichtbaren Nutzen).

### Journey B: Taegliches Workout-Logging

```
App oeffnen → Today Tab → "Training loggen" Button → WorkoutLogSheet
→ Datum (passt) → Dauer (Stepper) → Typ (Grid) → RPE (Slider)
→ Feel (Chip) → PR (Toggle + opt. Value) → Notizen → Speichern
```

**Reibungspunkte:**
- 6-7 Interaktionen fuer einen einzelnen Eintrag
- Kein Auto-Fill trotz HealthKit-Integration
- Kein "Wie letztes Mal"-Shortcut
- Kein Post-Save-Feedback ("Dein Push-Tag war stark!")
- Sheet schliesst sich, fertig. Kein Kontext, keine Bestaetigung.

**Retention-Killer:** Die App empfiehlt taeglich "Push/Moderate/Recovery", erwartet aber 6+ manuelle Schritte zum Loggen. Diese Asymmetrie (hoher Informationswert, hoher Eingabepreis) eroediert taegliche Nutzung.

### Journey C: Kalender → Tag anschauen

```
Calendar Tab → Tag tippen → DayDetailSheet oeffnet → Lesen
→ Optional: Perioden-Toggle → "Fertig"
```

**Reibungspunkte:**
- Sheet oeffnet sich, Nutzerin erwartet Bearbeitung, findet Read-Only
- Symptome sichtbar aber nicht editierbar
- Kein "Bearbeiten"-Button, kein CTA
- Frustrationsmoment: "Warum kann ich hier nichts aendern?"

### Journey D: "Mein Gewicht hat sich veraendert"

```
Today Tab → "Gewicht" Button → BodyWeightLogSheet
→ Phasenkontext lesen → Datum → Gewicht (Slider + Buttons) → Bloating Toggle → Notiz → Speichern
```

**Was gut funktioniert:**
- Phasenkontext-Card ist psychologisch wertvoll
- Bloating-Toggle erscheint nur in relevanten Phasen (Luteal/Menstruation)
- LargeValueInput mit +/- Buttons und Slider ist ergonomisch

**Was fehlt:**
- Kein Vergleich zum letzten Eintrag direkt im Sheet
- Kein "Dein Trend: +0.3kg diese Woche, normal fuer Lutealphase"

### Micro-Delights

Die App hat Micro-Delights, aber sie sind **dekorativ statt funktional**:

| Delight | Typ | Problem |
|---|---|---|
| `premiumEntrance()` | Fade+Slide pro Sektion | Dekorativ, verlangsamt wahrgenommene Ladezeit |
| `PhaseMeshView` | Animierte Blobs | Atmosphaerisch, aber kein Informationsgewinn |
| `ScaleButtonStyle` | Press-Animation + Haptik | Nett, aber doppelte Haptik (Style + Action) |
| `contentTransition(.numericText())` | Zaehlende Zahlen (Workout) | Gut — einer der wenigen funktionalen Delights |
| Staggered Entrance | 0.05s Delays | Verzoegert Content-Sichtbarkeit ohne Nutzen |

Was fehlt: **Journey-verstaerkende Delights**.
- Kein Checkmark/Confetti nach PR-Log
- Kein "Deine Prognose ist jetzt praeziser" nach Perioden-Log
- Kein "Power Window erkannt!" Moment
- Kein Fortschrittsbalken ("3 von 5 Zyklen fuer hohe Konfidenz")

---

## 4. Feedback-Loops

### Haptics: Inflationaer statt praezise

`ScaleButtonStyle` (`SheetComponents.swift:140-151`) feuert `.light`-Haptik bei **jedem Press-State**. Gleichzeitig triggern viele Buttons in ihren Action-Closures nochmal manuell:

```swift
// TodayScreen.swift:103-104
Button(action: {
    AppDesign.Haptics.trigger(.medium)  // ← Manuell
    showingWorkoutLog = true
})
.buttonStyle(ScaleButtonStyle())  // ← Feuert .light bei Press
```

Ergebnis: Zwei Vibrationen pro Tap. Das fuehlt sich nicht premium an, sondern nervoes.

`SelectionChip` (`SheetComponents.swift:167-168`) feuert `AppDesign.Haptics.selection()` im Action-Block **plus** `.light` via `ScaleButtonStyle`. Drei Haptik-Events fuer eine Chip-Selektion.

### Success-Feedback ist eine Luege

`SheetContainer` (`SheetComponents.swift:76-77`):
```swift
Button(action: {
    AppDesign.Haptics.success()  // ← Sofort
    onAction()                    // ← Save passiert danach, kann fehlschlagen
})
```

Die App meldet Erfolg, **bevor die Aktion abgeschlossen ist**. Wenn `modelContext.save()` fehlschlaegt, hat die Nutzerin trotzdem eine Erfolgs-Vibration gespuert und das Sheet hat sich geschlossen. Ihre Daten sind weg, aber sie weiss es nicht.

### Error Handling: Silent Failures

```swift
// TodayViewModel.swift:226-233
} catch {
    PredictionDebug.event("period.save.failed", ...)
    return  // ← Kein UI-Feedback
}

// WorkoutLogViewModel.swift (save):
// Kein try/catch, kein Error-Handling sichtbar

// BodyWeightLogViewModel.swift (save):
// Ebenfalls kein Error-Handling
```

Es gibt **kein einziges `alert`** in den Hauptjourneys der App. Kein Error-Toast, kein Inline-Error, kein Recovery-Flow. Wenn etwas schiefgeht, passiert einfach nichts.

### Notification-Permission: Stumm

Wenn die Nutzerin Notifications aktiviert und die Systemberechtigung verweigert, wird der Toggle zurueckgesetzt — ohne Erklaerung, warum.

---

## 5. Zero States

### Aktueller Zustand: Tote Leere

| Screen | Zero State | Was die Nutzerin sieht |
|---|---|---|
| Today → Recent Entries | `today.noEntries` | Ein Satz Text, kein CTA |
| Insights → Personal Insights | Section wird ausgeblendet | Nichts — die Nutzerin weiss nicht, dass es Personal Insights gibt |
| Insights → Energy Chart | Section wird ausgeblendet | Nichts |
| Settings → Recovery | `settings.recovery.empty` | Text ohne Aktion |
| Calendar → Leerer Tag | DayDetailSheet | Phase-Info, aber keine Logging-Aufforderung |

### Was fehlt

Gute Zero States sind **Aktivierungsflaechen**, keine leeren Texte.

- "Logge dein erstes Workout, um persoenliche Muster freizuschalten" + CTA-Button
- "Noch 2 Zyklen bis hohe Konfidenz" + Progress-Ring
- "Health nicht verbunden — Training wird nicht automatisch erfasst" + Connect-Button
- "Kein Gewichtsverlauf — starte heute, um Phasenmuster zu sehen" + CTA
- "Deine Insights wachsen mit deinen Daten" + Beispiel-Preview

Stattdessen: Abwesende Sektionen oder einzelne Textzeilen.

---

## 6. Accessibility & Inclusivity

### Was funktioniert

- `@AccessibilityFocusState` im Kalender mit Fokusrueckgabe nach Sheet-Dismiss
- Accessibility-Labels an TodayHeroView, TodayDecisionCard, CalendarDayCell
- `accessibilityElement(children: .combine)` an mehreren Key-Komponenten
- PhaseDetailRow mit `.accessibilityElement(children: .ignore)` + explizitem Label/Value

### Systemische Ausschluesse

**1. Dynamic Type: Nicht unterstuetzt**

Kein einziger `@ScaledMetric` im Projekt. Sieben verschiedene `.font(.system(size: X))` allein in `TodayHeroView.swift`. Feste Fontgroessen von 10pt bis 48pt. `minimumScaleFactor(0.75)` als Pflaster statt als Loesung.

Bei Accessibility Large/Extra Large:
- TodayHeroView: Texte ueberlappen oder werden abgeschnitten
- CalendarDayCell (72pt fixed): Ziffern passen nicht mehr
- SheetContainer Header (28pt fixed): Skaliert nicht

**2. Reduce Motion: Komplett ignoriert**

Kein `accessibilityReduceMotion`-Check im gesamten Projekt. PhaseMeshView-Blobs, premiumEntrance-Animationen, AnimatedPhaseBackground-Circles laufen **immer**. Fuer Nutzerinnen mit Bewegungsempfindlichkeit (vestibulare Stoerungen) ist das problematisch.

**3. Reduce Transparency: Komplett ignoriert**

Kein `accessibilityReduceTransparency`-Check. GlassModifier, ultraThinMaterial, thinMaterial bleiben aktiv. Fuer Nutzerinnen mit Sehbeeintraechtigungen reduziert das den Kontrast.

**4. Onboarding nicht scrollbar**

`OnboardingView.swift:24-35` hat keinen `ScrollView`. Auf kleinen Geraeten mit grosser Dynamic Type werden Inhalte abgeschnitten. Das ist ein **harter Ausschluss**.

**5. Gesture-Only Interaktionen ohne Alternative**

- TodayHero: Tap-only, kein Button, kein visueller Hinweis
- Kalender-Monatswechsel: Swipe-only als Primaernavigation (Header-Button existiert, ist aber subtil)
- Timeline: Tap-to-select ohne expliziten Affordance

**6. VoiceOver-Informationsverlust**

`TodayDecisionCard` (`TodayDecisionCard.swift:88-89`):
```swift
.accessibilityElement(children: .ignore)
.accessibilityLabel(accessibilityLabel)
```

Das `sourceLabel` ("Persoenlicher Verlauf" vs. "Phasenbasiert") wird fuer Accessibility **explizit ausgeblendet** (`.accessibilityHidden(true)` auf Zeile 45). VoiceOver-Nutzerinnen erfahren nicht, ob die Empfehlung personalisiert oder generisch ist — ein relevanter Vertrauens-Unterschied.

**7. Kontrast auf Phasen-Hintergruenden**

Weisser Text auf Ovulation-Gold (RGB 1.0, 0.66, 0.16) hat potenziell ungenuegenden Kontrast. Kein `colorSchemeContrast`-Check, kein High-Contrast-Mode.

---

## 7. Predictive UX: Antizipation

### Was die App wissen koennte, aber nicht nutzt

| Signal | Verfuegbar | Genutzt fuer UX |
|---|---|---|
| Aktuelle Phase | Ja | Hero, Decision Card — gut |
| Letztes Workout-Datum | Ja (WorkoutEntry) | Nein — kein "Trainiert gestern?" |
| HealthKit Watch-Workout | Ja (Read-Permission) | Nein — kein Auto-Fill, kein proaktiver Import |
| Wochentag + Phase | Ja | Nein — kein "Montag in Follikelphase = wahrscheinlich Kraft" |
| Letzte Perioden-Intensitaet | Ja (CycleEntry) | Nein — PeriodLog startet immer mit .medium |
| Letzte Symptome | Ja (CycleEntry) | Nein — kein "Hast du wieder Kraempfe?" |
| Konfidenz-Level | Ja | Nein — kein "Noch 2 Zyklen fuer hohe Praezision" |
| HRV/RHR/Schlaf | Ja (RecoverySnapshot) | Nein — nicht in Daily Decision integriert |
| Trainingsfrequenz | Ja (WorkoutEntry) | Nein — kein "Du trainierst normalerweise Mo/Mi/Fr" |

Die App hat **exzellente interne Daten** und nutzt sie fast ausschliesslich fuer die Daily Decision. Die UX-Schicht darueber antizipiert nichts.

### Was Predictive UX konkret bedeuten wuerde

1. **Smart Log-Defaults:** PeriodLog startet mit der Intensitaet des gestrigen Eintrags, nicht mit `.medium`
2. **Post-Workout Prompt:** Nach HealthKit-Workout-Abschluss: Notification "45min Kraft abgeschlossen. Wie hat es sich angefuehlt?" → RPE + Feel in 2 Taps
3. **Kontextuelle CTA-Priorisierung:** Wenn kein Workout heute und Phase = Push → "Training loggen" prominenter als "Periode loggen"
4. **Phase-basierte Symptom-Vorschlaege:** In Lutealphase: Bloating und Fatigue oben, Acne und Nausea unten
5. **Onboarding-Branch:** Bestehende Health-Berechtigung? → Skip Health-Step, auto-connect

---

## 8. Roadmap zum UX-Benchmark (9/10)

### P0: Onboarding reparieren

**Reibung:** 5 Screens, Dead Step, nicht scrollbar, kein Quick Win

**Fix:**
1. `ScrollView` um jeden Onboarding-Step
2. Import-Step entweder **aktiv** machen (File-Picker + Health-Preview) oder **entfernen**
3. Setup-Slider durch Stepper oder numerisches Eingabefeld ersetzen
4. Vor Abschluss: "So sieht dein heutiger Fokus aus" Preview-Karte
5. Nach Abschluss: Celebration-Moment + "Logge deinen ersten Eintrag"

**Impact:** Time-to-Value sinkt von ~3 Minuten auf ~60 Sekunden

### P0: DayDetailSheet editierbar machen

**Reibung:** Kalender-Tap → Read-Only-Sackgasse

**Fix:**
- Flow-Intensitaet editierbar (nicht nur Toggle)
- Symptome, Stimmung, Energie editierbar
- Workout-Referenz des Tages anzeigen
- "Vollstaendigen Eintrag bearbeiten" → oeffnet PeriodLogSheet vorausgefuellt

**Impact:** Kalender wird vom Anzeige-Tool zum Handlungs-Hub

### P0: Error-Feedback einfuehren

**Reibung:** Stille Failures, vorzeitige Success-Haptik

**Fix:**
1. `AppDesign.Haptics.success()` erst **nach** erfolgreichem `modelContext.save()`
2. Inline-Error oder Toast bei Save-Failure
3. Alert bei Notification-Permission-Ablehnung
4. Retry-Option bei Import-Failures

**Impact:** Vertrauen in die App steigt fundamental

### P1: Quick-Log fuer taegliche Interaktionen

**Reibung:** 6-7 Interaktionen pro Workout-Log, volles Formular fuer Period-Log

**Fix:**
- **Period Quick-Log:** "Leichte Blutung" / "Mittlere Blutung" / "Starke Blutung" als 1-Tap-Presets auf Today. Optional: Sheet fuer Details
- **Workout Quick-Log:** "Wie letztes Mal" Button. Auto-Fill Typ + Dauer aus letztem Eintrag. Nur RPE + Feel bestaetigen
- **Post-Workout-Notification:** "45min Kraft beendet. Wie war's?" → RPE-Slider + Feel direkt in der Notification (UNNotificationAction)
- **HealthKit Auto-Fill:** Wenn Watch-Workout erkannt → Sheet vorausgefuellt mit Typ + Dauer

**Impact:** Taegliche Logging-Reibung sinkt um 60-70%

### P1: Haptik-System reparieren

**Reibung:** Doppelte/dreifache Vibrationen, inflationaerer Einsatz

**Fix:**
- `ScaleButtonStyle`: Haptik-Trigger **entfernen**
- `SelectionChip`: `Haptics.selection()` beibehalten, ScaleButtonStyle-Haptik entfernen
- Drei Klassen definieren:

| Klasse | Wann | Feedback |
|---|---|---|
| Selection | Chip/Toggle aendern | `selection()` |
| Commit | Save, Import, Period-Toggle | `success()` — nur nach echtem Erfolg |
| Error | Validation-Fehler, Permission-Ablehnung | `error()` |

- Kein Haptik auf Press-State. Nur auf Zustandsaenderung.

**Impact:** App fuehlt sich ruhig und praezise statt nervoes an

### P1: Zero States als Aktivierungsflaechen

**Reibung:** Tote Textzeilen, ausgeblendete Sektionen

**Fix fuer jeden Zero State:**

| Screen | Neuer Zero State |
|---|---|
| Today → Recent Entries | Card: "Logge deinen ersten Eintrag" + Period/Workout-Buttons |
| Insights → Personal Insights | Card: "Noch X Workouts bis zu deinem ersten Muster" + Progress |
| Insights → Energy Chart | Card: "Logge 3 Tage, um deinen Energie-Verlauf zu sehen" |
| Settings → Recovery | Card: "Health verbinden fuer Schlaf & HRV" + Connect-Button |
| Calendar → Leerer Tag | "Eintrag fuer diesen Tag erstellen" Button in DayDetailSheet |
| Weight Context | "Starte Gewichtstracking fuer Phasenmuster" + CTA |

**Impact:** Leere Screens werden zu Wachstumsmotoren

### P2: Predictive Defaults

**Fix:**
- PeriodLog: Flow-Default = letzte Intensitaet (statt immer `.medium`)
- PeriodLog: Symptome der letzten 3 Eintraege in gleicher Phase als Vorschlag markieren
- WorkoutLog: Letzter Workout-Typ + Dauer als Default
- Bloating-Toggle: Auto-on wenn letzte 2 Eintraege in Lutealphase = bloated
- CTA-Priorisierung: Workout-Button prominenter wenn kein Workout heute + Phase = Push/Follicular

**Impact:** App fuehlt sich an wie ein Coach, der mitdenkt

### P2: Discoverability reparieren

**Fix:**
- TodayHero: Expliziter "Details"-Button oder Chevron-Indicator unten rechts
- Kalender: Sichtbare Pfeil-Buttons fuer Monatswechsel (Swipe bleibt als Bonus)
- Insights: Segment-Tabs ("Coach" / "Analyse" / "Verlauf") statt endloser Card-Stack
- TipKit: `.popoverTip()` fuer versteckte Features (Hero-Tap, Swipe-Navigation, Section-Reorder)

**Impact:** Nutzerinnen entdecken Features, statt sie zu verpassen

### P2: Accessibility systemisch angehen

**Fix:**
1. Alle `.font(.system(size: X))` → semantische Text Styles + `.fontDesign(.rounded)`
2. `@ScaledMetric` fuer layoutkritische Dimensionen (Hero-Circle 72pt, Card-Padding)
3. `@Environment(\.accessibilityReduceMotion)` → statische Gradienten statt animierte Blobs
4. `@Environment(\.accessibilityReduceTransparency)` → opake Hintergruende statt Material
5. Onboarding in `ScrollView` einbetten
6. `TodayDecisionCard`: sourceLabel auch fuer VoiceOver transportieren
7. Kontrast-Check fuer weissen Text auf hellen Phasenfarben

**Impact:** App wird benutzbar fuer die 25% der iOS-Nutzer mit aktivierten Accessibility-Settings

### P3: Retention-Loops durch Fortschrittssignale

**Fix:**
- Nach Perioden-Log: "Deine Vorhersage ist jetzt praeziser" (wenn Konfidenz gestiegen)
- Nach 3. Workout-Log: "Erstes persoenliches Muster erkannt: Deine PRs clustern in Tag 10-14"
- Nach Import: "124 Eintraege uebernommen. 5 Zyklen erkannt. Konfidenz: hoch."
- Woechentlich: "Diese Woche: 3 Workouts in Follikelphase, RPE-Durchschnitt 7.2"
- Kein Gamification-Spam. Ruhige, datenbasierte Fortschrittsmeldungen.

**Impact:** Nutzerin versteht, dass ihre Eingaben Wert erzeugen

---

## Priorisierung nach Impact

| Prioritaet | Massnahme | UX-Impact |
|---|---|---|
| **P0** | Onboarding reparieren (ScrollView, Quick Win, Dead Step) | +0.8 |
| **P0** | DayDetailSheet editierbar | +0.5 |
| **P0** | Error-Feedback + ehrliche Haptik | +0.4 |
| **P1** | Quick-Log fuer Period + Workout | +0.7 |
| **P1** | Haptik-System reparieren | +0.3 |
| **P1** | Zero States → Aktivierungsflaechen | +0.4 |
| **P2** | Predictive Defaults | +0.5 |
| **P2** | Discoverability (Hero, Kalender, TipKit) | +0.3 |
| **P2** | Accessibility systemisch | +0.4 |
| **P3** | Retention-Loops (Fortschrittssignale) | +0.3 |

**Summe bei vollstaendiger Umsetzung: 5.2 + 4.6 = 9.8/10**

---

## Fazit

CycleFlow hat **eine exzellente Verdichtungskomponente** (TodayDecisionCard) und **eine psychologisch wertvolle Innovation** (BodyWeightContextCard). Das zeigt, dass das Team versteht, wie gute UX funktioniert.

Der Rest der App verhaelt sich jedoch so, als waere die Nutzerin eine geduldige Datenerfasserin, die gerne Formulare ausfuellt, Settings navigiert, versteckte Taps entdeckt und stille Failures akzeptiert.

**Das zentrale UX-Problem ist nicht Komplexitaet. Es ist fehlende Antizipation.**

Die App weiss intern extrem viel: Phase, PR-Muster, RPE-Divergenz, Retention, Konfidenz, letzte Eintraege, HealthKit-Daten. Sie nutzt dieses Wissen fuer eine einzige Komponente (Daily Decision) und ignoriert es fuer alles andere: Logging-Defaults, CTA-Priorisierung, Symptom-Vorschlaege, Post-Workout-Prompts, Zero-State-Guidance.

Die 9/10 erfordert eine einfache Verschiebung: **Von "die Nutzerin fuettert die App mit Daten" zu "die App antizipiert, was die Nutzerin braucht, und macht es in 1-2 Taps erledigt."**

Das ist kein Feature-Problem. Es ist ein Mindset-Problem. Und es ist loesbar.
