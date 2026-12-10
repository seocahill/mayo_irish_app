# Run report — tm-distribution-syllable (2026-12-10)

**Unit:** tm-distribution-syllable — "Tourmakeady phonotactics: phoneme distribution & the syllable"
**Source:** TM (de Búrca, *The Irish of Tourmakeady*):
- Chapter IV, Phoneme distribution, §§241–272, pp. 45–51.
- Chapter V, The syllable, §§273–294, pp. 52–57.

**Approval:** this unit was approved (proposed → pending) in commit f0e4c6c ("Owner approved all tm-* units on 2026-12-08"). The queue note that it could be marked skipped instead was therefore not acted on.

**Scans:** rasterised at 300 dpi:
- `tourmaceady_2.pdf` spreads 8–14 (pp. 44–57).
- `tourmaceady_4.pdf` spread 29 (Addenda pp. 170–171).

Page checks:
- The printed page numbers match the manifest formula (spread N = pp. 28+2N, 29+2N) on every spread, with no drift.
- Chapter IV starts on p. 45 (right page of spread 8) and Chapter V ends on p. 57 (right page of spread 14), which confirms the unit boundary.
- The gutter was found on each spread from an ink-column profile (x≈2036–2164 of 3509), not at the middle. Each page was read from full-resolution half-page crops, and doubtful glyphs were re-read at about 3× zoom.

**Addenda:**
- The only addendum in range is §252, on p. 170, not p. 171: γ occurs medially in compounds, *droch-dhuine*, *deagh-dhuine*. It is worked into section 701 and vocabulary items 4785–4786.
- Addendum §359 refers back to §248 (omission of vocative *a* and preverbal *do*) and is noted in section 701.

**Comparison:** there is no `compare_with_lesson_id`, and the course has no Erris lesson on phonotactics or syllable structure. Nothing is tagged #vs-erris. Block 344 says so and points a reviewer to lessons 137 (ʟr/nr transitional stop, IE §§203–205) and 140 (cluster metathesis, IE §§468–481).

## Created (lesson id 171, number 159, draft, `dias_material`)

Number 159 was checked free first, from a full lesson listing (the highest DIAS number was 158, id 170).

| resource | ids | content |
|---|---|---|
| lessons | 171 | number/position 159 |
| lesson_blocks | 343, 344, 345 | 343 source and notation; 344 "Tourmakeady and Erris" (no comparison possible); 345 cards for 10 phrases |
| grammar_rules | 261, 262 | 261 phoneme distribution §§241–272; 262 the syllable §§273–294 |
| grammar_sections | 699–713 | 699 vowels by position; 700 V:V clusters; 701 single consonants (+ Addenda §252); 702 initial CC; 703 medial CC table §262; 704 final CC; 705 CCC/CCCC/CCCCC; 706 quality §272; 707 twelve shapes + V, VC, VCC; 708 CV, CCV, CCCV; 709 CVC chart; 710 CVCC…CCCVCC; 711 new final clusters §287 + table §288; 712 syllable division §§289–293; 713 syllabic consonants §294 |
| vocabulary_items | 4785–4788 | droch-dhuine, deagh-dhuine, comhairle, ordlach |
| phrases | 194–203 | is fiú; sin dhá chluiche; an fhad is bheadh; agam-sa; adeir sí; ag an obair; culaith éadaigh; fear ó aonach; m'intinn féin; thochail siad (all also shown as cards in block 345) |

The unit has no proverbs, riddles or texts.

### Same-run fixes with update_record
All of these succeeded; no records were left in error.
- 344: the first version called the Erris consonant lesson "lesson 136". It now cites lessons 137 and 140 by number, matching search_course.
- 261: "a Pheadáir" was corrected to the source's *(a) Pheadair*.
- 700: a Cyrillic "е" had slipped into *spraeáil* and is fixed. A claim about where V:V clusters come from was ours, not the source's, and is removed (the section now just cites §311). Uncertain glosses for *cruadhóg* and *fidheóga* are withdrawn (—).
- 709: *Seán* was corrected to the source's spelling *Seaán*.
- 4785–4788: the app defaulted `gender` to "m". It was reset to null because TM gives no genders.

**For human deletion:** none.

## Transcription uncertainties ([?])
- **Stress marks:**
  - The addendum form drox′γin′ə (*droch-dhuine*) has a mark after x that looks like a prime but may be a stress mark. It is kept as a prime and flagged in section 701 and vocabulary item 4785.
  - In ə'ɴoxt (*anocht*), ə'r′i:s′t′ (*aris(t)*) and ə'd′er (*adeir*), the apostrophe-like stress mark is rendered as ˈ.
- **§271 *léir-sgrios*:** printed ʟ′e:n′s′k′r′is, with n, not r. This was checked at zoom and reproduced as printed.
- **§271 *molt strae*:** checked at zoom ("strae", not "strac").
- **§262 *ordlach*:** printed with a small raised r ("oʳdlach").
- **Dot under a letter** (l′aḍ 'lad', an′ṭ 'aunt', s′n′aṭs′a:l, karṭ, ban′ṭ, ə ɴaḍ): reproduced as printed.
- **Glosses** are ours throughout. *fobhairt*, *cruadhóg* and *fidheóga* are left unglossed. Most cluster examples carry no gloss, because the source gives none.

## Schema notes
- vocabulary_items: `gender` defaults to "m" when it is omitted on create. Send `gender: null` explicitly when the source gives no gender. EXTRACTION.md §3 could note this.

## Suggested follow-ups
- This lesson is reference material with low learner value, as the queue predicted. A reviewer may prefer to keep it unpublished, or publish it only as a pronunciation appendix.
- With this unit done, no `pending` units remain. `scans/erris_1_2/Irish_of_Erris_1_2.pdf` is still `new` in the manifest. EXTRACTION.md says it covers pp. 50–131, but every Erris unit in the queue is `done`. The next run will therefore run the scoper on it.
