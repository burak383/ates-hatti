// İskeletli patron görünümünün (IskeletSerit) parça parlaması: parca_parlama
// ile aynı yumuşak, toplamalı parlama, ama örgünün kemiklerle bükülmüş
// hâli üzerinde çalışır. `bolge` kare resmindeki parça kutusudur (px).
shader_type canvas_item;
render_mode blend_add;
#include "res://game/zirh05.gdshaderinc"

uniform vec4 bolge = vec4(0.0, 0.0, 1.0, 1.0);
uniform float guc = 1.0;

void fragment() {

	vec2 px = UV * vec2(textureSize(TEXTURE, 0));
	vec4 c = zirh_no >= 0 ? textureGrad(TEXTURE, zirh_uv(px), dFdx(px) * .0035, dFdy(px) * .0035) : texture(TEXTURE, UV);
	vec2 q = (px - bolge.xy) / bolge.zw;
	float kenar = smoothstep(0.0, 0.3, q.x) * smoothstep(0.0, 0.3, 1.0 - q.x)
		* smoothstep(0.0, 0.3, q.y) * smoothstep(0.0, 0.3, 1.0 - q.y);
	COLOR = vec4(c.rgb * guc * 0.38, c.a * kenar);
}
