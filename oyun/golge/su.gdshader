shader_type canvas_item;
// Bulanık sel suyu: arkasını kırar, üstünü yansıtır, yüzeyde köpük taşır.
uniform sampler2D ekran : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D gurultu : repeat_enable, filter_linear;
uniform vec2 alan = vec2(720.0, 200.0);
uniform vec2 boyut = vec2(720.0, 1280.0);
uniform float t = 0.0;

float dalga(float x) {
	return sin(x * 0.016 + t * 1.3) * 4.5 + sin(x * 0.037 - t * 1.9) * 2.6 + sin(x * 0.081 + t * 2.7) * 1.2;
}

void fragment() {
	vec2 px = UV * alan;
	float yuzey = 22.0 + dalga(px.x);
	float d = px.y - yuzey;
	float n = texture(gurultu, vec2(px.x / 380.0 + t * 0.05, px.y / 120.0 - t * 0.03)).r - 0.5;
	float n2 = texture(gurultu, vec2(px.x / 210.0 - t * 0.07, px.y / 70.0 + t * 0.04)).r - 0.5;
	vec2 kir = vec2(n + n2 * 0.6, n2 * 0.5) * 24.0 / boyut * smoothstep(0.0, 30.0, d);
	vec3 arka = texture(ekran, SCREEN_UV + kir).rgb;
	vec2 ayna = SCREEN_UV + vec2(n * 40.0, -2.0 * d + n2 * 34.0) / boyut;
	vec3 yansima = texture(ekran, clamp(ayna, vec2(0.001), vec2(0.999))).rgb;
	float derin = clamp(d / (alan.y - 22.0), 0.0, 1.0);
	vec3 camur = mix(vec3(0.20, 0.33, 0.36), vec3(0.09, 0.16, 0.20), derin);
	vec3 renk = mix(arka * vec3(0.70, 0.86, 0.90), camur, 0.42 + derin * 0.32);
	renk = mix(renk, yansima * 0.9 + 0.03, 0.42 * exp(-d / 46.0));
	renk += vec3(0.5, 0.62, 0.62) * smoothstep(0.13, 0.26, n + n2 * 0.6) * 0.22 * exp(-d / 60.0);
	float kopuk = smoothstep(5.0, 0.0, abs(d - 2.0)) * (0.55 + n * 1.2);
	renk = mix(renk, vec3(0.86, 0.93, 0.93), clamp(kopuk, 0.0, 0.85));
	COLOR = vec4(renk, smoothstep(-1.5, 1.0, d));
}
