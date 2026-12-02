#!/bin/bash
# kind id file tris
cd /downloads
FLIP="aventador beetle camaro_gs corolla_ae86 estoque express_van ford_gt_mkii g_class_w263 golf_gti_mk1 m3_e46 mini_cooper_s one1 silvia_s14 skyline_r32 wrangler bolide carrera_gt e30 g63_amg gt3_touring m4_widebody maybach_s mustang_gtd nsx_lb p72 r34_cwest ram_trx roma supra_a90_lb tourbillon"
while read kind id f tris; do
  out=~/od/cars_$kind/$id; mkdir -p $out
  fl=""; case " $FLIP " in *" $id "*) fl="--flip";; esac
  python3 ~/od/tools/car_prep.py "$f" $out/$id.glb --tris $tris $fl 2>&1 | tail -1 | cut -c1-260
done <<'LIST'
branded g_class_w263 mercedes_benz_g-class_w263-16ceaeec-08e51846.glb 40000
branded mini_cooper_s mini_cooper_s-af0a9b33-bd367c10.glb 40000
branded skyline_r32 nissan_skyline_r32_gtr-26228cb4-4ab02306.glb 40000
branded corolla_ae86 toyota_corolla_ae86_trueno-e69d81ad-4c8a4042.glb 40000
branded silvia_s14 nissan_200sx_silvia_s14-acdee8ac-a94220e0.glb 40000
branded aventador lamborghini_aventador-3581e3b7-8f01069a.glb 60000
branded estoque 2008_lamborghini_estoque_concept-44022d40-bd5fc203.glb 40000
branded one1 koenigsegg_one1-3131c3ee-7af32ecf.glb 60000
branded golf_gti_mk1 1976_volkswagen_golf_gti_mk1-4914d6a9-bbc7d8cc.glb 40000
branded camaro_gs 2008_chevrolet_camaro_gs_racecar_concept-9f420bd4-69fcc668.glb 40000
branded express_van 2003_chevrolet_express_gmc_savana_2500_cargo_van-77e79905-0dd8a190.glb 40000
branded beetle 1968_volkswagen_beetle-a357b1c0-b883826f.glb 40000
branded m3_e46 2005_bmw_m3_e46_gtr_-_nfs_most_wanted-2f58959f-b7954d87.glb 60000
branded wrangler 2013_equipped_jeep_wrangler_unlimited_rubicon-1fa64960-7d740791.glb 60000
branded ford_gt_mkii 2019_ford_gt_mkii_track-fc6f1f54-f9b2cc22.glb 80000
generic riverside_88 riverside_88_-_low_poly_model-f86d5f17-1b8685df.glb 25000
generic coupe_33 coupe_33_hot_rod_2_-_low_poly_model-b644cba6-f5d1a11c.glb 25000
generic negotiator_80 negotiator_80_-_low_poly_model-2bc02eb3-bb2fabc5.glb 25000
generic bokaroo_67 bokaroo_67_-_low_poly_model-10bdeeb2-f6ceb53c.glb 25000
generic phoenix_455 phoenix_455_71_-_low_poly_model-d9aa1b92-4a678581.glb 25000
generic lasley_67 lasley_67_-_low_poly_model-43864af5-b8969fa0.glb 25000
generic canyon_75_taxi canyon_75_taxi_-_low_poly_model-55ae1c47-d780c025.glb 25000
generic shvan_92 shvan_92_-_low_poly_model-2caa9c12-b300404b.glb 25000
LIST
