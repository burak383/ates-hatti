shader_type canvas_item;
uniform sampler2D yenilenen : filter_nearest, repeat_disable;
uniform vec2 kayma = vec2(0.);
varying vec2 kare;
void vertex(){
	kare = ((MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy-kayma)/16.;
}
void fragment(){
	vec2 k = (floor(kare)+.5)/vec2(textureSize(yenilenen,0));
	if(texture(yenilenen,k).r>.5){
		discard;
	}
}
