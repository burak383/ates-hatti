shader_type canvas_item;
render_mode blend_add, unshaded;
#include "res://game/piksel_hd.gdshaderinc"
varying vec4 carpan;
void vertex(){ carpan=COLOR; }
void fragment(){ COLOR=piksel_hd(TEXTURE,UV,0)*carpan; }
