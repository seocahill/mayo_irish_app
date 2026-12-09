# 2026-12-09 — tm-texts-folktale (nightly routine)

Unit: `tm-texts-folktale`. Source: TM §406 "Na dearbh-bhráithreacha", pp. 96–105,
`scans/tourmakeady/tourmaceady_3.pdf` spreads 13–17. The page numbers printed on each
spread match the queue (13 = pp. 96–97 … 17 = pp. 104–105), so no adjustment was needed.

## Created
- Lesson **id 161** (number 149, position 149, `dias_material`, draft): "Tourmakeady texts II: Na Dearbh-bhráithreacha (folktale)".
- lesson_blocks **301** (source, teller, de Búrca's motif note, notation pointer), **302–308** (seven card blocks covering all 33 paragraphs: (1)–(5), (6)–(10), (11)–(15), (16)–(19), (20)–(23), (24)–(27), (28)–(33)). Each card has the spelling text in `<em>`, the phonetic text in the font-mono span, and "Translation (ours)".
- vocabulary_items **4725–4732**: dearbhráthair, siobhal, sgioból, cros-bhóthar, baintreabhthach, éagcruas, gabháltas, maighistir.
- next_lesson_number 149 → 150.

Block 301 was edited once with update_record in this run (it worked). The first version said "the rest of Chapter IX comes from Aindriú de Búrca", which is wrong because §407 is by S. Ó Conbaidh. It also gave my own reading of the ḍ ṭ diacritics, which I could not check. Both are fixed: the block now says §§403–405 and 408 and gives the dot-below signs only "as printed".

## Coverage
§406 (1)–(33) in full, both layers. The intro to §406 (pp. 96–97) is paraphrased in block 301. There are no footnotes on pp. 96–105.
The queue said "Aarne-Thompson reference in the footnote", but the reference is in the body text: Stith Thompson, *Motif-Index of Folk-Literature*, Bloomington and Helsinki, 1932 ff. The block cites it that way.
Addenda p. 170: nothing for §406 (it goes from 403 to 420).
Informants p. 138: (2) M. Ó Diarmada, also of Gleann Sál, "now living in Doire an Mhianaigh. The text in §406 was recorded from him."

## Transcription notes / uncertainties
- The book marks stress with a straight raised `'` and palatalisation with a curly prime `′`. In the phonetic I used `ˈ` for stress and `′` for palatalisation. The printed `ən′'s′in′` (annsin) is rendered `ən′ˈs′in′`.
- Small capitals N and L are rendered ɴ ʟ, including the palatalised forms (ɴ′, ʟ′, e.g. `s′ʟ′i:` in (2), `ʟ′aki:` in (22)). Dot-below letters are reproduced as ḍ ṭ.
- (9) The printed `ə g′aɴ` has a small stray accent-like mark over the ə. I took it to be print noise and did not transcribe it. [?]
- (21) `ŋ′ofa:n` (ngéabhfá) is transcribed as printed: short o, no length mark. [?]
- (24) `gə la:` is printed with a lower-case l, unlike `ʟa:` elsewhere, and is kept as printed.
- (28) `v′aɴə s′es′un giɴ′ d′r′iha:r′` = *Bheannuigh seisean do'n dearbhráthair*. It is split across pp. 102/104 and was joined.
- (33) The phonetic `e: he:n′ siəd he:n′` matches the spelling *é féin 's iad féin* (the 's is absorbed). Transcribed as printed.

## Translation uncertainties (flagged for review)
- (9) *ná raibh forfhás ort, muna deas an chéad-fhocal…* is translated "may you never thrive — isn't that a fine first word…". I read it as sarcastic.
- (31) *a chaile* is given as "woman", and the card flags the gloss as uncertain.
- (33) *mac an iarla* is translated literally as "the earl's son". The story never calls the hero that elsewhere, so this needs a reviewer.
- (19) *bhanais* is translated "feast", following (25) where the same event is *féasta*.

## Schema / data notes
- vocabulary_items: if `gender` is left out, the app sets it to `m`. Only baintreabhthach (f) was set on purpose. All the others were saved as `m` by that default. That is plausible for these nouns but I did not check it, and siobhal (a verbal noun) is also `m`.
- The Index (pp. 141–169) was **not** consulted for the vocabulary glosses. They rest on the text alone. A reviewer may want to cross-check them.

## For human deletion
None.

## Follow-ups
- The queue suggests an Abairt recording later: this is the longest connected prose in the book.
- Next pending unit: tm-texts-songs (§§407–408).
