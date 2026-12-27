# Roadmap

Maintained by the architect (see `ARCHITECT.md`). Owner edits welcome.

## Now (building; the builder picks its own steps every three hours)

- #367 Enforce the CSP: still `blocked`. Its new route (#463: CSP reports to Sentry) can't work yet, because no Sentry project exists for the app. #364 left creating it, and the `SENTRY_DSN`, to the owner, and Sentry has no events from the app in 90 days.
- #401 Sentry 6.7 to 7.3 (major bump): prepared, waiting for the owner's review (#441 is Dependabot's version of the same bump).

## Next (proposed 2026-12-27, all `auto`, lens 8)

The app tracks a lot of progress (milestones, Your words, Your phrases, Your weeks), but it doesn't yet close the daily loop, notice a learner coming back, or say what they can do. This batch does that without streaks or guilt.

1. #485 Today: say when you've done the minutes you picked
2. #486 Back after a break: Today greets you and asks for one review round, most-forgotten first
3. #487 Your weeks: a calendar of the days you practised, with no streak
4. #488 Today: what you can do now, in plain words, from the milestones you've reached
5. #489 Usage page: days active per learner, return within a week of joining, and listening per week

## Shipped since the last roadmap (2026-12-20 to 2026-12-27)

- Last week's lens 7 proposals, all six: #442 `create_proposal`, #443 the Accept decision, #444 `respond`, #445 the editor role, #446 `offline_access`, #447 counts on the Course design page.
- Builder's own steps:
  - Course design: #455 editors can open the Course tools page; #481 `search_abairt` finds Mayo speakers' real usage of a word.
  - Learners: #473 and #483 Your phrases (known, with audio); #475 noun gender, plural and genitive on Your words; #479 hear each word.
  - Drafts kept away from learners: #457, #459, #465, #466, #467, #471.
  - Security: #461 bootsnap and rdoc; #463 CSP reports to Sentry.
  - Dependencies: #477 minor bumps.

## Later (ideas not yet worth a proposal)

- Slots: a `filled` status linked to the record that filled it, and `fill_slot` from the connector (worth it once drafts actually carry slots; 0 open today).
- Closing the loop with native speakers: tell the Abairt speaker when their answer to a learner's question became part of the course, and credit them by name on the learner's question (needs an Abairt-side endpoint; check with the owner first).
- Idle expiry of signed-in sessions (expiring existing sessions signs people out, so that part is a `data-change`).
- Background jobs run on the in-process async adapter; move to Solid Queue once anything heavier is queued.
- `solid_cache` without a production `cache_store`; only once a slow page is measured.
- Grammar rules (not only exercises) in the same review queue as vocabulary and phrases.
- Gentle reminders (web push) once installed. Needs VAPID keys stored as a secret and a recurring job (there is no scheduler yet, only the async adapter). The builder can't set Fly secrets, so this waits until it can.
- A forecast strip (reviews due over the next 7 days) on Your words. `QuizReview.forecast_for` already computes today, tomorrow and the week.
- Rich-text lesson notes mix Irish and English with no `lang`; marking the Irish inside them needs an editor-side tool, not a guess.
- The Sentry connector works again (2026-12-27), but the app has no Sentry project, so there is nothing to read. The Fly connector still needs the owner to sign in again.

## Lens log

| Week of | Lens | Proposals |
|---|---|---|
| 2026-11-08 | 1. Core learning loop and pedagogy (+ foundations) | #41, #42, #43, #44 |
| 2026-11-15 | 2. Mobile UX and onboarding | #95, #96, #97, #98, #99 |
| 2026-11-22 | 3. Listening and speaking | #236, #237, #238, #239, #240, #241 |
| 2026-11-29 | 4. Performance and offline | #314, #315, #316, #317, #318, #319 |
| 2026-12-06 | 5. Security and reliability | #357, #358, #359, #360, #361, #362 |
| 2026-12-13 | 6. Accessibility and design polish | #402, #403, #404, #405, #406, #407 |
| 2026-12-20 | 7. Contributor and editor workflows | #442, #443, #444, #445, #446, #447 |
| 2026-12-27 | 8. Retention, habit and progress | #485, #486, #487, #488, #489 |
