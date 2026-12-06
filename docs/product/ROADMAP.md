# Roadmap

Maintained by the architect (see `ARCHITECT.md`). Owner edits welcome.

## Now (building; the builder picks its own steps every three hours)

- Course designer tools and MCP (`COURSE_DESIGNER.md`): where-is-taught now shows grammar rules, lesson texts, Mayo speakers' clips and how learners review each word; "what learners miss" covers genders, plurals and genitives. The builder keeps extending them.
- #78 Mayo forms substitution: shipped 2026-12-03 (Open links, vocabulary notes); owner to add pairs.

## Next (proposed 2026-12-06, all `auto`, lens 5)

1. #357 Send server errors to Sentry, without learners' personal data
2. #358 A weekly drill that proves the database backup restores
3. #359 /up fails when the database can't be read
4. #360 Deploy only after CI passes on main, then check the live app answers
5. #361 Pin GitHub Actions to commit SHAs (the Fly token runs `@master` code)
6. #362 Content-Security-Policy (report-only first) and Permissions-Policy

## Shipped since the last roadmap (2026-11-29 to 2026-12-06)

- Last week's lens 4 proposals, all six: #314 editor JS only on editing pages, #315 SortableJS self-hosted, #316 year-long asset caching, #317 audio loads on play, #318 stable recording addresses, #319 saved lessons keep recordings offline.
- Reliability and security, by the builder: #324 hung deploys fail after 20 min, #326 websocket-driver fix and bundler-audit in CI, #341 MCP refuses tokens of former admins.
- Learner: #331 minutes-spoken milestone; #351/#353/#355 course list shows where you are, Next/Previous skip drafts, empty lessons show as opened.
- Course design: #78/#334 Mayo forms, #336/#338/#339/#344 where-is-taught, #346 plurals and genitives learners miss.

## Later (ideas not yet worth a proposal)

- Signed-in devices: sessions are permanent cookies that never expire (`authentication.rb`); a "your devices" list with sign-out of others, plus idle expiry (expiring existing sessions would sign people out, so that part is a `data-change`).
- Enforce the CSP once #362's report-only period is clean.
- Background jobs run on the in-process async adapter (only the password-reset email today); move to Solid Queue once anything heavier is queued.
- Daily review offline: answers given without a connection are kept on the phone and sent when it's back.
- `solid_cache` is in the Gemfile but production has no `cache_store`; only worth it once a slow page is measured (Sentry tracing after #357 can measure it).
- Grammar rules (not only exercises) in the same review queue as vocabulary and phrases.
- Gentle reminders (web push) once installed.
- Live-app audit of signed-in pages: the architect's sandbox still has no learner account, and the Fly connector needs the owner to sign in again, so Fly secrets (e.g. `BUCKET_NAME`) couldn't be checked (2026-12-06).

## Lens log

| Week of | Lens | Proposals |
|---|---|---|
| 2026-11-08 | 1. Core learning loop and pedagogy (+ foundations) | #41, #42, #43, #44 |
| 2026-11-15 | 2. Mobile UX and onboarding | #95, #96, #97, #98, #99 |
| 2026-11-22 | 3. Listening and speaking | #236, #237, #238, #239, #240, #241 |
| 2026-11-29 | 4. Performance and offline | #314, #315, #316, #317, #318, #319 |
| 2026-12-06 | 5. Security and reliability | #357, #358, #359, #360, #361, #362 |
