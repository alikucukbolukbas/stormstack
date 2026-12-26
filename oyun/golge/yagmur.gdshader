shader_type canvas_item;
// Üç derinlikte yağmur ve rüzgârla sürüklenen sis.
uniform sampler2D gurultu : repeat_enable, filter_linear;
uniform vec2 boyut = vec2(720.0, 1280.0);
uniform float siddet = 0.0;
uniform float yon = 1.0;
uniform float egim = 0.32;
uniform float sis = 0.0;
uniform float simsek = 0.0;
uniform float t = 0.0;

float r1(float x) { return fract(sin(x * 91.345) * 47453.5453); }

float katman(vec2 px, float en, float boy, float hiz, float kalin, float tohum) {
	px.x -= px.y * egim * yon;
	float k = floor(px.x / en);
	float o = r1(k + tohum);
	float y = px.y / boy - t * hiz * (0.85 + o * 0.3) + o * 17.0;
	float hucre = floor(y);
	float f = fract(y);
	float var_mi = step(1.0 - 0.62 * siddet, r1(hucre * 1.37 + k * 3.1 + tohum));
	float x = (fract(px.x / en) - 0.25 - 0.5 * r1(hucre + k * 7.0)) * en;
	return var_mi * smoothstep(kalin, 0.0, abs(x)) * smoothstep(0.0, 0.5, f) * smoothstep(0.62, 0.55, f);
}

void fragment() {
	vec2 px = UV * boyut;
	float y = katman(px, 11.0, 95.0, 6.2, 0.9, 1.0) * 0.20;
	y += katman(px, 21.0, 165.0, 5.6, 1.3, 5.0) * 0.30;
	y += katman(px, 47.0, 290.0, 4.9, 2.0, 9.0) * 0.34;
	float a = texture(gurultu, vec2(px.x / 900.0 - t * 0.16 * yon, px.y / 1500.0)).r;
	float b = texture(gurultu, vec2(px.x / 420.0 - t * 0.27 * yon, px.y / 800.0 + 0.4)).r;
	float duman = smoothstep(0.42, 0.75, a * 0.6 + b * 0.4) * sis * (0.35 + 0.65 * UV.y);
	vec3 renk = mix(vec3(0.72, 0.80, 0.92), vec3(1.0), simsek);
	float alfa = clamp(y * (1.0 + simsek) + duman * 0.34, 0.0, 0.85);
	COLOR = vec4(renk, alfa);
}
