// "Sharp bilinear" upscaling for pixel art (used by ekran.gd).
// Each game pixel is drawn as a flat square; only the outermost output
// pixel of each square is blended with its neighbour, so non-whole scales
// (e.g. 4.5x on a 1080p screen) keep crisp, evenly sized pixels.
// At whole-number scales (3x, 6x, 9x) the result is exactly nearest-neighbour.
shader_type canvas_item;

uniform vec2 kaynak = vec2(426.0, 240.0);  // game picture size in pixels
uniform float olcek = 1.0;                 // screen pixels per game pixel

void fragment() {
	vec2 texel = UV * kaynak;
	vec2 taban = floor(texel);
	vec2 ic = fract(texel) - 0.5;
	float sinir = 0.5 - 0.5 / olcek;
	vec2 f = (ic - clamp(ic, -sinir, sinir)) * olcek + 0.5;
	COLOR = texture(TEXTURE, (taban + f) / kaynak);
}
