shader_type canvas_item;
render_mode unshaded;
uniform bool arsiv;
varying vec4 ton;
void vertex(){
	ton = COLOR;
}
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	if (arsiv) {
		vec3 palet = vec3(5., 5., 4.);
		c.rgb = floor(c.rgb * palet + .5) / palet;
	} else {
		float l = dot(c.rgb,vec3(.299,.587,.114));
		c.rgb += 4.*l*(1.-l)*mix(vec3(-.01,.03,.09), vec3(.09,.04,.01), smoothstep(.24,.84,l));
	}
	COLOR = c * ton;
}
