# Pixel Chicken QA personas

Five people who would really use Pixel Chicken. Each one runs on a simulator set up like their own phone
(`QA/personas.json`), every scene is photographed (`QA/run_personas.py`), and Claude reads the pictures against
their checks below. Start a run with a push whose message has `[qa]`; the pictures go on the branch `qa-results`.
Add `[qa:chloe,maddie]` to run only some of them.

Every persona, every picture:
- nothing cut off, overlapping or running off the screen; text readable on its background
- the chicken, her hat and props drawn whole, inside the scene; nothing drawn over her face
- the right language everywhere (no English left in French, no stray keys like `Special day: %@`)
- the Apple Weather mark and link visible wherever weather is used

## Chloé, 34, Paris — French, Coop Pass owner
iPhone 17 Pro, French, light mode. Country France, has the pass, birthday 14 March, special day "Anniversaire de Léo"
(9 September, cake), names her chicken Paillette.
- the whole app in French, with the French names for days (Galette des rois, Chandeleur, Poisson d'avril,
  Fête des mères, 14 Juillet)
- Settings shows her birthday and her special day; the editor's date, name and cake are right
- the Coop Pass screen says it's active, with no buy button
- galette: golden crown; Chandeleur: crêpe in a pan; Poisson d'avril: paper fish on her side;
  Fête des mères: chicks; 14 Juillet at night: fireworks and she's awake; special day: cake and party hat;
  birthday: balloons and confetti

## Oliver, 41, Manchester — free user, small phone, rain
iPhone 16e (or SE), English (UK), light mode. Country United Kingdom, no pass.
- the main screen fits a small phone; the Feed button and preview switches aren't cut off
- Settings: birthday switch off and greyed, "Add a special day" shows a lock; nothing looks broken without the pass
- Coop Pass screen: what it unlocks, "One-off purchase. No subscription.", Restore Purchases, Privacy and Terms links
- rain: she shelters under the coop; thunder at dusk: lightning; snow: snowy ground, puffed-up, snowman
- Pancake Day: pancake flipping; Mothering Sunday (UK name) with drizzle; Bonfire Night: fireworks, awake;
  Christmas night in snow: Santa hat, lights, asleep

## Maddie, 11, Austin (Texas) — child, US calendar
iPhone 17, English (US), light mode. Country United States, no pass, age band child (Apple's age range), names her
chicken Nugget.
- the Coop Pass screen asks her to check with a parent first; nothing pushes her to buy anywhere else
- no Coop Pass button on the main screen
- Fourth of July at night: fireworks; Halloween at night in fog: witch hat, pumpkin, bats;
  Mother's Day (US name): chicks; Easter: painted eggs and chick; Valentine's at dusk: hearts

## Kenji, 29, Sydney — southern hemisphere, dark mode
iPhone Air, English (Australia), dark mode. Country "Somewhere else", has the pass, special day "Mia's birthday"
(2 February, balloons).
- dark mode: all text readable, sheets and lists in dark colours, the scene itself unchanged
- "Somewhere else": no Mother's or Father's Day, no Pancake Day, no Bonfire Night
- seasons flipped: Christmas in summer (sunglasses with the Santa hat in the sun), no autumn leaves in December
- hot: tree and shade; windy: streaks and leaves; fog at dawn; balloons special day; her own birthday: cake

## Margaret, 74, Brighton — largest text size
iPhone 17 Pro Max, English (UK), light mode, the largest accessibility text size. Has the pass, birthday 2 August,
special day "Grandson's birthday" (18 January, salmon).
- every screen still usable at the biggest text: nothing cut off, buttons reachable by scrolling, no text overlapping
- the editor's date pickers and name field usable; the salmon special day shows the salmon in a party hat
