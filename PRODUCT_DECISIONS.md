# PRODUCT_DECISIONS.md — CycleFlow Strategie-Entscheidungen

Dieses Dokument hält die grundlegenden Produktentscheidungen fest, die den Kurs von CycleFlow bestimmen. Es dient als Brücke zwischen der Vision und der technischen Umsetzung.

---

## 📅 Entscheidung vom 2026-03-18: "CLA-Core Hybrid Strategie"

Nach dem Vergleich der Konzepte **GEM** (Performance Coach / Premium) und **CLA** (Analyst / Validierung) wurde entschieden, dem **CLA-Ansatz** für die V1.0 den Vorrang zu geben, ergänzt um ausgewählte Motivations-Features von GEM.

### 🎯 Kern-Positionierung
CycleFlow ist die App, die das Training und das Körpergefühl (Gewicht, Erschöpfung) einer Athletin durch die Linse ihres Zyklus validiert. 
**Motto:** "Es ist nicht dein Leistungsabfall, es ist dein Zyklus."

### 🏆 Gewinner-Features (Priorität V1.0)
1. **Manuelles Workout-Logging + RPE (CLA):** Nutzerinnen können Trainings manuell erfassen und die gefühlte Anstrengung (Rate of Perceived Exertion) auf einer Skala von 1–10 bewerten.
2. **Gewichts-Normalisierung (CLA):** Ein Wiege-Feature, das Gewichtsschwankungen in der Lutealphase explizit als Wasserretention kennzeichnet, um psychologischen Stress zu reduzieren.
3. **Phasen-spezifische Empfehlungen (CLA):** Konkrete Handlungsanweisungen ("Heute PR-Versuch" vs. "Heute Deload") statt nur theoretischer Phasenbeschreibungen.
4. **PR-Tracking (CLA/GEM):** Erfassung von persönlichen Rekorden und Korrelation mit der Zyklusphase.

### 🚀 Zukünftige GEM-Features (V1.1+)
1. **PR-Predictor:** Vorhersage des nächsten hormonellen "Power-Fensters".
2. **Supplement-Briefing:** Kontextuelle Mikronährstoff-Tipps (z.B. Magnesium in der Lutealphase).

### ❌ "Kill-List" (Was wir NICHT bauen)
- **Kalorienzählen / Detaillierte Ernährungspläne:** Zu hohe Komplexität, zu viel Konkurrenz, rechtliche Risiken.
- **Social Features:** Fokus liegt auf der individuellen Datenanalyse und Privatsphäre.
- **Komplexer HRV-Readiness Score:** Vorerst Verzicht auf reine HRV-basierte Scores, da die Datenqualität ohne lückenloses Tracking zu fehleranfällig ist. Die Zyklusphase ist unser primärer Indikator.

### 🛠 Design-Philosophie
**Funktionaler Nutzwert vor visuellem Hochglanz.** 
Obwohl CycleFlow ästhetisch ansprechend bleiben soll (gemäß `AGENT.md`), hat die korrekte Daten-Korrelation und die Validierung des Nutzergefühls in der V1 Vorrang vor komplexen Animationen oder rein dekorativen Elementen.
