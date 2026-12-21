# Pixel Chicken 🐔 (v2.0, App Store edition)

A pixel-art chicken for your iPhone Home Screen (iOS 18+) that lives by the clock and your local weather.

**Free:** the Home Screen widgets, her whole day, the weather and the special days of your country.
**Coop Pass (one-off in-app purchase):** the Lock Screen widgets, your birthday and your own special days.

## Her day

| When | What she does |
|---|---|
| Sunrise (real time where you are) | Wakes up and says "BOK!" for a few minutes |
| Daytime | Wanders, pecks and looks around. A new pose every minute, sliding smoothly into place |
| Once a day, at a random time between an hour after sunrise and 3pm | Sits on her nest for 3 minutes and lays an egg, which stays in the nest until midnight |
| 11:00–12:00 and 18:00–19:00 | Gets hungry (thought bubble), unless you've tapped to feed her in the last 2 hours |
| 12:00 and 19:00 | Food bowl appears and she eats for 15 minutes, then shows a heart |
| Bedtime: 30 min after sunset, but never before dinner is over | Goes into the coop and sleeps (z's) |
| Tap the widget | Seeds appear, she runs over and pecks them up |

## Live animation on the Home Screen

The widget keeps moving on its own, at one frame per second in a 10-second loop:
- **Out and about:** she looks around, blinks and pecks.
- **Eating:** she pecks at her bowl.
- **Sitting** (sheltering, laying, puffed up in the snow): she blinks.
- **Hot days:** she pants.
- **Weather and sleep:** rain and snow fall, and z's float up while she sleeps.

When she's wearing a hat, sunglasses or the April fish, she stays still, but the rain, snow and z's still move.

How it works: widgets can't play animations, but they can show a live clock. The fonts in `Widget/Fonts` draw animation frames instead of the digits 0–9, so the clock's seconds digit plays the animation. `Tools/make_fonts.py` rebuilds those fonts from the pixel art if you change it (`pip install fonttools`, then `python3 Tools/make_fonts.py`).

**Tinted and clear Home Screens:** the widget follows your Home Screen style. In tinted or clear mode the sky becomes see-through and everything takes on your tint, like your other widgets.

## Weather (from your location, via Apple Weather, refreshed about every 30 min)

- **Rain or drizzle:** grey sky, puddles, and she shelters under the coop.
- **Thunder:** dark sky, sometimes lightning and a startled "!".
- **Snow:** snowy ground, falling flakes, and she puffs up.
- **Wind:** streaks, flying leaves and fast clouds.
- **25 °C or more:** a tree appears and she pants in its shade.
- **Fog:** drifting fog over everything.
- **Cloudy:** no sun, more clouds.

## Seasons (six months later south of the equator)

- **Spring (March–May):** flowers in the grass, and sometimes a chick follows her.
- **Summer (June–August):** sunglasses on sunny days.
- **Autumn (October–November):** fallen leaves, and leaves drifting down.
- **Snow, any time of year:** a snowman appears next to her.

## Special days

Choose your country in **Settings** (gear icon in the app). It starts from the phone's region.

| Day | Where | What happens |
|---|---|---|
| 31 Dec – 1 Jan | everywhere | Party hat, confetti, and she stays up to watch the fireworks |
| 6 Jan, Galette des rois | France | Golden crown |
| 2 Feb, Chandeleur | France | A crêpe flipping in a pan |
| 14 Feb | everywhere | Floating hearts |
| Pancake Day (moves every year) | UK | A pancake flipping in a pan |
| 1 Apr, Poisson d'avril | France | Paper fish stuck on her side |
| Easter, Good Friday to Easter Monday | everywhere | Painted eggs in the nest and a chick |
| Mothering Sunday (3 weeks before Easter) / Fête des mères / Mother's Day (2nd Sunday of May) | UK / France / US | Three chicks, one riding on her back |
| Father's Day, third Sunday of June | UK, France, US | A rooster visits with a chick |
| 21 Jun, Fête de la musique | France | Music notes |
| 4 Jul / 14 Juillet | US / France | Confetti, then she stays up for the fireworks |
| Her birthday (the anniversary of the day you installed the app) | everywhere | Cake with a flickering candle, party hat |
| 31 Oct | everywhere | Witch hat, pumpkin, bats at night |
| 5 Nov, Bonfire Night | UK | She stays up to watch the fireworks |
| 1–26 Dec | everywhere | Santa hat and fairy lights |
| 25 Dec | everywhere | Plus a present |

**With the Coop Pass**, in Settings:
- **Your birthday:** balloons, party hat and confetti all day.
- **Your special days:** any date, every year, with a salmon in a party hat, a cake, balloons, floating hearts or a present.

## Lock Screen widgets (Coop Pass)

Without the pass they show a lock; tapping one opens the Coop Pass screen.

- **Rectangular:** a tiny one-colour version of her scene (sun or moon, rain under a little roof, z's, nest with egg, food bowl).
- **Round:** a ring that fills up until her next meal, with her in the middle.
- **Inline:** her name, what she's doing and the egg count.
- **Panorama (left half + right half):** two rectangular widgets you place side by side to make one wide scene across the Lock Screen. She wanders in one half at a time (never straddling the gap between them), with the sun or moon and her nest on the right.

**The app:** live animation, a name field, the egg count, a Feed button, **Settings** (country, birthday, special days) and the **Coop Pass** screen. There's also a **Preview** section where you can choose any time of day, weather and special day, to see every scene without waiting for it.

Every option can be switched off in `Features` at the top of `Shared/PixelArt.swift`.

## Build it on GitHub (from your phone)

This project lives in its own public GitHub repository, `pixel-chicken`. Every push to `main` builds it on GitHub's Macs and opens it in English and French (pictures on the branch `check`). A push whose message has `[testflight]` signs it and sends it to TestFlight, using the App Store Connect key in the repository's secrets (Settings → Secrets and variables → Actions: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, `APPLE_TEAM_ID`). Keys and passwords never go in the code.

## Tests and QA

- **Unit tests** (`Tests/`, 41 tests): special days in each country (Easter, Mothering Sunday, Fête des mères with Pentecost, 29 February birthdays…), settings read back safely, the Coop Pass gate, Apple Weather conditions, her day (sleep, meals, one egg, rain, heat, Bonfire Night), every scene drawn at every widget size, and props never under her. They run on every push.
- **French check** (`Tools/check_strings.py`): every text in the app has French. Runs on every push.
- **QA personas** (`QA/PERSONAS.md`): Chloé (Paris, French, Coop Pass), Oliver (Manchester, free, small phone, rain), Maddie (11, Texas, child), Kenji (Sydney, dark mode, southern seasons) and Margaret (74, largest text). A push with `[qa]` in its message (or `[qa:chloe,maddie]`) photographs every scene on a simulator set up like their phone; the pictures go on the branch `qa-results`.

## Build it on a Mac (XcodeGen)

1. `brew install xcodegen`
2. Open `project.yml` and paste your Team ID into `DEVELOPMENT_TEAM` (or leave it blank and choose your team in Xcode for both targets). `BUNDLE_PREFIX` is already `com.audreybellegarde`.
3. On developer.apple.com → **Certificates, Identifiers & Profiles → Identifiers**, open **both** `com.audreybellegarde.pixelchicken` and `com.audreybellegarde.pixelchicken.widget`, and tick **WeatherKit** on the **Capabilities** tab *and* on the **App Services** tab; on the app's ID also tick **Declared Age Range**. Save. (It can take up to 30 minutes before the weather works.)
4. In this folder, run `xcodegen`, then open `PixelChicken.xcodeproj`.
5. Select your iPhone and press **Run** (⌘R).
6. Allow location **While Using the App or Widgets**.
7. Add the widgets: touch and hold the Home Screen → **Edit** → **Add Widget** → **Pixel Chicken**. For the Lock Screen: touch and hold the Lock Screen → **Customize** → **Lock Screen** → **Pixel Chicken**.

**Testing the Coop Pass:** when you run from Xcode, purchases use `PixelChicken.storekit`, so buying is free and fake. Xcode → **Debug → StoreKit → Manage Transactions** lets you delete the purchase and try again.

## Before you submit to the App Store

1. **App Store Connect → Apps → Pixel Chicken → Monetization → In-App Purchases → +**: type **Non-Consumable**, Product ID `com.audreybellegarde.pixelchicken.cooppass` (must match `CoopPass.productID`), name *Coop Pass*, a price, a description and a review screenshot (the Coop Pass screen).
2. Privacy and support pages: `https://kavaliere11-laudun.github.io/feather-and-field/pixel-chicken/privacy.html` and `…/support.html` (English and French, on the Feather & Field site). Give both to App Store Connect.
3. App Privacy questionnaire: **Data Not Collected**.
4. EU Digital Services Act: declare yourself a **trader** (selling the pass in the EU) and give an address or P.O. box, phone and email for the EU product page.
5. In Xcode: set the scheme to **Any iOS Device**, **Product → Archive**, then **Distribute App → App Store Connect**.

## Tweaks

| What | Where |
|---|---|
| Turn options on or off | `Features` in `Shared/PixelArt.swift` |
| Special days, countries and their dates | `Shared/Occasions.swift`, `Shared/Settings.swift` |
| Meal times | `DayContext.lunch` and `DayContext.dinner` in `Shared/ChickenBehaviour.swift` |
| Egg time window | `eggMinute` in `DayContext.init` |
| Colours and pixel art | `Palette`, `Sprite` and `SkyPhase` in `Shared/PixelArt.swift` |
| What counts as hot or windy | `WeatherKind.init` in `Shared/WorldData.swift` |
| How often weather refreshes | `WeatherClient.maxAge` and `Provider.refreshAfter` |

## Notes

- Her position changes once a minute and slides smoothly between spots. The small movements (blinks, pecks, z's, rain, snow) play every second using the live-clock trick above. iOS may pause them when the widget isn't on screen, or in Low Power Mode.
- Your location is stored rounded to about 1 km and is only sent to Apple Weather (WeatherKit) to get the forecast.
- WeatherKit includes 500,000 calls a month with the Apple Developer Program. The app shows the required Apple Weather mark and data-sources link (main screen and Settings).
- `App/PrivacyInfo.xcprivacy` and `Widget/PrivacyInfo.xcprivacy` declare the one "required reason" API used (UserDefaults, shared through the App Group).
- If you're on a free Apple account, App Groups may not be available. A paid developer account works fine.
