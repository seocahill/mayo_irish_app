# 2026-12-09 — tm-texts-songs (nightly routine)

Unit: `tm-texts-songs`. Source: TM §§407–408, pp. 106–111, `scans/tourmakeady/tourmaceady_3.pdf`
spreads 18–20. The page numbers printed on the spreads match the queue (18 = pp. 106–107,
19 = 108–109, 20 = 110–111), so no adjustment was needed. Spread 21 (pp. 112–113) starts Part II;
§408 ends on p. 111.

## Created
- Lesson **id 162** (number 150, position 150, `dias_material`, draft): "Tourmakeady texts III: two songs (§§407-408)". Lesson number 150 was checked first and was free.
- lesson_blocks:
  - **309**: source, de Búrca's defence of verse texts, the authors of §407 and §408, the Nic Philibín reference and a notation note.
  - **310–311**: §407 *'Sé m'ainm an Raftery*. It has 16 stanzas, which is past the ~12 limit, so it is split over two cards: (1)–(8) and (9)–(16). The printed "(An t-amhrán) :" heading before (13) is kept.
  - **312**: §408 *Thug mé an ruaig seo go mullach na Cruaiche*, 8 stanzas, with both footnotes.
  - **313–317**: five set-expression cards: *Céad míle fáilte romhat*; *go dtéighidh mé i gcriaidh*; *fad mo láimhe ní fhaicfinn uaim*; *'sé mo léan*; *de ló is d'oidhche*.
- Each song card has the spelling text in `<em>` with `<br>` between lines, the phonetic text in the font-mono span, and "Translation (ours)". The stanza numbers are as printed.
- No phrase records were created (the queue made them optional). No vocabulary_items were created (the unit did not ask for any).
- next_lesson_number 150 → 151.

I used update_record twice in this run, both times on blocks created in this run, and both updates worked:
- **309**: the author's initial was first written as "T. de Búrca", copied from block 301. The queue's scoping note gives the author as Séan de Búrca, so I changed it to "S." **Block 301 (lesson 161, earlier run) still says "T. de Búrca". A reviewer should check this against the title page.**
- **312**: I had introduced a typo when creating it ("mblighteaá"). It now reads "mblighteá", as printed.

## Coverage
§407 (1)–(16) and §408 (1)–(8) in full, both layers. The introductions on pp. 106–107 and 110–111 are paraphrased or quoted in block 309.
- Informants (p. 138): "(6) S. Ó Conbáidh, An Chlúid Raithnighe, Páirc an Doire, the author of the text in §407". Entry (1) Aindriú de Búrca supplied §§403–405 and 408. The §407 intro gives the first name as "Seán Ó Conbáidh".
- The §408 intro says Ó Caiside was "a well-known adventurer and poet of the 18th century, whose memory still lives". It refers to Nic Philibín, *Na Caisidigh agus a gcuid filidheachta*.
- Footnotes: p. 110 ¹ on *cloinn* (§408 (6)); p. 111 ² "Caisleach < Cais(i)deach" (§408 (5)). Both are in card 312.
- Addenda p. 170: nothing for §§407–408. The previous run had already noted that the addenda jump from 403 to 420.

## Transcription notes / uncertainties
- Same conventions as lesson 161:
  - The book's straight raised `'` is rendered as `ˈ` (stress), in `əˈta:` and `gel′ əˈmu:`.
  - The curly prime is rendered as `′`.
  - Small capitals are rendered as ɴ ʟ.
  - Dot-below letters are kept as ḍ ṭ (`la:rḍ`, `ḍz′ug`, `m′e:ḍ`, `va:ḍ`, `du:rṭ`).
- §407 (10) `pa:rʟu:s` (parlús): the r and l look like small capitals in the print. I rendered the l as ʟ and left the r plain because there is no small-capital r elsewhere. [?]
- §407 (14) `ə tiɴ′` (an tuinn) is printed with a gap, `ti ɴ′`, and is joined here.
- §408 (3) `du:rt′`: the prime looks malformed in the print. I rendered it as an ordinary `′`. [?]
- §408 (4) `fari:r` (faríor): the final r is malformed in the print. [?]
- §408 (4) `hug` (thug): there may be a dot under the h. I did not reproduce it. [?]
- Spelling side, §407 (7) *cumhacht* and (8) *chomh*: the h in each has a mark that may be a dot (*cumḣacht*, *chomḣ*). I transcribed plain "h". [?]
- §407 (6) `krin′huxt` (cruithneacht): the mark after n read as a palatal prime, not stress.

## Translation uncertainties (flagged [?] in the cards)
- §407:
  - (1) *bhuail an bás fúm de shiobhal na h-oidhch(e)*: "death came at me from walking the night". This is a literal guess.
  - (2) *Thug sé m'athair leis*: I read "He [God] took my father". The subject is not stated.
  - (3), (8), (11) *áiteamh*: taken as "homestead/dwelling" (cf. *áitreabh*). In (3), "win the homestead" might instead mean "win the contest".
  - (5) *í ag gabháil amudha*: unclear whether it is she or the speaker who is going astray.
  - (9) *cáilidheacht*: rendered loosely as "to see what the woman of the house was like".
  - (16) *feidhmeamhail*: given as "fine".
- §§407 (7) and 408 (8) *aorthann / aorthainn* (`i:rhin′`, `i:rheɴ`): I could not identify the word, so it is left untranslated in both songs. The Index (pp. 141–169) was not consulted. A reviewer should look it up there.
- §408:
  - (2) *is í gan chunntas a bheith ar mo láimh*: the sense is unclear.
  - (3) *an t-achar céadna gan mórán céille*: the sense is unclear.
  - (6) *in do cheangal foghmhair*: taken as "binding sheaves at harvest".

## Schema / data notes
- Nothing new. lesson_blocks and update_record behaved as in the last run.

## For human deletion
None.

## Follow-ups
- Check the author's initial ("T." in block 301 vs "S." in block 309).
- Look up *aorthann* and *cáilidheacht* in the TM Index.
- Next pending unit: tm-intro-notation.
