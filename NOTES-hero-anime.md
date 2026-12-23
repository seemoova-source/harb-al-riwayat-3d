# Hero + enemy anime redesign — working plan

## What he asked for
- Anime look for BOTH hero and enemy ("عاوز اغير الشخصيتين لانمي").
- Hero per his novel description and the three reference images he sent (agent reading: black armour, glowing red marks, wings). The earlier attempt from those images "came out robotic, not anime" and was withheld — do not repeat that mistake.
- Three stills (front / side / back) for each character BEFORE any build, for his approval.

## What was tried (23 Dec, rejected by me before showing him)
- Primitive blockouts (`scripts/knight_preview.gd`, `scripts/anime_preview.gd`): boxes and capsules read as a doll with joints, not anime. Palette and silhouette were right (matte black, crimson coat, thin red glow, feather wings); the construction is the problem.

## Chosen route (base mesh, not primitives)
1. Use `assets/models/hero_quat.glb` — a real humanoid (UE-style skeleton, idle/walk/attack clips, crimson scarf + cape materials already). It gives correct anatomy and animation for free.
2. Restyle materials: leather → matte black (roughness 0.6, metallic 0.2), cape/scarf → deep crimson, add thin emissive red trim as small attached meshes, not full-body emissive.
3. Attach anime details to bones with `BoneAttachment3D`: pauldrons (spine_03/clavicle), forearm guards (lowerarm), greaves (calf), coat tails (pelvis), hair spikes (head), wings (spine_03, two fans).
4. Render front / side / back stills (1280x720, dark backdrop, key + rim light) and send to main. No build until approved.
5. Same treatment for the enemy: `boss_guardian.glb` (or Orc_Male.glb) restyled to the novel's creature.

## Useful facts
- Models are compressed: hero 4.0MB, boss 3.3MB, orc 1.2MB (textures 1024 JPEG). APK 59MB (was 150MB).
- Material names in hero glb: MI_Ranger, MI_Regular_Male, MI_Hair_1, MI_Eyes, ScarfCloth (crimson), CapeCloth, Steel, Grip.
- Bones: root, pelvis, spine_01..03, neck_01, head, clavicle/upperarm/lowerarm/hand _l/_r, thigh/calf/foot/ball _l/_r.
- Preview scenes run headless: `xvfb-run -a $GODOT --fixed-fps 30 --write-movie /tmp/x.avi --path godot <Scene>.tscn`, ~15s for 3s.

## 2026-12-24 01:15 — route B status (agent)
- CC0 avatar source (broadside2037) REJECTED by parent: "cartoon kids, not anime hero".
- Hunyuan3D-2 on HF: image->3D WORKS (concept -> 1 mesh, silhouette matches: hood, long cloak, sword).
  White mesh 421k faces, 7 s. Textured pass + UniRig BLOCKED: anonymous ZeroGPU quota exhausted
  ("exceeded your ZeroGPU runs limit. Authenticate with a Hugging Face token"). No HF token in vault.
  Parent will ask Hamdy for a free HF token for the morning report; if it arrives, resume generated-mesh route.
- Current alternative route (per parent): anime base mesh (assets/models/anime_hero.glb, CC0 broadside,
  Mixamo bone names -> retarget3d.gd default MAP works unchanged, 52 pairs, Idle plays) scaled to 1.8 m,
  plus procedural armour. Toon: shaders/toon_tex.gdshader (samples the model's own albedo, bands + rim),
  outline: shaders/outline.gdshader. Preview scene: AnimeHeroPreview.tscn + scripts/anime_hero_preview.gd.
- What reads badly so far: box/cone plates look like cardboard; feather fan reads as a peacock tail;
  crimson cone coat reads as a red skirt. Face/eyes are good (VRM albedo). Camera: model faces -Z,
  so the front shot is at z=-4.0.
- Next: real armour shapes (tapered, layered, bevelled) or use hero_gen.glb as the costume reference;
  face texture already anime; keep cel + outline + red rim.

## 01:16 — next-session plan (agent)
- No Blender and no bpy wheel for this Python (pip install bpy -> no matching distribution), so no
  automatic bone-heat weights. Auto-rigging the generated mesh needs HF UniRig (quota) or Mixamo (Adobe account).
- Two candidate paths for the next session:
  A) Costume on the rigged anime mesh: replace box/cone plates with real geometry built from SurfaceTool
     (curved shoulder plates, a draped cloak with subdivisions, layered feather quads with alpha), keep
     cel + outline + red rim. This is the parent's chosen route.
  B) If an HF token arrives: Hunyuan3D-2 textured pass -> UniRig -> rename bones to the Mixamo set ->
     retarget3d.gd default MAP. Mesh must be decimated (421k faces is too heavy for mobile).
- Known-good facts: anime_hero.glb height 1.73 m -> scale 1.04 for 1.8 m; model faces -Z; retarget pairs=52.

## 01:16 — what worked tonight (keep these)
- shaders/shell.gdshader: second pass over the CLOTHES surface only (expand along normal 0.016 m,
  matte black + red rim). Kills the streetwear print and turns the outfit into a dark suit without
  modelling anything. Chain: toon_tex -> outline.next_pass -> shell. Face surface untouched.
- Camera/scale facts: anime_hero.glb is 1.73 m tall (scale 1.04 for 1.8 m), faces -Z, front shot at z=-4.0.
- Still weak: wings radiate as one fan from the spine (reads as a peacock); the crimson coat is a cone
  (reads as a skirt). Next: two wing arms (3 segments up-out-back) with feathers hanging off each, and a
  coat of two curved panels with a split, built with SurfaceTool instead of primitives.
