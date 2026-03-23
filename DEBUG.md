# CycleFlow 2.0 — Debug-Analyse: Prediction & Period Display Bugs

**Datum:** 2026-03-20
**Branch:** `restore-pre-premium-base`
**Status:** 2 kritische Bugs identifiziert, Root Causes gefunden

---

## Bug 1: Periodenvorhersage weicht von Clue ab (und wird mit jedem Monat schlechter)

### Symptom

| Monat | Clue (98% Genauigkeit) | CycleFlow |
|-------|----------------------|-----------|
| April | 14–19 | 13–18 |
| Mai | 16–21 | 14–19 |
| Juni | 17–22 | 14–19 |

- April: 1 Tag Abweichung (akzeptabel)
- Mai: **2 Tage** Abweichung
- Juni: **3 Tage** Abweichung — wird immer schlimmer

Clue sieht offenbar einen stabilen Trend: ~32 Tage Zykluslänge.
CycleFlow konvergiert auf ~31 Tage und bleibt dort stehen.

### Root Cause 1: Zu aggressive Mean Reversion (`futureCycleMeanReversion = 0.45`)

**Datei:** `CycleCalculator.swift:10, 566–579`

```swift
private let futureCycleMeanReversion = 0.45

private func predictedCycleLength(for cycleIndex: Int, model: PredictionModel) -> Int {
    guard cycleIndex > 0 else { return model.currentCycleLength }
    let deviation = Double(model.currentCycleLength - model.baseCycleLength)
    let revertedLength = Double(model.baseCycleLength)
        + deviation * pow(futureCycleMeanReversion, Double(cycleIndex))
    return clampedCycleLength(Int(round(revertedLength)))
}
```

**Rechenbeispiel** (baseCycleLength=30, currentCycleLength=32):
- Zyklus 0: 32 Tage
- Zyklus 1: 30 + 2×0.45 = **30.9 ≈ 31** Tage
- Zyklus 2: 30 + 2×0.2025 = **30.4 ≈ 30** Tage
- Zyklus 3: 30 + 2×0.091 = **30.2 ≈ 30** Tage

**Problem:** Nach nur 1 Zyklus geht die Vorhersage schon Richtung Durchschnitt. Bei konstantem 32-Tage-Zyklus sagt CycleFlow trotzdem 30-31 vorher. Clue hingegen folgt dem realen Trend.

### Root Cause 2: `adaptiveCycleLengthValue` verwischt den Trend

**Datei:** `CycleCalculator.swift:698–715`

```swift
private func adaptiveCycleLengthValue(from records: [CycleRecord]) -> Int? {
    let recent = Array(validLengths.suffix(recentCycleLimit)) // letzte 6 Zyklen
    let weightedMean = weightedAverageDouble(of: recent)
    let recentMedian = median(of: Array(recent.suffix(5))) ?? weightedMean
    let blendedLength = (weightedMean * 0.75) + (recentMedian * 0.25)
    return clampedCycleLength(Int(round(blendedLength)))
}
```

Die gewichtete Durchschnittsberechnung (`weightedAverageDouble`) gibt zwar neueren Zyklen mehr Gewicht, aber mit 6 Jahren Daten seit 2020 und nur 6 Zyklen im Fenster ist das Fenster zu klein, um einen natürlichen Trend zu erkennen, und zu groß, um Rauschen zu ignorieren.

**Kernproblem:** Wenn dein Zyklus sich über Jahre von ~28 auf ~32 Tage verlängert hat, zieht der gewichtete Durchschnitt der letzten 6 Zyklen den Wert auf ~30-31. Clue hingegen scheint die letzten 3-4 Zyklen stärker zu gewichten.

### Root Cause 3: `currentCycleLengthPrediction` ist zu konservativ

**Datei:** `CycleCalculator.swift:550–564`

```swift
private func currentCycleLengthPrediction(...) -> Int {
    let responsiveness = max(0.25, min(0.60, 0.60 - max(0, variability - 1.0) * 0.08))
    let adjustedLength = Double(baseCycleLength)
        + (Double(mostRecentObservedLength) - Double(baseCycleLength)) * responsiveness
    return clampedCycleLength(Int(round(adjustedLength)))
}
```

**Problem:** Selbst für Zyklus 0 (der aktuelle!) wird der letzte beobachtete Wert nur zu 25-60% berücksichtigt. Wenn der letzte Zyklus 32 Tage war und der Durchschnitt 30:
- adjustedLength = 30 + (32-30) × 0.5 = **31** (nicht 32!)

### Empfohlene Fixes

1. **`futureCycleMeanReversion` auf 0.80-0.85 erhöhen** — Zukünftige Zyklen sollten langsamer zum Mittelwert konvergieren
2. **`currentCycleLengthPrediction` responsiveness auf 0.70-0.85 erhöhen** bei hoher Confidence — wenn die letzten Zyklen konsistent sind, sollte der aktuelle Wert stärker gewichtet werden
3. **Trend-Erkennung einbauen**: Wenn die letzten 3+ Zyklen einen monotonen Trend zeigen (alle steigend oder fallend), den Trend in die Vorhersage einbeziehen statt zum Mittelwert zu revertieren
4. **Alternative:** Den `recentCycleLimit` auf 3-4 reduzieren, um stärker auf aktuelle Daten zu reagieren

---

## Bug 2: Manuelle Periodeneingabe → 1-2 Monate werden als Periode angezeigt

### Symptom

Wenn eine Periode manuell eingetragen wird (über DayDetailSheet oder PeriodLogSheet), werden plötzlich 1-2 Monate im Kalender als Menstruation (rot) angezeigt.

### Root Cause: `samePeriodGapLimit = 6` + inkonsistente Gap-Limits zwischen Import und manueller Eingabe

**Datei:** `PeriodTrackingReconciler.swift:6, 108, 336-358`

#### Das Problem in 3 Schritten:

**Schritt 1: Clue-Import verwendet `periodGapLimit: 2`**

```swift
// ClueDataImporter.swift:197
_ = PeriodTrackingReconciler().rebuildPredictionGroundTruth(
    settings: settings,
    modelContext: modelContext,
    periodGapLimit: 2  // ← korrekt, konservativ
)
```

**Schritt 2: Manuelle Eingabe verwendet `periodGapLimit: 6` (Default)**

```swift
// TodayViewModel.swift:264
let isNewCycle = periodTrackingReconciler.rebuildPredictionGroundTruth(
    settings: settings,
    modelContext: modelContext,
    triggeringDate: entry.date
    // ← KEIN periodGapLimit! → Default = samePeriodGapLimit = 6
)

// DayDetailSheet.swift:225
let isNewCycle = periodTrackingReconciler.rebuildPredictionGroundTruth(
    settings: settings,
    modelContext: modelContext,
    triggeringDate: entryNeedingSync?.countsAsPeriodFlow == true ? targetDate : nil
    // ← KEIN periodGapLimit! → Default = samePeriodGapLimit = 6
)
```

**Schritt 3: `periodRuns()` kettet Einträge zusammen**

```swift
// PeriodTrackingReconciler.swift:336-358
private func periodRuns(from periodFlowDates: [Date], gapLimit: Int) -> [PeriodRun] {
    for date in periodFlowDates.dropFirst() {
        let gap = dayGap(from: currentEnd, to: date)
        if gap <= gapLimit {  // ← gap ≤ 6: selber Period-Run!
            currentEnd = date
        } else {
            runs.append(...)
        }
    }
}
```

#### Konkretes Szenario:

Clue-Import hat Einträge mit Flow auf diesen Tagen (Beispiel):
```
Periode A: 1. März – 5. März  (5 Tage Flow)
Intermenstruelles Bluten: 10. März  (1 Tag Flow — kommt bei Sportlerinnen vor)
Leichte Blutung: 15. März  (1 Tag Flow)
Periode B: 20. März – 25. März  (6 Tage Flow)
```

**Mit `periodGapLimit: 2` (Clue-Import):**
- Run 1: 1.–5. März ✅
- Run 2: 10. März (eigenständig)
- Run 3: 15. März (eigenständig)
- Run 4: 20.–25. März ✅

**Mit `periodGapLimit: 6` (manueller Eintrag):**
- Run 1: 1. März – 25. März (ALLES wird verkettet!) ❌
  - 5. → 10. März = 5 Tage Gap (≤ 6 → verketten)
  - 10. → 15. März = 5 Tage Gap (≤ 6 → verketten)
  - 15. → 20. März = 5 Tage Gap (≤ 6 → verketten)
  - Ergebnis: **25 Tage "Periode"!**

#### Warum das den Kalender zerstört:

1. `rebuildPredictionGroundTruth` **löscht alle nicht-Seed Records** (Zeile 133)
2. Baut neue Records mit den verketteten Runs auf
3. Setzt `lastPeriodStartDate` auf den Start des letzten (riesigen) Runs
4. Die `periodDuration` wird auf max 14 geclampt, aber die Phase-Berechnung zeigt 14 Tage Menstruation
5. Der `effectivePeriodDuration` Durchschnitt wird durch die falschen Records nach oben gezogen
6. Der Kalender zeigt `day.phase.secondaryColor` → rot für alle Tage die als Menstruation berechnet werden

#### Zusätzlicher Verstärker: `countsAsPeriodFlow` schließt nur `.spotting` aus

```swift
// CycleEntry.swift:53-59
var countsAsPeriodFlow: Bool {
    guard let flow else { return false }
    return flow != .spotting
}
```

**Jede** Flow-Intensität außer `.spotting` zählt als Periodenfluss — auch `.light`. Wenn Clue-Daten leichte Blutungen mitten im Zyklus haben, werden sie als Period-Flow gezählt und können die Verkettung auslösen.

### Empfohlene Fixes

1. **`samePeriodGapLimit` von 6 auf 2 reduzieren** — 6 Tage Gap in einer einzelnen Periode ist medizinisch extrem ungewöhnlich
2. **Konsistenten `periodGapLimit` verwenden**: Manuelle Eingabe sollte denselben Wert wie Import verwenden (2)
3. **`periodGapLimit: 2` explizit übergeben** in `TodayViewModel.save()` und `DayDetailSheet.togglePeriod()`
4. **Maximum-Dauer pro Run einführen**: z.B. `maxRunDuration = 14` — kein einzelner Period-Run darf länger als 14 Tage sein
5. **Erwägen:** `.light` Flow ebenfalls als nicht-verkettbar behandeln, um intermenstruelle leichte Blutungen nicht als Periode zu werten

---

## Zusammenfassung der Code-Änderungen

### Minimal-Fix (empfohlen als erstes):

| Datei | Änderung |
|-------|---------|
| `PeriodTrackingReconciler.swift:6` | `samePeriodGapLimit = 6` → `samePeriodGapLimit = 2` |
| `CycleCalculator.swift:10` | `futureCycleMeanReversion = 0.45` → `futureCycleMeanReversion = 0.82` |
| `CycleCalculator.swift:559` | Responsiveness: `max(0.25, min(0.60, ...))` → `max(0.50, min(0.85, ...))` |

### Robusterer Fix (empfohlen als Folge):

1. `periodRuns()` mit maxRunDuration-Schutz erweitern
2. Trend-Erkennung in `predictedCycleLength` einbauen
3. `recentCycleLimit` auf 4 reduzieren
4. Explizit `periodGapLimit: 2` in allen manuellen Save-Pfaden übergeben

---

## Betroffene Dateien

- `CycleFlow2.0/Services/CycleCalculator.swift` — Prediction Engine
- `CycleFlow2.0/Services/PeriodTrackingReconciler.swift` — Period Run Grouping
- `CycleFlow2.0/ViewModels/TodayViewModel.swift` — Period Save Handler
- `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift` — Calendar Period Toggle
- `CycleFlow2.0/Models/CycleEntry.swift` — `countsAsPeriodFlow` Definition
