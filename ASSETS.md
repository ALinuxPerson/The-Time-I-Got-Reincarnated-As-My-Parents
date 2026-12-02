# Asset Production List

Art direction: **Stardew Valley × OMORI** — cozy pixel-art warmth blended with hand-drawn monochrome sketchbook ink, soft pastel accents, and generous White Space.

---

## 1. Core Illustrations (Currently Using Placeholders)

Replace these placeholder files in `assets/images/` with final artwork:

| File | Aspect / Size | Used In | Description |
| --- | --- | --- | --- |
| `assets/images/banner.gif` | `2304×1368` | Title Screen (`HomeScreen`) | Animated title screen banner. |
| `assets/images/background.png` | `3640×2048` | Game screen and Life Board | Pixel-art sky and meadow background. |
| `assets/images/crosswalk_rain.jpg` | 16:9 (`1280×720`) | Intro Death & Mirrored Ending (`OnboardingScreen`, `EndingScreen`) | Classic isekai rainy night crosswalk: wet asphalt, glowing pedestrian signal, approaching delivery truck headlights in pixel rain. |
| `assets/images/parents_meet_1.svg` | 16:9 (`1280×720`) | Intro Parents-Meet Cutscene (`OnboardingScreen`) | Rainy storefront awning where your young parents first reach for the same forgotten umbrella. |
| `assets/images/parents_meet_2.svg` | 16:9 (`1280×720`) | Intro Parents-Meet Cutscene (`OnboardingScreen`) | Cozy corner café table with two steaming cups and a rainy window as they talk and laugh. |
| `assets/images/parents_meet_3.svg` | 16:9 (`1280×720`) | Intro Parents-Meet Cutscene (`OnboardingScreen`) | Evening walk side-by-side under warm streetlamps, sharing a quiet promise before you are born. |
| `assets/images/ending_dream_achieved.jpg` | 16:9 (`1280×720`) | Ending A & finished Life Board (`EndingScreen`, `LiveRoadmapScreen`) | Golden-hour hillside meadow overlooking a peaceful pixel town with floating lanterns and a sketchbook on a bench. |
| `assets/images/ending_dream_unfulfilled.jpg` | 16:9 (`1280×720`) | Ending B & finished Life Board (`EndingScreen`, `LiveRoadmapScreen`) | Quiet bedroom window at dusk with rain streaks, warm desk lamp, closed dusty notebook, bittersweet blue-gray palette. |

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

The game uses `assets/images/background.png` behind the character. Standing sprites for ages 3+ remain in `assets/images/window/`:

| File | Aspect / Size | Variant | Description |
| --- | --- | --- | --- |
| `assets/images/window/standing_childhood.png` | 5:9 (`500×900`, transparent PNG) | Age: Childhood (3–10) | Full-height standing child portrait in striped sweater and sneakers in the left fourth of `GameScreen`. |
| `assets/images/window/standing_teen.png` | 5:9 (`500×900`, transparent PNG) | Age: Teen (11–17) | Full-height standing teen portrait in oversized hoodie in the left fourth of `GameScreen`. |
| `assets/images/window/standing_adult.png` | 5:9 (`500×900`, transparent PNG) | Age: Adult (18+) | Full-height standing young adult portrait in long coat holding a sketchbook in the left fourth of `GameScreen`. |
| `assets/images/window/boy_teen_{idle,happy}.webp` | `154×367`, animated WebP, 6 frames | Age: Teen (11–17), Male | Schoolboy in a blazer. `happy` shows for happy and proud moods, `idle` otherwise. |
| `assets/images/window/girl_teen_{idle,happy}.webp` | `137×219`, animated WebP, 6 frames | Age: Teen (11–17), Female | Schoolgirl with a ribbon and pleated skirt. Same mood rule. Other sex choices keep `standing_teen.png`. |

---

## 3. Audio Assets

Currently in `assets/audio/`:

| File | Format | Status | Description |
| --- | --- | --- | --- |
| `assets/audio/car_crash.wav` | 44.1kHz Mono WAV (3.2s) | Placeholder synthesized | Tire screech, impact and falling glass on the intro accident beat (`OnboardingScreen`). Impact lands 1.2s in. |
| `assets/audio/rain_loop.wav` | 22kHz Mono WAV (6s loop) | Placeholder synthesized | Rain from the crosswalk opening through the intro accident (`OnboardingScreen`). |
| `assets/audio/typewriter_blip.wav` | 22kHz Mono WAV (~26ms) | Placeholder synthesized | Undertale-style per-letter dialogue voice blip played on each character in `TypewriterText`. |

---

## 4. Planned / Nice-to-Have Polish Assets

Not yet wired into the app, recommended for final release:

- **App Icon (`1024×1024` PNG)** — Custom macOS, iOS, and Android launcher icon (e.g., hanging black lightbulb inside a pixel sketchbook frame).
- **Mood Expression Variants** — Optional alternate expressions (`happy`, `anxious`, `sad`, `quiet`) per life stage if portraits are expanded on the Life Board.
- **Scenario Vignette Sketches** — Minimalist small ink doodles for key themes (`Attachment`, `Curiosity`, `Academics`, `Freedom`, `Ambition`, `Legacy`).
- **Additional Audio SFX & BGM:**
  - `assets/audio/white_space_bgm.ogg` — Sparse, gentle piano/music-box loop (OMORI White Space mood).
  - `assets/audio/choice_select.wav` — Soft paper-tap or wooden click when selecting a parenting choice.
  - `assets/audio/headlights_impact.wav` — Subtle dramatic cutoff/flash transition into White Space.
- **Bundled Fonts (`assets/fonts/`)** — Bundle `PatrickHand-Regular.ttf` and `VT323-Regular.ttf` locally so typography never depends on runtime Google Fonts fetching when offline.
