# Run report — tm-stress-length-intonation (2026-12-09)

**Unit:** tm-stress-length-intonation — "Tourmakeady prosody: length, stress & intonation"
**Source:** TM (de Búrca, *The Irish of Tourmakeady*), Chapter VIII, Non-segmental features, §§360–402, pp. 72–81.
**Scans:** `tourmaceady_3.pdf` spreads 1 (pp. 72–73) to 5 (80–81), rasterised at 300 dpi.
- The printed page numbers were checked on every spread and match the manifest formula (spread N = pp. 70+2N, 71+2N), with no drift.
- The gutter was found on each spread from a column-darkness profile (x≈2050–2135 of 3509), not at the middle. Each page was read from full-resolution half-page crops.
- On spread 5 the first crop of p. 81 clipped the outer edge; a second crop of the right edge confirmed that only English words were cut, and that the tone string in §400 (0'111'10) is complete.
- Chapter VIII ends at §402 on p. 81. Chapter IX (Texts) starts on p. 82.

**Addenda (p. 170, `tourmaceady_4.pdf` spread 29):** §381: "In line 4 *feasta* occurs adjunctively with *anoir*, which bears the main stress." It is in section 646 and in the *gabh anoir feasta* card and phrase. No other Addenda touch §§360–402.

**Comparison:** the queue entry has no `compare_with_lesson_id`, and the course has no Erris prosody lesson. `search_course` found no "intonation" content anywhere. Block 334 compares what exists:
- IE §§22–23 (lesson 134, section 412): Erris stress is "regularly on the first syllable", and IE marks secondary stress. Its example ˈklaxˌwo:n′ is probably *cloch-mhóin* (TM ˈkloxˌvu:n′). That gives one #vs-erris segmental difference. **The identification is ours**, because the IE table gives no spelling.
- Foxford (lesson 124, block 109): agrees with TM on *sean-* compounds and on stress on the second of two adjectives (TM §379).
- Course lesson 13 (rule 69): *droch-* takes primary stress. TM agrees for close compounds but shows other patterns (§§375, 396).

## Created (lesson id 168, number 156, draft, `dias_material`)

Number 156 was checked free first, from a full lesson listing (the highest number below 800 was 155, id 167).

| resource | ids | content |
|---|---|---|
| lessons | 168 | number/position 156 |
| lesson_blocks | 333, 334, 335 | 333 source and notation (stress marks ˈ ˌ, tone figures 0–4); 334 "Tourmakeady and Erris (and Foxford)"; 335 cards for 16 everyday phrases |
| grammar_rules | 245, 246, 247 | 245 length §§360–370; 246 stress §§371–388; 247 intonation and emphasis §§389–402 |
| grammar_sections | 637–650 | see the list below |
| vocabulary_items | 4757–4762 | anois, amárach, abhaile, arís(t), tubaiste, an-chaoi |
| phrases | 162–177 | ná bac leis; go sábhálaidh Dia sinn!; go mairidh tú 's go gcaithidh tú é; tá a fhios agam; níl sé, ná baoghal air; gabh anoir feasta; bím isteach 's amach; ar aon-nós; i n-aonturas; i nganfhios; sláinte mhaith; do chéad fáilte; peinginn go leith; idir meise agus tusa; lé fada, fada; mo chos bhocht (all also shown as cards in block 335) |

Sections under rule 245 (length):
- 637 distinctive length and quality, §§361–362
- 638 length by syllable type and what follows, §§363–365
- 639 long vowels in unstressed syllables, §§366–367
- 640 short vowels and long consonants trimmed, §§368–370

Sections under rule 246 (stress):
- 641 first-syllable stress and exceptions, §§371–372
- 642 second-syllable adverbs (anois, amárach, abhaile, …), §373
- 643 close compounds, primary + secondary, §374
- 644 loose compounds, two primaries; quasi-compounds; loans, §375
- 645 utterance stress in the noun group, §§376–379
- 646 verbs, adverbs, assertive forms, the *fios* footnote, Addenda to §381, §§380–383
- 647 clitics, stereotyped phrases, restored vowels, §§384–388

Sections under rule 247 (intonation):
- 648 free contours, §§389–394
- 649 linked contours and meaning contrasts, §§395–397
- 650 emphasis, §§398–402

Every example in §§360–402 is in a section table, as printed.

### Notation decisions
- De Búrca prints primary and secondary stress as a small vertical stroke, raised for primary and lowered for secondary. These are rendered as ˈ and ˌ so they are not confused with the palatal mark ′. Block 333 says so.
- The tone figures are printed in old-style numerals (the 1 looks like small-capital I). They were read as digits. Syllable counts were checked against each string, and every free and linked contour in §§393–396 and §400 has one figure per syllable. The emphatic §401 string '3210'4320 has more figures than syllables, as de Búrca describes (the contour is "reduplicated").

### Same-run fixes with update_record
All of these succeeded; no records were left in error.
- 641: the footnote had a typo ("dámáiste"); it was corrected to *damáiste*.
- 644: the intro listed *droch-* and *dearg-* among the prefixes "that cannot stand alone". That overstated the source, which says only "certain prefixes", and *dearg* is a word. The list was narrowed to the examples' *an-, ro-, rí-, fíor-*.
- 4757–4762: the app defaulted `gender` to "m" on every vocabulary item. All six were set to null: four are adverbs, and TM gives no gender for *tubaiste* or *an-chaoi*.

**For human deletion:** none.

## Transcription uncertainties ([?])
- **§372 ˈduma:s′t′:ə** (*damáiste*): the scan shows a length colon after t′, which is phonetically odd. It was kept as printed and flagged in section 641.
- **§366 ba:ka:l′ *bácáil***: there is possibly a dot under the first a of the spelling. It was flagged in section 639.
- **§387 ˈfura:s′t′**: there is a faint mark under the s, probably a print speck. It was flagged in section 647.
- **§370 b′r′is′t′i: *briste***: the final i: does not match the spelling. It was kept as printed and noted in section 640.
- **§385 ŋ′r′im′** (*i ngreim*): the first symbol is read as palatal ŋ′ (the print shows ŋ with a prime).
- **Glosses:** almost all are ours. De Búrca's own glosses (‘We shall see!’, ‘wicked men’, ‘wretched/excellent condition’, ‘evil eye’, ‘sore’/‘pitiable’) are in quotation marks. Several examples were left untranslated (—) because the sense is not certain from the source: *bhuaileadh an ceann eile gob uirthe*; *lé cur thart fa chaisín na cuinneóige*; *chóirigh sé dligheadh ortha*; *tagann an chainnt leath-shiobairneach air*; *gabh i le go bhfaicidh tú*. Glosses were also withheld for several §374 compounds (e.g. *bun-tsop*, *glas-uain(e)*, *an-bhás*, *ball odhair*).
- **Translations to review:** *Lá Nodlag Beag* is given as "Little Christmas Day". In parts of Connacht this can mean New Year's Day rather than 6 January; please check. *ceannuigh an droch-dhuine* is left with de Búrca's own explanation only ("refers to ‘wicked men’ in general").

## Suggested follow-ups
- When IE's own stress/intonation material is extracted, add the Erris comparison here, or tag it in that lesson.
- The §373 adverb list (section 642) is high learner value. It could feed an exercise on where the stress falls.
- The *an-chaoi* and *mo chos bhocht* contrasts would suit audio, if a recording is ever found.
