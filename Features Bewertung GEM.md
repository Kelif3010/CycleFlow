# Feature-Strategie & USP-Bewertung: CycleFlow 2.0
**Status:** Strategic Product Review
**Fokus:** Marktdifferenzierung durch Cycle Syncing
**Datum:** Freitag, 20. März 2026

## 1. Die Vision: Vom Tracker zum Begleiter
Der Markt für "reine" Perioden-Tracker ist gesättigt (Flo, Clue). Die Lücke im Markt ist **"Actionable Cycle Syncing"**. Frauen wollen nicht nur wissen, *wann* ihre Periode kommt, sondern *wie* sie ihr Leben (Essen, Sport, Arbeit) an ihren Hormonen ausrichten können, ohne selbst Expertin sein zu müssen.

---

## 2. Tab-Bar Umstrukturierung (Empfehlung: Übernehmen)
Die aktuelle 4-Tab-Struktur (`Today`, `Calendar`, `Insights`, `Settings`) ist solide, aber "Settings" ist ein passiver Tab.

### Neuer Vorschlag:
1.  **Today:** Der schnelle Check-in (Status, Quick-Log).
2.  **Sync (NEU):** Der "Lifestyle-Coach" (Ernährung, Training, Mindset).
3.  **Insights:** Die tiefe Analyse (Trends, Charts, Medizinische Daten).
4.  **Calendar:** Die zeitliche Übersicht.
*   **Settings:** Wandert als Avatar-Icon (Initialen) in den `Insights` oder `Today` Screen (oben rechts).

**Bewertung:** Das ist **nicht überladen**, sondern **fokussiert**. Es macht die App von einem "Buchhaltungstool für Blutungen" zu einem "Lifestyle-Optimierer".

---

## 3. Neue Core-Features für den USP

### A. Phase-Based Nutrition (Ernährungs-Guide)
*   **Feature:** Dynamische Lebensmittel-Vorschläge basierend auf der aktuellen Phase.
*   **Warum:** Hormone beeinflussen den Stoffwechsel und Nährstoffbedarf (z.B. Eisenverlust während der Periode, Magnesiumbedarf in der Lutealphase).
*   **USP-Faktor:** "Essen nach Zyklus" ist ein riesiger Trend (TikTok/Instagram), aber kaum eine App integriert das mundgerecht und täglich.

### B. Bio-Hacking Recommendations
*   **Feature:** Kurze Tipps für Alltagssituationen.
    *   *Follikelphase:* "Ideal für Gehaltsverhandlungen oder neue Projekte (hohes Östrogen = hohes Selbstbewusstsein)."
    *   *Lutealphase:* "Plane heute weniger soziale Termine ein. Fokus auf Me-Time."
*   **Warum:** Es gibt dem Nutzer einen Grund, die App auch zu öffnen, wenn er *keine* Symptome hat.

### C. Smart Workout Integration (Echte "Daily Decision")
*   **Feature:** Nicht nur sagen "Mach Sport", sondern "Heute 20 Min. Yoga, weil dein Progesteron steigt und deine Bänder lockerer sind (Verletzungsgefahr!)".
*   **USP-Faktor:** Verknüpfung von HealthKit-Daten mit hormonellem Wissen.

---

## 4. Feature-Bewertung (GEM)

| Feature | Impact | Komplexität | USP-Stärke |
| :--- | :--- | :--- | :--- |
| **Settings-Move to Avatar** | Hoch (UX) | Niedrig | - |
| **Sync-Tab (Nutrition/Life)** | Extrem | Mittel | **Sehr Hoch** |
| **Smart Notifications** | Mittel | Mittel | Hoch |
| **Partner-Sync (Read-only)** | Hoch | Hoch | Mittel |

---

## 5. Konkrete Umsetzung: Der "Perioden-Start" Tipp
**Dein Beispiel:** "Periode hat angefangen, iss Eisen."
**Optimierung für 2026:**
Statt einer statischen Info, nutze **Actionable Content**:
*   "Deine Periode ist da. Dein Eisenwert sinkt. [Rezept anzeigen: Linsensalat mit Zitrone (Vitamin C hilft bei der Eisenaufnahme)]"
*   Das macht die App "schlau" (Vitamin-C-Tipp zeigt Expertise).

## 6. Fazit & Nächste Schritte
Die Idee, den Einstellungs-Tab zu opfern für einen **Sync-Tab**, ist der Durchbruch für deine App. Es verwandelt `CycleFlow` von einem Werkzeug in eine Identität.

**Nächster Schritt:**
1.  `AppViewModel.Tab` erweitern.
2.  `CycleFlowRootView` anpassen.
3.  `SyncScreen` entwerfen (Vorschlag: Ein "Daily Guide" Layout mit Karten für Food, Move, Mind).
