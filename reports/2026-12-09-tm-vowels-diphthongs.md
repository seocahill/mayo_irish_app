# Run report — tm-vowels-diphthongs (2026-12-09)

**Unit:** tm-vowels-diphthongs — "The Sound System of Tourmakeady I: vowels & diphthongs (vs Erris)"
**Source:** TM (de Búrca, *The Irish of Tourmakeady*), Chapter II, Vowels and Diphthongs, §§14–95, pp. 7–21.
**Scans:** `tourmaceady_1.pdf` spreads 8 (6–7) to 15 (20–21), rasterised at 300 dpi. Printed page numbers checked on every spread; they match the manifest formula (spread N = pp. 2N−10, 2N−9), no drift. The gutter was located per spread before cropping (spread 9's automatic gutter guess was wrong and was corrected by hand). Every page was read from full-resolution half-page crops. Addenda: `tourmaceady_4.pdf` spread 29 (p. 170).
**Addenda (pp. 170–171):** only §73 touches this unit ("This narrow diphthongization facilitates the alternation with long monophthongs instanced in 79, 84, 89"). It is quoted in the source block and summarised in the rule 235 intro.
**Comparison:** Erris lesson id 136 (number 135), grammar_rules 188–190, sections 414–425, read-only.

## Created (lesson id 164, number 152, draft, `dias_material`)

| resource | ids | content |
|---|---|---|
| lessons | 164 | number/position 152 (checked free first) |
| lesson_blocks | 322, 323 | 322 source, notation reminder, Addenda §73, informant numbers; 323 "Tourmakeady and Erris" (#vs-erris) |
| grammar_rules | 233, 234, 235 | 233 stressed and unstressed vowels §§14–21; 234 the ten pure vowels §§22–71; 235 diphthongs §§72–95 |
| grammar_sections | 579–591 | 579 vowel chart and §17 word lists; 580 minimal-pair table §17; 581 unstressed vowels and ə §§18–21; 582 i:/i; 583 e:/e; 584 a/a:; 585 o/o:; 586 u/u:; 587 what counts as a diphthong §§72–75; 588 iə; 589 uə; 590 əi; 591 əu |
| vocabulary_items | 4733–4738 | coill, amhrán, reamhar, foghmhar, bodhar, meabhair (each with a #vs-erris note) |

No phrases or text_passages: the unit has no proverbs, idioms or texts. The one connected example, *ní raibh aonduine romham* (§94), is in section 591 with our gloss.

Same-run fixes with update_record (all succeeded; no records left in error):
- 579: "cúird" corrected to *cúirt* (§17 list); the vowel-chart description of o/o: made more exact.
- 587: the #vs-erris note wrongly counted *fómhar* as a + v; reworded to "oral vowel + v v. nasal vowel + w".
- 323: reworded the nasality sentence (*tomhas* tẽs has no w), and made clear that IE has nasal vowel phonemes and TM Ch. II has none.
- 4735, 4737 (reamhar, bodhar): the app filled in gender "m" by default for these adjectives; it is now cleared to null. `part_of_speech` was ignored, so it is not writable through MCP.

**For human deletion:** none.

## Transcription uncertainties and checks
- §39 *duine* is printed **din′ə** with plain d. The Erris lesson has d′in′ə. I kept the print and tagged it #vs-erris, but it may be a misprint in TM. Please check against a clean copy.
- §95 *bodhar* is printed **bəuur** and *meabhair* **m′əuir′**. Both are clear on the scan. They differ from IE bəur and m′əur′, so they are tagged #vs-erris and used as vocabulary items. They may just be de Búrca's way of writing the end of the glide rather than a real difference.
- §30 the italic is "aris" (accent not clearly visible on the scan). I printed it as *arís*.
- §72 the superscript glides in **maⁱx′** *maith* and **b′ᵉo:** *beo* are small on the scan. Zoomed in, they read as i and e.
- Notation question from the tm-intro-notation report: §§49 and 73 do print a **dot below** in English loanwords: **ja:rḍ** 'yard', **ṭəim′** 'time', **rəiṭ** 'right', **ḍəuṭ** 'doubt'. So ḍ ṭ exist in the book, at least for English alveolars. That supports the "ḍ ṭ (dot below)" wording in blocks 301/309, if the Chapter IX texts use them too.
- §65 **funsə** *funnsa*: the n is printed plain (not ɴ), as transcribed.
- The minimal-pair table on p. 8 gives only phonetic forms. In section 580 the spellings come from the §17 word list, matched pair by pair (e.g. e:r = *aer*, e:v = *Éabha*, ti:s = *taos*). All of the matches are unambiguous.

## Erris comparison (#vs-erris) — method
- Only words that the Erris vowels lesson (sections 414–425) gives in the same lexical form were compared. Everything else is "—".
- Real differences found: nasal vowels in IE v. oral vowel + v in TM (*reamhar, fómhar, tomhas*); unstressed long vowels kept in TM (*amhrán* o:ra:n, *agús* agu:s); front e in *coill* (TM keʟ′ v. IE koʟ′); *sail* listed under e in TM v. a in IE; *arís* final t′ v. t; *duine*, *bodhar*, *meabhair* (see uncertainties). Parallel noted: TM lip-rounding of a: after labials near nasals (§47) v. the Faulmore/Doohoma rounded mõ:hir′ (IE §83).
- *fiabhras*: IE analyses it as əu with a half-long i before it (IE §103). TM writes f′iəvrus (iə + v). Only the IE analysis is cited; no IE phonetic form was invented.

## Scope notes
- Every § from 14 to 95 is covered. The "further examples" lists are given in full except for a few words already shown elsewhere in the same section. The two vowel diagrams (pp. 7, 18) are described in prose, not reproduced.
- Glosses are given only where the lesson needs one (the vocabulary items and §94). Example words in the tables are given in TM spelling only, as the book prints them.

## Suggested follow-ups
- Publish after lesson 151 (notation), which explains the symbols this lesson uses.
- Next unit: tm-consonants-i (§§96–168).
