# Roadmap

Maintained by the architect (see `ARCHITECT.md`). Owner edits welcome.

## Now (building; the builder picks its own steps every three hours)

- Course designer tools and MCP (`COURSE_DESIGNER.md`): the read side is nearly complete (what-learners-miss, what-learners-can't-follow, recordings-to-review, flagged-replies, repeated-words). The write side is this week's lens.
- #367 Enforce the CSP: blocked until 2026-12-21 (two weeks of clean reports).
- #401 Sentry 6.7 to 7.3 (major bump): prepared, waiting for the owner's review (#441 is Dependabot's version of the same bump).

## Next (proposed 2026-12-20, all `auto`, lens 7)

Production has 0 proposals, 0 slots, 0 learner questions and 0 flagged replies since November. The designer has tools but an empty queue, so this lens closes the loop.

1. #442 `create_proposal` MCP tool and a designer routine prompt, so the queue fills from the data
2. #443 Proposals: an Accept decision (status only)
3. #444 `respond` MCP tool: decide a proposal from the chat app
4. #445 Editor role: a designer's connector reaches only the course-design tools
5. #446 MCP OAuth accepts and advertises `offline_access` (ChatGPT connectors)
6. #447 Course design page: how much is waiting next to each tool

## Shipped since the last roadmap (2026-12-13 to 2026-12-20)

- Last week's lens 6 proposals, all six: #402 Irish marked `lang="ga"` on lessons and search, #403 quiz and review headings and Irish, #404 page titles, #405 no more "(see this lesson)" questions, #406 axe check in CI, #407 backup drill after each deploy and on Wednesdays.
- Accessibility follow-ups by the builder: #412 admin page titles, #413 Irish marked by language alone, #419 44 px tap areas on Quit, Start again and back links, #421 Figtree figures for big numbers.
- Learner: #427 Today shows whole phrases known, #431 phrases practised per week, #438 Your words page.
- Course design (MCP): #423 what_learners_cant_follow, #425 recordings_to_review, #429 flagged_replies.
- Security and dependencies: #435 Trix XSS fix, #433 minor bumps, #440 WebMock 5 (test only).

## Later (ideas not yet worth a proposal)

- Editors can open the course-design web pages, not only the connector (after #445).
- Slots: a `filled` status linked to the record that filled it, and `fill_slot` from the connector (worth it once drafts actually carry slots; 0 open today).
- Closing the loop with native speakers: tell the Abairt speaker when their answer to a learner's question became part of the course, and credit them by name on the learner's question (needs an Abairt-side endpoint; check with the owner first).
- Idle expiry of signed-in sessions (expiring existing sessions signs people out, so that part is a `data-change`).
- Background jobs run on the in-process async adapter; move to Solid Queue once anything heavier is queued.
- `solid_cache` without a production `cache_store`; only once a slow page is measured.
- Grammar rules (not only exercises) in the same review queue as vocabulary and phrases.
- Gentle reminders (web push) once installed.
- Rich-text lesson notes mix Irish and English with no `lang`; marking the Irish inside them needs an editor-side tool, not a guess.
- The Fly and Sentry connectors still need the owner to sign in again (refused again 2026-12-20), so production errors couldn't be checked.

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
