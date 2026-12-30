# UI and UX

## Layout
Use a 720 × 1280 portrait reference canvas. Fit the viewport while preserving the aspect ratio. Keep headers, feedback and touch targets within visible bounds. Verify small phones and desktop browser letterboxing in actual builds.

## Screens
- Company Refuge is the main management screen. Show the selected adventurer and visible navigation to Roster, Recruitment, Armory, Training, Supplies, Expeditions and Memorial where relevant. The current Market includes supplies and sales, Infirmary handles care, and Buildings handles upgrades.
- Recruitment shows three candidate classes initially, their traits and prices. Provide a way back. Hiring leads to roster selection unless a valid leader is already selected.
- Roster shows level, HP, class and selection. Refuge and Training show selected character stats. Character customization and history inspection need fuller UI.
- Armory shows owned equipment and bonuses. Market shows buy and sell prices and stored quantities.
- Expedition view shows room, depth, hazards, interaction choices and journal. Combat shows both health bars, enemy intent, class ability and applicable consumables.
- Outcome report distinguishes extraction, retreat and death. Provide Refuge, care, market or memorial navigation as appropriate.

## Interaction
Only present actions that make sense in the current state. Give feedback on every action, including blocked actions. Resolve enemy turns automatically. Avoid overlapping labels and buttons. Show confirmation for retreat. Support mouse and touch. Keyboard shortcuts exist for prototype testing.

## Verification
Simulated GUI tests cover navigation. Check actual font metrics, hit areas, clipping, transition timing and visual hierarchy in a running build. Accessibility, safe areas and reduced motion need further work.
