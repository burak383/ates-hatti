shader_type canvas_item;
// v12.20 HD hikâye panelleri: maskenin R kanalı MAVİ, G kanalı KIZIL rolünün boyalı parçaları.
// Resimde varsayılan renkler işlidir; başka görünüm seçilince yalnız maskeli yerler yeniden boyanır.
uniform sampler2D maske : filter_linear, repeat_disable;
uniform vec4 mavi_ton : source_color;
uniform vec4 kizil_ton : source_color;
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	vec2 m=texture(maske,UV).rg;
	float a=clamp(c.b/.9,0.,1.);
	float b=clamp(c.r/1.05,0.,1.);
	c.rgb=mix(c.rgb,mavi_ton.rgb*a+vec3(c.r*.45),m.r);
	c.rgb=mix(c.rgb,kizil_ton.rgb*b+vec3(min(c.g,c.b)*.5),m.g);
	COLOR=c;
}
