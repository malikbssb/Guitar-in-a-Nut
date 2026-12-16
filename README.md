# Guitar-in-a-Nut

A beginner's practice companion for the acoustic and electric guitar, built with **Flutter for the web**.
Tune with a live microphone pitch detector, learn chord shapes, read the fretboard, write a drum pattern, and test yourself.

School project — no install, and the microphone is read in the browser: the tuner never sends the audio it hears anywhere.

The optional accounts live in a shared database rather than in one browser. One name and one password, and the same account, the same role and the same numbers come back on whatever machine they are opened on.

## Screens

| Screen | What it does |
| --- | --- |
| **Tuner** | Real-time pitch detection from the microphone, laid out like a clip-on tuner: a `b` and a `#` at the two ends, the note in the middle, and the arrows filling the side the pitch sits on, pointing back towards the note. |
| **Chords** | 33 chord shapes grouped by the key they fit in, drawn as fret diagrams and demoed against the chosen scale. A scale list on the same page, with an expander that says what separates a scale from a mode and which of the eight on screen are the seven modes of the major scale. |
| **Neck** | Every note of the fretboard, one tap away. Highlights the notes of 8 common scales from any root. A zoom switch draws the board twice as large and lets it scroll sideways, which is what keeps the note names readable on a phone. |
| **Learn** | Short pages answering the questions beginners actually ask, led by a start-here banner that opens the from-scratch plan. |
| **Quiz** | Pick a level and a length: the round is drawn fresh from the questions that level allows, and Expert types the answer instead of picking one. |
| **Ear training** | No note names on screen — listen, guess, then read why you were right or wrong. Four modes, the same four levels, and a round of 5 to 20 sounds. |
| **Metronome** | Set the tempo, count the bar, choose the click sound: kick, tom, low tom, snare, cymbal, crash, bell, clap, cowbell and the three hi-hats come off real recordings — the drum set cuts, the two cymbals left to ring — and the stick stays synthesised. The low tom and the crash are another voice's file read back at a slower rate, not two more recordings. Beat one can be stressed, louder and a touch higher, or switched off for an even tick. The beats are booked on the browser's audio clock, so a lagging frame cannot push the click off the beat. |
| **Drum machine** | The same thirteen voices as lanes on a grid of sixteen steps — one bar of sixteenth notes. Tap the cells to write a pattern; it loops on the audio clock while you keep editing. Two Play buttons: the one by the tempo loops only the bar under the cursor, the one in the bar row runs the whole set in order, and the space bar starts or stops whichever is lit. Add a bar to write a second one, copy or delete what you have: the cards above the grid show where each bar's hits fall and which one is sounding. Three starter patterns, the page opens with the rock beat already written, and up to eight finished sets save on the site under names you choose. |
| **Statistics** | The shared account. A name and a password make one account for the whole site, and every round you finish in QUIZ or EAR TRAINING is filed under it with its level, its score and the questions you missed. The page reads that back as one accuracy, the round you go back to and what you trip on most. An account the database marks as the teacher gets two cards more: accuracy per level across every player on the site, and a line per player. Saved drum sets stay the player's own — the teacher does not see them. |
| **From scratch** | The plan a total beginner follows: four things, in order, each with the page that teaches it. It sits on top of LEARN as a banner rather than as another menu entry. |
| **Theory** | Optional intro page for visitors who want the fundamentals first. |

## Interface

The app ships in **English and French** and in **dark and light** themes, both switchable from the settings button in the corner.
Only the interface is translated, and the French side is a machine pass nobody has proofread, so the settings sheet says so and points back at English.
The layout adapts from a phone to a wide desktop window: below 640 px the navigation rail collapses to icons and the tagline drops under the header.
The space bar starts and stops whatever is running — the metronome click or the drum machine — from any screen.

| Home | Chords | Neck | Quiz |
| --- | --- | --- | --- |
| ![Home](shots/h_home.png) | ![Chords](shots/h_chords.png) | ![Neck](shots/h_neck.png) | ![Quiz](shots/h_quiz.png) |

| Neck with a scale | Neck, 24 frets | Neck, zoomed | |
| --- | --- | --- | --- |
| ![Neck scale](shots/h_neck-scale.png) | ![Neck 24 frets](shots/h_neck24.png) | ![Neck zoomed](shots/h_neck-zoom.png) | |

| Ear training | Metronome | Drum machine | Learn |
| --- | --- | --- | --- |
| ![Ear training](shots/h_ear.png) | ![Metronome](shots/h_metronome.png) | ![Drum machine](shots/h_drum.png) | ![Learn](shots/h_learn.png) |

| Light theme | Start | From scratch | Chord lesson |
| --- | --- | --- | --- |
| ![Light theme](shots/h_light.png) | ![Start](shots/h_start.png) | ![From scratch](shots/h_roadmap.png) | ![Chord lesson](shots/h_learn-chord.png) |

| French | | | |
| --- | --- | --- | --- |
| ![French](shots/h_fr-home.png) | | | |

| Statistics | Saved beats on the machine |
| --- | --- |
| ![Statistics](shots/h_stats.png) | ![Saved beats](shots/h_drum-slots.png) |

| The strip at the height of a laptop window | |
| --- | --- |
| ![Narrow shell](shots/h_narrow.png) | All eight sections stay above the fold line of the corner buttons. |


## Tunings

Standard (E A D G B E), Drop D, Half step down, D standard, Drop C, DADGAD (modal), Open G (slide), Open D and Open E — 10 in total.
Every screen reacts: chord diagrams, the neck map and the tuner targets all follow the tuning picked in the header.

## Environment

| Requirement | Version used | Notes |
| --- | --- | --- |
| Flutter SDK | **3.47.9** (stable channel) | Provides the Dart SDK, the web tooling and `flutter run`. |
| Dart SDK | **3.13.7** | Bundled with Flutter — no separate install. The project requires `^3.13.7`. |
| Browser | Chrome or Edge | The app is developed and tested against these; `flutter run -d chrome` targets them directly. |
| Git | any recent | For cloning. |

The project targets **the web only**: `web/` is the sole platform folder, and there is no `android/` or `ios/` directory.
The tuner streams audio through the browser, so the app must be served over `https://` or `localhost` for the microphone to be granted.

Verify your setup before running anything:

```bash
flutter --version    # expect Flutter 3.47.x / Dart 3.13.x or newer
flutter doctor       # the "Chrome - web" line must be checked
```

If the web target is missing from `flutter doctor`, enable it once:

```bash
flutter config --enable-web
flutter precache --web
```

## Getting started

```bash
git clone https://github.com/malikbssb/Guitar-in-a-Nut.git
cd Guitar-in-a-Nut
flutter pub get
flutter run -d chrome
```

Prefer a local folder that already exists? Clone into it with a name of your choice:

```bash
git clone https://github.com/malikbssb/Guitar-in-a-Nut.git my-folder
```

The tuner asks for microphone access on first use.


## Checks and build

```bash
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

The output of `flutter build web` is a static site that can be hosted anywhere.
`--no-web-resources-cdn` keeps CanvasKit and its worker inside `build/web`
instead of fetching them from gstatic.com, which is what lets the page ship a
Content-Security-Policy that only allows its own origin.

## Shared database

The accounts, the rounds and the saved beats live in a Supabase project. Nothing has to be installed for that: the app ships with one project's address and publishable key, and both are readable in the bundle because the publishable key alone can see no table at all — every row is closed until a signed-in token asks for it.

To put the site on a project of your own:

1. Create the project, then in **Authentication** turn *Confirm email* off and set the minimum password length to **6**. The app has no emails, so a username is dressed in one that nothing is ever sent to (`ana@accounts.guitarinanut.app`), and confirmation would lock everyone out.
2. Open **SQL Editor > New query**, paste all of `supabase/schema.sql`, and run it. That writes the three tables, the row policies, the triggers and the grants.
3. Build against it:

```bash
flutter build web --release \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_...
```

4. Make an account in the app, then hand it the teacher role in the dashboard — the only way a role is ever set, since the API refuses to move one:

```sql
update public.profiles set role = 'admin' where username = 'Ana';
```

The secret key is never in this repository and never in the bundle; it only ever belongs in the dashboard.

## Hosting

`flutter build web` produces files and nothing else, so a scanner's security
headers — HSTS, `X-Content-Type-Options`, `X-Frame-Options` — belong to the host.
Wasmer Edge builds this site through its Git static provider, which writes its own
manifest: `sws.toml` at the branch root, `settings/config.toml`, and the `[fs]`
mounts with `-w /settings/config.toml` from Wasmer's CDN template all reached the
branch on 2026-12-16 and changed nothing in the live replies. Those three headers
would need `wasmer deploy` from the CLI instead of the Git flow.

What the page does control is `web/index.html`, which carries the
Content-Security-Policy and the referrer rule as meta tags the browser honours
without any help from the host. The policy is written around what the app actually
fetches: CanvasKit's wasm and worker, the drum samples, the recorder's blob urls
and one Supabase project. `frame-ancestors` is left out because a browser ignores
it inside a meta tag, and the build keeps `--no-web-resources-cdn` so a
`'self'`-only policy does not block the engine before it paints.

## Project layout

```
assets/
  clicks/                the eleven recorded drum files, 9–88 KB
lib/
  main.dart              theme, app root, intro and theory entry
  app_shell.dart         header, navigation rail, section switching
  accounts/              the signed-in account and its role, and the book that tells every page when either changes
  audio/                 plucked-string audio, the metronome and drum-machine Web Audio clocks (web + stub)
  chords/                chord list screen
  drum/                  the step-sequencer grid, the bar strip, the bars of a song, its three starter patterns and the saved sets
  l10n/                  English and French strings
  learn/                 beginner lessons: the page blocks, then the pages in groups of three
  metronome/             the click screen: tempo, bar length, voice chips
  models/                notes, tunings, chords, scales
  neck/                  fretboard map with scale highlighting
  quiz/                  quiz and ear-training screens, difficulty levels, the generated question pools
  roadmap/               the from-scratch plan, opened from the LEARN banner
  start/                 the beginner-or-not entry screen
  stats/                 the quiz log behind the rounds, and the statistics screen
  store/                 the one door to the shared database, the browser's own storage for the sign-in token, and the stand-in database the tests and the screenshots run on
  tuner/                 microphone pitch detector and tuner screen
  widgets/               nav rail, its drawn snare, metronome and neck glyphs, chord diagram, settings and theme buttons
shots/                   screenshots used above
supabase/
  schema.sql             the tables, the row policies and the grants: pasted once into the dashboard's SQL editor, and the whole of the server side
sws.toml                 the header settings the host ignores: see Hosting below
test/                    widget tests, one file per area (models, audio, shell, tuner,
                         chords and neck, quiz, ear training, learn, metronome, drum
                         machine, accounts and statistics)
                         sharing helpers.dart, plus the i18n guard
tool/                    audio_input.dart reads a WAV, AIFF or mp3 one-shot
                         (decode_mp3.dart borrows Chrome's decoder for the last),
                         trim_clicks.dart cuts it to a click,
                         probe_click.dart measures a new sample before it is named
```

`lib/preview.dart`, `serve_preview.dart` and `capture_shots.dart` are development-only helpers: the first renders a single screen headlessly, the second serves that build, and the third drives a headless Chrome through the DevTools protocol to write the `shots/` images. They are not part of the app.

```bash
flutter build web --target lib/preview.dart --output build/preview
dart run serve_preview.dart build/preview 8099   # in one terminal
dart run capture_shots.dart                       # in another
```

## Stack

Flutter 3.47 (stable) on Dart 3.13.7, with `record` ^7.1.2 for microphone capture, `web` ^1.1.1 for the browser APIs, `http` ^1.6.0 for the calls to the shared database and `flutter_lints` ^6.0.0 for the analysis rules. No analytics and no tracking: the only server is the Supabase project described above, and `supabase/schema.sql` is the whole of it.
