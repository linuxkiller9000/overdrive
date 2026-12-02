#!/bin/bash
# kind id file tris
cd /downloads
FLIP="aventador beetle camaro_gs corolla_ae86 estoque express_van ford_gt_mkii g_class_w263 golf_gti_mk1 m3_e46 mini_cooper_s one1 silvia_s14 skyline_r32 wrangler bolide carrera_gt e30 g63_amg gt3_touring m4_widebody maybach_s mustang_gtd nsx_lb p72 r34_cwest ram_trx roma supra_a90_lb tourbillon"
while read kind id f tris; do
  out=~/od/cars_$kind/$id; mkdir -p $out
  fl=""; case " $FLIP " in *" $id "*) fl="--flip";; esac
  python3 ~/od/tools/car_prep.py "$f" $out/$id.glb --tris $tris $fl 2>&1 | tail -1 | cut -c1-260
done <<'LIST'
branded r34_cwest 1999_nissan_skyline_gtr_r34_c-west__2f2f-6d7a6079-654eadcc.glb 80000
branded carrera_gt 2004_porsche_carrera_gt-5729da41-506b6a64.glb 80000
branded bolide 2020_bugatti_bolide_concept-a3bd99cd-f58b086e.glb 80000
branded roma 2020_ferrari_roma-98478473-c84c25c8.glb 80000
branded nsx_lb 2020_honda_nsx_na1_lbworks-e060f92e-0adcacf7.glb 80000
branded supra_a90_lb 2020_lbworks_toyota_supra_a90_ver.2-a754521c-4916ab3f.glb 80000
branded g63_amg 2020_mercedes-benz_g-class_amg_g_63-78f8f340-c62c0d95.glb 80000
branded maybach_s 2021_mercedes-benz_s-class_maybach-b5367707-8d08e7da.glb 80000
branded ram_trx 2021_ram_1500_trx-d9788c9c-eadc4f60.glb 80000
branded m4_widebody 2022_bmw_g82_m4_adro_carbon_fiber_widebody_kit-984d41c3-0f09dfc9.glb 80000
branded gt3_touring 2022_porsche_911_gt3_touring_992-7de2cd14-23550109.glb 80000
branded mustang_gtd 2025_ford_mustang_gtd-f43e85be-a5b242a8.glb 80000
branded e30 low_poly_car_-_bmw_e30_1985_white-22649883-5622e1bf.glb 40000
branded p72 low_poly_car_-_de_tomaso_p72_2020-2fed1f6c-8d51634a.glb 40000
branded tourbillon tourbillon.glb 80000
branded gt3_rs_tribute gt3rs.glb 80000
generic doutrive_78 doutrive_78_-_low_poly_model-31c7053c-47ec85b7.glb 25000
generic fairheaven_lt fairheaven_lt_80_-_low_poly_model-af9e4b91-15b1f717.glb 25000
generic fairheaven_cop fairheaven_lt_80_cop_cruiser_-_low_poly_model-f02f8c18-19f7b39a.glb 25000
generic fairheaven_sw fairheaven_sw_84_-_low_poly_model-a16b3e43-3139a3d9.glb 25000
generic kiri_86 kiri_86_-_low_poly_model-237af4c5-42972686.glb 25000
generic lightbody_lifted_85 lightbody_lifted_85_-_low_poly_model-9113916e-6a7e855b.glb 25000
generic md_84_armored md_84_armored_-_low_poly_model-e22bb4c9-a69b3f6d.glb 25000
generic saba_v12 saba_v12_95_-_low_poly_model-6db9714c-8e87a480.glb 25000
LIST
