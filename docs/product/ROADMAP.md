# Roadmap

Maintained by the architect (see `ARCHITECT.md`). Owner edits welcome.

## Now (building; the builder picks its own steps every three hours)

- #78 Mayo forms substitution: list, lesson panel, exercises and course-wide view shipped; owner to add pairs.
- Course designer tools and MCP (`COURSE_DESIGNER.md`): proposals, idea inbox, gaps reports, where-is-taught, duplicates, words used before they're taught, and the matching MCP tools are live; the builder keeps extending them.

## Next (proposed 2026-11-29, all `auto`, lens 4)

1. #314 Load the rich-text editor only on editing pages (sign-in is 665 KB / 4.7 s on Fast 3G today)
2. #315 Serve SortableJS from our own address, not jsDelivr
3. #316 Cache fingerprinted CSS, JS and fonts for a year (Fly statics send max-age=0)
4. #317 Lesson and review audio loads when you press play
5. #318 Serve word recordings from a stable, cacheable app address
6. #319 Saved lessons keep their word recordings offline (after #318)

## Shipped since the last roadmap (2026-11-22 to 2026-11-29)

- Last week's lens 3 proposals, all six: #236 synthetic-voice and AI labels, #237 listen first, #238 Back 5 s, #239 speeds, #240 minutes spoken, #241 type what you hear.
- Listening and speaking: #250/#252 clips and lesson audio count as listening, #253 Heard as, #256 questions to listen for, #258 answer the tutor aloud, #274 hear any Irish in the tutor chat, #290 say whether you followed a recording.
- Learning loop and progress: #296 answered exercises as recall cards, #302 plurals and genitives in review, #306 genders in review; milestones #276, #292, #298, #304, #310.
- Course design: #262/#264/#268 learners' questions to native speakers and back, #270 slots on draft lessons, #280/#282/#283/#286 exercise answers, #278/#293/#299/#312 what learners miss; MCP #266, #272, #288.
- Security: #308 Ruby 3.4.13 (CVE), #307 dependency updates. #249 a failed deploy, fixed by a re-run.
- The builder was quiet from 2026-11-24 04:11 to 2026-11-29 09:15 UTC (no commits), then resumed.

## Later (ideas not yet worth a proposal)

- Daily review offline: answers given without a connection are kept on the phone and sent when it's back (after #319).
- Error and performance monitoring for this app: Sentry has no data from it (no SDK in the Gemfile), so production speed can't be measured server-side. Lens 5 next week.
- `solid_cache` is in the Gemfile but production has no `cache_store`; only worth it once a slow page is measured.
- Grammar rules (not only exercises) in the same review queue as vocabulary and phrases.
- Gentle reminders (web push) once installed.
- Live-app audit of signed-in pages: the architect's sandbox still has no learner account, so only public pages were measured (2026-11-29).

## Lens log

| Week of | Lens | Proposals |
|---|---|---|
| 2026-11-08 | 1. Core learning loop and pedagogy (+ foundations) | #41, #42, #43, #44 |
| 2026-11-15 | 2. Mobile UX and onboarding | #95, #96, #97, #98, #99 |
| 2026-11-22 | 3. Listening and speaking | #236, #237, #238, #239, #240, #241 |
| 2026-11-29 | 4. Performance and offline | #314, #315, #316, #317, #318, #319 |
