shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D manzara : source_color, filter_linear_mipmap, repeat_disable;
uniform float kay;
uniform float an;
void fragment(){
	vec2 p=SCREEN_UV;
	vec2 boy=vec2(textureSize(manzara,0));
	float en=min(.95,.9465*SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x*boy.y/boy.x);                  // ekranda görünen pay; geniş resim bölüm boyunca kayar
	vec2 q=vec2(.025+p.x*en+(.95-en)*clamp(kay,0.,1.),.017+p.y*.966);
	vec3 c=texture(manzara,q).rgb;
	float sis=smoothstep(.23,.86,p.y);
	float l=dot(c,vec3(.299,.587,.114));
	c=mix(c,vec3(l),.06+sis*.21);
	c=mix(c,vec3(.07,.115,.21),.045+.27*sis);
	float isik=pow(max(0.,sin(p.x*22.+p.y*4.3+an*.17)),6.);
	c+=vec3(.12,.15,.19)*isik*(1.-p.y)*(.21+l*.44);
	c*=1.-.54*dot(p-.5,p-.5);
	COLOR=vec4(c,1.);
}
