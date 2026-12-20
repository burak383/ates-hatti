shader_type canvas_item;
uniform vec4 ton:source_color;
uniform bool ozgun;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
	vec4 p=texture(TEXTURE,UV);
	if(!ozgun){
		float k=smoothstep(.025,.23,p.r-max(p.g,p.b));
		p.rgb=mix(p.rgb,ton.rgb*p.r+vec3(min(p.b,p.g)*.66),k);
	}
	p.rgb=clamp(p.rgb*1.14-.022,0.,1.);
	COLOR=p*tint;
}
