# UX-Audit: CycleFlow 2.0
**Status:** Senior UX Architect Review (Interaction & Psychology Focus)
**Datum:** Freitag, 20. März 2026

## 1. UX-Score (7.2/10)
CycleFlow 2.0 bietet eine visuell beeindruckende "First-Time-Experience", krankt aber an Details in der langfristigen Interaktions-Effizienz. Während die App ästhetisch im Jahr 2026 spielt, fühlt sich die Daten-Eingabe teilweise noch wie 2018 an. Die "Time-to-Value" ist kurz (Onboarding ist schnell), aber die "Time-to-Log" (tägliche Interaktion) ist durch zu viele Klicks und mangelnde Antizipation belastet.

---

## 2. Cognitive Load vs. Flow

### Wo die App glänzt:
*   **Progressive Disclosure:** In der `WorkoutLogSheet` werden PR-Details erst eingeblendet, wenn der Toggle aktiviert wird. Das schützt den Nutzer vor Choice Overload.
*   **Visuelle Hierarchie:** Die `TodayHeroView` nutzt Größe und Farbe exzellent, um die wichtigste Information (Phase & Tag) sofort erfassbar zu machen.

### Wo die Logik versagt:
*   **Onboarding-Slider:** In `SetupOnboardingStep` werden Slider für `cycleLength` und `periodDuration` genutzt. Slider sind für präzise Werte (wie "28 Tage") psychologisch frustrierend, da sie motorische Feinjustierung erfordern. **Korrektur:** Schrittweise Stepper oder ein direktes Ziffernblatt nutzen.
*   **Log-Überforderung:** Die `PeriodLogSheet` ist eine lange, vertikale Liste. Der Nutzer muss für einen einfachen Flow-Log (der 80% der Interaktionen ausmacht) an Symptomen, Mood und Energie vorbeiscrollen. Das erhöht den kognitiven Widerstand für tägliches Logging.

---

## 3. Friction & Retention

### Reibungspunkte (Friction):
*   **Fehlende Antizipation:** Wenn ich heute ein Workout logge, "weiß" die App aus HealthKit oft schon die Dauer und den Typ. Dennoch muss ich in `WorkoutLogSheet` alles manuell bestätigen/auswählen. Das ist "Double Work" und führt zu Churn.
*   **Tab-Isolation:** Die App ist in Silos (Tabs) organisiert. Es gibt keinen "Smart Link" von einem Insight ("Dein Puls ist erhöht") direkt zum Loggen eines Symptoms. Der Nutzer muss manuell den Tab wechseln und das Sheet öffnen.

### Retention & Delights:
*   **Micro-Delights:** Die `ScaleButtonStyle` Animationen geben ein befriedigendes, physisches Feedback.
*   **Animated Backgrounds:** Die sich bewegenden Phasen-Hintergründe erzeugen eine emotionale Bindung und machen die App "lebendig".

---

## 4. Roadmap zum UX-Benchmark (9/10)

### A. Predictive UX & Antizipation
*   **Smart Pre-fill:** Nutze die HealthKit-Daten, um die `WorkoutLogSheet` vorab auszufüllen. Der Nutzer sollte nur noch das "Gefühl" (Feel/RPE) ergänzen müssen.
*   **Contextual Shortcuts:** Wenn die App eine Phase vorhersagt, sollte auf dem `TodayScreen` ein prominenter Button "Periode gestartet?" erscheinen, statt den Nutzer in das allgemeine Log-Menü zu zwingen.

### B. Zero-State-Optimierung
*   **Empty State als Coach:** Aktuell sind leere Listen einfach leer. **Optimierung:** Nutze leere Zustände in den `Insights` für Bildungs-Content: "Noch nicht genug Daten für Analysen. Logge 3 weitere Tage, um deinen persönlichen Power-Window-Trend zu sehen."

### C. Feedback-Loops & Haptics
*   **Success Confirmation:** Nach dem Speichern eines Logs fehlt eine visuelle Bestätigung (z.B. ein kurzes Checkmark-Overlay oder eine Konfetti-Animation bei PRs). Das System muss den Nutzer für seine Eingabe belohnen.
*   **Error Prevention:** Implementiere "Vibrations-Feedback" (Haptic Error), wenn ein Nutzer versucht, eine unmögliche Zykluslänge einzustellen, statt nur den Button zu deaktivieren.

### D. Accessibility & Inclusivity
*   **VoiceOver Hierarchie:** Die `CalendarDayCell` braucht ein klareres Labeling ("12. März, Follikelphase, Tag 14"). Aktuell werden oft nur Zahlen vorgelesen.
*   **Dynamic Type Support:** Die Hero-Texte müssen flexibler mit extrem großen Schriften umgehen. Aktuell drohen Text-Abschneidungen (Clipping) bei `accessibilityLarge` Einstellungen.

### E. Interaction Design (Logging 2.0)
*   **Quick-Log Gesten:** Ermögliche das Loggen der Periodenintensität direkt auf dem `TodayScreen` durch langes Drücken (Haptic Touch) auf den Hero-View, ohne ein ganzes Sheet öffnen zu müssen.

**Fazit:** Die App ist "schön", aber noch nicht "schlau" genug. Durch Reduzierung der manuellen Arbeit (Antizipation) und bessere Führung in leeren Zuständen wird aus einem Tracker ein echter Begleiter.