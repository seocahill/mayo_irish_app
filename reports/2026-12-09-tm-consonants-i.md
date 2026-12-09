# Run report — tm-consonants-i (2026-12-09)

**Unit:** tm-consonants-i — "The Sound System of Tourmakeady II: plosives & fricatives (vs Erris)"
**Source:** TM (de Búrca, *The Irish of Tourmakeady*), Chapter III, Consonant Phonemes, §§96–168, pp. 22–33.
**Scans:** `tourmaceady_1.pdf` spreads 16 (pp. 22–23) to 19 (28–29) and `tourmaceady_2.pdf` spreads 1 (30–31) and 2 (32–33), rasterised at 300 dpi. The printed page numbers were checked on every spread and match the manifest formulas, with no drift. The gutter was found on each spread before cropping (it sits between x≈1830 and x≈1995 of 3509, not at the middle), and every page was read from full-resolution half-page crops. The unit ends cleanly at §168, the last paragraph on p. 33; Nasals begin on p. 34.
**Addenda (pp. 170–171):** none of them touch §§96–168. Phrase 145 and card block 326 cite the Addenda to §471 ("th = x′ before iə in *a Thighearna*"), which was checked at full resolution.
**Comparison:** the Erris consonants lesson is id 137 (number 136), grammar_rules 191–194, sections 426–440, read-only.

## Created (lesson id 165, number 153, draft, `dias_material`)

| resource | ids | content |
|---|---|---|
| lessons | 165 | number/position 153 (checked free first) |
| lesson_blocks | 324, 325, 326 | 324 source, notation and informant note; 325 "Tourmakeady and Erris" (#vs-erris); 326 cards for the six set expressions |
| grammar_rules | 236, 237 | 236 plosives §§96–133; 237 fricatives §§134–168 |
| grammar_sections | 592–605 | 592 consonant table §97 and contrasts §§100–101; 593 b′/b; 594 p′/p; 595 d′/d; 596 t′/t; 597 g′/g; 598 k′/k; 599 fricative contrasts §134; 600 v′/v; 601 f′/f; 602 s′/s; 603 j/γ; 604 x′/x (with the §165 learner footnote); 605 h §168 |
| vocabulary_items | 4739–4744 | teas, cill, sgéal, sgilling, dícheall, tiugh |
| phrases | 141–146 | cia hé?; cia ar bi(o)th é; níos mó; i n-a dhiaidh sin; a Thighearna!; a chréatúir! (all also shown as cards in block 326) |

Every example word that de Búrca gives in §§96–168 is in the section tables, as printed.

Same-run fixes with update_record (all succeeded; no records left in error):
- 593: the Erris column wrongly described IE b′ as "lips drawn back". That phrase belongs to IE v′/f′, so it now reads "voiced palatalised".
- 237: the rule intro listed *fh* among the lenitions that produce fricatives (it gives zero, not a fricative). That is removed, and the v/j/γ distribution is stated more exactly, with §§ cited.
- 599: "de Búrca prefers" (on h as neutral) was changed to "Alternatively, de Búrca says". He gives both views.
- 602: "almost palatal" was changed to "has a palatal quality" (§153, as printed). The §155 by-forms are now split into the before-k′ cases and the "cf." cases.
- 603: the IE § reference for γ was corrected to the range the Erris lesson actually cites (IE §§143–150).
- 605: the typo *dhhúil* was fixed to *dhúil*, and the IE h note was made exact ("finally only after short e, a, o").

**For human deletion:** none.

## Transcription uncertainties and checks
No `[?]` glyphs. Every form was clear at full resolution. Points worth a look:
- The §97 table puts **s s′** in the alveolar/alveo-palatal column and **x′** in the palatal column; there is no ʃ or ç anywhere in TM. In the source block and the comparison I call these notational equivalents of IE ʃ and ç. That is my reading of the two books' descriptions, not a statement in either.
- §139 gives *duv* (dubh) as an example of the semi-vowel variety of v, although the rule as printed says "before a vowel or l, and after a(:)". It was kept as printed.
- §134 *jofiɴ′* *ghéabhainn* and §157: printed with o, not e or a. Kept as printed.
- §113 *tagaidh* (tagi:/tagid′i:/tagig′i:) has no gloss, because de Búrca gives only "variants of the verb *tagaidh*". No gloss was invented.
- Genders on the vocabulary items (teas m, cill f, sgéal m, sgilling f, dícheall m) are standard dictionary genders, not taken from TM. tiugh is an adjective, and its gender is null (the create accepted null this time).
- All glosses in the vocabulary items and phrases are ours (marked "Gloss ours" on the phrases).

## Erris comparison (#vs-erris) — method
- The comparison draws only on the Erris consonants lesson (sections 426–440). An Erris form is cited only where that lesson has the same word (*céad, sráid, aird, teas, shiobhail*) or describes the same sound. Every other cell is "—".
- Real differences tagged #vs-erris: (1) **d′ t′** are affricates as the norm in IE (§§157–159) but plosives in TM, affricated only by some speakers (§§111, 118); (2) IE has alveolar **ḍ ṭ** in loanwords, which TM's twelve plosives do not include (TM's marginal phonemes §§224 ff. belong to the next unit, so this may need revisiting there); (3) IE describes **v′** as bilabial throughout, while TM's norm is labio-dental (bilabial only before a vowel); (4) IE **w** is more strongly fricative finally and before l/r, while TM counts the position before l, *dubh* and *lámh* under the semi-vowel. TM's t′~k′ overlap and s~s′ before k′ are not in the Erris lesson, so they are marked "—", not tagged.
- Notation-only differences (s′/ʃ, x′/ç, v/w) are explained, not tagged.

## Notes
- `bin/rails extraction:check` could not run in this session (the bundle is not installed). The queue edit only touches the unit entry and `next_lesson_number`.
- Lesson ids no longer equal number+1 (the Focail Fholaithe lessons take numbers 801–811). The lesson number for this unit was confirmed free from a full listing.

## Suggested follow-ups
- Publish after lesson 151 (notation) and lesson 152 (vowels).
- Next unit: tm-consonants-ii (§§169–240). It contains §§224 ff. (marginal phonemes) and §§236, 238 (the affricated sounds that §§111 and 118 point to). That unit's comparison block should come back to the d′ t′ question.
