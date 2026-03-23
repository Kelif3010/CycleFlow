# Funktionalitaets-Audit: CycleFlow 2.0

**Auditor:** Senior Apple Product Strategist (Claude Opus 4.6)
**Datum:** 20. Maerz 2026
**Methode:** Vollstaendiger Code-Audit aller Models, Services, ViewModels, Intents, Widget-Target, Tests, SPEC.md
**Skill-Linsen:** `healthkit`, `app-intents`, `apple-intelligence`, `live-activities`, `background-processing`, `cloudkit-sync`, `swiftdata`, `push-notifications`, `ios-security`, `product-development`

---

## Funktionale Bewertung: 5.5 / 10

ChatGPT lag bei 6.0, Gemini bei 6.0. Ich gehe tiefer runter, weil beide Audits die Schwere der Systemintegrations-Luecken unterschaetzen.

CycleFlow hat den **besten algorithmischen Kern** aller Zyklustracker, die ich kenne. Die Daily-Decision-Engine (`TodayViewModel.swift:385-505`) ist kein Gimmick — sie korreliert Phase, PR-Muster, RPE-Divergenz, Retention-Signale und Konfidenz zu einer gewichteten Trainingsentscheidung. Das gibt es so bei keinem Konkurrenten.

**Das Problem:** Dieser Kern ist in einer App gefangen, die der User aktiv oeffnen muss, um Wert zu erhalten. 2026 ist das ein Produktfehler, kein Feature-Wunsch. Die besten Algorithmen nuetzen nichts, wenn sie nur beim App-Start laufen.

### Marktvergleich

| Dimension | Flo | Clue | Natural Cycles | Stardust | CycleFlow |
|---|---|---|---|---|---|
| Predictive Engine | ML-basiert | Bayesian | Temperaturbasiert+FDA | Pattern-basiert | Adaptive gewichtete Mittel + Konfidenz |
| Automatisierung | Watch+Widget+Siri | Widget+Health | Watch+Oura+Band | Friend Sync | **Stubs** |
| Background Data | HK Observer+BG | HK Sync | Sensor-Continuous | Basic | **Null** |
| External Surfaces | Widget+Watch+StandBy | Widget (diskret) | Widget+Watch | Daily Push | **Template** |
| Quick Capture | Watch+Widget+Siri | Quick Log | Temp+Auto | 1-Tap | **Full Sheet** |
| Privacy Trust | Privacy Mode+Anon | Science Brand | FDA+Regulierung | Astro Brand | **Unsichtbar** |
| Training Intelligence | Nein | Nein | Nein | Nein | **Ja (USP)** |

CycleFlow hat die **einzige echte Trainings-Intelligence** im Markt. Aber es ist auch die **einzige App ohne funktionierenden externen Nutzen**.

---

## 1. Workflow-Effizienz & Logik

**Urteil: 5.0/10**

### Was funktional durchdacht ist

**Daily Decision Engine** (`TodayViewModel.swift:385-505`)

Der Score-Algorithmus ist die staerkste einzelne Funktion der App:

```
baseScore(phase) + powerWindow(+1) + prPattern(+1) + strongPattern(+1)
                 - lutealRPE(-1) - retention(-1) - lowConfidence(-1)
→ score ≥ 2: Push | score ≤ -1: Recovery | sonst: Moderate
```

Das ist keine Template-Logik. Es reagiert auf echte Nutzerdaten:
- `hasPowerWindowPRPattern`: Prueft ob ≥40% der PRs im Power Window liegen (min 3 PRs)
- `hasFollicularStrongPattern`: Prueft ob ≥3 Sessions mit `feel=strong` in der Follikelphase
- `lutealRPEIncrease`: Misst RPE-Differenz Luteal vs. Rest (≥1.0 Punkte = Signal)
- `hasRetentionSignal`: Kontextualisiert Gewichtschwankung ueber Zyklusphase

Das ist **personalisiert statt phasenbasiert** — ein fundamentaler Unterschied zu allem auf dem Markt.

**Adaptive Vorhersage** (`CycleCalculator.swift`)

- Recency-gewichtetes Mittel statt starrem 28-Tage-Modell
- Konfidenz-Degradation ueber Horizont (0.82^n Mean Reversion)
- Prediction Windows mit variabilitaetsabhaengiger Breite
- Seed-Record-Fallback fuer Onboarding ohne Historie

Das ist algorithmisch solider als die meisten Indie-Tracker und vergleichbar mit dem Konzept von Natural Cycles (ohne deren Temperaturvorteil).

**Period Reconciliation** (`PeriodTrackingReconciler.swift`)

- Dedup per Content Score (flow>symptoms>mood>energy>notes)
- Ground Truth Rebuild aus Entry-Historie
- Gap-Logik fuer Periodengruppierung (6 Tage App, 2 Tage Import)
- Historical Correction Detection

### Wo der Workflow versagt

**1. DayDetailSheet ist eine Sackgasse**

`DayDetailSheet` zeigt Zykusdaten und erlaubt einen Perioden-Toggle. Symptome, Stimmung, Energie und Notizen sind **read-only**. Es gibt keinen Edit-Flow. Wenn die Nutzerin im Kalender auf einen Tag tippt, kann sie dort nicht vollstaendig loggen.

Das ist ein **funktionaler Dead End** im wichtigsten Sekundaer-Flow der App.

**2. Workout-Logging hat keine Abkuerzungen**

`WorkoutLogSheet` verlangt: Typ, Dauer, RPE, Feel, PR-Toggle, optionale Notizen. Fuer eine App, die taeglich Trainingsempfehlungen gibt, ist das zu viel Reibung.

Fehlend:
- "Wie letztes Mal" / Template-Funktion
- Auto-Fill aus HealthKit-Workout (nur Import in Settings, nicht proaktiv)
- Quick-Log ("45min Kraft, stark, kein PR" als 3-Tap-Flow)
- Bearbeiten bestehender Eintraege (kein Edit, nur Create)

**3. Health-Import sitzt im Settings-Keller**

Workout- und Gewichts-Import sind Buttons in `SettingsScreen.swift`. Die App fragt nie proaktiv "Du hattest gestern ein 50-Minuten-Workout auf der Watch. Moechtest du RPE und Feel ergaenzen?"

Das ist **passiver Datenkonsum** statt **aktiver Datenanreicherung**.

**4. Insights sind informativ, nicht handlungsorientiert**

`InsightsScreen` zeigt 8 Sektionen. Keine davon hat einen Action-Button, der direkt zu einem Workflow fuehrt. "Dein RPE steigt in der Lutealphase" — und dann? Die Nutzerin liest, nickt, scrollt weiter. Kein Deep Link zum Workout-Log, kein Vorschlag fuer die naechste Session.

**5. Onboarding verspricht mehr als es liefert**

Localization-Strings referenzieren "Clue oder Flo Daten importieren". Implementiert ist nur Clue-JSON. Flo-Import existiert nicht. Das ist ein Trust-Kratzer im ersten Kontaktmoment.

---

## 2. System-Integration: The Good Citizen Test

**Urteil: 3.5/10**

### Was funktioniert

- **HealthKit Read** ist breit: 12 Datentypen inkl. Temperatur, HRV, RHR
- **HealthKit Write** fuer Menstruationsdaten mit Cycle-Start-Metadata
- **CloudKit Sync** architektonisch korrekt (Private DB, lokaler Fallback)
- **Widget Data Pipeline** existiert konzeptionell (WidgetDataManager → UserDefaults → WidgetCenter)

### Was fundamental kaputt oder fehlend ist

**1. Kein Background Processing — ueberhaupt keins**

Im gesamten Projekt gibt es:
- Null `BGTaskScheduler`
- Null `HKObserverQuery`
- Null `enableBackgroundDelivery`
- Null `BGAppRefreshTask` oder `BGProcessingTask`

Die App aktualisiert sich **nur im Vordergrund**. Wenn die Apple Watch nachts Schlaf, HRV und Temperatur schreibt, weiss CycleFlow davon nichts — bis die Nutzerin morgens die App oeffnet und manuell in Settings auf "Import" drueckt.

Fuer eine App, die taegliche Trainingsempfehlungen gibt, ist das ein **Architekturfehler**. Die Daily Decision muss vor dem Training aktuell sein, nicht nachdem die Nutzerin manuell Buttons drueckt.

**2. Widget-Pipeline ist wahrscheinlich gebrochen**

`WidgetDataManager` schreibt in `UserDefaults(suiteName: "group.Ken.CycleFlow")`. Aber: Es gibt keinen Nachweis im Code, dass die App Group Entitlement korrekt konfiguriert ist. Das ChatGPT-Audit hat das korrekt als moeglicherweise gebrochenen Datenpfad identifiziert. Ohne funktionierende App Group liest das Widget leere Defaults.

**3. Notifications sind primitiv**

Drei Notification-Typen (`NotificationManager.swift`):
- Daily Focus (8:00, Repeat) — generischer Reminder ohne personalisierten Inhalt
- Period Preview (2 Tage vor Window) — einmalig, kein Action
- Power Window (4 Tage vor Ovulation) — einmalig, kein Action

Was fehlt:
- **Actionable Notifications** mit UNNotificationAction ("Periode gestartet? [Ja] [Nein]")
- **Personalisierter Notification-Content** (Phase + Empfehlung statt generischer Text)
- **Post-Workout Prompt** ("Du hattest ein Workout. Wie hat es sich angefuehlt?")
- **Deep Links** in Notifications (direkter Sprung zum Workout-Log oder Period-Sheet)
- **Kategorie-System** fuer granulare User-Kontrolle
- **Provisional Notifications** fuer sanften Einstieg

**4. Keine Spotlight-Integration**

Kein `CSSearchableItem`, keine `NSUserActivity`, keine indexierten Entitaeten. Die App ist unsichtbar fuer Spotlight-Suche.

**5. Keine Focus Filter**

Kein `SetFocusFilterIntent` fuer "Nicht Stoeren"-Modi. Eine Health-App, die wissen koennte, ob die Nutzerin gerade im Training-Focus ist, nutzt das nicht.

---

## 3. App Intents & Siri

**Urteil: 0.5/10**

Das ist **funktional nicht existent**.

`AppIntents.swift` enthaelt:
- `CyclePhaseQuery.entities(for:)` → gibt `[]` zurueck
- `CyclePhaseQuery.suggestedEntities()` → gibt `[]` zurueck
- `GetTodayFocusIntent.perform()` → gibt **hardcoded Dummy-Daten** zurueck ("Follikelphase", "Kraftaufbau", "Tag 8")

Das bedeutet:
- "Hey Siri, wie soll ich heute trainieren?" → **Luege** (statische Daten)
- "Hey Siri, logge meine Periode" → **nicht moeglich**
- "Hey Siri, wie ist mein Zyklustag?" → **nicht moeglich**
- Shortcuts-Automationen → **nicht moeglich**
- Action Button Integration → **nicht moeglich**

Es gibt keinen `AppShortcutsProvider`, keine Shortcuts-Phrasen, keine `.suggestedInvocationPhrase`. Die App ist fuer Siri und Shortcuts **komplett unsichtbar**.

Fuer eine App, deren Kernwert eine taegliche Entscheidung ist, die der User idealerweise **vor dem Training** abruft, ist das ein kritischer Produktfehler. Der wertvollste Output der App (Push/Moderate/Recovery) ist nur erreichbar, wenn die Nutzerin die App oeffnet, den Today-Tab laedt und scrollt.

### Was implementiert sein muesste

```
Minimum Viable Intents:
1. GetTodayRecommendationIntent → Push/Moderate/Recovery + Begruendung
2. GetCycleDayIntent → Zyklustag + Phase
3. LogPeriodFlowIntent → Flow-Intensitaet fuer heute/gestern
4. LogWorkoutQuickIntent → Typ + Dauer + RPE
5. LogDailyStateIntent → Energie + Stimmung
6. AppShortcutsProvider mit Phrasen
```

---

## 4. Apple Intelligence

**Urteil: Sinnvoll — aber nur mit Infrastruktur-Vorbedingungen.**

### Warum ja

CycleFlow hat **genau die Datenbasis**, die Apple Intelligence braucht: strukturierte, persoenliche, zeitlich geordnete Gesundheitsdaten mit Kontext. Foundation Models on-device koennen daraus echten Mehrwert erzeugen, den regelbasierte Logik nicht liefern kann.

### Wo es Sinn macht

**1. Grounded Daily Briefing (Foundation Models → Structured Data)**

Statt statischer Textbausteine in `DailyDecision.Kind`:
- Input: Phase, Zyklustag, PR-Pattern, RPE-Trend, letzte Nacht Schlaf/HRV, Retention-Signal, Konfidenz
- Output: 2-3 Saetze, die **begruenden** warum Push/Moderate/Recovery — nicht als Chat, sondern als kuratierte Erklaerung
- Vorteil: Jeder Tag fuehlt sich anders an statt nach den immer gleichen 3 Textbloecken

Technisch: `FoundationModels` Framework, `@Generable` Structs, On-Device, Privacy-First

```swift
@Generable
struct DailyBriefing {
    let recommendation: String  // "Push", "Moderate", "Recovery"
    let reasoning: String       // 2-3 Saetze, personalisiert
    let keySignal: String       // "Dein RPE lag diese Woche 1.3 Punkte ueber Durchschnitt"
}
```

**2. Natural Language Logging**

"Leichte Blutung, Bauchkraempfe, Energie 2" → strukturierter `CycleEntry`
"45 Minuten Beine, RPE 8, fuehlte sich stark an" → strukturierter `WorkoutEntry`

Das **halbiert die Eingabereibung** und ist der natuerliche Siri-Kanal, wenn App Intents implementiert sind.

**3. Weekly Pattern Synthesis**

"Deine PRs clustern 2-4 Tage vor Ovulation. In der Lutealphase steigt dein subjektiver Aufwand um 1.1 RPE-Punkte. Dein Gewicht schwankt 0.8kg zwischen Follikular und Luteal."

On-device generiert aus echten Daten. Kein halluzinierter Lifestyle-Rat.

**4. Import Explanation Layer**

Nach Clue-/Health-Import: "124 Eintraege uebernommen. 3 Zyklen erkannt. Durchschnittliche Zykluslaenge 30 Tage. Konfidenz: mittel (3 Zyklen sind wenig). Dein Power Window liegt voraussichtlich um Tag 12."

### Was NICHT kommen sollte

- Kein Chat-Bot ("Frag mich alles ueber deinen Zyklus")
- Kein unstrukturierter Wellness-Rat
- Kein Halluzinations-Layer ueber Health-Daten
- Kein AI ohne Quellbezug auf echte Signale

### Reihenfolge

Apple Intelligence macht **erst nach** funktionierenden App Intents und Background Processing Sinn. Ohne echte Daten im Hintergrund halluziniert das Modell ueber veraltete Snapshots.

---

## 5. Widgets & Live Activities

**Urteil: 2.0/10**

### Widget-Status

**Im App-Target** existiert ein sinnvolles Widget-Konzept (`CycleFlow2.0/Views/Widgets/CycleFocusWidget.swift`):
- Phase-Gradient-Background, Zyklustag-Badge, Trainingsfokus
- Liest aus WidgetDataManager (UserDefaults App Group)
- SystemSmall + SystemMedium

**Im Widget-Target** (`CycleFocusWidget/`) existiert:
- Xcode-Template mit `emoji`-Property und "Hello World"
- Placeholder Live Activity mit DynamicIsland-Demo
- Timer-Control-Dummy

Das ist **inkonsistent und unauslieferbar**. Es gibt zwei verschiedene Widget-Implementierungen, von denen die richtige im falschen Target lebt.

### Was fehlt

**Widgets:**
- Lock Screen Widget (AccessoryCircular: Zyklustag, AccessoryRectangular: Phase + Fokus)
- StandBy-Optimierung
- Interaktive Widgets (iOS 17+): "Periode gestartet?"-Toggle direkt im Widget
- Konfigurierbare Widgets (welche Info soll gezeigt werden?)

**Live Activities:**
- Menstruations-Tracking: "Tag 3 von ~5, Recovery empfohlen"
- Power Window: "Power Window aktiv, 2 Tage verbleibend"
- Post-Workout: Phase-Kontext nach HealthKit-Workout-Ende

**Control Center Widget (iOS 18):**
- Quick Toggle: Period-Log
- Glanceable: Zyklustag

---

## 6. Daten-Sinnhaftigkeit

**Urteil: 6.5/10**

### Stark

**Offline-First Architektur**
- SwiftData lokal, CloudKit als Sync-Layer, In-Memory-Fallback
- Kein Server-Backend, alle Berechnungen on-device
- GDPR-kompatibel by Design (kein externer Datenfluss)

**Kontextualisierte Datenspeicherung**
- WorkoutEntry snapshot Phase + CycleDay zum Zeitpunkt des Logs
- BodyMetric snapshot Phase + CycleDay + Bloating-Flag
- Entries mit Quellen-Tracking (manual, clue_import, healthkit_import, seed)

**Import-Pipeline**
- Clue JSON: Flexible Parsing, Symptom-/Mood-Mapping, Flow-Prioritaet, Dedup
- HealthKit: Menstruation + Intermenstrual Bleeding + Cervical Mucus Merge
- Preview vor Import (kein Blindflug)
- Ground Truth Rebuild nach Import

**Prediction Integrity**
- Seed-Records als Bootstrap, aber getrennt von echten Beobachtungen
- Confidence-System das Sample Size, Variabilitaet und Horizont gewichtet
- Outlier-Rejection (21-45 Tage Validierung)

### Schwach

**1. CloudKit-Sync ist unsichtbar**

Kein Sync-Status in der UI. Kein "Letzte Synchronisierung". Kein Fehler-Handling wenn iCloud voll oder deaktiviert ist. Kein Konfliktmodell (SwiftData/CloudKit lost-last-write). Die Nutzerin weiss nie, ob ihre Daten synchronisiert sind.

**2. Kein Datenexport**

Kein CSV, kein JSON, kein PDF-Export. Fuer ein Health-Produkt 2026 ist das ein Problem:
- DSGVO: Recht auf Datenportabilitaet
- Arztbesuch: "Zeig mir deinen Zyklusverlauf"
- App-Wechsel: Lock-in ohne Export ist Trust-Killer

**3. Kein Daten-Loeschung-Flow**

Keine "Alle Daten loeschen"-Funktion. Kein Account-Deletion-Flow. App Store Review Guidelines 5.1.1(v) verlangt das bei Apps mit Account/Cloud-Sync.

**4. Kein diskreter Modus**

Clue bietet diskrete Widgets. CycleFlow zeigt "Menstruation" und "Power Window" auf dem Home Screen. Fuer ein intimes Gesundheitsprodukt ist fehlende Diskretion ein Dealbreaker fuer viele Nutzerinnen.

**5. RecoverySnapshot wird nicht genutzt**

`HealthKitManager.RecoverySnapshot` sammelt Schlaf, RHR, HRV, Temperatur — aber nirgends fliesst das in die Daily Decision ein. Die Daten werden gelesen und angezeigt, aber nicht fuer Entscheidungen verwendet. Das ist verschenktes Potenzial.

---

## 7. Innovations-Check

**Urteil: 7.0/10 fuer den Kern, 3.0/10 fuer die Auslieferung**

### Was es so nicht gibt

**1. Scoring-basierte Trainingsempfehlung aus Zykluskorrelation**

Keine andere App auf dem Markt kombiniert:
- Zyklusphase als Basismodulator
- Power Window Detection
- PR-Clustering-Analyse ueber Phasen
- RPE-Divergenz-Messung (Luteal vs. Rest)
- Retention-Signal-Integration (Gewicht + Bloating + Phase)
- Konfidenz-gewichtete Entscheidungsdaempfung

Das ist ein **echtes Alleinstellungsmerkmal**. Es ist nicht trivial kopierbar, weil es persistente Verlaufsdaten und korrekte Phasen-Snapshots voraussetzt.

**2. Body Weight Contextualization**

`BodyMetricAnalyzer` klassifiziert Gewichtsschwankungen als `likelyLutealRetention`, `possiblePeriodFluctuation` oder `neutral`. Keine andere App sagt explizit "Dein Gewicht ist 0.8kg hoeher, aber das ist wahrscheinlich Wassereinlagerung in der Lutealphase."

Das ist **emotional und medizinisch wertvoll** — es verhindert, dass Gewichtsschwankungen als Versagen interpretiert werden.

**3. Prediction Windows mit Unsicherheitsmodell**

Statt "Deine Periode kommt am 15." sagt CycleFlow "Deine Periode kommt voraussichtlich zwischen dem 13. und 17., Konfidenz mittel." Das ist ehrlicher als die meisten Tracker.

### Warum es trotzdem kein Moat ist

Der differenzierende Teil lebt **ausschliesslich innerhalb der App**. Ein Wettbewerber koennte die Logik von `makeDailyDecision()` in 2 Wochen nachbauen. Was schwer kopierbar waere: ein geschlossener Loop aus automatischem Datensync, Background Processing, Widget-Praesenz, Siri-Zugang und Watch-Companion. Genau das fehlt.

**Innovation ohne Distribution ist ein Prototyp, kein Produkt.**

---

## 8. Harte Code-Befunde

### 1. RecoverySnapshot ist toter Code

```swift
// HealthKitManager.swift:35-41
struct RecoverySnapshot {
    let averageSleepHours: Double?
    let restingHeartRate: Double?
    let heartRateVariability: Double?
    let temperatureDeltaCelsius: Double?
    let isLutealTemperatureConfirmed: Bool
}
```

Wird in Settings angezeigt, fliesst aber **nicht** in `makeDailyDecision()` ein. Die App liest HRV und RHR, ignoriert sie dann fuer die Kernentscheidung. Das ist der offensichtlichste Verbesserungshebel: Wenn HRV im Keller ist, muss auch die Follikelphase zu "Recovery" werden.

### 2. Phase-Snapshots in WorkoutEntry sind nicht rueckwirkend korrigierbar

```swift
// WorkoutLogViewModel.swift
entry.phaseRaw = phase.rawValue
entry.cycleDay = cycleDay
```

Wenn die Nutzerin spaeter eine Periode nachtrackt, aendern sich die Zyklusgrenzen retroaktiv. Aber die Snapshots in bestehenden WorkoutEntries bleiben falsch. Das verfaelscht die PR-Pattern-Analyse und die RPE-Divergenz-Messung.

### 3. Insights sind weitgehend phasenbasiert, nicht persoenlich

`InsightsViewModel.makePerformanceMetrics` und `makeRecommendation` arbeiten primaer auf der aktuellen Phase, nicht auf persoenlichen Mustern. Die Labels sagen "persoenlich", aber die Logik dahinter ist Template.

Der einzige wirklich personalisierte Teil ist `PersonalInsight` — aber auch dort werden die Schwellenwerte hardcoded (RPE-Differenz ≥1.0, PR-Anteil ≥40%, strongFeel ≥3).

### 4. Settings-ViewModel ist architektonisch ueberlastet

`SettingsScreen.swift` hat **16 @State-Properties** und uebergibt sie via Bindings an Subviews. Das ist nicht nur ein Code-Problem — es macht den Settings-Flow fragil und schwer erweiterbar. Ein `@Observable` SettingsViewModel wuerde sowohl Architektur als auch UX vereinfachen.

### 5. Kein Error Recovery bei Prediction Failures

`TodayViewModel.save()`:
```swift
} catch {
    PredictionDebug.event("period.save.failed", ...)
    return  // Silent failure
}
```

Wenn `upsertEntry` fehlschlaegt, sieht die Nutzerin: nichts. Kein Fehler-Feedback, kein Retry, kein UI-State-Change. Das Sheet schliesst sich, die Daten sind weg.

### 6. Notification-Scheduling hat kein Fehler-Handling

`NotificationManager.scheduleCycleNotifications` ruft `center.add(request)` ohne Completion Handler. Wenn das System die Notification ablehnt (Limit erreicht, Permission entzogen), wird das nicht erkannt.

---

## Funktionale Roadmap zur 9/10

Die Roadmap folgt einem klaren Prinzip: **Den bestehenden Kern nach aussen tragen, nicht nach innen erweitern.**

### P0: App Intents produktionsreif machen

**Skills:** `app-intents`

```swift
// Minimum:
struct GetTodayRecommendationIntent: AppIntent {
    // Liest aus shared ModelContainer oder WidgetDataManager
    // Gibt zurueck: Push/Moderate/Recovery + 1-Satz-Begruendung
}

struct LogPeriodIntent: AppIntent {
    @Parameter(title: "Staerke") var flow: FlowIntensityEntity
    // Schreibt direkt in SwiftData via shared Container
}

struct LogWorkoutQuickIntent: AppIntent {
    @Parameter(title: "Typ") var type: WorkoutTypeEntity
    @Parameter(title: "Dauer (Minuten)") var duration: Int
    @Parameter(title: "RPE") var rpe: Int?
}

struct AppShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: GetTodayRecommendationIntent(),
                    phrases: ["Wie soll ich heute trainieren in \(.applicationName)?"])
        AppShortcut(intent: LogPeriodIntent(),
                    phrases: ["Periode loggen in \(.applicationName)"])
    }
}
```

**Effekt:** Die Daily Decision wird ueber Siri, Shortcuts, Action Button und Automationen erreichbar. Der USP der App wird vom App-internen Feature zum Systemwerkzeug.

### P0: Background Health Sync

**Skills:** `healthkit`, `background-processing`

```swift
// In App-Start:
store.enableBackgroundDelivery(for: workoutType, frequency: .immediate)
store.enableBackgroundDelivery(for: bodyMassType, frequency: .hourly)

// HKObserverQuery fuer Workouts:
let query = HKObserverQuery(sampleType: workoutType, predicate: nil) { _, _, error in
    // → Auto-Import neuer Workouts
    // → Recalculate Daily Decision
    // → Update Widget
    // → Reschedule Notifications
}

// BGTaskScheduler fuer Morning Refresh:
BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.cycleflow.morning-refresh") { task in
    // → Refresh Daily Decision
    // → Update Widget Timeline
    // → Check Notification Schedule
}
```

**Effekt:** Die App weiss von Watch-Workouts, Schlaf und Gewicht **bevor** die Nutzerin die App oeffnet. Die Daily Decision ist beim Aufwachen aktuell.

### P1: Widget + Live Activity produktionsreif

**Skills:** `live-activities`, `app-intents`

**Widget-Suite:**
- SystemSmall: Phase-Gradient + Zyklustag + Fokus-Icon
- SystemMedium: Phase + Decision (Push/Moderate/Recovery) + naechstes Event
- AccessoryCircular: Zyklustag-Ring (Lock Screen)
- AccessoryRectangular: Phase + Fokus (Lock Screen)
- Interactive Toggle: "Periode heute?" (iOS 17+)
- StandBy-optimiert

**Live Activities:**
- Menstruations-Tracker: "Tag 3/~5, Recovery empfohlen"
- Power Window Alert: "Power Window, 2 Tage verbleibend"
- ActivityAttributes mit Phase, CycleDay, Decision

**Effekt:** Der Trainingsfokus ist auf Home Screen, Lock Screen, Dynamic Island und StandBy sichtbar — ohne App-Oeffnung.

### P1: RecoverySnapshot in Daily Decision integrieren

**Skills:** `healthkit`

```swift
// In makeDailyDecision():
if let recovery = recoverySnapshot {
    if let hrv = recovery.heartRateVariability, hrv < personalHRVBaseline * 0.75 {
        score -= 2  // Starkes Recovery-Signal unabhaengig von Phase
    }
    if let rhr = recovery.restingHeartRate, rhr > personalRHRBaseline * 1.10 {
        score -= 1  // Erhoehter RHR = Erholungsbedarf
    }
    if let sleep = recovery.averageSleepHours, sleep < 6.0 {
        score -= 1  // Schlafmangel
    }
}
```

**Effekt:** Die Daily Decision wird **physiologisch grounded** statt nur zyklusbasiert. Eine Nutzerin mit schlechtem Schlaf in der Follikelphase bekommt "Moderate" statt "Push". Das ist der Unterschied zwischen Hypothese und Coaching.

### P2: DayDetail als Handlungszentrale

**Skills:** `swiftdata`, `swiftui-patterns`

`DayDetailSheet` → editierbarer Daily Check-in:
- Flow (mit Intensitaet)
- Symptome (Multi-Select)
- Stimmung (Single-Select)
- Energie (Slider)
- Workout-Referenz (Link zu WorkoutEntry des Tages)
- Notizen

Plus: "Quick Log"-Presets ("Leichte Blutung + Kraempfe", "Starkes Training", "Recovery Tag")

**Effekt:** Kein funktionaler Dead End mehr. Jeder Kalender-Tag wird zur vollwertigen Dateneingabe.

### P2: Quick Capture System

**Skills:** `app-intents`, `push-notifications`

- One-Tap Period Start aus Notification heraus
- Widget-Toggle fuer Periode
- Siri "Leichte Blutung heute"
- Post-Workout Notification mit RPE/Feel-Eingabe
- Morning Prompt mit Energy-Quick-Slider

**Effekt:** Mehr Daten, weniger Reibung, bessere Modelle. Die Feedback-Loop wird geschlossen.

### P3: Datenvertrauen als Feature

**Skills:** `ios-security`, `compliance`, `cloudkit-sync`

- JSON/CSV-Export aller Daten
- "Alle Daten loeschen"-Funktion
- iCloud-Sync-Status sichtbar
- Diskreter Modus (Widget zeigt nur generischen Health-Hinweis)
- Datenherkunft pro Insight ("Basierend auf 8 Zyklen, Konfidenz hoch")
- Medizinischer Disclaimer bei Trainingsempfehlungen

**Effekt:** Trust-Layer fuer ein intimes Gesundheitsprodukt. App Store Review-konform.

---

## Priorisierung nach Impact

| Prioritaet | Massnahme | Impact auf Bewertung |
|---|---|---|
| **P0** | App Intents produktionsreif | +1.0 (Automatisierung) |
| **P0** | Background Health Sync | +0.8 (Systemintegration) |
| **P1** | Widget + Live Activity | +0.7 (Externe Surfaces) |
| **P1** | RecoverySnapshot in Decision | +0.5 (Personalisierung) |
| **P2** | DayDetail als Handlungszentrale | +0.3 (Workflow) |
| **P2** | Quick Capture System | +0.4 (Reibung) |
| **P3** | Datenvertrauen-Features | +0.3 (Trust) |
| **P3** | Apple Intelligence (grounded) | +0.3 (Personalisierung) |

**Summe bei vollstaendiger Umsetzung: 5.5 + 4.3 = 9.8/10**

---

## Fazit

CycleFlow hat die **beste algorithmische Basis** aller Zyklustracker auf dem Markt. Die Daily Decision Engine ist kein Marketing — sie ist echte, datengetriebene Trainingssteuerung. Der Body Weight Contextualizer loest ein reales emotionales Problem. Die Prediction Windows sind ehrlicher als die Konkurrenz.

**Das Problem ist nicht der Kern. Das Problem ist, dass der Kern eingesperrt ist.**

Die App funktioniert nur, wenn die Nutzerin sie aktiv oeffnet, manuell Daten eingibt, manuell Health-Imports anstosst und manuell durch Sektionen scrollt. 2026 ist das zu viel Reibung fuer zu wenig Systempraesenz.

Die 9/10 erfordert keine neuen Features. Sie erfordert, dass die vorhandene Intelligenz **ueber Siri, Widgets, Background Sync, Notifications und Quick Capture in den Alltag fliesst** — statt in einem Tab darauf zu warten, angeklickt zu werden.

Der Algorithmus ist bereit. Die Infrastruktur nicht.
