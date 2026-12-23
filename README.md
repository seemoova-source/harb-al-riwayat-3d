# حرب الروايات — مشهد المعركة ثلاثي الأبعاد

مشهد قتال 3D مبني بمحرك Godot، فيه بطل بعباءة ووشاح وسيف، وعدو مدرّع أسود أكبر منه،
وثلاث تعاويذ (نار، صقيع، برق) وكتاب تعاويذ، والأرض هي وادي السراج من روايات حمدي.
الفيديو النهائي 18 ثانية وموجود في `media/`.

## المجلدات

| المجلد | إيه اللي جواه |
| --- | --- |
| `godot/` | مشروع Godot كامل. افتحه من `godot/project.godot`. المشهد المهم `Battle3D.tscn`، وفيه كمان مشهد الأرض لوحده `Wadi3D.tscn`. |
| `godot/scripts/` | منطق اللعبة: `battle3d.gd` (البطل والعدو والتعاويذ والكاميرا)، `retarget3d.gd` (خرائط العظام)، `wadi_build.gd` (بناء أرض الوادي). |
| `godot/assets/models/` | مجسمات البطل والعدو والأورك، ومكتبة الحركات `ual/`. |
| `godot/assets/audio/` | أصوات التعاويذ والضربة والسيف (مولّدة بكود، مش مسحوبة من أي مكان). |
| `build3d/` | سكربتات بايثون اللي بنت المجسمات: `hero_quat.py` (البطل)، `boss_guardian.py` (العدو)، `make_sfx.py` (الأصوات). |
| `source-assets/ual/` | مكتبة الحركات الأصلية المستخدمة في الريتارجت. |
| `render/` | `render_video.sh` يسجّل الفيديو، و`mix_audio.sh` يحوّل لـ MP4 ويضيف الصوت. |
| `media/` | الفيديوهات النهائية ولقطات الفحص. أحدث نسخة: `97-wadi-final3.mp4`. |

## المتطلبات

- Godot 4.8 (النسخة اللي اتجرّب عليها: `Godot_v4.8-stable_linux.x86_64`). أي نسخة 4.x حديثة المفروض تشتغل.
- `ffmpeg` لتجميع الفيديو والصوت.
- `python3` + Blender (اختياري، بس لو عايز تعيد بناء المجسمات من `build3d/`).

## طريقة التشغيل

قبل أول تشغيل لازم Godot يستورد الأصول مرة واحدة (المجلد `.godot/` مش محفوظ في الريبو لأنه كاش):

```
godot --headless --import --path godot
```

بعد كده فتح المشروع والعمل عليه:

```
godot --path godot
```

تسجيل فيديو 18 ثانية (بدون واجهة):

```
./render/render_video.sh 18 /tmp/f.avi
./render/mix_audio.sh /tmp/f.avi out.mp4
```

المشهد فيه وضع عرض تلقائي: `-- --demo --len=18` بيخلّي البطل يمشي، يضرب، ويرمي التعاويذ الثلاثة بالترتيب.
وفيه `-- --demo --closeup --len=11` بيثبّت الكاميرا قريبة من أرض الصقيع لفحص البلورات.

## الأصول والتراخيص

كلها مجانية وتسمح بالاستخدام التجاري، ومحفوظة ملفات الترخيص جوه المجلدات:

- **Quaternius** (CC0): `Modular Character Outfits - Fantasy` و`Universal Base Characters` و`Characters - Fantasy Races` (منها `Orc_Male`). مصدرها quaternius.com.
- **KayKit** (CC0): `Adventurers` و`Skeletons`، من GitHub: `KayKit-Game-Assets/KayKit-Adventurers-1.0` و`KayKit-Skeletons-1.0`.
- **Universal Animation Library (UAL)**: مكتبة الحركات (مشي، ضرب، إصابة، موت) من `github.com/J-Ponzo/gltf-universal-animation-library`.
- **الأصوات**: مولّدة إجرائياً بكود بايثون (`build3d/make_sfx.py`)، مفيش أي عيّنة مسحوبة، فمفيش ترخيص عليها.

## فين إعدادات كل حاجة

- **الكاميرا**: `godot/scripts/battle3d.gd` — `_build_camera()` و`_process()` (الأسطر اللي بتحدّد `desired` و`look_target`). وقت التعويذة الكاميرا بتوسّع تلقائيًا بمتغيّر `wide`.
- **العدو**: نفس الملف، المتغيّرات `boss*` ودالة `_build_boss()`، والمجسم `godot/assets/models/boss_guardian.glb`.
- **التعاويذ**: مصفوفة `SPELLS` في أول `battle3d.gd`، وتنفيذها في `_spell_fire()` و`_spell_frost()` و`_frost_patch()` و`_bolt()`.
- **خرائط العظام**: `godot/scripts/retarget3d.gd` — `MAP` لريج Mixamo و`MAP_UE` لريج Unreal.
- **الأرض**: `godot/scripts/wadi_build.gd`.

## اللي لسه خشن

1. **البرق**: الهالة اتخفّفت في الكود: شفافية `glow.albedo_color` من 0.11 لـ0.055، وإضاءة `emission_energy_multiplier` من 1.6 لـ0.8 في `_bolt()`. الفيديو بعد التعديل: `media/97-bolt-halo-half.mp4`. لو لسه عايزه أحدّ، الخطوة الجاية تصغير نصف قطر الهالة (2.3× → 1.4×) مش زيارة الإضاءة.
2. **البطل مش أنمي حقيقي**: هو مجسم Quaternius بزيّ ومنديل، شكله مقبول بس مش أنمي 100%. البديل المقترح: VRM أنمي مجاني مع نفس الحركات.
3. **الفيديو المسجّل من Godot مالوش صوت**: الأداة بتسجّل صورة بس، فالصوت بيتحط بعدين بـ `mix_audio.sh`. جوه اللعبة الصوت شغال عادي.
4. **مفيش نسخة APK للمشهد 3D**: النسخ اللي اتبعتت لحمدي هي لعبة 2D (0.5.5). المشهد ده لسه مشدود للفيديو بس.
