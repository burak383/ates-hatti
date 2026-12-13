# Ateş Hattı — quick index (read this first)

Godot 4.7.2 Contra-style run-and-gun. Windows exe, played on a TV with a gamepad. Replies to the user are in Turkish.
Full history: DEGISIKLIKLER.txt (newest on top, read only the top part). Internal plans/reports: docs/.

## Commands
- Backup before every step: `/home/claude/yedekle.sh "açıklama"`
- After merging new PNGs: `godot --headless --path . --import` (otherwise sprites.gd:139 null error)
- Bot: `godot --headless --fixed-fps 60 --path . -- --test-botu --bolumler 1,2 --hiz 16 --rapor DIR --acma` → `grep "SCRIPT ERROR" DIR/*/ozet.txt`
- Package: `bash /home/claude/paketle.sh vX.Y` → /home/claude/release_ates/vX.Y/
- Bundle: `git bundle create /mnt/user-data/outputs/AtesHatti_gecmis_v5.18-vX.bundle 6646388..master`
- Version: `SURUM` in game/main.gd + `config/version` in project.godot
- Test args: --bolum N, --karakter mavi|kamuflaj|mor|oncu07|kizil, --tum-kilitler-acik, --silah H|Y|L|A|G|R, --dil tr|en,
  --dokunmatik-test (+ --dokunmatik-sim "kare:d|s|b:parmak:x:y;..." , --guvenli-alan x,y,w,h), --ekran son, --dusme-test, --gecis N, --meydan ID, --arcade, --dusmansiz, --kutu-goster, --iskeletsiz. `--x` = camera left edge; spawn shield covers ~300 frames.

- Quality (v5.61): `Ayar.kalite` 0 DÜŞÜK / 1 ORTA (mobile default, internal res <=3x, lights, no bloom) / 2 YÜKSEK (desktop default, <=6x + bloom); `--kalite dusuk|orta|yuksek`. Scaling in Ekran._yerlestir + game/hd2d.gdshader (sharp bilinear).
- Frame pacing (v5.62): `Ayar.ekran_hizi` (EkranHizi: OTOMATİK/60/90/120), FPS overlay `Ayar.fps_goster`/`--fps-goster`, `--kare-log F [--kare-csv F]` (KareOlcer), headless touch tests need `--pencere 1278x720`; ordinary-kill hit-stop is off on touch (env ATES_ESKI_DONMA=1 restores for comparison); Isitma preloads sfx at level start.
- Store screenshots: `bash araclar/magaza/magaza_goruntu.sh` (flags `--magaza-goruntu DIR --magaza-ad NN --magaza-kare F`, `--patron-basi`); details in IOS_YAYIN.md.

## Code map
| Where | What |
|---|---|
| game/main.gd | entry, modes (hikaye/arcade/meydan), scene flow |
| game/baslik.gd | main menu, subpages (Plakalar/SecimSeridi/Kutu), shop entry |
| game/ayar.gd, dil.gd, erisim.gd | settings/save, TR/EN texts, light sensitivity (Erisim.sakin()) |
| game/sprites.gd | atlas + override layer `ust` (assets/v57/sprite + capalar.json, assets/v543/*) |
| game/gorunum.gd | player palette skins (silah_boya.gdshader) |
| game/iskelet_serit.gd | skeletal boss animation (iskelet.json per boss folder) |
| game/isabet.gd | hit sparks/sfx |
| game/sahne/ | story, map, cinematic transition (gecis_sinematik.gd), credits (jenerik.gd), victory |
| oyun/MIMARI.md | v5 engine layers and physics layers — read for engine work |
| oyun/dunya/dunya.gd | level loading, spawning, auto-placement (siper, arac, topçu, parça), donma hit-stop |
| oyun/oyuncu/ | oyuncu.gd states, oyuncu_gorunum.gd frames (ESKI_OYUNCU_EK), tabanca.gd fire/heat/muzzles, kos_faz.gd |
| oyun/dusman/ | dusman.gd base (BULASIK), yaratik.gd, patron/ (PatronTemel, VeriPatronu, 40 bosses) |
| oyun/silah/ | weapons data, bullets, silah_ikon.gd (HUD icons), silah_kapsul.gd |
| oyun/mekanik/ | DusenEsya (enemy drops; hooks Dusman._can_bitti + PatronTemel._start_death), platforms, press, SurprizAlan, ZihinParcasi, ZirhliArac, KirilirSiper |
| oyun/efekt/ | explosions, geri_bildirim (shake/rumble), namlu_alevi, kovan |
| oyun/arayuz/gosterge.gd | HUD |
| oyun/arayuz/dokunmatik.gd | touch buttons (Dokunmatik; action_press into existing input actions; owned by ekran.gd CanvasLayer); menu taps: Ekran._input -> Main.menu_tikla -> BaslikEkrani.tikla; Ekran.guvenli_alan = iPhone safe area; IOS_KILAVUZ.md |
| oyun/skor/ | records, basarimlar.gd (57 achievements, STEAM id map) |
| oyun/bot/ | test bot (A*, Hayalet, pilot, denetci) |
| levels/ | bolumN.txt + .tscn (levels/OKU_BENI.txt = format) |
| araclar/grafik/v5xx/ | art pipeline per release (slicing, black key, palette, anchors) |
| araclar/grafik/v543/kaynak/, v545/kaynak/ | user's latest ChatGPT drawings (v545: new Mavi Komando; pipeline v545.py -> assets/v545/oyuncu) |
| araclar/metin/ | radio dialogue + achievements source; telsiz_uret.py -> assets/dil/telsiz.json (TelsizKutusu: game/sahne/telsiz_kutusu.gd) |
| araclar/ses/ | music/sfx generators |

## Revert constants (old art)
v5.53 P3 removed the enemy/mechanic ones (ORUMCEK, ISKELET, SANDIK, ARAC, SIPER, SICRAYAN, ASKER, CEKIRDEK); old files are in araclar/arsiv_eski/ (.gdignore; mekanik, v2, v35, v57_patron/{kovan_cekirdegi,tirpan,kaya}). Remaining:
ESKI_ONCU07 (Gorunum; Öncü-07 = Mavi palet varyantı, true = eski o7_* çizimi), ESKI_DRON, ESKI_GECIS, ESKI_OYUNCU_EK, ESKI_MAVI_V545 (OyuncuGorunum; yeni Mavi Komando: Sprites harita.json, KosFaz, Tabanca.KOMANDO_NAMLU_V545, portre_pgn).

## Rules
- Agents: Sonnet in worktrees, max 2 at once; Opus reviews, merges, writes DEGISIKLIKLER.txt, packages. Remove merged worktrees.
- DEGISIKLIKLER.txt merge conflicts: keep both blocks.
- No blood (sparks/green fluid). No new flashing; respect Erisim.
- Disk is limited: clean scratch, `git worktree remove -f -f`.
