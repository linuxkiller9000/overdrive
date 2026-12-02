#!/bin/bash
# rich player tier: 2048 textures, up to 200k tris
cd /downloads
FLIP="aventador beetle camaro_gs corolla_ae86 estoque express_van ford_gt_mkii g_class_w263 golf_gti_mk1 m3_e46 mini_cooper_s one1 silvia_s14 skyline_r32 wrangler bolide carrera_gt e30 g63_amg gt3_touring m4_widebody maybach_s mustang_gtd nsx_lb p72 r34_cwest ram_trx roma supra_a90_lb tourbillon"
while read kind id f; do
  out=~/od/cars_$kind/$id; mkdir -p $out
  fl=""; case " $FLIP " in *" $id "*) fl="--flip";; esac
  python3 ~/od/tools/car_prep.py "$f" $out/${id}_hi.glb --tris 200000 --tex 2048 $fl 2>&1 | tail -1 | cut -c1-200
done <<'LIST'
branded g_class_w263 mercedes_benz_g-class_w263-16ceaeec-08e51846.glb
branded mini_cooper_s mini_cooper_s-af0a9b33-bd367c10.glb
branded skyline_r32 nissan_skyline_r32_gtr-26228cb4-4ab02306.glb
branded corolla_ae86 toyota_corolla_ae86_trueno-e69d81ad-4c8a4042.glb
branded silvia_s14 nissan_200sx_silvia_s14-acdee8ac-a94220e0.glb
branded aventador lamborghini_aventador-3581e3b7-8f01069a.glb
branded estoque 2008_lamborghini_estoque_concept-44022d40-bd5fc203.glb
branded one1 koenigsegg_one1-3131c3ee-7af32ecf.glb
branded golf_gti_mk1 1976_volkswagen_golf_gti_mk1-4914d6a9-bbc7d8cc.glb
branded camaro_gs 2008_chevrolet_camaro_gs_racecar_concept-9f420bd4-69fcc668.glb
branded express_van 2003_chevrolet_express_gmc_savana_2500_cargo_van-77e79905-0dd8a190.glb
branded beetle 1968_volkswagen_beetle-a357b1c0-b883826f.glb
branded m3_e46 2005_bmw_m3_e46_gtr_-_nfs_most_wanted-2f58959f-b7954d87.glb
branded wrangler 2013_equipped_jeep_wrangler_unlimited_rubicon-1fa64960-7d740791.glb
branded ford_gt_mkii 2019_ford_gt_mkii_track-fc6f1f54-f9b2cc22.glb
generic riverside_88 riverside_88_-_low_poly_model-f86d5f17-1b8685df.glb
generic coupe_33 coupe_33_hot_rod_2_-_low_poly_model-b644cba6-f5d1a11c.glb
generic negotiator_80 negotiator_80_-_low_poly_model-2bc02eb3-bb2fabc5.glb
generic bokaroo_67 bokaroo_67_-_low_poly_model-10bdeeb2-f6ceb53c.glb
generic phoenix_455 phoenix_455_71_-_low_poly_model-d9aa1b92-4a678581.glb
generic lasley_67 lasley_67_-_low_poly_model-43864af5-b8969fa0.glb
generic canyon_75_taxi canyon_75_taxi_-_low_poly_model-55ae1c47-d780c025.glb
generic shvan_92 shvan_92_-_low_poly_model-2caa9c12-b300404b.glb
branded r34_cwest 1999_nissan_skyline_gtr_r34_c-west__2f2f-6d7a6079-654eadcc.glb
branded carrera_gt 2004_porsche_carrera_gt-5729da41-506b6a64.glb
branded bolide 2020_bugatti_bolide_concept-a3bd99cd-f58b086e.glb
branded roma 2020_ferrari_roma-98478473-c84c25c8.glb
branded nsx_lb 2020_honda_nsx_na1_lbworks-e060f92e-0adcacf7.glb
branded supra_a90_lb 2020_lbworks_toyota_supra_a90_ver.2-a754521c-4916ab3f.glb
branded g63_amg 2020_mercedes-benz_g-class_amg_g_63-78f8f340-c62c0d95.glb
branded maybach_s 2021_mercedes-benz_s-class_maybach-b5367707-8d08e7da.glb
branded ram_trx 2021_ram_1500_trx-d9788c9c-eadc4f60.glb
branded m4_widebody 2022_bmw_g82_m4_adro_carbon_fiber_widebody_kit-984d41c3-0f09dfc9.glb
branded gt3_touring 2022_porsche_911_gt3_touring_992-7de2cd14-23550109.glb
branded mustang_gtd 2025_ford_mustang_gtd-f43e85be-a5b242a8.glb
branded e30 low_poly_car_-_bmw_e30_1985_white-22649883-5622e1bf.glb
branded p72 low_poly_car_-_de_tomaso_p72_2020-2fed1f6c-8d51634a.glb
branded tourbillon tourbillon.glb
generic doutrive_78 doutrive_78_-_low_poly_model-31c7053c-47ec85b7.glb
generic fairheaven_lt fairheaven_lt_80_-_low_poly_model-af9e4b91-15b1f717.glb
generic fairheaven_cop fairheaven_lt_80_cop_cruiser_-_low_poly_model-f02f8c18-19f7b39a.glb
generic fairheaven_sw fairheaven_sw_84_-_low_poly_model-a16b3e43-3139a3d9.glb
generic kiri_86 kiri_86_-_low_poly_model-237af4c5-42972686.glb
generic lightbody_lifted_85 lightbody_lifted_85_-_low_poly_model-9113916e-6a7e855b.glb
generic md_84_armored md_84_armored_-_low_poly_model-e22bb4c9-a69b3f6d.glb
generic saba_v12 saba_v12_95_-_low_poly_model-6db9714c-8e87a480.glb
LIST
