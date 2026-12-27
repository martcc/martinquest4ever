# Final sprite polish (end of Chapter 1)

1. `bire.py` - birefnet-general masks for every original render that has a cached cut (CPU, low-memory onnx settings).
2. `realpha.py` - swaps each cached cut's alpha (`source/**/cut/*_full.png`, `*_<k>.png`, `*_cut.png`) for birefnet's,
   limited to the old cut grown by 12 px so figure splits stay put. RGB comes from the untouched raw render.
3. The normal `tools/build_*.py` builders were re-run on those cuts (dera, dr_monkey, dr_monkey_rocks, dr_monkey_portrait,
   floor3_bots, floor3_portraits, kirtinator, mecha_kirti, robo_kirti, mother_goblin, crown, potion_large, treasure_pile,
   loot_sack, jungle_items, goblin_tunnel, godwin_shop, sanjeev_analyze, tied, party_poses, martin, joseph_moves).
4. `realign.py` - shifts each rebuilt frame sideways onto where the shipped frame sat, so nothing jumps.
5. `defringe_all.py` - recolours the pale 1 px background halo on party/enemy outlines from the pixels just inside
   (alpha untouched, colours snapped to the frame's palette; feet rows and Joseph's kippah protected).

Kept on the old isnet cut on purpose (birefnet dropped glow, smoke or effects, or moved an effect):
all spirit_* strips and portraits, jakebot_down (smoke), kimreybot_attack (laser), mecha_kirti_cannon (muzzle flash),
jungle_bucket_broken / jungle_hennessy_broken (size changed), master_computer / ai_computer.
Their cut caches for spirits, bunn, godwin, hellcat and master_computer were left as they were.
Note: kimreybot, jakebot and mecha_kirti cut caches are birefnet now, so re-running those builders would change
those three kept strips too: keep the shipped PNGs for them.
