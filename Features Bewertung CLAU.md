# Feature-Strategie: CycleFlow 2.0

**Perspektive:** Product Strategist (Claude Opus 4.6)
**Datum:** 20. Maerz 2026
**Ziel:** CycleFlow als einzigen ernsthaften Perioden-Tracker fuer zyklusbasiertes Training positionieren
**Referenz:** Design-Audit (5.8/10), Funktions-Audit (5.5/10), UX-Audit (5.2/10)

---

## 0. Kritischer Sofort-Fix: Fake-Prozentwerte entfernen

**Problem:** Die MetricRings in `DayDetailSheet.swift` und die Phase-Scores in `CyclePhase+Visuals.swift` zeigen Werte wie "Energie 20%", "Kraft 25%" (Menstruation) oder "Energie 100%" (Ovulation). Diese Zahlen sind **statisch pro Phase hardcoded** — es gibt keinen Sensor, keine Messung, keine persoenliche Berechnung dahinter.

**Warum das sofort raus muss:**

1. **Wissenschaftlich nicht belegbar.** Kein Paper sagt "in der Menstruation hat eine Frau exakt 20% Energie." Hormonelle Auswirkungen auf Leistung sind individuell und schwanken stark.
2. **Irrefuehrend.** Eine Prozentzahl suggeriert eine praezise Messung. Die Nutzerin denkt, die App hat etwas gemessen. Hat sie nicht.
3. **Vertrauenszerstoerend.** Sobald eine Nutzerin fragt "Woher weiss die App, dass ich 77% Kraft habe?" — und keine Antwort bekommt — ist das Vertrauen in ALLE Empfehlungen der App beschaedigt. Auch in die guten (Daily Decision Engine).
4. **Rechtliches Risiko.** Unbelegte Gesundheitsdaten als Fakten darzustellen kann bei App Store Review und in regulatorischen Kontexten (besonders EU Health Claims) problematisch werden.

**Betroffene Stellen:**
- `DayDetailSheet.swift:46-60` — MetricRings mit `energyScore` / `strengthScore`
- `CyclePhase+Visuals.swift` — statische `energyScore` und `strengthScore` pro Phase
- `InsightsScreen.swift` — Performance Metrics (Strength/Endurance/Recovery als 0-100%)
- `TodayHeroView.swift:103` — `CGFloat(cycleDay) / 28.0` (hardcoded Zykuslaenge)

**Loesung:**

| Statt | Besser |
|---|---|
| "Energie: 20%" | "Energie typischerweise niedriger" |
| "Kraft: 25%" | "Kraftpotenzial reduziert" |
| "Energie: 100%" | "Energie auf Hoechststand" |
| Kreisdiagramm mit Prozentwert | Qualitativer Indikator (niedrig/mittel/hoch) mit Farbverlauf |

**Alternativ (spaeter, wenn Daten da sind):** Persoenliche Werte zeigen, ABER nur wenn sie auf echten Nutzerdaten basieren (z.B. "Dein durchschnittliches RPE in der Menstruation: 7.2 vs. Follikelphase: 5.8"). Das waere wissenschaftlich ehrlich und persoenlich relevant.

---

## Die Marktluecke ist real

Kein einziger Perioden-Tracker auf dem Markt uebersetzt Zyklusphasen in konkrete Trainingssteuerung. Flo, Clue, Natural Cycles, Stardust — alle tracken den Zyklus. Keine sagt dir: "Heute ist Push-Tag, deine PRs clustern sich in diesem Fenster, nutze das."

CycleFlow hat diesen Kern bereits. Die Daily Decision Engine ist das staerkste Feature der App. Das Problem: Der Kern ist umgeben von Features, die entweder halbfertig, versteckt oder nicht vorhanden sind. Die App muss nicht alles koennen — sie muss **das Eine besser koennen als alle anderen** und den Rest weglassen oder intelligent dazubauen.

---

## 1. Navigation: Settings-Tab eliminieren — JA, aber richtig

### Empfehlung: Settings raus, Profil-Avatar rein, KEIN neuer Tab

**Warum Settings weg muss:**
- Settings ist der am wenigsten besuchte Tab in jeder App. Er frisst Premium-Screenspace in der Tab Bar fuer etwas, das 1x pro Monat benutzt wird.
- Aus dem UX-Audit: "Mix aus Custom Cards und nativer List" — der Tab hat kein konsistentes Design und fuehlt sich wie eine andere App an.
- 4 Tabs sind fuer eine fokussierte App zu viel, wenn einer davon Verwaltung ist.

**Wie:**
- **Profil-Avatar/Initialen oben rechts im Today-Tab** (nicht Insights). Today ist der Haupt-Tab, dort erwartet man den Zugang zum eigenen Profil. Instagram, Flo, Apple Fitness+ — alle machen das so.
- Tap auf Avatar oeffnet ein NavigationLink oder Sheet mit dem bisherigen Settings-Inhalt.
- Bonus: Der Avatar kann den aktuellen Phasen-Farbring bekommen — subtiles Branding, null Aufwand.

**Warum KEIN neuer vierter Tab:**

Drei Tabs sind perfekt fuer diese App:

| Tab | Funktion | Warum |
|---|---|---|
| **Today** | Tagessteuerung + Quick Actions | Der taegliche Touchpoint. "Was soll ich heute tun?" |
| **Kalender** | Zeitnavigation + Logging | "Was war / was kommt?" |
| **Insights** | Muster + Wissen + Coaching | "Was bedeuten meine Daten?" |

Ein vierter Tab wuerde die App ueberladen. Du hast keine Feature-Masse, die einen vierten Tab rechtfertigt. Stattdessen: **die drei bestehenden Tabs vertiefen.**

> Ausnahme: Wenn du spaeter ein Social/Community-Feature baust (Trainingspartnerinnen, Coach-Chat), DANN waere ein vierter "Connect"-Tab gerechtfertigt. Aber nicht jetzt.

---

## 2. Phase-spezifische Ernaehrungstipps — DAS fehlende Killer-Feature

### Warum das ein Game-Changer ist

Jede Frau, die nach ihrem Zyklus trainiert, stellt sich die gleiche Frage: **"Und was soll ich essen?"** Kein Perioden-Tracker beantwortet das. Keine Fitness-App korreliert Ernaehrung mit Zyklusphasen. Die Luecke ist riesig.

Du musst keine Ernaehrungs-App bauen. Du musst **3-5 kontextuelle Tipps pro Phase** liefern, die wissenschaftlich fundiert und sofort umsetzbar sind.

### Konkrete Implementierung: Phase Nutrition Cards

**Menstruation (Tag 1-5):**
```
Fokus: Eisenverlust ausgleichen, Entzuendungen reduzieren

- Eisen: Rotes Fleisch, Linsen, Spinat, Kuerbiskerne
  → "Dein Koerper verliert waehrend der Periode Eisen.
     Kombiniere eisenreiche Lebensmittel mit Vitamin C
     (z.B. Paprika, Zitrone) fuer bessere Aufnahme."

- Magnesium: Dunkle Schokolade, Bananen, Nuesse
  → "Magnesium hilft gegen Kraempfe. 1-2 Stuecke dunkle
     Schokolade (70%+) sind kein Cheat — sie sind Medizin."

- Omega-3: Lachs, Walnuesse, Leinsamen
  → "Omega-3-Fettsaeuren reduzieren Prostaglandine —
     die Hormone, die Kraempfe verursachen."

- Warme Mahlzeiten bevorzugen
  → "Dein Koerper arbeitet hart. Warme Suppen und Eintöpfe
     sind leichter verdaulich und wohltuend."

- Hydrierung erhoehen
  → "Menstruation erhoeht den Fluessigkeitsbedarf.
     Ziel: 2.5-3L, gerne als Kraeutertee."
```

**Follikelphase (Tag 6-12):**
```
Fokus: Energieaufbau unterstuetzen, Muskelsynthese maximieren

- Protein erhoehen: Eier, Haehnchen, Quark, Tofu
  → "Oestrogen steigt — dein Koerper baut jetzt am
     effizientesten Muskeln auf. Ziel: 1.6-2g/kg Protein."

- Komplexe Kohlenhydrate: Haferflocken, Suesskartoffeln, Reis
  → "Du hast mehr Energie als in jeder anderen Phase.
     Komplexe Carbs fuellen die Glykogenspeicher
     fuer intensive Workouts."

- Fermentierte Lebensmittel: Joghurt, Kimchi, Sauerkraut
  → "Oestrogen beeinflusst die Darmflora. Probiotika
     unterstuetzen die Verdauung in dieser Phase."

- Kreatin-Fenster
  → "Falls du supplementierst: Die Follikelphase ist
     die effektivste Phase fuer Kreatin-Aufnahme."
```

**Ovulation (Tag 13-16):**
```
Fokus: Peak Performance naehren, Entzuendungsschutz

- Antioxidantien: Beeren, gruener Tee, Kurkuma
  → "Intensives Training + Ovulation = mehr oxidativer
     Stress. Antioxidantien schuetzen die Zellen."

- Leichte, energiereiche Mahlzeiten
  → "Dein Appetit ist in dieser Phase oft geringer.
     Nutze das: kleinere, naehrstoffdichte Mahlzeiten
     statt grosser Portionen."

- Zink: Kuerbiskerne, Austern, Rindfleisch
  → "Zink unterstuetzt den Eisprung und die
     Zellregeneration nach harten Workouts."

- Ballaststoffe erhoehen
  → "Oestrogen ist auf dem Hoechststand. Ballaststoffe
     helfen, ueberschuessiges Oestrogen auszuscheiden."
```

**Lutealphase (Tag 17-28):**
```
Fokus: Progesteron-Support, Heisshunger managen, Recovery

- Komplexe Carbs ERHOEHEN (nicht reduzieren!)
  → "Progesteron erhoeht den Grundumsatz um 100-300 kcal.
     Der Heisshunger ist REAL und biologisch. Iss mehr,
     nicht weniger — aber klug."

- Magnesiumreiche Lebensmittel
  → "Magnesium sinkt in der Lutealphase. Nachfuellen:
     Nuesse, Samen, Blattgemuese, dunkle Schokolade."

- B6-Quellen: Bananen, Kartoffeln, Haehnchen
  → "Vitamin B6 unterstuetzt den Progesteronstoffwechsel
     und kann PMS-Symptome reduzieren."

- Salziges bewusst waehlen
  → "Wassereinlagerungen? Weniger Salz hilft NICHT.
     Stattdessen: Kaliumreich essen (Avocado, Banane)
     und Wasser trinken — das klingt paradox, funktioniert."

- Koffein reduzieren
  → "Koffein verstaerkt Brustspannen und Angstgefuehle
     in der Lutealphase. Wechsle auf halben Koffein
     oder Matcha."
```

### Wo das in der App lebt

**Option A (empfohlen): Neue Sektion im Today-Tab**

Unter der Decision Card: "Deine Phase-Ernaehrung" — 1-2 Tipps pro Tag, rotierend, nicht alle auf einmal. Tap zeigt die vollstaendige Phase-Ernaehrungskarte.

**Option B: Im Insights-Tab**

Eigene Sektion "Ernaehrung & Phase" mit der vollstaendigen Karte der aktuellen Phase.

**Option C: In der DayDetailSheet**

Wenn die Nutzerin einen Tag im Kalender tappt, sieht sie neben Phase-Info auch den Ernaehrungstipp. Das wuerde das "Dead End"-Problem des DayDetailSheets (aus dem UX-Audit) loesen.

**Beste Loesung: A + C kombiniert.** Today zeigt den Tages-Tipp, DayDetailSheet zeigt den Phase-Kontext.

---

## 3. Features die FEHLEN um die Konkurrenz abzuhaengen

### Tier 1: MUSS rein (ohne diese Features ist die App unvollstaendig)

#### 3.1 Quick-Log Periode (1-Tap)

**Was:** Statt PeriodLogSheet mit 5 Feldern: Ein einzelner "Periode heute"-Button auf dem Today-Tab.
**Warum:** Flo hat 1-Tap. Clue hat 1-Tap. CycleFlow erzwingt ein Full Sheet fuer die haeufigste Aktion der App. Das UX-Audit hat das als kritischen Friction-Point identifiziert.
**Differenzierung:** Der 1-Tap loggt automatisch `.medium` Flow. Optional expandiert er zum Full Sheet fuer Details.

#### 3.2 Workout-Vorschlaege statt nur Push/Moderate/Recovery

**Was:** Die Decision Card sagt "Push" — aber was genau? Konkrete Workout-Empfehlungen pro Phase.
**Warum:** "Push" ist eine Intensitaetsstufe, kein Trainingsplan. Die Nutzerin steht im Gym und fragt: "Push — aber was?" Keine andere Perioden-App liefert phasenspezifische Workout-Empfehlungen.

```
Push-Day (Ovulation):
- Compound Lifts priorisieren (Squat, Deadlift, Bench)
- Volume: 4-5 Saetze, 3-6 Reps, heavy
- PR-Versuch heute? Deine Daten sagen: Ja.
  (62% deiner PRs fallen in dieses Fenster)

Moderate-Day (Follicular):
- Hypertrophie-Fokus: 3-4 Saetze, 8-12 Reps
- Supersets erlaubt — Energie ist da
- Neue Uebungen ausprobieren? Jetzt ist der beste Zeitpunkt.

Recovery-Day (Menstruation/Late Luteal):
- Mobility: 20min Yoga / Stretching
- Leichtes Cardio: 30min Walk / leichtes Radfahren
- Wenn du trainierst: RPE max 6, keine PRs jagen
```

**Differenzierung:** Das macht CycleFlow zum einzigen Perioden-Tracker, der dir einen **konkreten Trainingsplan** gibt, nicht nur ein Label.

#### 3.3 Ernaehrungstipps (siehe Sektion 2 oben)

**Differenzierung:** Kein Perioden-Tracker macht das. Kein Fitness-Tracker korreliert Ernaehrung mit Zyklus. Du bist allein in dieser Nische.

#### 3.4 Funktionierendes Widget + Lock Screen

**Was:** Das Widget-Target existiert, ist aber leer. Minimum: Phase + Tagesempfehlung (Push/Moderate/Recovery) + naechste Periode.
**Warum:** Aus dem Funktions-Audit: "Die App verlangt, dass man sie oeffnet, um Wert zu erhalten." Ein Widget aendert das fundamental. Die Nutzerin sieht morgens auf dem Lock Screen: "Tag 14 — Push-Day. Power Window aktiv."
**Differenzierung:** Kein Perioden-Tracker zeigt Trainingsempfehlungen im Widget.

#### 3.5 Datenexport

**Was:** CSV/PDF-Export der eigenen Daten.
**Warum:** App Store Review Guideline 5.1.1(v): "Apps sollten einen Mechanismus bieten, mit dem Nutzer ihre Daten exportieren koennen." Ausserdem: DSGVO Art. 20 (Recht auf Datenuebertragbarkeit). Ohne Export riskierst du App Store Rejection und rechtliche Probleme.

---

### Tier 2: SOLLTE rein (hebt dich deutlich von der Konkurrenz ab)

#### 3.6 Zyklusbasierte Trainingsperiodisierung (Mesozyklus-Planer)

**Was:** Ein 4-Wochen-Trainingsplan, der automatisch an den Zyklus angepasst wird.

```
Woche 1 (Menstruation):  Deload / Active Recovery / Mobility
Woche 2 (Follikel):      Ramp-Up / Hypertrophie / Volume
Woche 3 (Ovulation):     Peak / Max Strength / PR-Woche
Woche 4 (Luteal):        Maintenance / Moderate Intensity / Taper
```

**Warum:** Frauen, die ihren Zyklus ernst nehmen, planen ihr Training in Bloecken. CycleFlow reagiert bisher nur taeglich. Eine Wochen-/Monatsansicht, die zeigt "Diese Woche: Volume Phase" waere einzigartig.
**Differenzierung:** Kein Tracker weltweit bietet automatische Mesozyklus-Periodisierung basierend auf dem individuellen Zyklus.

#### 3.7 Sleep + HRV Integration (HealthKit-Daten die schon da sind)

**Was:** Schlafqualitaet und HRV aus HealthKit lesen und in die Daily Decision einbeziehen.
**Warum:** Die HealthKit-Typen sind bereits im Code definiert (`HKQuantityTypeIdentifier.heartRateVariabilitySDNN`, `.restingHeartRate`). Sie werden nur nicht gelesen. Schlechter Schlaf + Lutealphase = staerkeres Recovery-Signal. Guter Schlaf + Ovulation = staerkeres Push-Signal.
**Differenzierung:** Die Kombination Zyklus + Schlaf + HRV + Training gibt es nirgendwo. Das waere die intelligenteste Trainingssteuerung auf dem Markt.

#### 3.8 Symptom-Tracking mit Phase-Korrelation

**Was:** Nicht nur Symptome loggen, sondern zeigen: "Deine Kopfschmerzen treten in 80% der Faelle in Tag 24-26 auf."
**Warum:** Die App loggt Symptome, tut aber nichts damit. Aus dem Funktions-Audit: "Daten werden gesammelt, aber nicht korreliert." Frauen wollen wissen, ob ihre Symptome vorhersagbar sind.
**Differenzierung:** Clue macht das teilweise. Aber Clue korreliert nicht mit Training. CycleFlow koennte zeigen: "Wenn du in der Lutealphase Kopfschmerzen hast, hattest du 70% haeufiger ein High-Intensity-Workout am Vortag." Das ist Insight, die niemand liefert.

#### 3.9 Actionable Notifications mit Deep Links

**Was:** Nicht nur "Deine Periode kommt in 2 Tagen" sondern:
- Morgens: "Tag 14 — Push-Day. Kraft ist auf dem Hoechststand. Workout planen?"
- Abends: "Wie war dein Workout? Quick-Log in 3 Sekunden."
- Lutealphase: "Heisshunger? Normal. Hier ist warum + was hilft."
- Power Window: "Naechste 3 Tage: Dein Power Window. PRs sind wahrscheinlicher."

**Warum:** Die NotificationManager-Skeleton existiert (3 Basic-Typen). Aber ohne actionable Notifications ist die App unsichtbar ausserhalb der App. Flo und Natural Cycles leben davon.

#### 3.10 Confidence/Trust Layer

**Was:** Transparent zeigen, woher die Empfehlungen kommen.
- "Basierend auf 6 Zyklen Daten (Konfidenz: 82%)"
- "Diese Empfehlung ist personalisiert — deine PRs clustern in diesem Fenster"
- "Generische Empfehlung — wir brauchen noch 2 Zyklen fuer Personalisierung"

**Warum:** Frauen vertrauen Gesundheits-Apps weniger als Maenner (Studien zeigen das). Transparenz ist ein Trust-Builder. Natural Cycles hat das mit FDA-Clearing geloest. CycleFlow kann es mit radikaler Datentransparenz loesen.

---

### Tier 3: NICE-TO-HAVE (Premium-Differenzierung fuer spaeter)

#### 3.11 Coach-Modus / Trainingspartnerinnen

Anonymisiertes Teilen des aktuellen Phase-Status mit einer Trainingspartnerin: "Lisa ist auch in der Follikelphase — gemeinsam Heavy Squats?"

#### 3.12 Zyklus-Report (monatlich/quartalsweise)

Auto-generierter PDF-Report: "Dein Zyklus im Maerz: 29 Tage, 4 Workouts in der Power Window, 2 PRs, Symptommuster: Kraempfe Tag 1-2, Energiehoch Tag 12-15."

#### 3.13 Apple Watch Complication

Phase-Farbe + Tagesempfehlung auf dem Zifferblatt. Ideal fuer den Gym-Kontext.

#### 3.14 Wearable-Daten (Oura, Whoop, Garmin)

HRV, Temperatur, Schlaf von Drittanbieter-Wearables importieren. Erweitert die Zielgruppe massiv.

#### 3.15 KI-Coach (Apple Intelligence / Foundation Models)

On-Device LLM das Fragen beantwortet: "Warum fuehle ich mich heute so schlapp?" → "Du bist an Tag 25. Progesteron sinkt, das reduziert Serotonin. Normal. Empfehlung: leichtes Cardio + Magnesium."

---

## 4. Priorisierte Feature-Roadmap

### Phase 1: Foundation (vor App Store Launch)

| # | Feature | Aufwand | Impact | Warum jetzt |
|---|---------|---------|--------|-------------|
| 1 | Settings-Tab → Profil-Avatar im Today-Tab | Klein | Mittel | Befreit Tab-Bar-Platz, modernisiert Navigation |
| 2 | Quick-Log Periode (1-Tap) | Klein | Hoch | Eliminiert groessten Friction-Point |
| 3 | Ernaehrungstipps pro Phase | Mittel | Sehr hoch | USP-Feature, null Konkurrenz, kein Backend noetig |
| 4 | Widget (Phase + Empfehlung) | Mittel | Hoch | App-Praesenz ausserhalb der App |
| 5 | Datenexport (CSV) | Klein | Pflicht | App Store / DSGVO Compliance |

### Phase 2: Differenzierung (Monat 1-2 nach Launch)

| # | Feature | Aufwand | Impact | Warum |
|---|---------|---------|--------|-------|
| 6 | Workout-Vorschlaege pro Phase | Mittel | Sehr hoch | Macht "Push/Moderate/Recovery" actionable |
| 7 | Sleep + HRV in Daily Decision | Mittel | Hoch | Daten sind da, muessen nur gelesen werden |
| 8 | Symptom-Phase-Korrelation | Mittel | Hoch | Macht geloggte Daten wertvoll |
| 9 | Actionable Notifications | Mittel | Hoch | App-Engagement ausserhalb der App |
| 10 | Confidence/Trust Layer | Klein | Mittel | Differenziert von "Black Box"-Konkurrenz |

### Phase 3: Premium (Monat 3-6)

| # | Feature | Aufwand | Impact | Warum |
|---|---------|---------|--------|-------|
| 11 | Mesozyklus-Periodisierung | Gross | Sehr hoch | Einzigartiges Feature weltweit |
| 12 | Monatlicher Zyklus-Report | Mittel | Mittel | Premium-Content, Share-faehig |
| 13 | Apple Watch Complication | Gross | Mittel | Gym-Kontext-Praesenz |
| 14 | Wearable-Integration | Gross | Hoch | Zielgruppen-Erweiterung |

---

## 5. Zusammenfassung: Was CycleFlow zur Nummer 1 macht

CycleFlow hat bereits den **intelligentesten Algorithmus** aller Perioden-Tracker. Die Daily Decision Engine ist kein Gimmick. Aber Algorithmen gewinnen keine Nutzerinnen — **erlebbare Features** tun das.

Die drei Features, die CycleFlow sofort von der Konkurrenz abheben:

### 1. Ernaehrung × Zyklus (niemand macht das)
→ "Hey, deine Periode hat heute angefangen. Dein Koerper verliert Eisen. Hier sind 3 Lebensmittel die helfen: Linsen, Kuerbiskerne, Spinat. Kombiniere sie mit Vitamin C fuer bessere Aufnahme."

### 2. Konkrete Workout-Empfehlungen × Phase (niemand macht das)
→ Nicht "Push", sondern "Compound Lifts, 4x5 heavy, PR-Versuch empfohlen — 62% deiner PRs fallen in dieses Fenster."

### 3. Mesozyklus-Periodisierung (niemand macht das)
→ Automatische 4-Wochen-Trainingsstruktur, synchronisiert mit dem individuellen Zyklus.

**Das Versprechen, das keine andere App machen kann:**

> "CycleFlow sagt dir nicht nur, wo du in deinem Zyklus bist.
> Es sagt dir, was du heute trainieren sollst, was du essen sollst,
> und warum dein Koerper sich so anfuehlt wie er sich anfuehlt."

Flo kann das nicht. Clue kann das nicht. Natural Cycles kann das nicht. Weil sie Perioden-Tracker sind. CycleFlow ist ein **Zyklusbasierter Trainings-Coach**. Das ist der Unterschied.

---

## 6. Zu deiner Frage: Neuer Tab oder nicht?

**Klare Antwort: Kein neuer Tab.**

3 Tabs (Today, Kalender, Insights) + Profil-Avatar sind perfekt fuer diese App. Gruende:

1. **Thumb Zone**: 3 Tabs sind mit einer Hand erreichbar. 4+ erzwingen Umgreifen.
2. **Cognitive Load**: Weniger Tabs = schnellere Orientierung. Die Nutzerin oeffnet die App im Gym — sie braucht 0.5 Sekunden bis zur Info.
3. **Feature-Dichte**: Die neuen Features (Ernaehrung, Workout-Vorschlaege, Symptom-Korrelation) gehoeren in die bestehenden Tabs, nicht in neue.
4. **Marktfuehrer-Pattern**: Flo hat 4 Tabs (aber mit riesiger Feature-Masse). Apple Fitness+ hat 3. Weniger Tabs signalisiert Fokus und Klarheit.

**Wo die neuen Features leben:**

| Feature | Tab | Platzierung |
|---------|-----|------------|
| Ernaehrungstipp des Tages | Today | Neue Sektion unter Decision Card |
| Workout-Empfehlung | Today | Erweiterung der Decision Card |
| Ernaehrung vollstaendig (alle Phasen) | Insights | Neue Sektion "Ernaehrung & Phase" |
| Symptom-Korrelation | Insights | Neue Sektion "Deine Muster" |
| Mesozyklus-Plan | Insights | Neue Sektion "Trainingsplan" |
| Zyklus-Report | Insights | Neue Sektion "Monatsreport" |
| Sleep/HRV-Daten | Today | Integration in Decision Card Signals |
| Confidence Level | Today + Insights | Subtile Anzeige bei Empfehlungen |

**Insights wird damit zum reichhaltigsten Tab** — das ist richtig so. Today ist fuer schnelle taegliche Entscheidungen. Insights ist fuer tiefes Verstaendnis. Die Trennung ist sauber.
