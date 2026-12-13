# Roadmap

Maintained by the architect (see `ARCHITECT.md`). Owner edits welcome.

## Now (building; the builder picks its own steps every three hours)

- Course designer tools and MCP (`COURSE_DESIGNER.md`): what-learners-miss now covers words, phrases, genders, plurals, genitives and exercises; repeated-words shows words taught more than once. The builder keeps extending them.
- #367 Enforce the CSP: blocked until 2026-12-21 (two weeks of clean reports).
- #401 Sentry 6.7 to 7.3 (major bump): prepared, waiting for the owner's review.

## Next (proposed 2026-12-13, all `auto`, lens 6)

1. #402 Irish on the lesson page and in search marked as Irish (`lang="ga"`)
2. #403 Quiz and daily review: Irish marked as Irish, a heading on each question
3. #404 Each page has its own title
4. #405 Quiz and review stop asking words glossed only "(see this lesson)" (outside the lens: broken flow)
5. #406 CI axe check of the main pages, last three findings fixed
6. #407 Backup drill after each deploy and on Wednesdays (outside the lens: the first scheduled run was skipped)

## Shipped since the last roadmap (2026-12-06 to 2026-12-13)

- Last week's lens 5 proposals, all six: #357 Sentry, #358 backup drill, #359 /up checks the database, #360 deploy after CI, #361 Actions pinned to SHAs, #362 CSP report-only and Permissions-Policy.
- Learner, by the builder: #372 Today remembers your time, #374 Your devices (sign out of others), #376 new words per week, #380 review answers kept offline and sent later, #384 lesson word list says which other lessons teach a word, #388 review says which lesson each answer is from.
- Accessibility: #378 dark-mode search highlights, labelled editor fields.
- Course design: #382/#385 words taught more than once, #390 phrases learners miss, #392/#397/#399 what_learners_miss (MCP) for words, phrases, genders, plurals, genitives and exercises; #371 Tourmakeady scoping.

## Later (ideas not yet worth a proposal)

- Idle expiry of signed-in sessions (the devices list shipped in #374; expiring existing sessions would sign people out, so that part is a `data-change`).
- Enforce the CSP once #362's report-only period is clean.
- Background jobs run on the in-process async adapter (only the password-reset email today); move to Solid Queue once anything heavier is queued.
- `solid_cache` is in the Gemfile but production has no `cache_store`; only worth it once a slow page is measured (Sentry tracing after #357 can measure it).
- Grammar rules (not only exercises) in the same review queue as vocabulary and phrases.
- Gentle reminders (web push) once installed.
- Tap targets: back links, "Quit" and "Start again" are 20 px tall (they pass WCAG 2.5.8's spacing exception but fall short of the 44 pt Apple and 48 dp Android guidance); worth a slice once #406 is in.
- Stat numbers on Today use Young Serif, whose zero reads like a capital O ("O words known"); try Figtree tabular figures for the numbers.
- Rich-text lesson notes mix Irish and English with no `lang`; marking the Irish inside them needs an editor-side tool, not a guess.
- Signed-in audits now run against a local copy with seeds (2026-12-13). The Fly and Sentry connectors need the owner to sign in again, so production errors and Fly secrets couldn't be checked.

## Lens log

| Week of | Lens | Proposals |
|---|---|---|
| 2026-11-08 | 1. Core learning loop and pedagogy (+ foundations) | #41, #42, #43, #44 |
| 2026-11-15 | 2. Mobile UX and onboarding | #95, #96, #97, #98, #99 |
| 2026-11-22 | 3. Listening and speaking | #236, #237, #238, #239, #240, #241 |
| 2026-11-29 | 4. Performance and offline | #314, #315, #316, #317, #318, #319 |
| 2026-12-06 | 5. Security and reliability | #357, #358, #359, #360, #361, #362 |
| 2026-12-13 | 6. Accessibility and design polish | #402, #403, #404, #405, #406, #407 |
