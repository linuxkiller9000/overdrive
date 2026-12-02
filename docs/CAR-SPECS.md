# Car specs

Every roster car carries its own top speed, mass, power, class, rank and hull.
Class and rank are derived: S >= 480 hp/t or >= 330 km/h, then A >= 330, B >= 230, C >= 150, D below.
rank = hp per tonne * 2.2 + top speed km/h * 4.2. max_hull = 10 * round(mass/180 + (4 - class index) * 1.2) pips, clamped 5..18.

verified = the cited pages carried every number in the row. partial = some figures confirmed, the rest are best published numbers still needing a second citation.

## Branded cars

| car | class | rank | top km/h | mass kg | power ps | hull | source | verified |
|---|---|---|---|---|---|---|---|---|
| aventador | S | 2598 | 355 | 1550 | 780 | 90 | lamborghinimontreal.com LP780-4 Ultimae | v |
| beetle | D | 1121 | 203 | 1230 | 150 | 120 | vwpress.co.uk New Beetle specs (numbers not in fetched excerpt) | p |
| bolide | S | 4024 | 380 | 1450 | 1600 | 80 | bugatti.com/en/models/bolide | v |
| camaro_gs | B | 1787 | 290 | 1760 | 455 | 120 | chevrolet Camaro brochure (2016, 6.2 V8 290 km/h) | v |
| carrera_gt | S | 2362 | 330 | 1380 | 612 | 80 | en.wikipedia.org/wiki/Porsche_Carrera_GT | v |
| corolla_ae86 | D | 1084 | 190 | 1000 | 130 | 100 | en.wikipedia.org/wiki/Toyota_AE86 (curb weight verified, JDM power/speed not) | p |
| e30 | C | 1360 | 230 | 1200 | 215 | 100 | en.wikipedia.org/wiki/BMW_M3 + bmwgroup-classic.com (215 PS, 230 km/h, curb 1165-1360 kg) | v |
| estoque | A | 1790 | 250 | 1665 | 560 | 100 | en.wikipedia.org/wiki/Lamborghini_Estoque (curb verified, concept power/speed not) | p |
| express_van | D | 957 | 170 | 2500 | 276 | 180 | chevrolet.com Express (page did not return specs) | p |
| ford_gt_mkii | S | 2570 | 350 | 1400 | 700 | 80 | media.ford.com Ford GT Mk II (page did not return specs) | p |
| g63_amg | C | 1427 | 220 | 2560 | 585 | 180 | mbusa.com G63 (577 hp verified, mass/top speed not) | p |
| g_class_w263 | D | 900 | 165 | 2350 | 170 | 180 | auto-data.net G-Class W463 (170 hp / 165 km/h verified, mass not) | p |
| golf_gti_mk1 | D | 1044 | 180 | 840 | 110 | 90 | volkswagen-newsroom.com Golf 1 GTI (110 PS / 180 km/h verified, mass not) | p |
| gt3_touring | A | 2080 | 311 | 1450 | 510 | 90 | porsche.com 911 GT3 Touring (510 PS verified, top speed/mass not) | p |
| m3_e46 | C | 1531 | 250 | 1570 | 343 | 120 | ultimatespecs.com BMW E46 M3 | v |
| m4_widebody | B | 1843 | 280 | 1682 | 510 | 120 | en.wikipedia.org/wiki/BMW_M4 (mass and 280 km/h verified, power not) | p |
| maybach_s | C | 1521 | 250 | 2350 | 503 | 170 | en.wikipedia.org/wiki/Mercedes-Benz_S-Class_(W223) (curb 1995-2350 kg, Maybach 250 km/h) | p |
| mini_cooper_s | C | 1430 | 246 | 1280 | 231 | 110 | ultimatespecs.com Mini F56 JCW | v |
| mustang_gtd | A | 2420 | 325 | 1700 | 815 | 110 | ford.com/performance/mustang-gtd (815 HP / 325 km/h verified, mass not) | p |
| nsx_lb | A | 2020 | 307 | 1725 | 573 | 110 | en.wikipedia.org/wiki/Honda_NSX_(second_generation) + acuranews.com (573 hp, 1725 kg, 191 mph) | v |
| one1 | S | 4017 | 440 | 1360 | 1341 | 80 | koenigsegg.com technical-specifications-one1 | v |
| p72 | S | 2482 | 300 | 1350 | 750 | 80 | detomaso-automobili.com P72 production spec (750 hp verified, mass/speed not) | p |
| r34_cwest | C | 1512 | 266 | 1560 | 280 | 120 | evo.co.uk Skyline GT-R R34 (1560 kg / 165 mph verified, power not) | p |
| ram_trx | B | 1334 | 190 | 2880 | 702 | 180 | caranddriver.com + en.wikipedia.org/wiki/Ram_1500_TRX (702 hp, 2880 kg verified, top speed not) | p |
| roma | A | 2213 | 320 | 1570 | 620 | 100 | en.wikipedia.org/wiki/Ferrari_Roma (620 PS / 1570 kg verified, top speed not) | p |
| silvia_s14 | C | 1401 | 235 | 1170 | 220 | 100 | en.wikipedia.org/wiki/Nissan_Silvia (S14 curb 1170 kg verified, power/speed not) | p |
| skyline_r32 | C | 1481 | 250 | 1430 | 280 | 120 | fastcar.co.uk R32 buyers guide (1430 kg / 155 mph verified, power not) | p |
| supra_a90_lb | C | 1548 | 250 | 1502 | 340 | 120 | media.toyota.co.uk GR Supra tech specs | v |
| tourbillon | S | 3854 | 445 | 1995 | 1800 | 110 | tourbillon.bugatti.com | v |
| wrangler | D | 1055 | 180 | 2100 | 285 | 160 | edmunds.com Wrangler (285 hp verified, mass/top speed not) | p |

## Generic cars (derived from the measured body box)

| car | class | rank | top km/h | mass kg | power ps | hull | derivation |
|---|---|---|---|---|---|---|---|
| bokaroo_67 | A | 2095 | 323 | 2047 | 687 | 130 | derived: measured body box 4.23 x 1.80 x 1.44 m, class ladder (hp/t 336) |
| canyon_75_taxi | C | 1540 | 257 | 1520 | 318 | 120 | derived: measured body box 4.23 x 1.63 x 1.09 m, class ladder (hp/t 209) |
| coupe_33 | B | 1987 | 310 | 1776 | 553 | 120 | derived: measured body box 4.23 x 1.80 x 1.21 m, class ladder (hp/t 311) |
| doutrive_78 | C | 1355 | 235 | 1230 | 206 | 100 | derived: measured body box 4.23 x 1.50 x 0.87 m, class ladder (hp/t 168) |
| fairheaven_cop | D | 1160 | 212 | 1266 | 155 | 120 | derived: measured body box 4.23 x 1.46 x 0.93 m, class ladder (hp/t 123) |
| fairheaven_lt | D | 1238 | 221 | 1109 | 156 | 110 | derived: measured body box 4.23 x 1.48 x 0.75 m, class ladder (hp/t 141) |
| fairheaven_sw | C | 1298 | 228 | 1149 | 178 | 100 | derived: measured body box 4.23 x 1.50 x 0.79 m, class ladder (hp/t 155) |
| kiri_86 | C | 1617 | 266 | 1359 | 309 | 110 | derived: measured body box 4.23 x 1.65 x 0.91 m, class ladder (hp/t 227) |
| lasley_67 | B | 1843 | 293 | 2047 | 570 | 140 | derived: measured body box 4.23 x 1.80 x 1.44 m, class ladder (hp/t 279) |
| lightbody_lifted_85 | B | 1787 | 286 | 1834 | 488 | 130 | derived: measured body box 4.23 x 1.76 x 1.28 m, class ladder (hp/t 266) |
| md_84_armored | B | 1651 | 270 | 1899 | 446 | 130 | derived: measured body box 4.23 x 1.72 x 1.37 m, class ladder (hp/t 235) |
| negotiator_80 | C | 1429 | 244 | 1187 | 218 | 100 | derived: measured body box 4.23 x 1.54 x 0.81 m, class ladder (hp/t 184) |
| phoenix_455 | B | 1766 | 284 | 1232 | 321 | 90 | derived: measured body box 4.23 x 1.73 x 0.76 m, class ladder (hp/t 261) |
| riverside_88 | C | 1498 | 252 | 1145 | 229 | 100 | derived: measured body box 4.23 x 1.57 x 0.75 m, class ladder (hp/t 200) |
| saba_v12 | A | 2078 | 321 | 1374 | 456 | 90 | derived: measured body box 4.23 x 1.80 x 0.85 m, class ladder (hp/t 332) |
| shvan_92 | B | 1918 | 302 | 1886 | 557 | 130 | derived: measured body box 4.23 x 1.80 x 1.30 m, class ladder (hp/t 295) |
