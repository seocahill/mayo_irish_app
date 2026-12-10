# Run report — tm-historical-consonants-metathesis (2026-12-10)

**Unit:** tm-historical-consonants-metathesis — "Tourmakeady historical development II: consonants & metathesis"
**Source:** TM (de Búrca, *The Irish of Tourmakeady*), Part II:
- Chapter XII, Consonants, §§445–495, pp. 123–135.
- Chapter XIII, Metathesis, §§496–500, pp. 136–137.

**Scans:** rasterised at 300 dpi:
- `tourmaceady_4.pdf` spreads 5–12 (pp. 122–137).
- `tourmaceady_4.pdf` spread 29 (Addenda pp. 170–171).

Page checks:
- The printed page numbers match the manifest formula on every spread, with no drift.
- Chapter XII starts on p. 123 and Chapter XIII ends on p. 137 (§500, followed by blank page), which confirms the unit boundary.
- The gutter was found on each spread from an ink-column profile (about x≈2060–2100 of 3509), not at the middle. Each page was read from full-resolution third-page crops.

**Addenda (pp. 170–171)**, each worked into its section:
- §461: slender gh = g′ in *glé-gheal* (section 678).
- §§465–466: "Compare 328" (section 680).
- §471: th = x′ before iə in *a Thighearna* (section 684).
- §477: the v in *ní bhfuair*, with a reference to *Irish Dialects* p. 44 (section 686).
- §488: a major isogloss against South Connacht, citing *Celtica* VII pp. 126, 131. This was not in the queue's list but is on p. 171 (rule 257, section 691).
- §491: in *garrdha* the rr counts as a single intervocalic consonant (section 693).
- §493: adds (iv) v in *uaim, uait* (section 694).

**Comparison:** the Erris side comes from lesson id 140 (number 139, rules 206–211, sections 478–500) and lesson id 141 (number 140, rules 212–215, sections 501–512), IE §§334–481, read-only. The Erris column is filled only where both books cite the same word.

#vs-erris differences found:
- *dubh* duv, *taobh* ti:(v), *uaim* (v): IE has f/w, w, w.
- *carraig* karig′: IE *carraic*.
- *maidne* mad′in′ə: IE man'a.
- *timcheall* t′im′p′uʟ: IE *thimcheall* himp'ʟ.
- *céadna* k′e:ɴi:: IE k'e:na (final vowel).
- *iolar* ulrə: IE urʟə.
- *galar*: TM has galrə and garʟə; IE gives garʟə.
- *muinéal* min′a:l / mil′a:n: IE min′e:l′ / mihn′e:l′.
- *comhartha* kohorə: IE kõhəru:.
- *comhairle* u:/o:: IE õ:.
- *tórann* to:rhiɴ′: IE *teórainn* (slender t).
- *sgartha* skarhi:: Doohoma ʃ after r.
- *dá ríribh*: TM γa:, IE da:.
- *féin*: TM also has he:n.
- Passive *-(e)adh* u: (*do rinneadh* riɴ′u:): IE has f in the passive preterite (*hinnsíodh* hinʃi:f). This one compares different verbs; a reviewer may want to drop the tag.

IE writes ʃ, ç and d/g after s, x where TM writes s′, x′ and t/k. These are treated as differences of notation and are not tagged.

## Created (lesson id 170, number 158, draft, `dias_material`)

Number 158 was checked free first, from a full lesson listing (the highest DIAS number was 157, id 169; numbers 808–811 belong to the Focail Fholaithe lessons).

| resource | ids | content |
|---|---|---|
| lessons | 170 | number/position 158 |
| lesson_blocks | 340, 341, 342 | 340 source and notation; 341 "Tourmakeady and Erris"; 342 cards for 12 phrases |
| grammar_rules | 254–260 | 254 plosives §§445–450; 255 fricatives §§451–477; 256 nasals §§478–483; 257 laterals and short vowels before nasals/laterals §§484–488; 258 vibrants and short vowels before vibrants §§489–491; 259 intrusive consonants §§492–495; 260 metathesis §§496–500 |
| grammar_sections | 670–698 | 670–674 (rule 254), 675–686 (255), 687–689 (256), 690–691 (257), 692–693 (258), 694–695 (259), 696–698 (260) |
| vocabulary_items | 4771–4784 | timcheall, muinéal, iolar, carraig, dubh, taobh, dréimire, urlár, ordóg, tarsna, bolgam, searmóin, fóthannán, seachtmhain (`gender` sent as null; TM gives no genders) |
| phrases | 182–193 | go bráth; ó shoin; ní as luaithe; dar an leabhar; ar siubhal; tabhair d(h)om; doigh fhiacal; dia hAoine; do réir; maidir lé; i n-aisgidh; dhá bhliadhain (all also shown as cards in block 342) |

The unit has no proverbs, riddles or texts.

### Same-run fixes with update_record
All of these succeeded; no records were left in error.
- 674: a typo in the Erris form of *tarathar* (srɑhər) was corrected to srahər, as in the source.
- 255: the rule body overgeneralised the loss of bh/mh after short vowels to slender bh. It now limits that loss to broad medial bh.
- 676: "Erris has o: only" for *comhairle* was an inference. It now says "IE gives nasal õ:".
- 696: a typo in the Erris form of *dearbh-bhráthair* (drichieáir) was corrected to *dricheáir*. "IE garʟə only" was softened to "IE gives garʟə".

**For human deletion:** none.

## Transcription uncertainties ([?])
- **Right margin cut off in the scan** on pp. 127, 129 and 135. We restored these in square brackets:
  - *faghái[l]*, ʟ′e:jim[′], *beannuighth[e]* (§461).
  - *adhbha[r]* (§462).
  - *iomcha[r]* (§469).
  - *aithi[s]*, *tarraingth[e]* (§472). *ithe* in the x′ list is also read from a cut word.
  - *(an) iomarcaidh* (§493).
  - b′r′iŋla:[n], *buarac[h]* (§494).
- **§461 (iii):** the value of non-palatal *-ghbh-* in *díoghbháil* d′i:va:l′ is cut off. It is shown as [?] (probably v).
- **§494 (ii):** "utterance-medially in *mar gheall* a[r] … mi:ʟt er′". The rest of the example is cut and cannot be read; it is given as printed with [?].
- **§495, cut items:**
  - *fulan[g]* (its phonetic form is lost here; §483 gives fel′iɴ′t′).
  - *mis′[…]* after *chluinfeadh muid*.
  - The third form of *éigin*, ək′i:n′u[…].
  - The page of the *Hermathena* reference, "p. 18[?]".
  - The second example of final h after a short vowel, *s(e)…*.
- **§495 end:** the visible text of p. 135 ends after one line of (ii). The rest of the page is blank apart from show-through, and p. 137 ends the same way at a chapter end. Nothing seems missing, but this is not certain.
- **Dot under a letter:** printed in *páitse* p′a:ṭs′ə (§449, §499, shown with [?]), in *(a)deireadh sé* ə′d′er′eḍ s′e: (§467) and in mar′iḍ l′e: (§498). Reproduced as printed; its meaning is not explained on these pages.
- **§468 *deichneabhar*:** printed d′in·hu:r, with a raised dot where a prime is expected. Given as d′in′hu:r [?].
- **§461 *fiadhánta* f′i:a:ɴtes:** the final -s is as printed (marked [?]).
- **References printed as "(3)" in §460 and "(15)" in §483:** these are probably text or informant numbers. They are quoted, not interpreted.
- **Glosses** are ours throughout, including *páitse* 'page, attendant'.

## Suggested follow-ups
- A clean copy of pp. 127, 129 and 135 (right margin) would close most of the [?] items.
- A reviewer may want to drop the #vs-erris tag on the passive ending (section 681), because the comparison uses different verbs.
- Section 698 cites IE §469 for *tuigsin*; the Erris section covers §§468–470 together.
- The next pending unit is tm-distribution-syllable. The queue notes suggest marking it skipped rather than extracting it.
- `scans/erris_1_2/Irish_of_Erris_1_2.pdf` is still `new` in the manifest. It will be scoped once no `pending` units remain.
