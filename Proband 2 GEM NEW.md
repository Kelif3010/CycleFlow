# DESIGN 2.0 AUDIT — CycleFlow

**Status:** Finalized Audit  
**Auditor:** QA + Design System Auditor (Gemini CLI)  
**Date:** 2026-03-19  
**Project:** CycleFlow 2.0 (CLA-first Period & Performance Tracker)

---

## 1. Critical Issues (Top Priority)
*These are the biggest problems that break the "Premium" feel or cause significant UX friction.*

- **Spacing & Layout Inconsistency:** The app uses different spacing constants across core screens (`TodayScreen` uses 22pt, `InsightsScreen` uses 24pt, `SheetContainer` uses 24pt). This leads to a subtle "restlessness" when navigating.
- **Corner Radius Fragmentation:** There is no unified corner radius strategy. `TodayHeroView` (40pt), `CalendarScreen` glass blocks (32pt), `SheetContainer` sections (24pt), and `CycleBlueprintView` items (16pt) compete with each other. This prevents a cohesive visual language.
- **Navigation Material Mismatch:** `TodayScreen` lacks a defined background (inheriting default), while `Insights` and `Calendar` use `systemGroupedBackground`. This makes the tab transitions feel like jumping between different apps.
- **Visual Competition in Insights:** The `InsightsScreen` has too many cards with similar visual weight. The `EnergyForecastChart`, `PerformanceMetricsView`, `CycleBlueprintView`, and `CycleIntelligenceView` all compete for attention, making it hard for the user to identify the most important "Cycle Coach" advice.

---

## 2. Medium Issues
*Inconsistencies and UX friction.*

- **Typography Inconsistency:** A mix of `.system(design: .rounded)` and default system fonts. While "rounded" supports the organic cycle feel, it should be applied consistently to all headers and primary labels.
- **Glass-Morphism Usage:** `GlassModifier` is a great premium touch, but it's used as a wrapper in some places and manually reconstructed (e.g., in `TodayHeroView`) in others.
- **Secondary Color Contrast:** Some `secondaryColor` variants (e.g., Follicular/Ovulation) might have low contrast against white text or backgrounds, potentially impacting readability in Light Mode.
- **Scroll Hijacking (Calendar):** The custom `DragGesture` for month navigation in `CalendarScreen` is great but can conflict with system "swipe to go back" or edge-swiping if not tuned perfectly.

---

## 3. Minor Issues
*Polish and subtle refinements.*

- **Button Haptics:** While some views (Calendar, Timeline) have haptic feedback, it's missing from primary action buttons like "Log Workout" or "Log Period".
- **Empty States:** The `recentEntriesSection` in `TodayScreen` has a basic empty state. This is an opportunity for a "Premium" illustration or a more motivating CTA.
- **StatusBar Visibility:** In `TodayHeroView`, the mesh gradient goes under the status bar. Ensure the contrast is high enough for the status bar elements (time, battery) to remain legible across all phase colors.

---

## 4. Concrete Fix Suggestions
*Actionable improvements only.*

- **Define `DesignSystem` Namespace:** Create a `CycleFlowDesign` utility with constants for `spacing`, `cornerRadius`, and `padding`.
  - Recommended: `padding: 20`, `interSectionSpacing: 24`, `standardCornerRadius: 28`, `heroCornerRadius: 36`.
- **Unify Backgrounds:** All main screens should use `systemGroupedBackground` (or a custom theme-aware background) to ensure seamless tab transitions.
- **Refine Hierarchy in Insights:** 
  - Make the `CoachHeroCard` the absolute focus.
  - Collapse secondary metrics into a "Detailed Insights" section or use more varied card layouts (e.g., 1x2 grids for some metrics).
- **Consolidate Glass Styles:** Use the `GlassModifier` consistently. Avoid `.thinMaterial` backgrounds where a "Premium Glass" look is intended.
- **Typography Modifier:** Create a `ViewModifier` for `.cycleHeader`, `.cycleSubheadline`, and `.cycleBody` that enforces the `rounded` design and correct weight.

---

## 5. Design System Gaps
*What is missing?*

- **Standardized Card Header:** A unified way to display section titles (currently `Text().font(.headline)` vs `.font(.title3)`).
- **Haptic Registry:** A central way to trigger `light`, `medium`, or `success` haptics to ensure consistent physical feedback.
- **Loading/Skeleton States:** The app relies on `ProgressView()`. Premium apps often use shimmering skeleton screens for data-heavy views like Insights.

---

## 6. Screen-by-Screen Summary

### TodayScreen
- **Works well:** The `TodayHeroView` is visually stunning and sets the tone. `CycleTimelineView` is highly interactive.
- **Weak points:** Action buttons at the bottom feel a bit "bolted on". The metrics section looks a bit generic compared to the Hero.
- **Fix:** Integrate action buttons into a sticky bottom bar or a more integrated layout.

### CalendarScreen
- **Works well:** Glass-style grid and indicators are clear. The date picker is a nice touch.
- **Weak points:** The legend at the bottom feels a bit small and detached.
- **Fix:** Move the legend into a proper "Calendar Guide" section or a sheet.

### InsightsScreen
- **Works well:** The "Coach" concept is excellent and perfectly aligns with CLA.
- **Weak points:** Visual overload. The `EnergyForecastChart` is beautiful but takes up a lot of space for a 2-point data trend.
- **Fix:** Use a "strategic overview" layout where the Coach tells the story and the charts back it up.

### SettingsScreen
- **Works well:** The header with stats is very professional.
- **Weak points:** The list below the header is standard iOS `List`. It breaks the "Custom Premium" feel of the rest of the app.
- **Fix:** Use custom `PremiumSection` components instead of a standard `List` for the primary settings groups.

---

## 7. Overall Rating

### **Premium Score: 7.5 / 10**

**Explanation:**  
CycleFlow 2.0 is way ahead of a "standard dev project." It has a clear identity, a bold color palette, and high-quality hero elements. The use of mesh gradients and glass-morphism elevates it significantly. However, the lack of a "Final Polish" on spacing, corner radii, and component unification keeps it from the 9+ "Apple Design Award" tier. It currently feels like a collection of very high-quality screens that haven't been fully harmonized into a single system.

---

*Final Note: The "CLA-Alignment" is the app's biggest strength. The UI successfully communicates the biological "Why" behind the performance data, which is the core USP.*
