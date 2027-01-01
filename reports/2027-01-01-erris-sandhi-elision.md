# 2027-01-01: erris-sandhi-elision

**Unit:** The Sound System of Erris IV: sandhi (cont.) & elision
**Source:** IE, *The Irish of Erris*, §§217 (end)–247, pp. 50–55
**Scans:** `scans/erris_1_2/Irish_of_Erris_1_2.pdf` spreads 1–3. Printed page numbers 50–55 checked on the images; the queue's spread formula is exact.
**Coverage:** every section from the end of §217 to §247, with every example that has a phonetic form.

## For a person to fix: lesson 137 (id 138), grammar_section 460

The missing spelling for the last §217 example is on p. 50:

- si:v′əɴ dit′ = ***is aoibhinn duit*** ("it is well for you", gloss ours)

Section 460 was not changed. §217 also has four more examples on p. 50, now in block 346 of the new lesson:
*chaill tú* xaʟ tu:; *tharrainn tú* harəɴ tu:; *ag gabháil dó* ə goʟ do:; *an teil tosaigh* ə t′eʟ tesi:.

## Created (lesson id 172, number 160, draft, `dias_material`)

Number 160 was checked free first, from a full lesson listing.

| resource | ids | content |
|---|---|---|
| lessons | 172 | number/position 160 |
| lesson_blocks | 346–348 | 346 source, notation and end of §217; 347 "What to listen for"; 348 cards for the 10 phrases |
| grammar_rules | 263–266 | 263 sandhi, consonants §§218–233; 264 sandhi, vowels §§234–236; 265 vowel elision §§237–243; 266 consonant elision §§244–247 |
| grammar_sections | 714–730 | 714–721 (rule 263), 722–723 (264), 724–728 (265), 729–730 (266) |
| vocabulary_items | 4789–4793 | madadh uisge, lacha, amuigh, istigh, Port na Cruime |
| phrases | 204–213 | the 10 phrases in block 348 |

### Same-run fixes with update_record
- 4789–4793: `gender` defaulted to "m" when left out. It was set to null, as the book gives no genders here.
- 725: a sentence saying lenition always shows where the dropped *a* was overstated the case; it was replaced.

**For human deletion:** none.

## Transcription uncertainties ([?])
- **§244 *istigh san teach* əˈʃd′i sə t′ax:** the i has a stray mark above it in the scan. Read as plain i (section 729).

## Meanings to check
The book gives only the Irish spelling for nearly all examples, so the glosses are ours. The one English gloss it gives here is *ar áit na (m)bonn* "immediately". These are marked [?] in the records:
- §217 *an teil tosaigh*: meaning of *teil* unknown (block 346).
- §221 *níorbh ait liom*: "pleasant" or "odd" (section 715).
- §227 *a chuid leas'*: meaning of *leas'* unclear (section 718).
- §227 *an chéad neimh*: "heaven" or "poison" (section 718).
- §238 *ar a fháirnis*: meaning of *fáirnis* unknown (section 725).

Less certain, but not marked in the records:
- *go te teann* "vigorously" (§244)
- *a tugadh orm-sa* (§242)
- *maith mór* (§244)
- *i n-a peata* (§242)
- The literal meanings given for the place-names

## Notes
- **§235:** the book prints the same letter a for the front and back varieties and separates them only by section reference (§§51, 53, 54). Section 723 labels each row.
- **Cross-references** (§§418, 434, 580 ff.) are mentioned, not extracted.
- **Schema:** omitting `gender` on a vocabulary item stores "m". Send `gender: null` explicitly.
- **Tables** use the app's `grammar-paradigm-table` class, where recent lessons style each cell. The published look was not checked in a browser.
- **Manifest:** `bin/rails extraction:manifest` could not run (gems not installed in this session). File hashes were compared by hand and all match. `erris_1_2` was moved from `inventoried` to `extracting`.

## Next
Next pending unit: `erris-length-syllable-stress`.
