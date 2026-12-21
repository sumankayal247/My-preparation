# NTPC: Swipe to Master

### 👉 Open the app: **https://sumankayal247.github.io/My-preparation/**

On your phone, open that link, then install it (Android: Chrome menu → *Install app*; iPhone: Safari Share → *Add to Home Screen*).

An adaptive, Reels-style revision feed for **RRB NTPC Graduate CBT-1** (target exam: 30 Dec 2026, configurable in Settings).
One card fills the screen; swipe up for the next one, forever. The app quietly works out what you need next.

* **Local-first PWA**: installs on a phone or laptop, works offline, no account needed.
* **Optional cloud sync** (Supabase): sign in on any device to share progress. Passwords are handled by Supabase Auth, never stored by the app.

## Run it

```bash
npm install
npm run dev        # http://localhost:5173
npm test           # 40 tests: engine, content bank, storage, sync merge, UI flows
npm run build      # static site in dist/
```

## Use it on your phone

1. Open the deployed address (GitHub Pages, see below) in Chrome (Android) or Safari (iPhone).
2. Android: menu → **Install app**. iPhone: Share → **Add to Home Screen**. It then opens full-screen and works offline.

Deploying: push to `main`; `.github/workflows/deploy.yml` tests, builds and publishes to GitHub Pages
(repo **Settings → Pages → Source: GitHub Actions**, once).

## Cloud sync (optional)

1. Create a free Supabase project and run [`supabase/schema.sql`](supabase/schema.sql) in its SQL editor. Step-by-step prompt for the Claude browser extension: [`docs/SUPABASE_SETUP_PROMPT.md`](docs/SUPABASE_SETUP_PROMPT.md).
2. In the app: **Settings → Cloud sync**, paste the Project URL and the *anon / publishable* key, create an account.
3. Sign in the same way on your other device. Progress is merged (answers from both devices are kept).

Only this is stored per user: display name, concept strengths/weaknesses, which cards were seen, recent answers, bookmarks, settings.
Row-level security means each user can read and write only their own row. Never paste a `service_role` key anywhere.

## How the learning works

* **Teach, then test.** Every fact/formula/explainer links to retrieval questions and a check is scheduled 4–8 cards later with a *different* question.
* **Wrong, timed out, or guessed** → the concept becomes *Not learned yet* / *Needs repair*, is re-taught from another angle, and returns after several other cards.
* **Mastery is earned**: confident correct answers on separate review occasions, on at least two different questions, spread over a day or more. A view or “Got it” is exposure only; a skip is unassessed.
* **Feed mix** starts at 50% weak / 25% due / 15% new high-priority / 10% exploration + maintenance, and adapts (deadline mode, repair backlog, untouched syllabus).
* Tunable numbers live in [`src/engine/config.ts`](src/engine/config.ts); logic is in `src/engine/` with no React.

## Content honesty

* All questions are **original practice** items (many seeded from the revision pack in `RRB_NTPC_Graduate_CBT1_High_Probability_Revision.md`). No past-paper year, shift or official answer key is claimed.
* Current-affairs cards came from the revision pack and were web-checked on 21 Dec 2026 (Budget, Skyroot Vikram-1, GSLV-F18/NVS-03, NaMo Green Rail, Asian Games, Padma, chess). They carry event and source dates: still confirm against PIB close to the exam.
* Data interpretation and non-verbal reasoning now have text-based cards only (tables, folding, counting, dice). Picture-based figure questions (mirror images, embedded figures) still need authored diagrams, so those sub-skills are not covered.
* The 2026-12-21 expansion (112 lessons and 208 questions, many tagged as reasoning “Trick:” shortcuts) was written from knowledge. All Maths answers were machine-checked and the General Awareness facts were checked on the web, but read the explanations and report any card that looks wrong with the ⚑ button.
* `Report a problem with this card` hides a card for good.
