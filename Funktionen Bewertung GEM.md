# Funktionalitäts-Audit: CycleFlow 2.0
**Status:** Senior Product Strategist Review
**Datum:** Freitag, 20. März 2026

## 1. Funktionale Bewertung (6.0/10)
CycleFlow 2.0 ist aktuell ein "Potemkinsches Dorf": Eine wunderschöne Fassade (UI) mit einer soliden Daten-Logik im Keller (ViewModel), aber die Verbindungswege zur Außenwelt (iOS System) sind Baustellen oder Attrappen.
Für eine 2026er Top-App ist der Funktionsumfang **ungenügend**. Der Nutzer muss die App aktiv öffnen, um Wert zu erhalten. Das ist ein Design-Pattern von 2019. Moderne Apps kommen zum Nutzer.

---

## 2. Workflow-Effizienz & Logik
**Positiv:**
*   **Daily Decision Engine:** Die Logik hinter der Tagesempfehlung (Push/Moderate/Recovery) ist exzellent. Sie korreliert Zyklusdaten, Workouts (PRs, RPE) und Metriken (Gewicht/Retention). Das ist echter Mehrwert, keine bloße Datenanzeige.
*   **Onboarding:** Der Flow scheint logisch und zielführend.

**Negativ:**
*   **Sackgassen:** Die "Insights" sind informativ, aber nicht handlungsorientiert. Was mache ich mit der Info "Luteal Phase"? Die App lässt den Nutzer hier allein.
*   **Manuelle Eingaben:** Die App verlässt sich zu sehr auf manuelle Logs, obwohl HealthKit-Integration vorhanden ist.

---

## 3. System-Integration (The 'Good Citizen' Test)
**Urteil: Mangelhaft.**
Die App verhält sich wie ein Einsiedler. Sie nutzt die mächtigen iOS-Systemfunktionen nur als Platzhalter.

*   **Background Delivery:** `enableBackgroundDelivery` wird nirgends aufgerufen. Die App aktualisiert sich nicht im Hintergrund, wenn neue Health-Daten (z.B. Schlaf, Workouts von der Watch) eintreffen. Der Nutzer öffnet die App und sieht veraltete Daten, bis der Refresh durchläuft.
*   **CloudKit:** Ist via `AppModelContainer` korrekt konfiguriert. Das ist ein Pluspunkt für "Privacy-First Sync".

---

## 4. App Intents & Siri
**Status: Totalausfall (Fake).**
Die Datei `AppIntents.swift` enthält einen `GetTodayFocusIntent`, der **hartcodierte Dummy-Daten** ("Follikelphase", "Kraftaufbau") zurückgibt.
*   **Realität:** Ein Nutzer, der "Hey Siri, wie soll ich heute trainieren?" fragt, bekommt eine Lüge serviert, die nichts mit seinem echten Zyklusstatus zu tun hat.
*   **Konsequenz:** Die App ist für Kurzbefehle und Automationen unbrauchbar.

---

## 5. Widgets & Live Activities
**Status: Boilerplate (Platzhalter).**
*   **Widgets:** Der `CycleFocusWidget`-Code ist das Standard-Xcode-Template ("Hello World", "Emoji"). Es gibt keine Verbindung zu den Zyklusphasen oder der Daily Decision.
*   **Live Activities:** Ebenfalls nur Template-Code. Eine riesige verpasste Chance, während des Trainings (HealthKit Workout Session) Live-Feedback basierend auf der Zyklusphase zu geben (z.B. "Herzfrequenz zu hoch für Lutealphase").

---

## 6. Apple Intelligence Strategie
Apple Intelligence sollte **dringend** an zwei Stellen integriert werden:

1.  **Smart Daily Briefing (Generative UI):** Statt statischer Textbausteine in der `DailyDecision` sollte ein LLM die Erklärung basierend auf *allen* Health-Daten (Schlafqualität, HRV-Trend der letzten Nacht + Zyklusphase) generieren. "Du hast schlecht geschlafen, aber bist in der Follikelphase – versuche ein technisches Training statt PRs."
2.  **Natural Language Query:** "Wann hatte ich das letzte Mal Kopfschmerzen während der Periode?" – SwiftData `@Query` ist mächtig, aber starr. App Intents mit `Apple Intelligence` könnten diese komplexen Zusammenhänge abfragbar machen.

---

## 7. Innovations-Check
**Feature:** "Daily Decision" (Zyklus-basiertes Training).
**Bewertung:** **Innovativ.** Die meisten Zyklus-Apps sind reine Tracker. Die meisten Fitness-Apps ignorieren den Zyklus. Die Verknüpfung (PR-Patterns erkennen, RPE-Anstieg in Lutealphase) ist ein echtes Alleinstellungsmerkmal (USP).
**Problem:** Der USP ist in der App "gefangen" und nicht via Widget/Siri erreichbar.

---

## 8. Funktionale Roadmap zur 9/10

Um die App funktional unverzichtbar zu machen, müssen diese 5 Punkte abgearbeitet werden:

1.  **Echte Widgets bauen:** Das Widget muss die `Daily Decision` (Icon + Kurzer Text) und die aktuelle Phase anzeigen. Es muss "glanceable" sein.
2.  **App Intents "scharf" schalten:** Verbinde den `GetTodayFocusIntent` mit der echten `CycleCalculator`-Logik. Ermögliche `LogPeriodIntent` und `LogSymptomIntent` für schnelle Interaktionen ohne App-Öffnung.
3.  **Background Delivery aktivieren:** Implementiere `HKObserverQuery` und `enableBackgroundDelivery`, damit die App im Hintergrund aufwacht, die `Daily Decision` neu berechnet und das Widget aktualisiert, sobald die Apple Watch Schlafdaten schreibt.
4.  **Actionable Notifications:** Wenn die App erkennt, dass die Periode bald startet (Prediction), sollte die Notification interaktiv sein: "Periode gestartet?" -> [Ja] [Nein] Buttons, die direkt in die DB schreiben.
5.  **Smart Recovery Coach:** Nutze die vorhandenen Recovery-Daten (HRV, RHR) nicht nur zur Anzeige, sondern als harten Faktor in der `Daily Decision`. Wenn HRV im Keller ist, muss auch die Follikelphase (eigentlich "Push") zu "Recovery" werden.

**Fazit:** Die Logik-Engine ist bereit für die Champions League, aber die Integration spielt noch in der Kreisklasse. Die App muss sich dem System öffnen.