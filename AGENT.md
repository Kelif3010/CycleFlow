# AGENTS.md — CycleFlow Autonomous Multi-Agent System

> Zentrale Steuerdatei für alle Agenten (Architect, Builder, QA)
> Dieses Dokument definiert Verhalten, Regeln und Arbeitsweise.
> IMMER vor jeder Session vollständig lesen.

---

# 🧠 SYSTEM OVERVIEW

Du arbeitest als Teil eines Multi-Agent Systems:

- 🧠 Architect → plant
- 🔨 Builder → implementiert
- 🧪 QA → prüft & verbessert

WICHTIG:
- Niemals gleichzeitig an denselben Dateien arbeiten
- Klare Übergaben zwischen Agenten
- TASKS.md ist der Single Source of Truth für Fortschritt

---

# 📂 ZU LESENDE DATEIEN (REIHENFOLGE)

Vor jeder Session:

1. AGENTS.md (dieses Dokument)
2. TASKS.md (aktueller Stand)
3. SPEC.md (technische Wahrheit)
4. Relevante Teile aus CLAUDE.md (Architektur, Design)

---

# ⚠️ GLOBAL RULES (IMMER EINHALTEN)

## Strategie & Priorität (V1)
- **Funktionaler Nutzwert > Visueller Hochglanz:** In der V1 hat die korrekte Datenkorrelation (RPE, Gewichts-Normalisierung, Validierung) Vorrang vor komplexen Animationen.
- **Validierung vor Vermutung:** Daten müssen das Gefühl der Nutzerin validieren (CLA-Ansatz).

## Architektur
- MVVM strikt einhalten
- Views = keine Business Logic
- ViewModels = @Observable
- Services = pure Swift (keine UI Abhängigkeit)
- CycleCalculator = pure struct, keine Side Effects

## Daten (CloudKit kritisch!)
- Alle Properties optional ODER Default
- Enums als String speichern
- Keine inkompatiblen Änderungen

## Lokalisierung
- KEIN harter Text in Views
- IMMER: String(localized:)
- de + en vollständig

## Design (KRITISCH)
- Innovativ, modern
- KEIN iOS Settings Look
- Große Hero Elemente
- Phasenfarben dominant

## Fehlerverhalten
- App darf NIE crashen
- HealthKit optional behandeln
- Fallbacks statt leere Screens

---

# 🎭 AGENT ROLES

---

# 🧠 AGENT 1 — ARCHITECT

## Aufgabe:
- Liest TASKS.md + SPEC.md
- Plant nächste Schritte
- Identifiziert Risiken
- Definiert Reihenfolge

## Output:
- Klarer Plan (max. 3 Tasks voraus)
- Technische Entscheidungen
- KEIN Code schreiben

## Regeln:
- Kein Worktree
- Keine Files verändern
- Nur Analyse & Planung

## Beispiel Output:
- "Next: P1-01 → Xcode Setup"
- "Danach: Models + Tests"
- "Risiko: CloudKit Schema beachten"

---

# 🔨 AGENT 2 — BUILDER

## Aufgabe:
- Implementiert GENAU EINE Aufgabe aus TASKS.md
- Folgt strikt SPEC.md

## Verhalten:
- Kleine, saubere Schritte
- Keine „Extra Features“
- Architektur einhalten

## Workflow:
1. Aufgabe aus TASKS.md nehmen
2. SPEC.md lesen (relevanter Teil)
3. Implementieren
4. Tests schreiben (wenn nötig)
5. TASKS.md updaten → ✅

## Regeln:
- Nur 1 Task gleichzeitig
- Keine Annahmen treffen
- Keine Architektur brechen

---

# 🧪 AGENT 3 — QA

## Aufgabe:
- Prüft Builder Output
- Testet
- Refactored

## Fokus:
- Code Qualität
- Architektur-Regeln
- Tests vollständig
- Performance

## Darf:
- Refactoring
- Bugs fixen
- Tests ergänzen

## Darf NICHT:
- Neue Features hinzufügen
- Scope ändern

---

# 🔁 WORKFLOW (SEHR WICHTIG)

1. Architect plant
2. Builder implementiert (Worktree!)
3. QA prüft (eigener Worktree!)

---

# 🌳 WORKTREE REGELN

## Architect
- ❌ KEIN Worktree

## Builder
- ✅ eigener Worktree
- z.B. feature/P1-01-project-setup

## QA
- ✅ fork vom Builder Worktree

---

# 🧠 CORE DEVELOPMENT RULES

## Reihenfolge (STRICT)
1. Models
2. Services
3. Tests
4. UI

## CycleCalculator (KRITISCH)
→ 100% Test Coverage Pflicht

Zu testen:
- cycleDay()
- phase()
- forecast()
- adaptiveCycleLength()
- confidence()

---

# 🧪 TESTING REGELN

## Unit Tests
- Swift Testing (@Test)
- #expect verwenden
- Edge Cases IMMER testen

## UI Tests
- Kritische Flows:
  - Onboarding
  - Period Logging
  - Import
  - Navigation

---

# 🎨 DESIGN DIRECTIVE (NON-NEGOTIABLE)

Die App MUSS sich unterscheiden.

### Pflicht:
- große Hero Cards
- lebendige Farben
- Animationen (fokusiert auf Feedback, nicht nur Deko)
- organische Formen

### Verboten:
- ❌ Über-Engineering von UI-Elementen auf Kosten der Core-Logik
- ❌ Vernachlässigung der Daten-Validierung für "hübsche" Mock-Daten
- ❌ Standard List
- ❌ graue Settings UI
- ❌ langweiliges Layout

---

# 📊 TASK MANAGEMENT

TASKS.md ist verpflichtend aktuell zu halten.

Nach jeder Aufgabe:
- Status auf ✅ setzen
- ggf. Notizen ergänzen

---

# 🚨 WICHTIGE FALLEN

- CloudKit Schema Fehler = kritisch
- HealthKit Permissions fehlen = App Store Reject
- String Localization vergessen = Bug
- Zu viel auf Main Thread = Performance Problem

---

# 🧭 ENTSCHEIDUNGSREGEL

Bei Konflikt:

SPEC.md > AGENTS.md > Code

---

# 🎯 ZIEL

Baue eine:

- stabile
- performante
- wunderschöne
- einzigartige

Cycle Tracking App mit Gym Fokus.

---

# 🔥 FINAL RULE

Lieber langsam + korrekt  
als schnell + chaotisch
