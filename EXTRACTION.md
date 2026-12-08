# EXTRACTION.md — Mayo Irish lesson extraction conventions

This repo drives the nightly extraction of lessons from three DIAS dialect
monographs into the mayo-irish-app (https://mayo-irish-app.fly.dev). One
routine run = one queue unit = one **draft** lesson. A human reviews and
publishes in the admin. Read this whole file before touching anything.

## 1. Sources & repo layout

```
scans/erris_front/   pp. iii–49   from Irish_of_Erris_1_1.pdf
scans/erris_1_2/     pp. 50–131   from Irish_of_Erris_1_2.pdf
scans/erris_3/       pp. 132–189  from Irish_of_Erris__3.pdf
scans/erris_4/       pp. 190+     from Irish_of_Erris__4.pdf
scans/foxford/       full book    FoxfordNOTES_ON_A_MAYO_DIALECT.pdf
scans/tourmakeady/   pp. v–171    tourmaceady_1..4.pdf (whole book); part1/docx = OCR aid
scans/MANIFEST.yml   generated: every source file, hash, pages, status
                     (`bin/rails extraction:manifest`; see §6a)
extraction_queue.yml
EXTRACTION.md        (this file)
reports/             one report per run
```

Upstream: all scans come from https://github.com/seaininoceallaigh —
repos `irishoferris`, `Foxford-Irish`, `The-Irish-of-Tourmakeady`. (The
fourth repo, `proof-of-trace`, is an unrelated web page — not a source.)

One-time setup notes:
- Upstream `irishoferris` holds **four distinct** files: `1.1`, `1.2`, `3`,
  `4`. An earlier note in this file claimed the `1_1 / _1_11 / _1_12`
  variants were byte-identical; that is **wrong for `1.2`**, which is a
  different scan covering pp. 50–131. Do not dedupe them by name.
- As currently downloaded (2026-08-02) **every file is a real PDF**;
  `pdftoppm` works on all of them. Historically some "PDFs" were ZIP
  archives of JPEG spreads — if `pdftoppm` ever fails with syntax errors,
  do `unzip <file> -d scans/<dir>/` and treat the dir as spreads.
- Each PDF page is **one two-page spread** (A4 landscape), left page even,
  right page odd.
- `erris_front` (32 spreads): spread 1 = title page; last spread = pp. 48–49.
- `erris_1_2` (41 spreads): spread `N` = printed pp. `48+2N` and `49+2N`
  — verified exact at N=1 (50–51), N=20 (88–89), N=41 (130–131), no drift.
- `erris_3`: 29 spreads; spread `N` ≈ printed pp. `130+2N` and `131+2N`
  (so 20 ≈ 170–171, 28 = 186–187). **Always verify against the printed
  page numbers on the image** and adjust ±2 spreads.
- `erris_4`: spreads in order; locate by printed page numbers. Foxford is a
  real PDF; rasterise pages as needed.
- Erris pp. iii–189+ are now **fully covered** by the four Erris scans;
  there is no longer a gap at pp. 50–131. Still never invent content for
  any page you cannot see.
- `tourmakeady` holds six files: `tourmaceady_1..4.pdf` (19/21/21/29 pp.),
  `tourmaceady_part1.pdf` (11 pp.) and `tourmaceady_201.docx`. The docx is
  upstream's `tourmaceady%201.docx` (i.e. "tourmaceady 1.docx"); the name
  here keeps the spelling the queue already uses. Scoped 2026-12-08:
  - The four `tourmaceady_N.pdf` files are real PDFs (Xerox scans, no text
    layer), one two-page spread per PDF page, together the **whole book**
    with no gaps: de Búrca, *The Irish of Tourmakeady, Co. Mayo: A Phonemic
    Study* (DIAS, reprint 1970).
  - `tourmaceady_1` (19 spreads): 1 = title, 2–3 = contents, 4 = pp.
    viii–ix (preface), 5 = pp. x and 1; from N = 6, spread `N` = pp.
    `2N−10` and `2N−9` (6 = 2–3, 19 = 28–29).
  - `tourmaceady_2` (21): spread `N` = pp. `28+2N`, `29+2N` (1 = 30–31,
    21 = 70–71).
  - `tourmaceady_3` (21): spread `N` = pp. `70+2N`, `71+2N` (1 = 72–73,
    21 = 112–113).
  - `tourmaceady_4` (29): spread `N` = pp. `112+2N`, `113+2N` (1 = 114–115,
    13 = 138–139 Informants/Bibliography, 14–28 = Bibliography and Index
    to p. 169, 29 = 170–171 Addenda).
  - All four formulas were checked against the printed page numbers on
    every spread (OCR of running heads), no drift.
  - Chapters: I Prolegomena pp. 1–6 §§1–13; II Vowels & diphthongs pp.
    7–21 §§14–95; III Consonant phonemes pp. 22–44 §§96–240; IV Phoneme
    distribution pp. 45–51 §§241–272; V The syllable pp. 52–57 §§273–294;
    VI Extra-phonemic elements pp. 58–61 §§295–320; VII Phonemes in sandhi
    pp. 62–71 §§321–359; VIII Non-segmental features pp. 72–81 §§360–402;
    IX Texts pp. 82–111 §§403–408; Part II: X Introductory pp. 112–113
    §§409–411; XI Vowels & diphthongs pp. 114–122 §§412–444; XII
    Consonants pp. 123–135 §§445–495; XIII Metathesis pp. 136–137
    §§496–500. Informants p. 138; Addenda pp. 170–171 (corrections keyed
    to §§ — each queue unit lists the ones that touch it).
  - In Chapter IX the even (left) page carries the phonetic text and the
    odd (right) page the same items in Irish spelling, matched by item or
    paragraph number.
  - `tourmaceady_part1.pdf` (text PDF) and `tourmaceady_201.docx` are
    typed, OCR-quality copies of pp. v–11 only (front matter, Ch. I, start
    of Ch. II). They duplicate `tourmaceady_1`; use them as a reading aid,
    never as the source of a transcription.
  - The book has **no accidence** (no noun, verb or pronoun chapters):
    Tourmakeady gives pronunciation lessons and texts, not grammar lessons.

## 2. Content policy

- **Phonetics**: reproduce the author's own notation character-faithfully as
  the primary layer (ʟ ɴ = velarised lateral/nasal; C′ = palatalised; `:` =
  length; ˜ = nasalisation; ə, ʃ, ç, x, γ, ŋ as printed). If a glyph is
  unreadable, give a best guess marked `[?]` and list it in the run report.
- **Orthography**: keep the source's Irish spellings (e.g. *sgéal*, *inghin*);
  do not modernise. Reconstruct a spelling only where the source gives none
  and you are confident; flag reconstructions in notes.
- **Provenance in every record**: cite section and page, e.g. `(§498, IE
  p. 180)`. Book sigla: IE = Mhac an Fhailigh, *The Irish of Erris*; FX =
  *Notes on a Mayo Dialect* (Foxford); TM = de Búrca, *The Irish of
  Tourmakeady*.
- Preserve informant/district attributions where the source gives them
  (Sb, SOG, AOS, POR, EOM; Doohoma / Faulmore / Dú Chaocháin).
- English glosses: plain, learner-friendly, literal sense in quotes where
  idiomatic.
- Translations of whole texts (TM Chapter IX gives none) are ours: label
  them "Translation (ours)" in the passage body.

## 2a. Comparison layer: #vs-erris / #vs-foxford

Erris (IE) is the teaching dialect; Foxford and Tourmakeady are comparison
layers. Records have no tags field, so the comparison is written into the
text, with a literal tag that `search_course` can find:

- A unit with `compare_with_lesson_id` reads that Erris lesson first
  (get_record / list_records — read-only) and compares like with like.
- grammar_sections: add an "Erris (IE)" column to the table, or a closing
  sentence, giving the Erris form for the same word or sound. Write
  `#vs-erris` in the body wherever the two differ. Leave the cell as —
  when Erris has no matching item; never guess an Erris form.
- vocabulary_items and phrases: start the difference note with
  `#vs-erris:` (or `#vs-foxford:`), e.g. `#vs-erris: IE has /…/ (§58, IE
  p. 14)`. Same word, same form: say nothing.
- One short lesson_block per lesson ("Tourmakeady and Erris") summarising
  the main differences the unit found, in two to five sentences.
- Never change the Erris lesson; the comparison lives only in the new one.

## 3. App schema (learned by probing — trust this over guesses)

Connector: **mayo-irish-app** (MCP). Tools: create_record, update_record,
get_record, list_records. **There is no delete tool.**

| resource | writable fields | gotchas |
|---|---|---|
| lessons | title, number, position, lesson_type | created `published: false`; `content_html` is NOT writable via MCP — put the source note in the first lesson_block |
| grammar_rules | lesson_id, **number (required)**, position, title, body (HTML) | one rule per major topic/class |
| grammar_sections | **grammar_rule_id (required)**, **label** (not "title"), position, body (HTML) | one section per sub-pattern |
| vocabulary_items | lesson_id, irish, english, phonetic, gender (m/f), plural, notes, position | |
| phrases | lesson_id, irish, english, phonetic, notes, position | phonetic/notes columns added 2026-07 |
| lesson_blocks | lesson_id, position, block_type ("text"), body (HTML), caption | **The only free-text records the lesson page shows.** See "What the lesson page shows" below |
| text_passages, exercises | **unknown** | probe with one superset create; read validation errors; report the learned schema |

What the lesson page shows (checked against app/views/lessons/show.html.erb,
2026-12-08): lesson_blocks, vocabulary_items, grammar_rules with their
grammar_sections, and exercises. **phrases and text_passages are NOT shown on
the lesson page** (only on the where-taught and listening pages). So:
- Every proverb, idiom, riddle or text must also be a lesson_block "card" in
  the format the older DIAS lessons use (e.g. lessons 131/132):
  `<div><p><strong>IRISH</strong> <span class="font-mono text-xs text-stone-500">/PHONETIC/</span> — GLOSS</p><p class="note">NOTE</p><p class="text-xs text-stone-400 mt-1">SOURCE, §, pp.</p></div>`
  (verse: `<br>` between lines, phonetic in its own `<p>`). Tables use
  `<table class="text-sm border-collapse w-full">` with `px-2 py-1` cells.
- Also creating the phrase record is fine (it feeds search and listening),
  but never only the phrase.
- Longer texts: one card per text (or per 4–6 paragraphs), spelling in
  `<em>`, phonetic in the font-mono span, then "Translation (ours)".

Structural mapping:
- **lesson** = the unit container (lesson_type: `dias_material` unless the
  queue says otherwise; number/position from `next_lesson_number`).
- **grammar_rules** = major topics (declension class, mutation type…).
- **grammar_sections** = sub-patterns; body = one short intro `<p>` + a
  compact HTML `<table>` (headers like nds / Irish / gvs / ndp / gp; use —
  for unattested cells).
- **vocabulary_items** = individually notable words (irregulars, key items).
- **phrases** = idioms and set-phrase examples.
- **lesson_blocks** = block 1: source + abbreviations + notation legend;
  further blocks: short prose asides only. **Never** duplicate paradigm
  tables in blocks.

## 4. Operational rules (safety)

1. **Warm the app first**: it runs on Fly with auto-sleep. GET
   `https://mayo-irish-app.fly.dev/` and retry up to 5 times over ~2 minutes
   until it responds; only then use the MCP tools. If the connector is still
   unavailable, stop and write a report — do not find another write path.
2. **Create-only.** update_record is unreliable in this pipeline ("No
   approval received") and there is no delete. If you create something
   wrong, create the corrected record and list the bad id under "for human
   deletion" in the report.
3. **Draft-only.** Lessons cannot be published via MCP; never try.
4. Touch only the lesson you create — except when a queue entry names an
   explicit `target_lesson_id` to append to.
5. **Never ask, never improvise scope.** If a unit is ambiguous, extract the
   unambiguous core, flag the remainder in the report, and stop.
6. Consume `next_lesson_number` for new lessons and increment it in the
   queue header on completion.
7. **Push the queue/report commit directly to `main`** (no feature branch,
   no pull request). The lesson content itself is already gated by
   draft-only + human publish in the app; the PR ceremony added review
   friction to a file-only commit (`extraction_queue.yml` + the report)
   without adding safety. If the harness still assigns a working branch for
   the session, commit there and then push that commit straight to
   `origin/main` instead of opening a PR against it.

## 5. Run report (reports/YYYY-MM-DD-<unit-id>.md)

Record: created lesson id + record id ranges per resource; §§ and pages
covered; transcription uncertainties (`[?]` list); anything created in error
(for human deletion); schema discoveries; suggested follow-ups for review.

## 6a. Manifest and scoping

`scans/MANIFEST.yml` lists every file in `scans/` with its hash, page count
and a status: `new` | `inventoried` | `scoped` | `extracting` | `done`.
Regenerate it with `bin/rails extraction:manifest`; `bin/rails
extraction:check` fails if it is stale or disagrees with the queue. A new or
changed file shows as `new`. The scoper step (ROUTINE_PROMPT.md step 3)
inventories it and writes queue units with `status: proposed`; a person
changes `proposed` to `pending` to approve. The extractor never touches
`proposed` units. With nothing `pending` or `proposed` and no `new` file the
routine is idle and writes no report and no commit.

## 6. Out of scope for the routine

- Abairt (transcription corpus) — future validation layer only.
- Queue entries with `status: needs_scoping` — these need an interactive
  session; stop and report if one is at the head of the queue.
- Erris index pp. 217+ — skip permanently.
- Tourmakeady bibliography and index pp. 139–169 — skip permanently (the
  index may be used as a lookup aid for glosses and § references).
