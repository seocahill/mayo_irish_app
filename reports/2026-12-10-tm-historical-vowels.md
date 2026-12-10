# Run report — tm-historical-vowels (2026-12-10)

**Unit:** tm-historical-vowels — "Tourmakeady historical development I: vowels & diphthongs"
**Source:** TM (de Búrca, *The Irish of Tourmakeady*), Part II:
- Chapter X, Introductory, §§409–411, pp. 112–113.
- Chapter XI, Vowels and diphthongs, §§412–444, pp. 114–122.

**Scans:** rasterised at 300 dpi:
- `tourmaceady_3.pdf` spread 21 (pp. 112–113).
- `tourmaceady_4.pdf` spreads 1–5 (pp. 114–123).
- `tourmaceady_4.pdf` spread 29 (Addenda pp. 170–171).

Page checks:
- The printed page numbers match the manifest formulas on every spread, with no drift.
- Chapter XII (Consonants, Plosives) starts on p. 123, which confirms the unit boundary.
- The gutter was found on each spread from an ink-column profile (x≈2059–2215 of 3509), not at the middle. Each page was read from full-resolution half-page crops.

**Addenda (p. 170)**, each worked into its section:
- §420: *ia* = əu in *diabhal* (section 655).
- §430: i: in *croidhe, oidhche* (section 661).
- §440: "Compare 357" (section 666).
- §444: devoicing in *dearbhtha, deilbhthe, meirbhthean, seargfaidh* (section 669).
- The Addenda to §493 (v in *uaim, uait*) is cited in section 656, because §421 introduces that v.

**Comparison:** the Erris side comes from lesson id 139 (number 138), sections 461–477 (IE §§285–333), read-only. The Erris column is filled only where both books cite the same word. #vs-erris differences found:
- *móin*: u: in TM, o: in IE.
- *sgiathán*: short i in TM, i: in IE.
- *uabhar*: uəvur/o:vur in TM, wəuər in IE.
- *uaim, uait*: v in TM, w in IE.
- *uiread*: er′ed in TM, orəd in IE.
- *tusa*: i in TM, u in IE.
- *ós a chionn*: a in TM, ə in IE.
- *coirce, coill*: e in TM, o~e in IE.

IE writes ʃ and a uniform ə for the epenthetic vowel; TM writes s′ and u/i. These are treated as differences of notation and are not tagged.

## Created (lesson id 169, number 157, draft, `dias_material`)

Number 157 was checked free first, from a full lesson listing (the highest number was 156, id 168).

| resource | ids | content |
|---|---|---|
| lessons | 169 | number/position 157 |
| lesson_blocks | 336, 337, 338, 339 | 336 source and notation; 337 framing of §§409–411; 338 "Tourmakeady and Erris"; 339 cards for 4 phrases |
| grammar_rules | 248–253 | 248 long vowels §§412–419; 249 diphthongs §§420–421; 250 short stressed §§422–432; 251 short unstressed §§433–440; 252 additional unstressed §§441–442; 253 epenthetic vowel §§443–444 |
| grammar_sections | 651–669 | 651–654 (rule 248), 655–656 (249), 657–662 (250), 663–666 (251), 667 (252), 668–669 (253) |
| vocabulary_items | 4763–4770 | cinéal, sgiathán, Aibréan, deacair, meitheal, uiread, amhantúr, earball (`gender` sent as null; TM gives no genders) |
| phrases | 178–181 | ar ball; ós a chionn; i n-airde; do thaisbéin sé (all also shown as cards in block 339) |

The unit has no proverbs, riddles or texts. Every example de Búrca gives with a phonetic form is in a section table. Words he cites in spelling only are listed in spelling only.

### Same-run fixes with update_record
All of these succeeded; no records were left in error.
- 338: a typo ("badán") was corrected to *bacán*. The block was later expanded into a full list of the eight differences.
- 248: the body said o: > u: by nasals was "regular". That overstated the source, which also shows alternation. It now says the vowel becomes u: or alternates with it.
- 653: the *ós a chionn* row was missing its #vs-erris tag; it was added.
- 669: the note on ə now applies only to the three new Addenda forms (*dearbhtha* has u in §444).

**For human deletion:** none.

## Transcription uncertainties ([?])
- **§412 *áinle* faɴ′ʟ′o:g**: the spelling and the phonetic form do not match (the phonetic looks like *fáinleóg* 'swallow'). It is given exactly as printed in section 651; please check against a clean copy.
- **§422 *gabhtha* gofi: [?]**: the bold type shows an f+i ligature. The same glyph appears in §444 *dearbhtha* d′arufi:, so it is read as fi.
- **§422 *labhairt* ʟəuurt′ [?]**: printed with "uu", which looks odd. It was kept as printed.
- **§430 *gloine* glan′i: [?]**: it is not clear whether this is lower-case n or small-capital ɴ.
- **§443 *borb* borub [?]**: there is a mark on the final b, probably a print flaw.
- **§§439–441, p. 121:** the right edge of the page is cut off in the scan.
  - The spellings *buailte* and *guaille* (§436) were completed by us.
  - The main spelling before "(?goibhnidheachd) gev′ɴ′i:xt" (§439) is lost; only the bracketed spelling is given.
  - *Éabh(a)* e:v and *faois(i)din* fi:s′t′un [?] (§440) may have lost a final letter.
  - *ci(o)th* and *air* (§441) are read from the start of their words.
- **Stress mark:** §434 *anuraidh* is printed with a raised stroke; it is rendered ˈ, as in lesson 168.
- **Glosses:** the vocabulary, phrase and §441–442 glosses are ours.

## Suggested follow-ups
- A clean copy of p. 121 (right margin) would let the [?] items in sections 664–666 be closed.
- Check the *áinle* / faɴ′ʟ′o:g pairing in §412.
- The next pending unit, tm-historical-consonants-metathesis, will cover §§462, 488 and 491, which this lesson cross-references often.
- `scans/erris_1_2/Irish_of_Erris_1_2.pdf` is still `new` in the manifest. It will be scoped once no `pending` units remain.
