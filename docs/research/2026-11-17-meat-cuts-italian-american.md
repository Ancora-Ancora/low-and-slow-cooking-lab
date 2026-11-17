# Meat cuts for the butcher charts: Italian and American styles

Date: 2026-11-17. Scope: beef, pork, lamb and chicken, each in Italian and American butchery style (8 charts). Purpose: a closed cut catalogue to transcribe into database migrations, plus location notes to draw a stylised side view per chart.

## How to read this note

- **Drawing convention.** Every location assumes a **left side view with the head on the left** (the usual orientation of US and Italian charts). "Front" means toward the head, "top" means the spine (dorsal), "bottom" means the belly (ventral). Rib numbers count from the neck backward.
- **Ordering rule (requested).** Cuts with an area come first, front to back and top to bottom within each band. Then offal, then the whole animal last. Where a source has its own numbering, it is shown in the **Ref** column. The app's numbering is the **#** column.
- **Evidence tags.** `[S#]` points to the source list at the end. `(unsourced)` means common trade usage that I could not tie to a fetched primary source. Treat those as proposals to review, not facts.
- **Fetch limits.** The Beef Checkoff cut chart page (`beefitswhatsfordinner.com/cuts/cut-charts`), the pork.org cut chart, the FSIS chicken page and the eCFR returned HTTP 403, 404 or a redirect. I used USDA IMPS PDFs (downloaded and text-extracted), the Cornell LII copy of 9 CFR 381.170, and search snippets of the Beef Checkoff primal pages instead.

## Sources

| Id | Source | URL |
|---|---|---|
| S1 | USDA AMS, IMPS Fresh Beef Series 100 (draft 9-30-2020, supersedes the Nov 2014 edition) | https://www.ams.usda.gov/sites/default/files/media/IMPS100SeriesDraft2020.pdf |
| S2 | USDA AMS, IMPS Fresh Lamb and Mutton Series 200 | https://www.ams.usda.gov/sites/default/files/media/IMPS_200_Fresh_Lamb_and_Mutton%5B1%5D.pdf |
| S3 | USDA AMS, IMPS Fresh Pork Series 400 (draft 2020) | https://www.ams.usda.gov/sites/default/files/media/IMPS400SeriesDraft2020.pdf |
| S4 | USDA AMS, IMPS Variety Meats and Edible By-Products Series 700 (draft 2020) | https://www.ams.usda.gov/sites/default/files/media/IMPS700SeriesDraft2020.pdf |
| S5 | 9 CFR § 381.170, standards for kinds and classes of poultry, cut-up parts (Cornell LII copy) | https://www.law.cornell.edu/cfr/text/9/381.170 |
| S6 | Beef Checkoff, "Beef. It's What's For Dinner": primal pages for rib, short plate, flank, shank and square-cut chuck. Read through search snippets only, because a direct fetch returned 403 | https://www.beefitswhatsfordinner.com/cuts/cut/2851/rib-primal , https://www.beefitswhatsfordinner.com/cuts/cut/2850/short-plate-primal , https://www.beefitswhatsfordinner.com/cuts/cut/2458/flank-steak , https://www.beefitswhatsfordinner.com/cuts/cut/44467/shank-primal , https://www.beefitswhatsfordinner.com/cuts/cut/2946/square-cut-chuck-primal |
| S7 | American Lamb Board, "9 Cuts of Lamb Defined". Primal definitions from its Curriculamb material, read through a search snippet | https://americanlamb.com/faq/9-cuts-of-lamb-defined/ , https://americanlamb.com/wp-content/uploads/2023/02/2020-Lamb-CurriculambUpdated.pdf |
| S8 | National Pork Board, pork ribs page | https://new.pork.org/cuts/pork-ribs/ |
| S9 | Camera di Commercio di Cuneo with Borsa Merci Telematica Italiana, *Tagli di carne bovina – Studio di mercato* (c. 2010), §3.2, pp. 112–126. It reproduces the **Mipaaf** numbered beef chart (Fig. 3.2, "Fonte: Mipaaf"), Mipaaf's tables of names by city (Fig. 3.3–3.21), and muscle lists from Coalvi (Consorzio Razza Piemontese) | https://www.cn.camcom.it/sites/default/files/uploads/documents/Prezzi/BMTI/Tagli%20di%20carne%20bovina.pdf |
| S10 | Regulation (EC) No 543/2008 (poultrymeat marketing standards), Italian text, Art. 1(2) "tagli di pollame" and Art. 3(4) "frattaglie" | https://eur-lex.europa.eu/legal-content/IT/TXT/HTML/?uri=CELEX:32008R0543 |
| S11 | Disciplinare di produzione IGP "Abbacchio Romano" (Mipaaf, eAmbrosia attachment), Art. 5 cuts | https://webgate.ec.europa.eu/eambrosia-api/api/v1/attachments/59388 |
| S12 | it.wikipedia, "Carne di maiale" (numbered chart "Parti del maiale"), and the "Capocollo (taglio di carne)" and "Lonza (taglio di carne)" articles. Secondary source | https://it.wikipedia.org/wiki/Tagli_di_carne_suina , https://it.wikipedia.org/wiki/File:Parti_del_maiale.svg , https://it.wikipedia.org/wiki/Capocollo_(taglio_di_carne) , https://it.wikipedia.org/wiki/Lonza_(taglio_di_carne) |
| S13 | Dissapore, "L'arte di comprare dal macellaio" (beef categories and regional names). Secondary source | https://www.dissapore.com/cucina/larte-di-comprare-dal-macellaio-una-piccola-guida/ |
| S14 | Scatti di Gusto, "10 tagli carne bovina" (US cut to Italian equivalent). Secondary source | https://www.scattidigusto.it/10-tagli-carne-bovina/ |
| S15 | "Elenco codici CUN" (Mipaaf/MASAF list of Commissione Unica Nazionale price-list items, 30-03-2026). Read through a search snippet only, because the PDF text could not be extracted | https://emiliaromagna.cia.it/wp-content/uploads/2026/04/Elenco-codici-CUN-30-03-2026.pdf |

Not found or not usable: a single **official national Italian table** of retail cut names for pork, lamb or chicken. The Cuneo study itself names the absence of a single classification system as a market problem [S9, Conclusioni]. For beef, the Mipaaf chart in S9 is the closest thing to an official numbered chart. ISMEA, Coldiretti and Federcarni pages with numbered charts did not come up in searches.

---

## Q1. Cuts per chart, numbering, and proposed ordered tables

**Answer (summary).**

- **US beef, lamb and pork** have an authoritative numbering: the USDA IMPS item numbers (100 series beef, 200 lamb, 400 pork, 700 variety meats) [S1–S4]. They identify products, not areas on a chart, so I use them as reference codes.
- **US chicken** has no numbered chart. Parts are defined in 9 CFR 381.170(b), by paragraph [S5].
- **Italian beef** has a Mipaaf numbered chart of **19 cuts**, grouped in three commercial categories [S9].
- **Italian chicken** parts are defined, unnumbered, in Reg. (EC) 543/2008 [S10].
- **Italian lamb** cuts are listed in the IGP *disciplinari* [S11].
- **Italian pork** has no official chart that I could find. The best numbered chart available is it.wikipedia's 12-part pig (secondary) [S12].

The tables below give the proposed app numbering. Counts:

| Chart | Areas | Offal | Whole | Total |
|---|---|---|---|---|
| US beef | 22 | 8 | 1 | 31 |
| IT beef | 20 | 8 | 1 | 29 |
| US pork | 14 | 12 | 1 | 27 |
| IT pork | 14 | 9 | 1 | 24 |
| US lamb | 10 | 6 | 1 | 17 |
| IT lamb | 9 | 4 | 1 | 14 |
| US chicken | 7 (+3 composite) | 3 | 1 | 14 |
| IT chicken | 6 (+2 composite) | 4 | 1 | 13 |

### 1.1 US beef (primals plus key sub-primals)

US primal structure, from IMPS:

- **Chuck** (113): the rib end is cut between the 5th and 6th ribs. Brisket and foreshank come off at a right angle [S1].
- **Rib** (103): seven ribs, 6th to 12th [S1].
- **Short plate** (121): immediately ventral to the rib, 7 ribs [S1].
- **Brisket** (118): front end of the sternum, deep and superficial pectorals [S1].
- **Foreshank** (117) [S1].
- **Full loin** (172): short loin (173) with the 13th rib, plus sirloin (181), split by a straight cut in front of the hip cartilage [S1].
- **Flank**: below the loin [S6].
- **Round** (158): the hindshank (157) comes off through the stifle joint, following the seam between shank and heel [S1].

| # | Ref (IMPS) | Italian name | English name | Synonyms IT | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | 116I | Collo (chuck) | Chuck neck | collo | neck roast | yes | Front-most block, from the head joint back to the shoulder. Top half of the neck down to the throat line. | S1 |
| 2 | 116A / 116D | Chuck roll (reale/sottospalla) | Chuck roll | — | chuck eye roll, Denver cut (1116G steaks from the underblade) | yes | Top of the chuck, along the spine above the shoulder blade, from the neck back to the 5th/6th rib line. Upper third of the body. | S1 |
| 3 | 114D | Copertina di spalla (flat iron) | Top blade (flat iron) | copertina, cappello del prete | flat iron steak, top blade steak | yes | Oval on the outer face of the shoulder blade, under area 2. Upper-middle band of the shoulder (M. infraspinatus). | S1, S6, S14 |
| 4 | 114 / 114E | Fesone di spalla (clod) | Shoulder clod | fesone di spalla | clod, arm roast | yes | Below area 3 on the shoulder, over the upper arm (humerus), down to the elbow. | S1 |
| 5 | 130 | Costine di chuck | Chuck short ribs | costine, costolette | chuck flanken | yes | Lower chuck rib wall (ribs 2–5), behind area 4, above the brisket, ending at the 5th/6th rib line. | S1 |
| 6 | 118 / 120 | Brisket (petto) | Brisket | punta di petto (closest Italian cut) | packer brisket; flat (120A) and point (120B) | yes | Lower chest in front of and between the forelegs, from the throat to about the 5th rib, below areas 4–5. | S1, S14 |
| 7 | 117 | Geretto anteriore | Foreshank | stinco, ossobuco (when cross-cut) | shank cross-cut | yes | Front leg from the elbow down to the knee. | S1, S6 |
| 8 | 103 / 112 | Costata / reale (rib) | Rib (ribeye, prime rib) | costata | prime rib, ribeye roll, rib roast | yes | Top band behind area 2, ribs 6–12, from the spine down about a third of the body depth. | S1, S6 |
| 9 | 123A / 123C | Costine (short ribs di piatto) | Plate short ribs | costolette | short ribs, "dino ribs" (unsourced) | yes | Below area 8, over ribs 6–8 (123C is defined on the 6th–8th ribs), a band about a third of the body depth. | S1 |
| 10 | 121 / 121C / 121D | Pancia (short plate, skirt) | Short plate, skirt steak | lombetti (skirt, per S14), pancia | outside skirt (diaphragm), inside skirt | yes | Lowest band behind the brisket, ribs 6–12, from below area 9 to the belly line. Skirt is the diaphragm on the inner wall. | S1, S6, S14 |
| 11 | 180 / 175 | Controfiletto | Strip loin | controfiletto, roast-beef | New York strip, Kansas City strip | yes | Top band behind area 8, from the 13th rib to just in front of the hip. | S1, S14 |
| 12 | 189 | Filetto | Tenderloin | filetto | filet mignon (unsourced), fillet | yes | Thin band just under area 11, running back under area 13 to the hip (psoas muscles, inside the body cavity roof). | S1 |
| 13 | 184 | Scamone (top sirloin) | Top sirloin butt | scamone | top sirloin | yes | Top band behind area 11, from in front of the hip to the hip joint (gluteus medius). | S1 |
| 14 | 184D | Codone di scamone (picanha) | Top sirloin cap | — | picanha, coulotte (1184D steak), rump cap | yes | Thin wedge on the rear-upper edge of area 13, where the rump curves down toward the tail. | S1 |
| 15 | 185C | Tri-tip | Tri-tip | — | triangle, bottom sirloin tri-tip | yes | Triangle under area 13 and in front of the thigh, above the flank (tensor fasciae latae). | S1, S14 |
| 16 | 193 | Bavetta / pancia (flank) | Flank steak | bavetta, bavetta di pancia (unsourced) | flank | yes | Lower belly behind area 10 and under the loin, up to the front of the hind leg. | S1, S6 |
| 17 | 140 | Onglet | Hanging tender | lombatello (unsourced) | hanger steak, onglet, pillar | yes | Small area at the lower edge where the plate meets the flank, under the front of the loin. It hangs from the diaphragm. | S1 |
| 18 | 168 / 169 | Fesa interna | Top (inside) round | fesa, rosa, scannello | inside round | yes | Upper rear of the hind leg, from below the rump down to mid-thigh, on the rear edge (it is the inner muscle, shown at the back). | S1 |
| 19 | 167 | Noce | Knuckle (sirloin tip) | noce | sirloin tip | yes | Front of the thigh, over the femur and kneecap, below area 15 and in front of area 20. | S1 |
| 20 | 171B | Fesa esterna (sottofesa) | Bottom round, outside flat | sottofesa | outside round (flat), gooseneck (170) | yes | Middle of the outer thigh, between area 19 at the front and area 21 at the back, from mid-thigh to above the stifle. | S1 |
| 21 | 171C | Girello di coscia | Eye of round | girello, magatello | eye round | yes | Narrow vertical band on the rear edge of the thigh, below area 18 (semitendinosus). | S1 |
| 22 | 157 | Geretto posteriore | Hindshank | stinco, ossobuco | shank cross-cut | yes | Hind leg from the stifle down to the hock, including the heel. | S1, S6 |
| 23 | 1710 | Lingua | Tongue | lingua | beef tongue | no | — | S4 |
| 24 | 1703 | Guancia | Cheek meat | guanciale di manzo | beef cheeks | no | — | S4 |
| 25 | 1791 | Coda | Oxtail | coda | oxtail | no | — | S4 |
| 26 | 1739 | Trippa (cuffia) | Honeycomb tripe | trippa, cuffia, busecca | tripe | no | — | S4 |
| 27 | 1724 | Fegato | Liver | fegato | beef liver | no | — | S4 |
| 28 | 1723 | Cuore | Heart | cuore | beef heart | no | — | S4 |
| 29 | 1728 | Rognone | Kidney | rognone, rene | beef kidney | no | — | S4 |
| 30 | 1722 | Animelle | Sweetbreads (thymus) | animelle | sweetbreads | no | — | S4 |
| 31 | 100 | Carcassa intera | Whole carcass | mezzena (half) | side (101) | no | — | S1 |

### 1.2 Italian beef (Mipaaf 19-cut chart, punta di petto and fiocco split)

**Mipaaf numbering and categories** [S9 Fig. 3.2, confirmed by the section headings 1–19]:

- **First category** (all hindquarter): Lombata (1), Filetto (2), Scamone (3), Fesa esterna (5), Noce (6), Fesa interna (7).
- **Second category**: Girello di coscia (4), Pesce (8), Fesone di spalla (11), Copertina (12), Girello di spalla (13), Taglio reale (14), Sottospalla (15), Braciole (17), Petto (18).
- **Third category**: Geretto posteriore (9), Pancia (10), Geretto anteriore (16), Collo (19).

The forequarter gives shoulder, breast and belly cuts. The hindquarter gives back and leg cuts [S9 §3.2]. The Mipaaf numbers follow category, not position, so I reorder them by position and keep the Mipaaf number in **Ref**.

For the English names, I map each Italian cut to its US counterpart through the muscles both sources name. These are mappings, not translations:

- copertina = infraspinatus = US top blade 114D
- girello di spalla = supraspinatus = chuck tender 116B
- girello = semitendinosus = eye of round 171C
- fesa esterna = biceps femoris = outside round flat 171B
- pesce = gastrocnemius and superficial digital flexor = heel

Muscle lists come from [S9] (citing Coalvi) and [S1].

| # | Ref (Mipaaf) | Italian name | English name | Synonyms IT (regional, city per Mipaaf) | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | 19 | Collo | Neck | giogo (Firenze), guido (Bologna), locena (Napoli, Potenza), rosciale (Bari, Foggia), modegal (Venezia), spinello (Palermo), coddu (Reggio Calabria), sapura (Messina); "collo" in most northern and central cities | neck | yes | Front of the body from the head to the withers and the shoulder, full neck depth (cervical vertebrae). | S9 |
| 2 | 17 | Braciole | Fore-rib steaks | costata (Messina, Palermo), costate (L'Aquila), braciola di costa (Padova), costole, costa (Roma), bistecche di costa (Macerata) | fore rib, chuck-eye rib | yes | Top band right behind the neck, over the withers and the first dorsal ribs, above the shoulder (above area 3), up to the start of area 10. | S9, S9 Fig. 3.2 (read as image) |
| 3 | 12 | Copertina | Top blade (flat iron) | cappello del prete (Milano), sorra (Firenze), polpa di spalla (Bologna, Perugia, Roma), paletta (Genova), zogia (Venezia), spalla (several southern cities). Sub-cuts: muscolo di spalla (Milano: brione; Roma: pulcio) and copertina di sotto | flat iron, top blade | yes | Narrow band along the top of the shoulder blade, directly below area 2. | S9, S14, S1, S9 Fig. 3.2 (read as image) |
| 4 | 13 | Girello di spalla | Chuck tender (shoulder "eye") | fusello (Milano), sbordone (Roma), soppelo (Firenze), rollino (Torino), lacertiello (Napoli), lacertino di spalla (Bari, Foggia), rotondino di spalla (Genova), ovu di spadda (Sicily, Reggio C.) | chuck tender, mock tender | yes | Narrow vertical strip on the front edge of the shoulder, between the neck (area 1) and area 5. | S9, S1, S9 Fig. 3.2 (read as image) |
| 5 | 15 | Sottospalla | Chuck, under-blade | reale (Milano), costa della croce (Milano), fracosta (Roma), polso (Firenze), giogo (Perugia), locena (Napoli), sopracosta (Mantova), fondo di schiena (Padova, Treviso, Venezia), matamà (Genova), spinello (Palermo) | chuck (under blade) | yes | Centre of the shoulder, below area 3, between area 4 (front) and area 6 (back). | S9, S9 Fig. 3.2 (read as image) |
| 6 | 11 | Fesone di spalla | Shoulder clod (arm) | polpa di spalla (Bologna, Parma, Perugia), spalla (Bari, Napoli, Torino), scapìn (Venezia), ciangolino or cotenotto (Firenze), punta di spalla (Genova), spadda (Messina) | shoulder clod | yes | Rear lower part of the shoulder, behind area 5, down to the elbow, above area 8. | S9, S9 Fig. 3.2 (read as image) |
| 7 | 18a | Punta di petto | Point-end brisket (Italian cut) | petto, punta di petto (Bari, Bologna, Milano, Roma, …), petto grosso (Roma) | brisket (closest US cut) | yes | Lower front edge of the chest, in front of and between the forelegs, below areas 4 and 5. | S9, S14, S9 Fig. 3.2 (read as image) |
| 8 | 18b | Fiocco | Thin brisket / navel end (Italian cut) | fiocco (Milano, Verona, Treviso), petto (Trento, Venezia, Padova), zoia (Treviso) | brisket (navel end) | yes | Lower edge of the chest behind area 7, under area 6, toward the belly. | S9, S9 Fig. 3.2 (read as image) |
| 9 | 16 | Geretto anteriore | Foreshank | muscolo anteriore (Firenze, Roma, Torino, Venezia), gamboncello (Bari, Napoli), ossobuco (several), muscolo di spalla (Padova, Treviso), muscolo diritto (Genova) | foreshank | yes | Front leg from the elbow to the knee. | S9 |
| 10 | 1 | Lombata | Loin (striploin and costata) | controfiletto (Parma), lombo (Roma, Bologna, Bari), roast-beef (Milano, Padova, Treviso, Belluno, Mantova), lonza (Torino), biffo (Napoli), trinca (Messina, Palermo), lai sottile (Venezia). Sub-cut: costata (front, dorsal vertebrae) | strip loin | yes | Top band along the spine from behind area 2 to the hip. | S9, S13 |
| 11 | 2 | Filetto | Tenderloin (fillet) | filetto (the same name everywhere) | tenderloin, fillet | yes | Inside the rear part of area 10, drawn as a triangle at its lower rear edge (psoas, against the lumbar vertebrae). | S9, S13 |
| 12 | 14 | Taglio reale | Chuck-rib set (intercostal) | biancostato (Milano, Vicenza), spuntature (Roma), restringitura (Firenze), costata (Bologna), corazza (Napoli), stecca or fracosta (Treviso), ossette (Genova) | chuck short ribs (closest) | yes | Mid-height block of the rib cage directly behind the shoulder, below area 10, in front of area 13. | S9, S9 Fig. 3.2 (read as image) |
| 13 | 10 | Pancia | Belly (flank and plate) | scalfo (Milano), falda (Firenze), spuntature di lombo (Roma), pancettone (Bari, Napoli), panzetta (Genova), finta cartella (Bologna), tasto (Padova, Treviso, Venezia, Verona), spezzato (Torino) | flank, plate | yes | Middle and lower body behind area 12 up to the hind leg, below area 10. | S9 |
| 14 | 3 | Scamone | Rump | pezza (Roma), groppa (Firenze), culaccio (L'Aquila, Trento), culatello (Parma), fetta (Bologna), cima (Venezia), colarda (southern cities), straculo, sottofilettone | rump, top sirloin (by muscle) | yes | Top of the rump behind area 10, from the hip to the tail head (gluteal muscles). | S9, S13 |
| 15 | 5 | Fesa esterna | Bottom round flat | sottofesa (Parma), controgirello (Roma, Padova, Perugia), lucertolo (Firenze), fetta di mezzo (Milano), culatta (Bologna), dietrocoscia (Napoli, Bari, Palermo) | outside round | yes | Upper middle of the thigh, directly below area 14. | S9, S1 |
| 16 | 4 | Girello di coscia | Eye of round | magatello (Milano), lacerto (Bari, Napoli, …), coscia rotonda (Torino), lai di fuori (Venezia), rotondino (Genova), girello (most cities) | eye of round | yes | Narrow band on the rear edge of the thigh, from below the tail down toward the stifle (semitendinosus). | S9, S13, S1 |
| 17 | 7 | Fesa interna | Top round | rosa (Milano, Macerata), scannello (Roma, Firenze, Bologna, L'Aquila, Perugia), fesa (Veneto), natica (Napoli, Potenza), sfasciatura (Bari, Foggia, Sicily), schenello (Genova), lai de dentro (Venezia) | top round, inside round | yes | Middle of the thigh below area 15, in front of area 16. | S9, S13, S1 |
| 18 | 6 | Noce | Knuckle (sirloin tip) | soccoscio (Firenze), boccia grande (Torino), bordone (Bologna), culatta (Venezia), pescetto (Genova), bausa (Palermo, Reggio C.), pezza a cannello (Bari, Napoli) | knuckle, sirloin tip | yes | Front lower part of the thigh over the kneecap, below area 17, behind the flank. | S9, S13, S1 |
| 19 | 8 | Pesce | Heel of round (gastrocnemius) | campanello (Roma, Perugia, L'Aquila), piccione (Roma), callo del campanello (Firenze), muscolo posteriore (Genova, Venezia), muscolo (Trento, Treviso), gallinella (Piemontese breed) | heel | yes | Bottom of the thigh behind the stifle, above the hock (calf muscles). | S9, S1 |
| 20 | 9 | Geretto posteriore | Hindshank | giaret (Torino), gamboncello (Bari, Napoli), muscolo posteriore, ossobuco, geretto (Milano, Parma, Verona) | hindshank | yes | Hind leg below areas 18 and 19, down to the hock. | S9 |
| 21 | — | Lingua | Tongue | lingua | ox tongue | no | — | S4 (US analogue), see Open points |
| 22 | — | Guancia (guanciale di manzo) | Cheek | guanciale, ganassino (unsourced) | ox cheek | no | — | unsourced |
| 23 | — | Coda | Oxtail | coda (coda alla vaccinara) | oxtail | no | — | unsourced |
| 24 | — | Trippa | Tripe | busecca (Milano), lampredotto (Firenze, abomasum), cuffia, centopelli (unsourced) | tripe | no | — | unsourced |
| 25 | — | Fegato | Liver | fegato | liver | no | — | unsourced |
| 26 | — | Cuore | Heart | cuore | heart | no | — | unsourced |
| 27 | — | Rognone | Kidney | rognone | kidney | no | — | unsourced |
| 28 | — | Animelle | Sweetbreads | animelle | sweetbreads | no | — | unsourced |
| 29 | — | Mezzena / bovino intero | Whole animal (side) | mezzena, quarto anteriore, quarto posteriore | side, carcass | no | — | S9 |

Note: the Italian rows "18a/18b" split Mipaaf's single **Petto (18)**. Mipaaf itself distinguishes two cuts inside the petto, punta di petto and fiocco [S9 §3.2.2]. The split matches the requirement that "punta di petto" exist as its own cut, separate from the US brisket.

### 1.3 US pork

IMPS boundaries [S3]:

- **Shoulder** (403): cut off by a straight cut about 1 inch behind the elbow tip.
- **Jowl** (419): taken from the shoulder.
- **Picnic** (405): the butt is cut off dorsal to the shoulder joint.
- **Butt** (406; 406A boneless is also called "Boston Butt").
- **Loin** (410): what remains after shoulder, leg, belly and fat back are removed.
- **Belly** (408): from the side, after leg, shoulder, loin, fat back and spareribs are removed.
- **Spareribs** (416): at least 11 ribs.
- **Back ribs** (422): at least 8 ribs from the loin, "also referred to as Baby Back Ribs".
- **Leg** (401).

National Pork Board placement [S8]: spareribs "come from the belly". Back ribs come "from the blade and center section of the pork loin". Country-style ribs are "cut from where the loin and shoulder meet".

| # | Ref (IMPS) | Italian name | English name | Synonyms IT | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | 419 | Guanciale (jowl) | Jowl | gola, guanciale | jowl | yes | Under the head, from the jaw to the throat, below area 2. | S3 |
| 2 | 406 / 406A | Coppa / capocollo (butt) | Boston butt | coppa, capocollo | pork butt, shoulder butt, blade (boneless) | yes | Top of the shoulder behind the head, from the neck back to about the 4th–5th rib, above the shoulder joint. | S3 |
| 3 | 405 | Spalla (picnic) | Picnic shoulder | spalla | picnic, picnic ham (unsourced) | yes | Lower shoulder below area 2, from the shoulder joint down to the elbow. | S3 |
| 4 | 417A | Stinco anteriore | Front hock | stinco, garretto | shoulder hock | yes | Front leg from the elbow to the knee. | S3 |
| 5 | 420 | Zampetto anteriore | Front foot | piedino, zampino | front trotter | yes | Front leg below the knee. | S3 |
| 6 | 410 / 412 | Lombo (lonza, carré) | Loin | lonza, carré, arista | center-cut loin, loin roast, chops (blade, rib, T-bone, porterhouse, sirloin per IMPS 412) | yes | Top band from behind area 2 to in front of the ham (area 12), upper third of the body. | S3 |
| 7 | 422 | Costine di lombo (baby back) | Back ribs | costine, puntine (unsourced) | baby back ribs, loin back ribs | yes | Strip at the lower edge of the front two-thirds of area 6, over the dorsal rib heads. | S3, S8 |
| 8 | 415 | Filetto | Tenderloin | filetto | tenderloin | yes | Thin band under the rear part of area 6, ending at the ham. | S3 |
| 9 | 413D | Lombo (parte posteriore) | Sirloin | — | sirloin end, sirloin roast | yes | Rear end of the loin above area 8, just in front of the ham. | S3 |
| 10 | 416 / 416A | Costine (spareribs) | Spareribs | costine, puntine | spare ribs, St. Louis style (416A) | yes | Rib wall below area 7, from behind the shoulder to the last rib, middle band. | S3, S8 |
| 11 | 408 / 409 | Pancetta | Belly | pancetta, pancia | pork belly, side (fresh bacon) | yes | Lowest band from behind the front leg to the hind leg, below area 10, extending back past the ribs. | S3 |
| 12 | 401 / 402 | Coscia (fresh ham) | Ham (leg) | coscia, prosciutto fresco, cosciotto | fresh ham, leg | yes | Rump and hind leg, from about 1.5 in. in front of the aitch bone down to the hock. | S3 |
| 13 | 417B | Stinco posteriore | Hind hock | stinco | ham hock, leg hock | yes | Hind leg from the bottom of the ham to the hock joint. | S3 |
| 14 | 420A | Zampetto posteriore | Hind foot | piedino | hind trotter | yes | Hind leg below the hock. | S3 |
| 15 | 4703 | Guancia (carne) | Cheek meat | guanciale (inner muscle) | pork cheeks | no | — | S4 |
| 16 | 4705 | Musetto | Snout | musetto, grugno | snout | no | — | S4 |
| 17 | 4707 | Orecchio | Ear | orecchio | pig ear | no | — | S4 |
| 18 | 4710 | Lingua | Tongue | lingua | tongue | no | — | S4 |
| 19 | 4723 | Cuore | Heart | cuore | heart | no | — | S4 |
| 20 | 4724 | Fegato | Liver | fegato | liver | no | — | S4 |
| 21 | 4728 | Rognone | Kidney | rognone | kidney | no | — | S4 |
| 22 | 4744 | Budella (intestino crasso) | Chitterlings | budella | chitlins (unsourced) | no | — | S4 |
| 23 | 4737 | Stomaco (trippa di maiale) | Stomach (maws) | trippa di maiale | maws | no | — | S4 |
| 24 | 4791 | Coda | Tail | coda | pig tail | no | — | S4 |
| 25 | 4771 | Cotenna | Skin | cotenna, cotica | pork rind, skin | no | — | S4 |
| 26 | 4772 | Rete (omento) | Caul fat | rete, omento | caul | no | — | S4 |
| 27 | 400A | Maialino intero | Whole roasting pig | maialino da latte, porchetta | whole hog | no | — | S3 |

### 1.4 Italian pork

The best available numbered chart is the 12-part it.wikipedia legend [S12]:

1 musetto, 2 orecchio, 3 guanciale, 4 collo (capocollo), 5 carré, 6 spalla, 7 piedi anteriori, 8 pancetta, 9 lombata, 10 coscia o cosciotto, 11 coda, 12 zampe.

Lardo and filetto are described there but not numbered [S12]. The CUN price list names the wholesale pieces [S15, search snippet]: coscia fresca per crudo, lombo taglio Bologna, lombo taglio Padova, coppa, busto con coppa, spalla disossata, pancettone con bronza, pancetta squadrata. The CUN pieces are wholesale primals, not retail areas.

| # | Ref | Italian name | English name | Synonyms IT | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | wiki 3 | Guanciale | Jowl (cheek) | gola, barbozza (unsourced) | jowl, pork cheek | yes | Lower side of the head, from behind the eye to the throat. | S12 |
| 2 | wiki 4 | Coppa (capocollo) | Neck (coppa) | capocollo, collo, scamerita (Toscana), locena (South), lonza (central Italy, see Open points) | coppa, neck | yes | Top of the neck behind the head, back to the first dorsal ribs, above area 3. | S12, S15 |
| 3 | wiki 6 | Spalla | Shoulder | spalla, spalla disossata (CUN) | shoulder | yes | Upper front leg and shoulder blade, below area 2, down to the elbow. | S12, S15 |
| 4 | — | Stinco anteriore | Front shank | stinco, garretto | front hock | yes | Front leg from the elbow to the knee. | unsourced |
| 5 | wiki 7 | Zampetto anteriore | Front foot | piedino, piedi anteriori | front trotter | yes | Front leg below the knee. | S12 |
| 6 | (wiki, not numbered) | Lardo | Back fat | lardo, lardo dorsale | fatback | yes | Thin strip along the whole top line of the back, from behind area 2 to the rump. | S12 |
| 7 | wiki 5 | Carré | Rack (rib loin) | arista (Toscana), lonza (South), costolette, braciole | rack, rib chops, bone-in loin | yes | Front half of the back below area 6, over the dorsal ribs, behind area 2. | S12 |
| 8 | wiki 9 | Lombo (lombata) | Loin (boneless, lumbar) | lonza (North), lombata, lombo taglio Padova or Bologna (CUN wholesale) | loin | yes | Rear half of the back below area 6, from the last rib to the ham. | S12, S15 |
| 9 | (wiki, not numbered) | Filetto | Tenderloin | filetto, filetto di maiale | tenderloin | yes | Thin band under the rear part of area 8, ending at the ham. | S12 |
| 10 | — | Costine | Spare ribs | puntine, spuntature (Roma, unsourced), costine | spareribs | yes | Rib wall below areas 7–8, middle band. | unsourced |
| 11 | wiki 8 | Pancetta | Belly | pancia, pancetta, pancettone (CUN wholesale) | belly | yes | Lowest band from behind the front leg to the hind leg. | S12, S15 |
| 12 | wiki 10 | Coscia | Leg (ham) | prosciutto (fresco), cosciotto, coscia fresca (CUN) | leg, fresh ham | yes | Rump and hind leg to the hock. | S12, S15 |
| 13 | — | Stinco posteriore | Hind shank | stinco | ham hock | yes | Hind leg from the bottom of the coscia to the hock. | unsourced |
| 14 | wiki 12 | Zampetto posteriore | Hind foot | zampa, piedino | hind trotter | yes | Hind leg below the hock. | S12 |
| 15 | wiki 1 | Musetto | Snout | muso, grugno | snout | no | — | S12 |
| 16 | wiki 2 | Orecchio | Ear | orecchie | ear | no | — | S12 |
| 17 | — | Lingua | Tongue | lingua | tongue | no | — | unsourced |
| 18 | — | Cuore | Heart | cuore | heart | no | — | unsourced |
| 19 | — | Fegato | Liver | fegatelli (in rete), fegato | liver | no | — | unsourced |
| 20 | — | Rognone | Kidney | rognoncino | kidney | no | — | unsourced |
| 21 | wiki 11 | Coda | Tail | coda | tail | no | — | S12 |
| 22 | — | Cotenna | Skin | cotica, cotenna | rind, skin | no | — | unsourced |
| 23 | — | Rete | Caul fat | omento, rete | caul | no | — | unsourced |
| 24 | — | Maialino intero | Whole piglet | porchetta, maialino da latte | whole pig, suckling pig | no | — | unsourced |

### 1.5 US lamb

IMPS boundaries [S2]:

- **Shoulder** (206/207): Style A has 4 ribs (ribs 1–4), Style B has 5.
- **Rack** (204): Style A has 8 ribs (ribs 5–12), Style B has ribs 6–13.
- **Breast** (209): removed from the rack and the shoulder.
- **Foreshank** (210).
- **Loin** (232): Style A keeps the 13th rib with the hindsaddle.
- **Flank** (232E): "abdominal muscles ventral to the loin".
- **Sirloin** (245).
- **Leg** (233).
- **Hindshank** (233F): through the stifle joint.

The American Lamb Board counts four primals (shoulder, rack, loin, leg) plus breast, shank, neck, flank and foreshank [S7]. It states there is no official number of lamb cuts [S7].

| # | Ref (IMPS) | Italian name | English name | Synonyms IT | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | (part of 206) | Collo | Neck | collo | neck slices | yes | From the head to the shoulder, full neck depth. | S7, S2 |
| 2 | 207 / 208 | Spalla | Square-cut shoulder | spalla | shoulder, blade, arm (chops) | yes | Shoulder blade and upper arm, ribs 1–4, from the top line to the elbow, behind area 1. | S2, S7 |
| 3 | 209 | Petto | Breast | petto, punta di petto | breast, riblets (209A) | yes | Lower chest below areas 2 and 5, between the forelegs and back to about the 12th rib. | S2, S7 |
| 4 | 210 | Stinco anteriore | Foreshank | stinco | foreshank | yes | Front leg from the elbow to the knee (trotter removed). | S2 |
| 5 | 204 | Carré (costolette) | Rack | carré, costolette | rack of lamb, rib chops, hotel rack | yes | Top band behind area 2, ribs 5–12, upper half of the body. | S2, S7 |
| 6 | 232 / 246 | Sella (lombata) | Loin | sella, lombata, nodino | loin, loin chops, saddle (double loin) | yes | Top band behind area 5, from the 13th rib to the front of the hip. | S2, S7 |
| 7 | 232E | Pancia (fianco) | Flank | pancia, fianco | flank | yes | Lower belly below area 6, between area 3 and the hind leg. | S2, S7 |
| 8 | 245 | Sottofiletto / sella posteriore | Sirloin | — | sirloin, sirloin chops | yes | Top band behind area 6, from the hip to the top of the leg. | S2 |
| 9 | 233 / 234 | Cosciotto | Leg | cosciotto, coscio | leg of lamb | yes | Rump and hind leg from behind area 8 down to the stifle. | S2, S7 |
| 10 | 233F | Stinco posteriore | Hindshank | stinco | hindshank, shank | yes | Hind leg from the stifle to the hock. | S2, S7 |
| 11 | 2710 | Lingua | Tongue | lingua | tongue | no | — | S4 |
| 12 | 2723 | Cuore | Heart | cuore | heart | no | — | S4 |
| 13 | 2724 | Fegato | Liver | fegato | liver | no | — | S4 |
| 14 | 2728 | Rognone | Kidney | rognoni | kidney | no | — | S4 |
| 15 | 2722 | Animelle | Sweetbreads | animelle | sweetbreads | no | — | S4 |
| 16 | 2751 | Testicoli | Testicles | granelli (unsourced) | lamb fries (unsourced) | no | — | S4 |
| 17 | 200 | Agnello intero | Whole carcass | carcassa | whole lamb | no | — | S2 |

### 1.6 Italian lamb

The official reference is the IGP "Abbacchio Romano" disciplinare. The lamb "può essere immesso al consumo intero e/o porzionato" as: **Intero; Mezzena; Spalla; Coscio; Costolette; Testa e coratella (cuore, polmone e fegato)** [S11 Art. 5]. Collo, petto, pancia, sella and stinco are common retail names (unsourced). I add them so the chart covers the whole body.

| # | Ref | Italian name | English name | Synonyms IT | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | — | Collo | Neck | collo, colletto | neck | yes | From the head to the shoulder. | unsourced |
| 2 | IGP | Spalla | Shoulder | spalla | shoulder | yes | Shoulder blade and upper front leg, from the top line to the elbow. | S11 |
| 3 | — | Petto | Breast | punta di petto, costine | breast | yes | Lower chest below areas 2 and 5. | unsourced |
| 4 | — | Stinco anteriore | Foreshank | stinco | foreshank | yes | Front leg from the elbow to the knee. | unsourced |
| 5 | IGP | Costolette (carré) | Rack (rib chops) | carré, costolette, scottadito (unsourced) | rack, chops | yes | Top band behind area 2, over the dorsal ribs. | S11 |
| 6 | — | Sella (lombata) | Saddle (loin) | lombata, lombo | loin, saddle | yes | Top band from the last rib to the hip. | unsourced |
| 7 | — | Pancia | Belly (flank) | pancia, fianco | flank, belly | yes | Lower belly below area 6. | unsourced |
| 8 | IGP | Coscio (cosciotto) | Leg | coscio (Lazio), cosciotto | leg | yes | Rump and hind leg to the stifle. | S11 |
| 9 | — | Stinco posteriore | Hind shank | stinco | hindshank | yes | Hind leg from the stifle to the hock. | unsourced |
| 10 | IGP | Testa | Head | testa, capoccia (Roma, unsourced) | head | no | — | S11 |
| 11 | IGP | Coratella | Pluck (heart, lungs, liver) | coratella, corata | pluck | no | — | S11 |
| 12 | — | Animelle | Sweetbreads | animelle | sweetbreads | no | — | unsourced |
| 13 | — | Rognoni | Kidneys | rognone | kidney | no | — | unsourced |
| 14 | IGP | Agnello intero | Whole lamb | abbacchio (Lazio, milk-fed), mezzena (half) | whole lamb | no | — | S11 |

### 1.7 US chicken

Parts are defined in **9 CFR 381.170(b)** [S5]:

- breasts (b)(1)
- drumsticks (b)(4)
- thighs (b)(5)
- legs (b)(6)
- wings (b)(7)
- backs (b)(8)
- necks (b)(10)
- halves (b)(11)
- quarters (b)(12)
- breast quarter (b)(13)
- leg quarter (b)(15)
- wing drummette (b)(18)
- wing portion (b)(19), the wing minus the drummette
- giblets (b)(21): "approximately equal numbers of hearts, gizzards, and livers"

| # | Ref (9 CFR 381.170) | Italian name | English name | Synonyms IT | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | (b)(10) | Collo | Neck | collo | neck | yes | From the head to the shoulder joint. | S5 |
| 2 | (b)(1) | Petto | Breast | petto | breast, split breast, breast fillet | yes | Lower front of the body from the shoulder joint along the keel, below the wing. | S5 |
| 3 | (b)(18) | Ala (parte superiore) | Wing drummette | aletta | drumette | yes | Upper wing segment (humerus) next to the body. | S5 |
| 4 | (b)(19) | Ala (punta e parte centrale) | Wing portion (flat and tip) | aletta | wing flat, wingette; tip | yes | Outer wing segments beyond area 3. | S5 |
| 5 | (b)(8) | Schiena | Back | dorso, carcassa | back | yes | Top line from the shoulder joint to the tail, including the pelvic bones. | S5 |
| 6 | (b)(5) | Sovracoscia | Thigh | sovracoscia | thigh | yes | Upper leg from the hip joint to the knee, below area 5. | S5 |
| 7 | (b)(4) | Fuso | Drumstick | fusello, fuso | drumstick, leg | yes | Lower leg from the knee to the hock. | S5 |
| 8 | composite | Coscia | Leg quarter | coscia intera, coscia di pollo | chicken leg, whole leg | composite | Composite of #6 Thigh + #7 Drumstick (with a portion of the back): no area of its own; the chart highlights its parts. | S5 |
| 9 | composite | Ala intera | Whole wing | ala, ali | wing | composite | Composite of #3 Wing drummette + #4 Wing portion: no area of its own; the chart highlights its parts. | S5 |
| 10 | composite | Mezzo pollo | Half chicken | metà pollo | half broiler, split chicken | composite | Composite of #1–#7 (one side): no area of its own; the chart highlights its parts. | S5 |
| 11 | (b)(21) | Cuore | Heart | cuore | heart | no | — | S5 |
| 12 | (b)(21) | Ventriglio | Gizzard | durello, magone (unsourced) | gizzard | no | — | S5 |
| 13 | (b)(21) | Fegatini | Liver | fegatini, fegato | chicken liver | no | — | S5 |
| 14 | — | Pollo intero | Whole chicken | pollo | whole bird, broiler, fryer | no | — | S5 (halves and quarters are defined from the whole eviscerated carcass) |

### 1.8 Italian chicken

**Reg. (EC) 543/2008**, Art. 1(2), Italian terms [S10]:

- metà
- quarto
- cosciotto (two hindquarters still joined by part of the back)
- petto con osso
- coscia (femur, tibia and fibula)
- coscetta (coscia with part of the back)
- sovraccoscia (femur)
- fuso (tibia and fibula)
- ala ("l'omero, il radio e l'ulna"; the tip may be absent)
- ali non separate
- filetto / fesa (turkey)
- petto con forcella
- magret

Art. 3(4): giblets are heart, **neck**, gizzard and liver [S10].

| # | Ref (Reg. 543/2008) | Italian name | English name | Synonyms IT | Synonyms EN | Area | Location (head left) | Src |
|---|---|---|---|---|---|---|---|---|
| 1 | Art. 3(4) | Collo | Neck | collo | neck | yes (see Open points) | From the head to the shoulder joint. | S10 |
| 2 | Art. 1(2) | Petto | Breast | petto con osso, petto disossato, filetto di petto | breast | yes | Lower front of the body along the breastbone, below the wing. | S10 |
| 3 | Art. 1(2) | Ala | Wing | aletta, ali | wing | yes | The whole wing, from the shoulder joint to the tip. | S10 |
| 4 | — | Schiena (dorso) | Back | dorso, carcassa, busto | back, frame | yes | Top line from the shoulder joint to the tail. | S10 (the back is cited as "parte del dorso" in coscetta and ali non separate) |
| 5 | Art. 1(2) | Sovraccoscia | Thigh | sovracoscia | thigh | yes | Upper leg from the hip joint to the knee. | S10 |
| 6 | Art. 1(2) | Fuso | Drumstick | fusello, fuso | drumstick | yes | Lower leg from the knee to the hock. | S10 |
| 7 | composite | Coscia | Leg (thigh with drumstick) | coscia intera, coscia di pollo | chicken leg, whole leg | composite | Composite of #5 Sovraccoscia + #6 Fuso: no area of its own; the chart highlights its parts. | S10 ("coscia" = sovraccoscia + fuso) |
| 8 | composite | Mezzo pollo | Half chicken | metà pollo | half chicken | composite | Composite of #1–#6 (one side): no area of its own; the chart highlights its parts. | S10 |
| 9 | Art. 3(4) | Cuore | Heart | cuore | heart | no | — | S10 |
| 10 | Art. 3(4) | Ventriglio | Gizzard | durello, magone (unsourced) | gizzard | no | — | S10 |
| 11 | Art. 3(4) | Fegato | Liver | fegatini | liver | no | — | S10 |
| 12 | — | Zampe | Feet | zampe, zampette | chicken feet, paws (unsourced) | no | — | unsourced |
| 13 | — | Pollo intero | Whole chicken | pollo | whole chicken | no | — | S10 (cuts are defined from the carcass) |

---

## Q2. Names across styles

**Answer.**

- **American cuts in Italian.** Italian sources give equivalents for only a handful of US cuts [S14]:
  - brisket → punta di petto
  - flat iron → copertina di spalla, "il cappello del prete"
  - tri-tip → spinacino
  - New York strip → controfiletto
  - skirt → lombetti
  - short ribs → costolette
  - porterhouse → bistecca alla fiorentina

  The English trade name is used in Italian otherwise. Where no Italian source names an equivalent, I propose the Italian cut covering the same muscles, using the muscle definitions in IMPS [S1] and Mipaaf/Coalvi [S9]. In the app, show the English name as the Italian display name too (e.g. "Tri-tip", "Brisket"), with the Italian anatomical equivalent as a search synonym. BBQ users in Italy search by the US name (unsourced, product judgement).
- **Italian cuts in English.** English sources rarely name Italian cuts. The defensible rendering is the US or UK cut made of the same muscles, as given in the "English name" column of Table 1.2. Muscle matches I could verify:

  | Italian cut | Muscles | US cut |
  |---|---|---|
  | copertina | infraspinatus | top blade 114D |
  | girello di spalla | supraspinatus | chuck tender 116B |
  | girello di coscia | semitendinosus | eye of round 171C |
  | fesa esterna | biceps femoris | outside round flat 171B |
  | noce | quadriceps (vasti) | knuckle 167 |
  | fesa interna | semimembranosus, sartorius, gracilis | top round 168 |
  | scamone | gluteus medius | top sirloin 184 |
  | filetto | psoas | tenderloin 189 |
  | punta di petto | pectoralis profundus | brisket 118/120 |

  Sources: [S9], [S1]. For cuts with no US muscle equivalent (taglio reale, sottospalla, braciole, fiocco), use a descriptive English name and keep the Italian one as a synonym.

## Q3. Synonyms in use

**Answer.**

- **Italian regional names.** These are given per city by Mipaaf for every beef cut [S9]. Table 1.2 lists the most useful ones (Milan, Rome, Florence, Turin, Naples, Bologna, Venice and Sicily). Notable cross-region collisions:
  - "fracosta" is sottospalla in Rome but taglio reale in Treviso.
  - "culatta" is fesa esterna in Bologna but noce in Venice.
  - "scannello" is fesa interna in Rome and Florence but appears among the noce names for Macerata.
  - "girello di spalla" in Belluno means copertina.
  - "lonza" is a pork cut north of Rome but beef lombata in Turin.

  So search must be per chart (per animal and style), never global.
- **National name.** I used the Mipaaf heading name (lombata, scamone, fesa interna, …) [S9]. Milan names (magatello, fusello, cappello del prete, biancostato, scalfo, reale) are the most common alternatives in northern retail, and Rome names (pezza, campanello, scannello, sbordone, spuntature) in central Italy [S9, S13].
- **Pork.** Lonza changes meaning by region. In the North it is the boneless loin, in the Centre it can mean the coppa or neck, in the Marche it is a cured sausage, and in the South it means the carré. Capocollo is also called coppa, scamerita (Toscana) or locena (South) [S12].
- **US alternative names.** These come from IMPS item names and notes [S1, S3]:
  - Top (Inside) Round, Bottom (Gooseneck) Round, Outside Round (Flat), Sirloin Tip (Knuckle), Shoulder (Clod)
  - Hanging Tender, "sometimes referred to as 'hanger steak', 'onglet steak' or 'pillar'"
  - top sirloin cap steak "sometimes referred to as a 'Coulotte Steak'"
  - an under-blade steak "sometimes referred to as 'Denver Cut'"
  - pork butt, also "Boston Butt" or "Blade"
  - back ribs, also "Baby Back Ribs"

  UK names (topside, silverside, thick flank, shin, collar) are left out: the app's English is American (decided 2026-11-17).

## Q4. Location notes for drawing

**Answer.** Locations are in the tables. Extra drawing rules:

- **Bands.** Draw three horizontal bands: dorsal, middle (rib wall or shoulder), ventral. Then cut them with vertical separations.
  - Beef: chuck/rib between the 5th and 6th ribs, rib/loin at the 12th–13th rib, short loin/sirloin just in front of the hip, loin/round at the hip joint [S1].
  - Lamb (Style A): shoulder/rack between the 4th and 5th ribs, rack/loin between the 12th and 13th, loin/leg in front of the hip [S2].
  - Pork: shoulder about 1 in. behind the elbow, leg about 1.5 in. in front of the aitch bone [S3].
- **Inner muscles.** Tenderloin/filetto, skirt and hanger are inside the body cavity. Draw them as thin bands just below the dorsal band (tenderloin) or along the lower rib edge (skirt, hanger) so they stay clickable. Mark them visually as "inside".
- **Round/coscia.** In a side view the inner (medial) muscles cannot be seen. The usual convention, which I propose, puts fesa interna/top round at the upper rear, girello/eye of round on the rear edge, fesa esterna/bottom round in the middle of the outer thigh, and noce/knuckle at the front over the kneecap. This follows the muscle relations given in S9 (girello "a diretto contatto" with the fesa esterna; noce in contact with the femur, at the front).
- **Composite cuts.** Do not give an area to composite cuts. Leave out halves, quarters, leg quarters, "coscia" (thigh with drumstick), bracelet, saddle and mezzena, or add them later as no-area entries (see Open points).

## Q5. Level of detail

**Answer.**

- **US references stop at primal plus sub-primal.** IMPS goes down to individual muscles, marked "(IM)" [S1]. The Beef Checkoff chart shows primals with the retail cuts inside them [S6]. The American Lamb Board uses 4 primals and 9 cuts [S7]. Pork Checkoff and NPB use primals: loin, butt, picnic, rib, ham and belly [S8, and a pork.org search snippet].
- **Italian references are already at sub-primal ("taglio") level.** Mipaaf beef has 19 cuts, which sit between US primals and US sub-primals in granularity [S9]. Pork, lamb and chicken are at retail-piece level [S11, S12].

**Chosen level per chart (aim: 10–30 drawable areas):**

| Chart | Level chosen | Areas | Why |
|---|---|---|---|
| US beef | Primals split into the sub-primals that matter for low and slow and BBQ (chuck roll, flat iron, clod, chuck short ribs, brisket, plate short ribs, skirt, picanha, tri-tip, hanger, the 4 round sub-primals) | 22 | Primals alone (8–9 areas) would hide brisket point/flat, short ribs, tri-tip and picanha, which are the cuts users search for. IMPS gives each one an item number and muscle. |
| IT beef | Mipaaf 19 cuts, with petto split into punta di petto and fiocco | 20 | Keeps the official numbered chart. The split keeps the punta di petto, which differs from the US brisket, as its own cut. |
| US pork | IMPS primals plus rib sub-primals (back ribs, spareribs) and tenderloin/sirloin | 14 | Ribs and butt are the core BBQ cuts. |
| IT pork | Retail pieces (wiki chart plus lardo, filetto, costine, stinchi) | 14 | Matches Italian counter names. CUN wholesale pieces are too coarse. |
| US lamb | IMPS/ALB primals plus breast, flank, neck, shanks and sirloin | 10 | The ALB "9 cuts" plus the IMPS sirloin. |
| IT lamb | IGP cuts plus common retail pieces | 9 | Only slightly under 10. Lamb has few traditional pieces. |
| US/IT chicken | Standard parts | 7 / 6 | Anatomy limits it. Splitting further (e.g. oyster) has no official definition. |

---

## Open points

1. **Tri-tip = spinacino?** Decided: no. Tri-tip (tensor fasciae latae, bottom sirloin [S1]) keeps the name "Tri-tip" in both languages, and "spinacino" is not a synonym of it, because in Italy it usually names part of the round.
2. **Top round = scamone?** S14 maps US Top Round to "il nostro Scamone" and Top Sirloin to "controfiletto". By muscle, scamone = gluteus medius = top sirloin, and top round = fesa interna [S1, S9]. I followed the muscle mapping. S14 is a secondary source and should not drive the catalogue.
3. **Sottospalla, braciole, taglio reale.** Resolved by reading S9 Fig. 3.2 (p. 113) as an image: braciole (17) is the top band right behind the neck, above the shoulder; copertina (12) is under it; girello di spalla (13) is the front strip of the shoulder; sottospalla (15) is the centre of the shoulder; fesone (11) its rear lower part; taglio reale (14) is the mid-height rib block behind the shoulder, under the lombata and in front of the pancia (10). Table 1.2 was renumbered front to back with these positions.
4. **Costata.** Decided: costata stays inside lombata, as Mipaaf has it, and is a synonym of lombata, not an area of its own.
5. **Garbled synonym lists.** The S9 PDF lays the city lists out in two columns. Text extraction interleaved some of them (scamone, noce, fesa interna, pancia, geretti, braciole, petto), so a few city attributions in Table 1.2 may be wrong. The names themselves are reliable. Re-check against the PDF pages 114–126 before writing migrations. The app stores synonyms without their city, and the interleaving stays within each cut's own table, so it does not affect the catalogue data.
6. **No official Italian pork, lamb or chicken retail chart.** Italian pork rests on it.wikipedia [S12] plus CUN wholesale names (snippet only) [S15]. Italian lamb rests on one IGP disciplinare [S11]. Several Italian rows are marked unsourced. ISMEA, Coldiretti or Federcarni charts were not found. A butcher-association handbook would settle them.
7. **Offal and extremities.** Decided: a part of the silhouette cooked as a piece is an area (feet, trotters, shanks, chicken neck); an organ or minor appendage is offal (snout, ear, tail, oxtail).
8. **Composite cuts.** Decided: the catalogue has composite cuts (cuts made of other cuts of the same chart, highlighted through their parts), numbered after the areas and before offal. Only chicken has them: leg, half chicken (both styles) and whole wing (US). Beef, pork and lamb have none, because their areas already are the pieces sold.
9. **Inner muscles drawn as areas.** Tenderloin, skirt, hanger and the medial round muscles are not visible from the side. Drawing them is a convention, not anatomy.
10. **Sources not fetched.** The Beef Checkoff cut chart, the pork.org cut chart, the FSIS chicken page and the eCFR (403, 404 or redirect) were not fetched. The NAMP Meat Buyer's Guide is paywalled. The IMPS documents used are the 2020 drafts for beef, pork and variety meats. The AMS index did not show whether they have been finalised.
11. **Unsourced synonyms.** Decided: common-usage names stay as proposals for the user to review in this note before `/mra-track`; British names are left out, because the app's English is American.
