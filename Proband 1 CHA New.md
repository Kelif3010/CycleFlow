# DESIGN_AUDIT.md

Scope: `AGENT.md`, `TASKS.md`, `SPEC.md`, and `PRODUCT_DECISIONS.md` were read completely. Audit focus is the shipped SwiftUI app structure, especially `TodayScreen`, `CalendarScreen`, `InsightsScreen`, `SettingsScreen`, and all sheet flows. Onboarding and root/navigation patterns were reviewed as supporting context.

## 1. Critical Issues (Top Priority)

- **The app still reads more like a premium-looking cycle tracker than a true CLA-first performance product.**
  Evidence:
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:32`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:221`
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:17`
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:119`
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:200`
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:254`
  Why this matters:
  The UI talks like a coach, but the main experience is still phase education plus generic prediction. The product promise is cycle + gym/performance correlation. Today does not surface workout or body-weight validation as first-class content, and Insights mostly derives advice from phase constants instead of actual user behavior.
  Premium impact:
  This is the biggest trust gap in the app. The interface implies personalized intelligence before the data justifies it.

- **Insights overstates intelligence and under-explains evidence.**
  Evidence:
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:154`
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:178`
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:200`
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:214`
  `CycleFlow2.0/ViewModels/InsightsViewModel.swift:254`
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:145`
  Why this matters:
  The energy curve, performance percentages, cycle events, and recommendations look data-rich, but most of them are driven by generic phase assumptions, not observed workouts, recovery, or logged body metrics. For a validation-first product, this is the wrong order: certainty is visually high while evidence is low.
  Premium impact:
  Top-tier products do not fake specificity. They either show evidence or clearly say “not enough data yet.”

- **The design system is not systematized enough to feel premium.**
  Evidence:
  `CycleFlow2.0/Assets.xcassets/AccentColor.colorset/Contents.json:1`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:39`
  `CycleFlow2.0/Views/Components/TodayHeroView.swift:60`
  `CycleFlow2.0/Views/Screens/CalendarScreen.swift:92`
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:130`
  `CycleFlow2.0/Views/Components/SheetComponents.swift:104`
  Why this matters:
  The app uses many different paddings, radii, elevations, and surface treatments, but there is no visible token layer controlling them. `AccentColor` is not defined, so multiple primary CTAs fall back to system/default tint instead of an intentional brand or semantic color. The result is visual ambition without enough discipline.
  Premium impact:
  Premium feel is mostly rhythm and consistency. Right now the app has a style, but not yet a stable system.

- **Settings and secondary flows collapse back into default iOS utility UI.**
  Evidence:
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:42`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:475`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:581`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:855`
  Why this matters:
  Today and parts of Insights try to look distinct. Settings, Calculation, Health Data, and Today Layout immediately revert to default `List` semantics and standard settings structure. That creates a “two apps stitched together” feeling.
  Premium impact:
  Secondary surfaces are where premium products usually prove themselves. Here they break the illusion.

- **Key actions are misplaced or visually buried.**
  Evidence:
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:32`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:36`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:60`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:630`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:683`
  Why this matters:
  On Today, the core logging actions sit below multiple cards instead of near the hero or as a persistent action layer. Core setup tasks like Health sync, Health import, Clue import, and workout import are buried under Settings > Health Data rather than being surfaced when the app lacks the data needed for CLA insight.
  Premium impact:
  The app looks richer than it is because the real “make this useful” actions are hidden in support areas.

- **Prediction and confidence are visually inconsistent and sometimes inaccurate.**
  Evidence:
  `CycleFlow2.0/Views/Components/TodayHeroView.swift:92`
  `CycleFlow2.0/Views/Components/CycleTimelineView.swift:25`
  `CycleFlow2.0/Views/Screens/CalendarScreen.swift:95`
  `CycleFlow2.0/Views/Components/CalendarDayCell.swift:87`
  Why this matters:
  The Today hero ring hardcodes a 28-day progress model even though cycle length is adaptive/manual elsewhere. Timeline, Calendar, and Insights present ovulation/power-window predictions with strong visual confidence, but confidence is only lightly surfaced on Today and not attached to those predictions.
  Premium impact:
  In a data-validation product, visual confidence must match actual model confidence. Right now it does not.

## 2. Medium Issues

- **The app overuses cards and glass/material surfaces.**
  Representative evidence:
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:152`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:221`
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:196`
  `CycleFlow2.0/Views/Components/SheetComponents.swift:123`
  Result:
  Too many containers compete at the same visual weight. The app starts to feel “componentized SwiftUI” instead of carefully art-directed.

- **Spacing and corner-radius rhythm is inconsistent.**
  Representative evidence:
  `CycleFlow2.0/Views/Components/TodayHeroView.swift:60`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:167`
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:130`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:947`
  Result:
  The app uses 8, 12, 16, 18, 20, 22, 24, 28, 32, 34, and 40 point radii/padding values without a clear hierarchy. It feels hand-tuned per screen.

- **Color meaning is inconsistent.**
  Evidence:
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:214`
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:381`
  `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift:121`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:74`
  Result:
  Some areas use phase colors semantically, others use generic red/blue/green/orange. Ovulation is phase-orange in the design system but purple in `DayDetailSheet`. Workout logging uses default accent blue. Meaning drifts.

- **Iconography is inconsistent and occasionally feels improvised.**
  Evidence:
  `CycleFlow2.0/Utilities/CyclePhase+Visuals.swift:4`
  `CycleFlow2.0/Views/Sheets/WorkoutLogSheet.swift:214`
  `CycleFlow2.0/Views/Sheets/BodyWeightLogSheet.swift:31`
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:278`
  Result:
  The app mixes SF Symbols, emoji, single-letter circles, and colored tile icons. That weakens the brand voice and makes the UI feel less intentional.

- **The Today screen is visually strong but hierarchy is not optimized for action.**
  Evidence:
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:17`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:62`
  Result:
  The hero dominates, then the user scans a long sequence of cards before reaching workout/period/weight actions. The page reads like a showcase, not a control center.

- **The Calendar grid is overloaded.**
  Evidence:
  `CycleFlow2.0/Views/Components/CalendarDayCell.swift:10`
  `CycleFlow2.0/Views/Components/CalendarDayCell.swift:18`
  `CycleFlow2.0/Views/Components/CalendarDayCell.swift:55`
  Result:
  Background tint, phase color, today border, top-right drop, inline prediction icons, and opacity rules all compete inside a very small cell. It is information-rich but not elegant.

- **Month navigation discoverability is weak.**
  Evidence:
  `CycleFlow2.0/Views/Screens/CalendarScreen.swift:46`
  `CycleFlow2.0/Views/Screens/CalendarScreen.swift:112`
  Result:
  Swiping the calendar changes months, but that interaction is not visible. The alternate picker overlay is functional, but the flow feels more utilitarian than natural.

- **The Health sync toggle is unclear and likely feels broken when authorization is missing.**
  Evidence:
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:611`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:765`
  Result:
  If the user toggles Health sync on before authorization exists, the toggle does not clearly trigger the primer or explain next steps. The import buttons do, so the interaction model is inconsistent inside the same screen.

- **Sheet architecture is inconsistent.**
  Evidence:
  `CycleFlow2.0/Views/Sheets/PeriodLogSheet.swift:17`
  `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift:18`
  `CycleFlow2.0/Views/Sheets/HealthPermissionPrimerSheet.swift:9`
  `CycleFlow2.0/Views/Sheets/HealthImportPreviewSheet.swift:9`
  `CycleFlow2.0/Views/Sheets/ClueImportPreviewSheet.swift:9`
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:368`
  Result:
  Some sheets use `SheetContainer`, others use plain `NavigationStack`, others use custom safe-area bottom bars. Header style, dismissal affordance, action placement, and spacing all change between flows.

- **Accessibility support is uneven.**
  Evidence:
  `CycleFlow2.0/Views/Screens/TodayScreen.swift:24`
  `CycleFlow2.0/Views/Components/CycleTimelineView.swift:48`
  `CycleFlow2.0/Views/Sheets/HealthPermissionPrimerSheet.swift:9`
  `CycleFlow2.0/Views/Components/AnimatedPhaseBackground.swift:31`
  `CycleFlow2.0/Views/Components/TodayHeroView.swift:41`
  Result:
  Large tappable surfaces still use `onTapGesture` instead of `Button`, the timeline segments are narrow and gesture-only, the Health primer is not scrollable, and repeating motion does not appear gated by Reduce Motion.

- **Localization discipline is inconsistent.**
  Evidence:
  `CycleFlow2.0/Views/Screens/CalendarScreen.swift:100`
  `CycleFlow2.0/Views/Components/CalendarDayCell.swift:106`
  `CycleFlow2.0/Views/Sheets/WorkoutLogSheet.swift:148`
  `CycleFlow2.0/Views/Sheets/WorkoutLogSheet.swift:159`
  `CycleFlow2.0/Views/Sheets/BodyWeightLogSheet.swift:94`
  Result:
  There is still a mix of `String(localized:)`, directly embedded string literals, English labels, and manually formatted text. That makes the experience feel less premium in non-default locales and makes QA harder.

## 3. Minor Issues

- **The Settings header feels placeholder-like.**
  Evidence:
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:241`
  Why:
  The fake avatar, default name, and generic status feel more like scaffolding than product.

- **The Energy Forecast chart is visually attractive but too decorative.**
  Evidence:
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:145`
  Why:
  Both axes are hidden, there is no confidence state, and the curve reads as aesthetic context rather than actionable analysis.

- **Performance rings in Insights and Day Detail are generic and weakly grounded.**
  Evidence:
  `CycleFlow2.0/Views/Screens/InsightsScreen.swift:234`
  `CycleFlow2.0/Views/Sheets/DayDetailSheet.swift:280`
  Why:
  Circular percentage widgets look premium-adjacent, but here they communicate little beyond a stylized number.

- **Today section customization appears before hierarchy is mature.**
  Evidence:
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:107`
  `CycleFlow2.0/Views/Screens/SettingsScreen.swift:855`
  Why:
  Letting users hide/reorder sections is useful later, but right now it risks hiding core product value before the default structure is strong.

- **The close affordance in `SheetContainer` is visually light.**
  Evidence:
  `CycleFlow2.0/Views/Components/SheetComponents.swift:48`
  Why:
  The tertiary x-mark is elegant but low-emphasis compared with the weight of the rest of the sheet chrome.

- **There is almost no UI-level regression protection for the design work already done.**
  Evidence:
  `CycleFlow2.0UITests/CycleFlow2_0UITests.swift:25`
  Why:
  The project currently protects algorithmic correctness far better than hierarchy, accessibility, interaction flow, and layout.

- **Brand asset setup is incomplete.**
  Evidence:
  `CycleFlow2.0/Assets.xcassets/AppIcon.appiconset/Contents.json:2`
  Why:
  The app icon set references slots but no actual image files. Even outside the app UI, that weakens premium perception immediately.

## 4. Concrete Fix Suggestions

- **Rebuild the default hierarchy around CLA proof, not phase education.**
  Put workout logging, weight logging, and “what your data supports today” in the first viewport. Phase explanation should support that, not lead it.

- **Make Insights evidence-led.**
  Every major insight card should state what it is based on:
  “Based on 12 logged workouts”
  “Based on 4 weight entries”
  “Prediction only, low confidence”
  If there is not enough data, show a purposeful setup/empty state instead of generic percentages.

- **Fix the Today hero to reflect real cycle length and real certainty.**
  The cycle-day ring must use the effective cycle length, not 28. Add a confidence or “prediction quality” indicator directly in the hero or immediately below it.

- **Move core setup actions out of Settings-only discovery.**
  Surface Health sync, import, and “log your first workout/weight” prompts directly on Today and Insights when the app lacks correlation data.

- **Reduce card count and strengthen visual hierarchy.**
  Merge or subordinate lower-value containers. Today does not need the same visual weight for hero, phases, metrics, quick stats, recent entries, and actions.

- **Standardize sheet chrome.**
  Define one sheet architecture for:
  title/subtitle
  dismissal
  primary action placement
  content padding
  section styling
  Then apply it to all sheets, including preview/import/primer/detail flows.

- **Replace default Settings subpages with the app’s own visual language or intentionally simplify the whole section.**
  Right now Settings sits awkwardly between custom premium UI and stock grouped-list settings.

- **Introduce phase context into workout logging, not just into saved data.**
  Show current phase, cycle day, and the relevant training framing directly in `WorkoutLogSheet`.

- **Establish real design tokens.**
  Define and apply tokens for:
  brand accent
  phase semantic colors
  spacing scale
  radius scale
  elevation/shadow
  typography styles
  icon size rules

- **Create confidence patterns as a reusable UI language.**
  Calendar, Today, and Insights should all speak the same confidence grammar for prediction-driven content.

- **Run dedicated UI QA for the premium surfaces.**
  Add UI or snapshot coverage for:
  Today first viewport
  Calendar month grid
  Insights hero and chart states
  Settings root and health/import flows
  Dynamic Type
  Reduce Motion
  German and English

## 5. Design System Gaps

- **No defined global accent token.**
  `AccentColor` is effectively empty, which leaves important CTAs and icons on fallback/default tint.

- **No explicit typography system.**
  The app uses many ad-hoc font sizes and weights, but not a named hierarchy applied consistently.

- **No shared spacing/radius scale.**
  The same conceptual surface types use different radii and paddings depending on the screen.

- **No unified surface taxonomy.**
  The app mixes hero cards, thin-material cards, glass cards, grouped lists, white shadow cards, and tinted cards without a clear rule for when each one is appropriate.

- **No reusable confidence/status component set.**
  Prediction confidence, Health authorization state, import status, and validation status are all styled differently.

- **No iconography rulebook.**
  SF Symbols, emoji, colored tiles, and initial-based glyphs coexist without a single visual language.

- **No motion policy.**
  There is no visible system for:
  which animations are ambient
  which are feedback
  which must stop for Reduce Motion

- **No chart styling standard.**
  Charts and metric rings do not yet share a clear pattern for labels, scale, confidence, or interpretation.

- **No brand asset completeness.**
  App icon and accent-color setup do not yet support a premium product identity outside the in-app UI.

## 6. Screen-by-Screen Summary

### TodayScreen

- **What works well**
  The hero has ambition. The phase background, mesh treatment, and large-type framing make the entry screen feel more premium than a default tracker.
  The timeline is a strong concept and one of the most distinctive pieces in the app.
  The phase overview makes the cycle model legible quickly.

- **What feels generic**
  Metrics, quick stats, and recent entries all fall back to stacked glass/material cards that look increasingly similar.
  The screen relies on familiar “dashboard card” patterns after the hero instead of building a stronger product-specific narrative.

- **What breaks premium feel**
  The main actions are below too much content.
  The hero progress ring is visually confident but mathematically simplified.
  The screen still centers phase education more than actual cycle-to-performance validation.

- **What is confusing**
  It is not obvious what the user should do next if they want better insights.
  The hero is tappable, but it is not signposted as interactive.

- **What is visually weak**
  Card count is too high.
  Button hierarchy is split between default accent blue, phase color, and material secondary.

### CalendarScreen

- **What works well**
  The custom month header is cleaner than a stock calendar header.
  The glass calendar block gives the screen a custom feel.
  Returning accessibility focus to the selected day after sheet dismissal is good QA discipline.

- **What feels generic**
  The month picker overlay feels like a utility widget, not a premium navigation pattern.
  The legend is functional but visually plain.

- **What breaks premium feel**
  Calendar cells carry too many competing signals.
  Prediction visuals look definitive even though confidence is not attached to them.

- **What is confusing**
  Month swipe navigation is hidden.
  “Power Window” is prominent but not explained with enough nuance.

- **What is visually weak**
  The grid is dense but not elegant.
  Background, borders, icons, and overlays all compete inside the cell.

### InsightsScreen

- **What works well**
  The overall intent is correct: this is the tab trying hardest to speak the actual product language.
  The hero card is emotionally clearer than the rest of the screen.

- **What feels generic**
  Ring percentages, chart-without-axis, and stacked metric cards feel like standard app dashboard patterns.

- **What breaks premium feel**
  The screen presents generic phase assumptions as though they were personalized analysis.
  The most analytical-looking UI is often the least evidence-backed.

- **What is confusing**
  The user is not told what is real, what is estimated, and what requires more logged data.
  “Performance level” percentages have no visible basis.

- **What is visually weak**
  Too many section headers with similarly weighted cards.
  Color semantics drift away from the phase system.

### SettingsScreen

- **What works well**
  Information architecture is understandable.
  Health, calculation, and legal content are grouped logically.

- **What feels generic**
  Almost everything after the header becomes standard grouped-list settings UI.
  The subpages feel like internal tools, not product surfaces.

- **What breaks premium feel**
  The fake profile header reads as placeholder personalization.
  The screen abandons the app’s strongest visual identity.

- **What is confusing**
  Core product setup lives too deep here.
  The Health sync toggle behavior is less clear than the import buttons around it.

- **What is visually weak**
  Icon tiles and list rows are serviceable, but not distinctive.
  The visual language is much weaker than Today.

### Sheets

- **PeriodLogSheet**
  Stronger than a default form, but still reads as a styled input sheet rather than a very deliberate quick-log flow. The energy slider needs better semantic anchoring.

- **WorkoutLogSheet**
  RPE emphasis is good and product-relevant. Missing phase/cycle context is a major missed opportunity. PR input still feels generic and partially inconsistent in language/localization.

- **BodyWeightLogSheet**
  Best CLA-aligned sheet in the app. It validates weight fluctuation instead of just recording it. The emoji-based phase presentation and hardcoded helper copy reduce the premium feel.

- **DayDetailSheet**
  The prominent period toggle is useful and quick. The rest of the sheet feels more like a styled status panel than a deep day workspace. It should be a stronger bridge to actual logging/editing.

- **HealthPermissionPrimerSheet**
  Clear purpose and benefit framing, but visually more generic than the core app and less resilient for large text.

- **HealthImportPreviewSheet**
  Trustworthy, readable, and functional. It does not yet match the stronger custom sheet system used elsewhere.

- **ClueImportPreviewSheet**
  Same strengths and weaknesses as Health import preview. Good transactional clarity, weaker visual integration.

- **PhaseDetailSheet**
  Useful educational layer, but the sheet style differs from the main logging/detail sheets. It feels informational rather than product-defining.

- **TodayLayoutSheet**
  Functional, but very power-user and very default-list in tone. It exposes customization before the default hierarchy is truly premium.

## 7. Overall Rating

- **Premium Score: 5/10**

- **Explanation**
  CycleFlow already shows real ambition. Today, the timeline concept, parts of onboarding, and the body-weight validation flow are materially better than a generic tracker. The app clearly wants to be a premium, emotionally intelligent product.

  It is not at premium-product level yet because the system is inconsistent and the product truth is not always reflected honestly in the UI. The biggest gaps are:
  weak CLA-first hierarchy
  pseudo-personalized insights
  default-looking settings/secondary flows
  no mature design-token layer
  inconsistent confidence, accessibility, and localization discipline

  The current state is best described as:
  **high visual ambition, medium execution quality, and insufficient product-level UX rigor for the premium bar.**
