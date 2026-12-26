shader_type canvas_item;
// Üç derinlikte kar taneleri ve savrulan kar sisi.
uniform sampler2D gurultu : repeat_enable, filter_linear;
uniform vec2 boyut = vec2(720.0, 1280.0);
uniform float siddet = 0.0;
uniform float yon = 1.0;
uniform float t = 0.0;

float r2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float katman(vec2 px, float en, float cap, float hiz, float tohum) {
	px.x -= t * hiz * 0.45 * yon + sin(px.y * 0.008 + t * 0.9 + tohum) * en * 0.35;
	px.y -= t * hiz;
	vec2 h = floor(px / en);
	float r = r2(h + tohum);
	vec2 m = (0.25 + 0.5 * vec2(r2(h + 5.3), r2(h + 9.1))) * en;
	float d = distance(fract(px / en) * en, m);
	return step(1.0 - 0.75 * siddet, r) * smoothstep(cap * (0.6 + r * 0.6), cap * 0.2, d);
}

void fragment() {
	vec2 px = UV * boyut;
	float k = katman(px, 26.0, 2.2, 62.0, 1.0) * 0.5;
	k += katman(px, 48.0, 4.0, 98.0, 4.0) * 0.75;
	k += katman(px, 92.0, 7.5, 150.0, 8.0) * 0.85;
	float a = texture(gurultu, vec2(px.x / 800.0 - t * 0.07 * yon, px.y / 1100.0 - t * 0.03)).r;
	float sis = smoothstep(0.42, 0.8, a) * siddet * (0.25 + 0.75 * UV.y);
	COLOR = vec4(vec3(0.93, 0.96, 1.0), clamp(k + sis * 0.42, 0.0, 0.92));
}
