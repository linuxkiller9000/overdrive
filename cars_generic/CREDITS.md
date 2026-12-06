# Generic car credits

Fictional low-poly roster, the default set. 16 cars, all from Sketchfab, all CC BY 4.0.

STATUS (verified 6 Dec 2026): every row is identified. Author, licence and page are read from
the Sketchfab API record, not inferred. Each row was matched on three independent numbers:
the original download filename (preserved in `tools/car_batch.sh` / `tools/car_batch2.sh`),
the triangle count, and the material count. The material count matched exactly for all 16
cars, which is the strongest of the three because `tools/car_prep.py` merges by material, so
the number of meshes in our .glb equals the number of materials in the source.

Method: `https://api.sketchfab.com/v3/search?type=models&q=<name>` (no token needed) to find
candidates, then `https://api.sketchfab.com/v3/models/<uid>` for licence, author and page.
The downloaded GLBs carry no provenance of their own: every one was re-exported through
trimesh, so the asset metadata reads only "generator: https://github.com/mikedh/trimesh".

Attribution line to use in the game's credits screen: see the last section.

| id | model (Sketchfab title) | author | licence | page | tris: source -> ours | confidence |
|---|---|---|---|---|---|---|
| bokaroo_67 | Bokaroo '67 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/bokaroo-67-low-poly-model-22015d1863d6455aa31cfd738b972c50 | 28,316 -> 25,047 | title + materials + tris |
| canyon_75_taxi | Canyon '75 Taxi - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/canyon-75-taxi-low-poly-model-9e8f92a215784f3d8aaaaeab1bef54c4 | 20,037 -> 20,029 | title + materials + tris |
| coupe_33 | Coupe '33 Hot Rod #2 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/coupe-33-hot-rod-2-low-poly-model-c880d700b7ec445ea9718e1b73f97e3e | 18,294 -> 18,268 | title + materials + tris |
| doutrive_78 | Doutrive '78 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/doutrive-78-low-poly-model-30700a84311c4bea9ef722f0773ce92a | 24,585 -> 24,581 | title + materials + tris |
| fairheaven_cop | Fairheaven LT '80 Cop Cruiser - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/fairheaven-lt-80-cop-cruiser-low-poly-model-61766c1e6e1e4b2b803c174f33433a74 | 19,505 -> 19,501 | title + materials + tris |
| fairheaven_lt | Fairheaven LT '80 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/fairheaven-lt-80-low-poly-model-e2678da920cc4be68dbc193727919ffb | 19,709 -> 19,705 | title + materials + tris |
| fairheaven_sw | Fairheaven SW '84 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/fairheaven-sw-84-low-poly-model-aa0becb6e854422596cac6b21bf79787 | 19,461 -> 19,461 | exact |
| kiri_86 | Kiri '86 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/kiri-86-low-poly-model-5c17c582ef9549798f694b660feea42a | 20,319 -> 20,314 | title + materials + tris |
| lasley_67 | Lasley '67 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/lasley-67-low-poly-model-1269720ec7b84c899eac77c1d325141e | 21,050 -> 21,034 | title + materials + tris |
| lightbody_lifted_85 | Lightbody Lifted '85 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/lightbody-lifted-85-low-poly-model-67beae18c3d24be68f9c8f0ec382d8e3 | 37,407 -> 25,087 | title + materials + tris |
| md_84_armored | MD '84 Armored - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/md-84-armored-low-poly-model-26e809cce40e4359a3199649f12ef295 | 20,364 -> 20,355 | title + materials + tris |
| negotiator_80 | Negotiator '80 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/negotiator-80-low-poly-model-892b2684fb37442299bfad9222cf331c | 19,747 -> 19,765 | title + materials; tris 18 higher than ours (0.09%) |
| phoenix_455 | Phoenix 455 '71 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/phoenix-455-71-low-poly-model-955edc733c6d44fabc0ad7c246a15896 | 25,947 -> 24,997 | title + materials + tris |
| riverside_88 | Riverside '88 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/riverside-88-low-poly-model-8509a7f82665442592627940b7a1cfab | 19,332 -> 19,331 | title + materials + tris |
| saba_v12 | Saba V12 '95 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/saba-v12-95-low-poly-model-3ab977050c334c13b6abb5de078b4957 | 24,552 -> 24,512 | title + materials + tris |
| shvan_92 | Shvan '92 - Low poly model | Daniel Zhabotinsky | CC BY | https://sketchfab.com/3d-models/shvan-92-low-poly-model-09d718c9cf72401b8534d265a06a803f | 23,045 -> 23,045 | exact |

All 16 are by the same author, Daniel Zhabotinsky, published 2020-2021. The set is a designed
fictional roster (Bokaroo, Doutrive, Fairheaven, Kiri, Lasley, Negotiator, Phoenix, Saba, Shvan,
Riverside, Canyon, Coupe, Lightbody, MD, Fairheaven SW/LT) with a consistent 8-material build,
so the roster's invented names are the author's own, not renamed by us.

Two notes:
- `fairheaven_cop` is the "Fairheaven LT '80 Cop Cruiser" variant of the same base model as
  `fairheaven_lt`; they are separate Sketchfab pages and both are credited above.
- `md_84_armored` also exists as an unlicensed re-upload by `madoy` (not downloadable). The
  author above is the original, published 2020-09-27.

## Attribution text for the credits screen

"Generic cars: Daniel Zhabotinsky (sketchfab.com/DanielZhabotinsky), CC BY 4.0.
Jarama track layout: Speed Dreams, Leandro Vergara, CC BY 4.0."

CC BY 4.0 requires the author, the licence and a link, and a note of any changes. We changed
the models: decimated to 25,000 triangles, textures shrunk to 1024, transforms baked, merged
by material. Say so in the credits ("modified: reduced poly count and texture size").

