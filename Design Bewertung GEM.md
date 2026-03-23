# Design-Audit: CycleFlow 2.0
**Status:** Senior Apple HIG Designer Review (iOS 26 Context)
**Datum:** Freitag, 20. März 2026

## 1. Bewertung (8.7/10)
CycleFlow 2.0 gehört visuell zur Speerspitze der Gesundheits-Apps im App Store. Die App nutzt moderne SwiftUI-Primitiven (Mesh-Gradients, Materialien) effektiver als 95% der Konkurrenz. Dennoch gibt es eine spürbare "Qualitätslücke" zwischen den hochglanzpolierten Hero-Views und den funktionalen, aber etwas sterilen Einstellungsmenüs. Um die 9/10 oder gar 10/10 zu erreichen, muss die App von "schönen statischen Ansichten" zu einem "lebendigen, interaktiven Organismus" werden.

---

## 2. Innovation vs. Altbacken

### Wo die App Maßstäbe setzt (2026 Standard):
*   **Mesh-Gradients & Phasen-Theming:** Die dynamische Anpassung der gesamten UI-Atmosphäre (`AnimatedPhaseBackground`) an den hormonellen Zyklus ist meisterhaft. Es ist nicht nur ein Akzent-Farbwechsel, sondern eine immersive Verhaltensänderung der UI.
*   **Micro-Interactions:** Der Einsatz von `ScaleButtonStyle` und gezielten `UIImpactFeedback`-Haptiken bei jeder Aktion sorgt für eine physische Greifbarkeit, die im aktuellen Markt den Standard für Premium-Apps definiert.
*   **Data-to-UI Integration:** Die "Daily Decision" Logik, die Trainingstipps basierend auf dem Zyklus-Tag visualisiert, ist funktional innovativ und bietet echten Nutzwert statt nur Daten-Visualisierung.

### Wo die App stagniert (2010-2022 Relikte):
*   **Standard-Listen-Hierarchie:** In der `SettingsScreen` und `CalculationSettingsView` verlässt sich die App zu sehr auf die native `List` von SwiftUI. Das wirkt nach dem opulenten `TodayHeroView` wie ein Bruch in der Design-Sprache. Es fehlen hier die Tiefe und die weichen Übergänge, die den Rest der App auszeichnen.
*   **Statische Datenpräsentation:** Die `QuickStatCard` ist funktional, aber visuell "flach". Im Jahr 2026 erwarten Nutzer, dass solche Daten durch subtile Bewegungen oder Schwebungseffekte an Bedeutung gewinnen.

---

## 3. Premium-Faktor
Der Premium-Faktor ist **hoch**, getragen durch die `TodayHeroView` und die `CoachHeroCard` in den Insights. 
*   **Haptik:** Die Differenzierung zwischen `light`, `medium` und `selection` Haptik ist präzise kalibriert.
*   **Visuelle Tiefe:** Der `GlassModifier` leistet gute Arbeit, nutzt aber noch manuelle Layer-Stacks statt der nativen iOS 26 Liquid-Glass-APIs, was bei extremen Blickwinkeln oder schnellen Klicks zu minimalen Artefakten führen kann.
*   **Kohärenz:** Das `AppDesign`-System ist vorbildlich implementiert. Die gesamte App folgt einem 8pt-Grid und konsistenten Radien (36pt Hero / 28pt Card).

---

## 4. Roadmap zur 9.5/10 (Optimierungsliste)

Um die App auf ein kompromissloses World-Class Niveau zu heben, sind folgende Schritte zwingend:

### A. iOS 26 Liquid Glass & Depth (Skill: swiftui-liquid-glass)
*   **Upgrade:** Ersetze den manuellen `GlassModifier` durch die native `.glassEffect()` API. 
*   **Interactive Materials:** Implementierung von `GlassEffectContainer` für die Hero-Cards, um die Lichtbrechung bei Geräte-Neigung (Gyro-Daten) dynamisch zu berechnen. Das macht die App "fassbar".

### B. High-End Animationen (Skill: swiftui-animation)
*   **Keyframe-Flow:** Die `AnimatedPhaseBackground` Kreise nutzen einfache `easeInOut` Animationen. Upgrade auf `KeyframeAnimator`, um organischere, unvorhersehbare Bewegungen der "Blobs" zu erzeugen (ähnlich wie in der Apple Home-App).
*   **Phase-Transitions:** Einführung von `matchedGeometryEffect` beim Wechsel von der `PhaseOverviewCard` zur `PhaseDetailSheet`, um den Kontextverlust zu minimieren.

### C. Siri & Apple Intelligence (Skill: app-intents)
*   **Zero-UI Logging:** Implementierung von `AppIntents`, damit Nutzer Workouts oder Perioden-Starts via Siri oder dem Action Button loggen können, ohne die App zu öffnen. Ein Senior Designer weiß: Die beste UI ist die, die man nicht braucht.

### D. Inklusives Design (Skill: accessibility)
*   **Custom Rotors:** Implementierung eines Accessibility Rotors für "Zyklus-Phasen", damit VoiceOver-Nutzer direkt zwischen den Phasen-Informationen springen können, ohne linear durch die gesamte Liste zu scrollen.
*   **Dynamic Type Audit:** Die `TodayHeroView` hat fest definierte Font-Größen (`size: 32`). Diese müssen in adaptive `ScaledMetric` Werte überführt werden, um auf allen Textgrößen-Stufen Layout-Fehler zu vermeiden.

### E. Live Activities (Skill: live-activities)
*   **Intelligentes Tracking:** Eine Live Activity während der "Menstruation" oder "Ovulation", die dezent im Dynamic Island den Fortschritt des aktuellen Fensters anzeigt, ohne die App öffnen zu müssen.

---
**Fazit:** CycleFlow 2.0 ist ein Diamant, der bereits geschliffen ist. Jetzt geht es um die Politur der Kanten (Settings, Listen) und die Integration der neuesten System-Technologien, um sich unangefochten an der Spitze zu positionieren.