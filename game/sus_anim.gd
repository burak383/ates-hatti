## An animated big prop (v1.9, the neon signs of level 4): a Sprite2D showing
## a strip of frames (hframes) steps through them. Signs next to each other
## are out of step so the street does not blink all at once.
extends Sprite2D

@export var hiz := 9      # physics frames per picture


func _physics_process(_delta: float) -> void:
	if hframes > 1:
		# v5.32: ARKA PLAN EFEKTLERİ: SAKİN: neon tabelalar en çok 2 kez/sn değişir
		var h := maxi(hiz, 30) if Erisim.sakin() else hiz
		frame = (Engine.get_physics_frames() / h + int(position.x) / 16) % hframes
