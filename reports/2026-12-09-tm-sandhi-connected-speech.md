# Run report — tm-sandhi-connected-speech (2026-12-09)

**Unit:** tm-sandhi-connected-speech — "Tourmakeady in connected speech: nasalization, transitions & sandhi (vs Erris)"
**Source:** TM (de Búrca, *The Irish of Tourmakeady*), Chapter VI, Extra-phonemic elements, §§295–320, pp. 58–61, and Chapter VII, Phonemes in sandhi, §§321–359, pp. 62–71.
**Scans:** `tourmaceady_2.pdf` spreads 15 (pp. 58–59) to 21 (70–71), rasterised at 300 dpi.
- The printed page numbers were checked on every spread and match the manifest formula (spread N = pp. 28+2N, 29+2N), with no drift.
- The gutter was found on each spread from a dark-pixel column profile (blank band about x≈1815–2320 of 3509; cut at x≈2030–2100), not at the middle.
- Every page was read from full-resolution third-page crops, with extra zooms on the raised transition signs (§311), §340, §337 and the nasal vowels in §350.
- Chapter VII ends at §359 on p. 71. Chapter VIII starts on p. 72 (`tourmaceady_3.pdf`).

**Addenda (p. 170, `tourmaceady_4.pdf` spread 29):** §326 (i > u before ʟ < l′ in ə vuʟ tu: re: *an bhfuil tú réidh?*) and §359 (the omission of the vocative and preverbal "articles" *a*, *do* is exemplified in §248; the omission of the vowel of *is* on p. 86). Both were read at full resolution. They are in section 626, section 636 and the cards. No other Addenda touch §§295–359. The Addendum to §440 ("Compare 357") is mentioned in section 635.

**Comparison:** the Erris glides, nasalization and sandhi lesson is id 138 (number 137). It was read-only: rules 198–200, sections 449–460. It stops at IE §217, where its scan ends, so §§323–359 mostly have nothing to compare with.

## Created (lesson id 167, number 155, draft, `dias_material`)

Number 155 was checked free first, from a full lesson listing (the highest number below 800 was 154, id 166).

| resource | ids | content |
|---|---|---|
| lessons | 167 | number/position 155 |
| lesson_blocks | 330, 331, 332 | 330 source and notation (incl. the raised transition signs); 331 "Tourmakeady and Erris" (#vs-erris); 332 cards for 12 connected-speech phrases |
| grammar_rules | 243, 244 | 243 nasalization & transitional sounds §§295–320; 244 sandhi §§321–359 |
| grammar_sections | 621–636 | see the list below |
| vocabulary_items | 4751–4756 | áit, samhradh, leamhnacht, Samhain, comhairle, cumhang (the §296 regularly-nasalized words) |
| phrases | 150–161 | an bhfuil tú réidh?; cá bhfuil sé anois?; míle buidheachas lé Dia; tá a fhios agam; mar gheall air; b'éidir nach bhfuil; cia an chaoi?; an bhfuil sé istigh?; isé do bheatha; seachain an áit sin; bun ná barr; fear ar bi(o)th (all also shown as cards in block 332) |

Sections under rule 243:
- 621 nasalized vowels and v, §§296–303
- 622 vocalic transitions ⁱ ᵘ ᵉ ᵒ, §§306–310
- 623 consonantal transitions ʲ ᵛ ᵖ ḍ ṭ, §§311–317
- 624 hesitation and interjection sounds, §§318–320

Sections under rule 244:
- 625 similitude, §§323–325
- 626 vowel assimilation, §§326–329 + Addenda
- 627 before bilabials and dentals, §§330–334
- 628 before l′ and s′, §§335–339
- 629 before s, n, l, r, §§340–343
- 630 before the blade-alveolars, §§344–347
- 631 before velars, §§348–349
- 632 proclitics and nasal reduced to nasalization, §350
- 633 elision of vowels, §§351–352
- 634 elision of consonants, §§353–356
- 635 waning vowels, §§357–358
- 636 telescoping in casual speech, §359 + Addenda

Every example de Búrca gives in §§295–359 is in the section tables, as printed.

The queue's structure note said "sections for similitude, assimilation of vowels, assimilation of consonants, elision, waning vowels". The consonant assimilation part was split into six sections to follow de Búrca's own sub-headings (Bi-labial plosives / Dentals / l′ and s′ / s, n, l and r / Blade-alveolars / g′ k′ g k / Further instances).

### Same-run fixes with update_record

All of these succeeded; no records were left in error.
- 330: "Every table gives the word alone then in a phrase" was changed to "Most sandhi tables …"; the Chapter VI tables don't do this.
- 243: the first wording listed *áit* as a word that "once had mh" (wrong; §296 says the nasality is due *mainly* to mh). It also modernised *beó* to "beo", and had an unsourced claim that none of these sounds changes meaning. All three were corrected.
- 244: "De Búrca follows Jones" was changed to "refers to Jones" (§322 n. 1 says only "See Jones, *Outline*"). "Mostly changes" was changed to "particularly affects" (§330).
- 622: a cross-reference had "for the historical side", which is unsourced; it was removed.
- 625: §323 rows had invented conditioning ("§43 kind before broad sounds", "after m"). De Búrca says only "owing to a difference of environment", so the rows now give just the § numbers.
- 627: *Seán* was modernised from the source's *Seaán*; it was corrected.
- 628: a #vs-erris tag on §339 compared r′ with IE *tharraing sé*, where the IE final consonant is n′, not r′. That was wrong, so it was removed. The IE comparison for §337 now says "IE transcribes".
- 332: the *bun ná barr* gloss was trimmed (an invented usage example was dropped). Two notes were tightened.
- 4756 (*cumhang*, adjective): the app defaulted `gender` to "m". It was set to null.

**For human deletion:** none.

## Transcription uncertainties and checks
- **[?] §350 b′an′ĩ: v′eg** (*beainín bheag*): the mark over the i is faint and flatter than the tilde on ẽ: in the next line. It could be a macron or a damaged tilde. It was read as nasalization, which is what the paragraph is illustrating, and flagged in section 632.
- **§340 ta:n xan′t si:r** (*tá an chainnt saor*): the t is printed without the subscript dot, although the rule (t′ t > ṭ before s) predicts ṭ. It was kept as printed and noted in section 629.
- **§337 *soiu*** is a misprint for *soin* (i n-a cheann soin). It was corrected in the spelling column and noted in section 628.
- **§312 sign:** de Búrca's labio-velar glide is a small raised v-like letter. It was rendered ᵛ / `<sup>v</sup>`, not ʷ. Erris writes ʷ.
- **§§314–315:** the raised transition signs have a dot under them (raised ḍ, ṭ). They were rendered `<sup>ḍ</sup>` / `<sup>ṭ</sup>`.
- **§296:** the example words are printed without tildes (a:t′, savru:, ku:rʟ′ə), and the nasal sign is given only on the head symbol (ã: ṽ ũ:). They were kept that way.
- **§339** sits under the sub-heading "l′, and s′", so r′ > r applies before l′/s′ (ors′un *air-sean*). That is consistent, not an error.
- **Glosses and translations** of all examples are ours (de Búrca glosses only s′: 'be silent'). The genders for áit, samhradh, leamhnacht, Samhain and comhairle come from the standard dictionary, not TM.
- **§354 wording:** de Búrca says the final plosive "may become detached"; the section paraphrases this as "may be dropped", which is what the examples show.

## Erris comparison (#vs-erris)
These differences were tagged:
1. **Glide after a true velar before a close vowel:** TM ᵘ (gᵘi: *gaoth*), IE ᵒ (bro:gᵒi:) (IE §198).
2. **comhra:** TM ko:nᵗ̣hrə (hr and a voiceless stop), IE ko:nrə / ko:nᵈrə (IE §§203–205).
3. **ceann before s′/ʃ:** TM x′an′ s′in′ (n′), IE k′aɴ′ ʃaxdin′ə (ɴ′) (IE §214).
4. **aimsir:** TM am′s′ir′, IE amʃir′ (slender v. broad m).
5. **samhradh:** TM savru:, IE sãwru: (v v. w; both nasalized).

These match and were not tagged:
- the glides in beó, coill, buidhe, fiú;
- ʲ and ʷ/ᵛ as hiatus glides;
- the voiced stop in lr;
- malairt mal(ᵗ)hrid′;
- n/l becoming dental before d, t (IE §§215, 217 = TM §§333–334);
- n/l becoming slender before slender ɴ′ ʟ′ d′ t′ (IE §§212–213 = TM §§346–347);
- n/l becoming plain before s, r (IE §216 = TM §§341–342);
- l > l′ before s′ (IE do:l′ ʃe: = TM xal′ s′i:).

## Schema notes
- `vocabulary_items.part_of_speech` is ignored by create and update: it stays null after an update. `gender` defaults to "m" when omitted on create; send `gender: null` explicitly for non-nouns.
- The app strips a single outer wrapper `<div>` from lesson_block bodies that contain several card `<div>`s. The cards still render as separate divs.

## Notes
- `bin/rails extraction:check` was not run (the bundle is not installed in this session). The queue edit only touches this unit's entry and `next_lesson_number` (155 → 156).
- §293 (cited in §354) and §248 (cited in the Addenda to §359) are in the not-yet-approved phonotactics unit (tm-distribution-syllable).

## Suggested follow-ups
- Publish after lessons 151–154.
- When `erris_1_2` (IE pp. 50–131, still `new` in the manifest) is scoped, its sandhi continuation (IE §217 ff.) will give the comparison layer for TM §§323–359; this lesson's Erris cells could then be filled in.
- Next pending unit in the queue: tm-stress-length-intonation (§§360–402).
