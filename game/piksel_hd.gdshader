shader_type canvas_item;
#include "res://game/piksel_hd.gdshaderinc"
uniform int karo = 0;
varying vec4 carpan;
void vertex(){ carpan=COLOR; }
void fragment(){ COLOR=piksel_hd(TEXTURE,UV,karo)*carpan; }
