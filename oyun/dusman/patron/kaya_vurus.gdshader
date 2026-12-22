// v5.54: Kaya vurulma parlaması. Gövdenin kendi silüeti üstüne toplamalı beyazımsı kaplama
// (modulate çarpanı koyu kayada neredeyse görünmüyordu). Güç COLOR.rgb ile gelir
// (Isabet.kaplama_gucu: EKRAN FLAŞLARI kademesine bağlı; Erisim.sakin() iken hiç çizilmez).
shader_type canvas_item;
render_mode blend_add;
#include "res://game/piksel_hd.gdshaderinc"

void fragment() {
	vec4 c = piksel_hd(TEXTURE,UV,0);
	vec3 beyaz = mix(c.rgb, vec3(1.0), 0.65);
	COLOR = vec4(beyaz * COLOR.rgb, c.a);
}
