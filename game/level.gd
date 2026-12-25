## v5: bir bölüm sahnesinin kökü - yalnızca VERİ (levels/bolum1.tscn, ...).
## Oyun bu sahneyi oyun/dunya/dunya.gd (Dunya) ile açar: Dunya bu dışa
## aktarılan özellikleri okur, görsel katmanları alır ve Godot fizik
## dünyasını karolardan kurar. Burada oyun mantığı yok (v4'ün Level'ı
## silindi); editörde sahnenin özelliklerini göstermek için duruyor.
##
## The scene holds:
##   Tiles     TileMapLayer with the ground (16x16 cells; the tile's custom
##             data "col" is its collision code, see below)
##   Dekor     optional TileMapLayer drawn 6 px lower: bushes, signs, lamps
##   Arka      optional TileMapLayer behind everything: base walls, doors
##   ArkaPlan  optional parallax background (game/arka_plan.gd)
##   Enemies   enemy spawn markers (game/enemy_spawn.gd)
##   PlayerStart  where the player drops in
## Edit those in the Godot editor to change or make levels.
##
## Collision codes: 0 empty, 1 floating platform (jump through from below,
## drop through with down+jump), 2 solid ground/wall, 4 water, 6-8 rising
## incline, 9-11 falling incline (paint the "rampa" tiles as in level 1).
class_name Level
extends Node2D

## Shown when the level starts.
@export var bolum_adi := "BÖLÜM 1"
@export var alt_baslik := ""
## Song (assets/music/<name>.ogg) and boss song.
@export var muzik := "bolum1"
@export var boss_muzik := "boss"
## Look of the level (tile set + background), set by the level tool.
@export var tema := "gunbatimi"
## Enemy colour set: "" normal, "f" factory robots (sprite keys f_XX_p).
@export var dusman_seti := ""
## Reaching this X (world pixels) finishes the level. 0 = the level ends when
## its boss is destroyed, or at the right edge when there is no boss.
@export var end_x := 0.0
## Whether the camera follows the player back down.
@export var allow_scroll_down := true
## v1.9.2: the level's water is acid (level 2's green liquid, header line
## "su: asit"): falling in burns the player up like lava. Not ground to
## stand on, to drop in on or to come back to after a fall.
@export var asit := false
## v2.0: weather over the level: "kar", "kum", "yaprak", "kivilcim" (header
## "hava: kar", or "hava: kar 0:120" for those columns only)
@export var hava := ""
## v2.0: header "kaygan: evet" (kept for the level files; ice comes from
## the "buz" tiles, see buzda)
@export var kaygan := false
## v2.0: header "yercekimi: 0.55 140:190" - gravity times 0.55 between
## columns 140 and 190 (outside the orbital station)
@export var yercekimi := ""
## v5.3: header "tekne: 42 120:54 dur:262" - a river level: the player rides
## a boat (oyun/mekanik/tekne.gd) that sails right on its own at 42 px/s
## (54 from column 120 on) and docks at column 262.
@export var tekne := ""
## 12.51 (oyun/dunya/perde3.gd): çöken köprü sütunları "40:110", şalterli kapılar "60:12:4>55:6" ve karanlık sütunlar "10:200".
@export var coken := ""
@export var kapi := ""
@export var karanlik := ""
## Lives including the first one (when the level is started on its own).
@export var start_lives := 3
## Vertical auto-scroll: when the camera's X passes x, the camera glides 1 px
## per frame to Y = y (world pixels).
@export var camera_autoscroll := PackedVector2Array()
## v1.7: horizontal camera stops (x = left edge of the screen in pixels,
## y = the stop holds until the player gets past this x). Used by the
## shaft of level 3 so the whole shaft stays on screen while climbing.
@export var camera_stops := PackedVector2Array()

## Size of the game screen in pixels (16:9). ekran.gd scales it to the window.
const VIEW := Vector2(426, 240)
## While scrolling right the camera keeps the player at this screen X.
const TAKIP_X := 176.0
