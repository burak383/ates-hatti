// v5.20: patron parçasının vurulma parlaması. Eskiden parçanın kutusu
// keskin kenarlı bir dikdörtgen olarak parlıyordu (resmin ortasında açık
// renkli bir kare gibi duruyordu); kenarlara doğru yumuşakça söner.
shader_type canvas_item;
render_mode blend_add;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 q = (UV - REGION_RECT.xy) / REGION_RECT.zw;
	float kenar = smoothstep(0.0, 0.3, q.x) * smoothstep(0.0, 0.3, 1.0 - q.x)
		* smoothstep(0.0, 0.3, q.y) * smoothstep(0.0, 0.3, 1.0 - q.y);
	// toplamalı karışım: resmin kendi rengi üstüne eklenir
	COLOR = vec4(c.rgb * COLOR.rgb * 0.38, c.a * kenar);
}
