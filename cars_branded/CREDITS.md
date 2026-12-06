# Branded car credits

These are real-world marques. They live in this folder only. Delete `res://cars_branded/` and the
game runs on `res://cars_generic/`, which is 16 cars, all CC BY, no non-commercial term anywhere.

STATUS (verified 6 Dec 2026): all 30 cars identified, each to a Sketchfab page with an author and
a licence read from the API record. Matched on the original download filename (preserved in
`tools/car_batch*.sh`), the triangle count, and the material count; the material count matched
exactly for all 30, which is the strongest signal because `tools/car_prep.py` merges by material.
The GLBs themselves carry no provenance: all were re-exported through trimesh.

## Licence split - the list for the release decision

| licence | cars | count |
|---|---|---|
| CC BY (attribution only) | aventador, camaro_gs, corolla_ae86, e30, estoque, express_van, g_class_w263, mini_cooper_s, one1, p72, roma, silvia_s14, skyline_r32 | 13 |
| CC BY-NC-SA | beetle, bolide, carrera_gt, ford_gt_mkii, g63_amg, golf_gti_mk1, gt3_touring, m3_e46, m4_widebody, mustang_gtd, nsx_lb, r34_cwest, ram_trx, supra_a90_lb, tourbillon, wrangler | 16 |
| CC BY-NC | maybach_s | 1 |

So 13 of the 30 branded cars are usable in a released build with attribution alone, and 17 carry
a non-commercial term. Under a GPL release the 17 cannot ship as they are. Deleting the folder
costs 30 cars and leaves a complete, fully-attributed 16-car CC BY roster.

## Caveat that applies to every row below

Identical geometry is republished on Sketchfab by a cluster of accounts with different licences:
`huntrixhalo` and `tangwang920` re-upload the Ddiaz Design models as plain CC BY, `HiQ3D`,
`homicivan53`, `JaDin854040565` and `NicoMotoGP2011` likewise, and `lukevinnie02`,
`sscott2031`, `ProjectPower`, `Lmst_95` and others re-upload the same files with no licence at
all. A re-uploader cannot grant a licence they do not hold, so the permissive CC BY labels on
those copies are not a permission. The licence column below gives the licence on the earliest
publisher's page, which is the only one worth relying on. Where a copy we hold can be shown to
have come from a re-upload (the untouched `_hi` triangle count gives it away), the row says so.
Three cars are in that position and they are the ones where the credited licence and the
governing licence genuinely differ: **beetle**, **m3_e46**, **wrangler**. All three are credited
to Ddiaz Design under CC BY-NC-SA, and all three were downloaded from huntrixhalo's plain CC BY
re-upload, which grants nothing.

Second caveat: the underlying models look like game rips republished on Sketchfab - the M3 is
titled "2005 BMW M3 E46 GTR - NFS Most Wanted" - and several Ddiaz titles are catalogue-year
descriptions of cars from racing games. A CC licence on a page does not make the uploader the
rights holder. Attribution here answers "who put this on Sketchfab and under what terms"; it
does not answer "who owns this model". That question needs the user, and it is the same question
that blocks the desktop export.

| id | model (Sketchfab title) | author | licence | page | tris: source -> ours | confidence |
|---|---|---|---|---|---|---|
| aventador | Lamborghini Aventador | Arion Digital | CC BY | https://sketchfab.com/3d-models/lamborghini-aventador-888e37a3641d4f7b94bc1a39396e2441 | 10,252 -> 10,252 | title + materials + tris |
| beetle | 1968 Volkswagen Beetle | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/1968-volkswagen-beetle-969a477451ee40bb8e715ec0907d187e | 84,531 -> 40,460 | title + materials; copy matches the re-upload, see note |
| bolide | 2020 Bugatti Bolide Concept | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2020-bugatti-bolide-concept-658684653b154ffba72d5f9511312ca8 | 222,039 -> 80,059 | title + materials + tris |
| camaro_gs | 2008 Chevrolet Camaro GS Racecar Concept | Ddiaz Design | CC BY | https://sketchfab.com/3d-models/2008-chevrolet-camaro-gs-racecar-concept-66b93b7970a44d1ebe5ec9f6d9a29149 | 27,044 -> 27,040 | title + materials + tris |
| carrera_gt | 2004 Porsche Carrera GT | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2004-porsche-carrera-gt-a43be10ac0174dc0a35984c2d41d4058 | 225,217 -> 80,610 | title + materials + tris |
| corolla_ae86 | Toyota Corolla AE86 Trueno | Lexyc16 | CC BY | https://sketchfab.com/3d-models/toyota-corolla-ae86-trueno-fe02fba6302e450ea8424591493341ea | 27,212 -> 26,176 | title + materials exact; tris 3.8% higher than ours |
| e30 | Low Poly Car - BMW E30 1985 White | ROH3D | CC BY | https://sketchfab.com/3d-models/low-poly-car-bmw-e30-1985-white-9dea494b447e442fafbddfc7eccbf158 | 13,076 -> 13,076 | title + materials + tris |
| estoque | 2008 Lamborghini Estoque Concept | Ddiaz Design | CC BY | https://sketchfab.com/3d-models/2008-lamborghini-estoque-concept-7655ffbee31a4048a257ff5de48f2f33 | 19,501 -> 19,496 | title + materials + tris |
| express_van | 2003 Chevrolet Express GMC Savana 2500 Cargo Van | Ddiaz Design | CC BY | https://sketchfab.com/3d-models/2003-chevrolet-express-gmc-savana-2500-cargo-van-ed2a0b37a01e4e51ba5b82c35d4a9dae | 31,252 -> 31,240 | title + materials + tris |
| ford_gt_mkii | 2019 Ford GT MKII Track | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2019-ford-gt-mkii-track-bffecac59a6b4bc49534be85b5b501c0 | 103,795 -> 80,022 | title + materials + tris |
| g63_amg | 2020 Mercedes-Benz G-Class AMG G 63 | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2020-mercedes-benz-g-class-amg-g-63-64db1862be754722bbf4f23695bf06a5 | 230,325 -> 81,246 | title + materials + tris |
| g_class_w263 | Mercedes Benz G-class W263 | Lexyc16 | CC BY | https://sketchfab.com/3d-models/mercedes-benz-g-class-w263-1a2a52b16cad4e618af347461817895c | 12,518 -> 12,516 | title + materials + tris |
| golf_gti_mk1 | 1976 Volkswagen Golf GTI Mk1 | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/1976-volkswagen-golf-gti-mk1-1fc46cb37bd748e3bb9355fcedaf3817 | 48,825 -> 40,120 | title + materials + tris |
| gt3_touring | 2022 Porsche 911 GT3 Touring (992) | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2022-porsche-911-gt3-touring-992-a76364a3d50c4d78912a28250cb57be5 | 238,024 -> 80,676 | title + materials + tris |
| m3_e46 | 2005 BMW M3 E46 GTR - NFS Most Wanted | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2005-bmw-m3-e46-gtr-nfs-most-wanted-2999936a393340c0a389c6bd31961a63 | 83,754 -> 60,092 | title + materials; copy matches the re-upload, see note |
| m4_widebody | 2022 BMW G82 M4 ADRO CARBON FIBER WIDEBODY KIT | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2022-bmw-g82-m4-adro-carbon-fiber-widebody-kit-54f2273c00e94ebdba0f0db1a7945bf2 | 239,781 -> 80,953 | title + materials + tris |
| maybach_s | 2021 Mercedes-Benz S-Class Maybach | Ddiaz Design | CC BY-NC | https://sketchfab.com/3d-models/2021-mercedes-benz-s-class-maybach-53c739ff5512413e8d6c373c65b95047 | 293,331 -> 99,161 | title + materials + tris |
| mini_cooper_s | Mini Cooper S | maregajavier | CC BY | https://sketchfab.com/3d-models/mini-cooper-s-ca4076c918bc49d79ebe301343c5787d | 14,287 -> 14,287 | title + materials + tris |
| mustang_gtd | 2025 Ford Mustang GTD | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2025-ford-mustang-gtd-754d0865531a4ce6a5872afa9bac74ec | 234,057 -> 80,629 | title + materials + tris |
| nsx_lb | 2020 Honda NSX (NA1) LB★WORKS | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2020-honda-nsx-na1-lbworks-49a04d3d1a8b4f419e3f305ac694c345 | 240,789 -> 81,604 | title + materials + tris |
| one1 | Koenigsegg One:1 | iSteven | CC BY | https://sketchfab.com/3d-models/koenigsegg-one1-b4e5a4c5fa5d4d45acd6715d3325254f | 25,682 -> 25,680 | title + materials + tris |
| p72 | Low Poly Car - De Tomaso P72 2020 | ROH3D | CC BY | https://sketchfab.com/3d-models/low-poly-car-de-tomaso-p72-2020-ab85c302e652492196b600ee1eb7106a | 21,496 -> 21,495 | title + materials + tris |
| r34_cwest | 1999 Nissan Skyline GTR R34 C-West  2F2F | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/1999-nissan-skyline-gtr-r34-c-west-2f2f-38247650e5b94f2ea28e2638dce5572a | 266,076 -> 80,730 | title + materials + tris |
| ram_trx | 2021 Ram 1500 TRX | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2021-ram-1500-trx-372fbf37230c46eca1997841bfaf0758 | 264,223 -> 85,371 | title + materials + tris |
| roma | 2020 Ferrari Roma | Ddiaz Design | CC BY | https://sketchfab.com/3d-models/2020-ferrari-roma-cbc0c13c0fb54fc8bbfa79a9ff99e3aa | 241,354 -> 80,968 | title + materials + tris |
| silvia_s14 | Nissan 200SX Silvia S14 | Lexyc16 | CC BY | https://sketchfab.com/3d-models/nissan-200sx-silvia-s14-f2a917a924734a89a020e7f970e55e7c | 18,231 -> 18,229 | title + materials + tris |
| skyline_r32 | Nissan Skyline R32 GTR | Blue3D | CC BY | https://sketchfab.com/3d-models/nissan-skyline-r32-gtr-e2a16f567a7e4d0ab99c0bd6460ba396 | 27,183 -> 27,173 | title + materials + tris |
| supra_a90_lb | 2020 LB★WORKS TOYOTA SUPRA (A90) ver.2 | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2020-lbworks-toyota-supra-a90-ver2-763022501b4644bc8fbe55f95cce39e0 | 239,520 -> 80,947 | title + materials + tris |
| tourbillon | 2026 Bugatti Tourbillon | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2026-bugatti-tourbillon-4f63f5a74611477989cefd9861b9784a | 368,061 -> 81,695 | materials + decimation only; file was renamed tourbillon.glb, no title to match |
| wrangler | 2013 Equipped Jeep Wrangler Unlimited Rubicon | Ddiaz Design | CC BY-NC-SA | https://sketchfab.com/3d-models/2013-equipped-jeep-wrangler-unlimited-rubicon-e3ecbf7d1fda464cb84d4bf41925d383 | 49,265 -> 49,200 | title + materials; copy matches the re-upload, see note |

## Notes on individual rows

- `beetle`, `m3_e46`, `wrangler`: the `_hi` file was built with a 200,000-triangle ceiling and the
  original is under it, so `_hi` is the untouched source. It reads 84,529 / 83,736 / 49,200, which
  matches `huntrixhalo`'s re-uploads exactly and not Ddiaz Design's (84,531 / 83,754 / 49,265).
  So the file we hold came from that re-upload. Its page says CC BY, but Ddiaz Design's original
  is CC BY-NC-SA, and that is the licence that governs.
- `corolla_ae86`: Lexyc16's page has 27,212 faces against our 26,176, a 3.8% gap on a model that
  was never decimated (our 26,176 is under the 40,000 target). Material count matches exactly
  (16), and the title is unique on Sketchfab, so the identification holds; the gap is either the
  API's viewer count differing from the downloadable file or an edit to the model after upload.
- `tourbillon`: downloaded as a bare `tourbillon.glb`, so there was no filename to match. It is
  identified as Ddiaz Design's "2026 Bugatti Tourbillon" because that is the only one of 18
  "Bugatti Tourbillon" pages with 26 materials, which is our mesh count, and because Ddiaz is the
  source of 20 of the 30 cars here. Confidence: probable, not proven.
- `one1`: the exact-triangle-count page (`nurazi6176`, 25,680, no licence) has downloads disabled,
  so it cannot be the file we hold. iSteven's "Koenigsegg One:1" (25,682, CC BY, 2019) is the
  earliest downloadable copy.
- `aventador`: the author's account handle is `andrewswihart`; the display name on the page is
  "Arion Digital". Earlier research recorded only the display name, which is why the two looked
  like different people.
- `estoque`, `camaro_gs`, `express_van`, `roma`: Ddiaz Design models published under plain CC BY,
  not NC. Those four are usable with attribution.
- `gt3_rs_tribute`: the folder is empty (no .glb, no .tres) and the car is not in the 46-car
  roster. Nothing to credit; left in place, not deleted.

