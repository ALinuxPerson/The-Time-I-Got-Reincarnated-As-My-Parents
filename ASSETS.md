# Asset Production List

Art direction: cozy pixel-art warmth blended with hand-drawn monochrome sketchbook ink, soft pastel accents, and generous white margins.

---

## 1. Core Illustrations (Currently Using Placeholders)

Replace these placeholder files in `assets/images/` with final artwork:

| File | Aspect / Size | Used In | Description |
| --- | --- | --- | --- |
| `assets/images/banner.gif` | `2304×1368` | Title Screen (`HomeScreen`) | Animated title screen banner. |
| `assets/images/background.png` | `3640×2048` | Game screen and Life Board | Pixel-art sky and meadow background. |
| `assets/images/crosswalk_rain.jpg` | 16:9 (`1280×720`) | Intro Death & Mirrored Ending (`OnboardingScreen`, `EndingScreen`) | Classic isekai rainy night crosswalk: wet asphalt, glowing pedestrian signal, approaching delivery truck headlights in pixel rain. |
| `assets/images/ending_dream_achieved.jpg` | 16:9 (`1280×720`) | Ending A & finished Life Board (`EndingScreen`, `LiveRoadmapScreen`) | Golden-hour hillside meadow overlooking a peaceful pixel town with floating lanterns and a sketchbook on a bench. |
| `assets/images/ending_dream_unfulfilled.jpg` | 16:9 (`1280×720`) | Ending B & finished Life Board (`EndingScreen`, `LiveRoadmapScreen`) | Quiet bedroom window at dusk with rain streaks, warm desk lamp, closed dusty notebook, bittersweet blue-gray palette. |

---

## 1b. Parents-Meet Cutscene Illustrations

Three matching ImageGen illustrations at `1280×720`, using the rainy crosswalk artwork as a style reference.

| File | Memory |
| --- | --- |
| `assets/images/parents_meet_1.webp` | Before You Were Born. Two strangers reach for the same umbrella under a rainy storefront awning. |
| `assets/images/parents_meet_2.webp` | Two Strangers. The couple talk over two steaming cups by a rainy café window. |
| `assets/images/parents_meet_3.webp` | A Shared Promise. They walk home hand in hand under warm streetlamps. |

---

## 2. Character Portraits (Currently Using Placeholders)

Square character portraits in `assets/images/`:

| File | Life Stage | Used In | Description |
| --- | --- | --- | --- |
| `assets/images/child_happy.svg` | Infancy / Early Childhood / Childhood (0–10) | Game screen, onboarding, and Life Board | Pixel-art happy character sprite. |
| `assets/images/child_wah.svg` | Infancy / Early Childhood / Childhood (0–10) | Game screen, onboarding, and Life Board | Pixel-art crying character sprite for sad, anxious, or quiet moods. |
| `assets/images/portrait_teen.jpg` | Pre-Teen / Teenager (11–17) | Memory Album / Future Portrait Views | Thoughtful teenager with dark bangs and oversized sweater/hoodie. |
| `assets/images/portrait_adult.jpg` | Young Adult / Adulthood (18+) | Memory Album / Future Portrait Views | Warm, wistful young adult in a simple cozy jacket. |

---

## 2b. Main Choice Screen Character Sprites

`GameScreen` uses the full-body WebPs in `assets/images/window/` over `assets/images/background.png`. The files follow `{character}_{stage}_{pose}.webp`. The `undisclosed` character represents Would rather not say and is also used for older saves with an unspecified value.

| Age | PNG sprite sheet in `assets/images/window/spritesheets/` | Columns, left to right | Rows, top to bottom |
| --- | --- | --- | --- |
| Infancy (0–2) | `infancy.png` | `boy`, `girl`, `nonbinary`, `undisclosed` | Idle, happy, cry |
| Childhood (3–10) | `childhood.png` | `boy`, `girl`, `nonbinary`, `undisclosed` | Idle, happy |
| Teen (11–17) | `teen.png` | `nonbinary`, `undisclosed` | Idle, happy |
| Adult (18+) | `adult.png` | `boy`, `girl`, `nonbinary`, `undisclosed` | Idle, happy |

Each generated frame occupies a `192×336` cell. The existing `boy_teen_{idle,happy}.webp` and `girl_teen_{idle,happy}.webp` each loop over six frames. The game uses the happy pose for happy and proud moods, the cry pose for quiet, anxious, and sad moods during infancy, and idle for the remaining moods.

---

## 3. Audio Assets

Currently in `assets/audio/`:

| File | Format | Status | Description |
| --- | --- | --- | --- |
| `assets/audio/car_crash.wav` | 44.1kHz Mono WAV (3.2s) | Placeholder synthesized | Tire screech, impact and falling glass on the intro accident beat (`OnboardingScreen`). Impact lands 1.2s in. |
| `assets/audio/rain_loop.wav` | 22kHz Mono WAV (6s loop) | Placeholder synthesized | Rain from the crosswalk opening through the intro accident (`OnboardingScreen`). |
| `assets/audio/parents-meet.mp3` | MP3 | User-provided | “Your Love” by Juris, piano cover by Gerard Chua, from Memory 1 through the reincarnation scene (`OnboardingScreen`). |
| `assets/audio/typewriter_blip.wav` | 22kHz Mono WAV (~26ms) | Placeholder synthesized | Undertale-style per-letter dialogue voice blip played on each character in `TypewriterText`. |

---

## 4. Planned / Nice-to-Have Polish Assets

Not yet wired into the app, recommended for final release:

- **App Icon (`1024×1024` PNG)** — Custom macOS, iOS, and Android launcher icon (e.g., an umbrella inside a pixel sketchbook frame).
- **Mood Expression Variants** — Optional alternate expressions (`happy`, `anxious`, `sad`, `quiet`) per life stage if portraits are expanded on the Life Board.
- **Scenario Vignette Sketches** — Minimalist small ink doodles for key themes (`Attachment`, `Curiosity`, `Academics`, `Freedom`, `Ambition`, `Legacy`).
- **Additional Audio SFX & BGM:**
  - `assets/audio/white_space_bgm.ogg` — Sparse, gentle piano/music-box loop (quiet, open mood).
  - `assets/audio/choice_select.wav` — Soft paper-tap or wooden click when selecting a parenting choice.
  - `assets/audio/headlights_impact.wav` — Subtle dramatic cutoff/flash transition to white.
- **Bundled Fonts (`assets/fonts/`)** — Bundle `PatrickHand-Regular.ttf` and `VT323-Regular.ttf` locally so typography never depends on runtime Google Fonts fetching when offline.
