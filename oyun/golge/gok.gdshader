shader_type canvas_item;
// Gökyüzü: renk geçişi, güneş, ay, yıldızlar ve gürültüden üretilen ışıklı bulutlar.
uniform sampler2D gurultu : repeat_enable, filter_linear;
uniform vec2 boyut = vec2(720.0, 1280.0);
uniform float zemin = 930.0;
uniform float gece = 0.0;
uniform float kapali = 0.0;
uniform float simsek = 0.0;
uniform float simsek_x = 360.0;
uniform float kayma = 0.0;
uniform vec3 gun_ust : source_color = vec3(0.20, 0.47, 0.80);
uniform vec3 gun_orta : source_color = vec3(0.56, 0.77, 0.92);
uniform vec3 gun_alt : source_color = vec3(1.0, 0.87, 0.70);
uniform vec3 ton : source_color = vec3(0.16, 0.2, 0.34);

float bulut(vec2 p) {
	float a = texture(gurultu, p * 0.33 + vec2(kayma * 0.010, 0.0)).r;
	float b = texture(gurultu, p * 0.85 + vec2(kayma * 0.017, 0.31)).r;
	float c = texture(gurultu, p * 2.1 + vec2(kayma * 0.028, 0.67)).r;
	return a * 0.55 + b * 0.3 + c * 0.15;
}

float rasgele(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = UV * boyut;
	float h = clamp(px.y / zemin, 0.0, 1.0);
	vec3 gunduz = mix(gun_ust, gun_orta, smoothstep(0.0, 0.6, h));
	gunduz = mix(gunduz, gun_alt, smoothstep(0.45, 1.0, h));
	vec3 karanlik = mix(ton * 0.16, ton, smoothstep(0.0, 1.0, h));
	vec3 renk = mix(gunduz, karanlik, gece);

	// Güneş batar, ay yükselir
	vec2 gm = vec2(boyut.x * 0.78, 250.0 + gece * zemin);
	float gu = distance(px, gm);
	renk += vec3(1.0, 0.82, 0.5) * exp(-gu / 95.0) * 0.55 * (1.0 - gece);
	renk = mix(renk, vec3(1.0, 0.97, 0.86), smoothstep(45.0, 42.0, gu) * (1.0 - gece * 0.6));
	vec2 am = vec2(boyut.x * 0.22, 270.0 - (1.0 - gece) * 460.0);
	float au = distance(px, am);
	float krater = texture(gurultu, (px - am) * 0.0042 + 0.4).r;
	renk += vec3(0.55, 0.65, 0.9) * exp(-au / 70.0) * 0.35 * gece;
	renk = mix(renk, vec3(0.93, 0.94, 0.98) * mix(0.78, 1.05, smoothstep(0.35, 0.6, krater)), smoothstep(37.0, 35.0, au));

	// Yıldızlar
	vec2 iz = floor(px / 26.0);
	float s = rasgele(iz);
	vec2 yer = (iz + 0.2 + 0.6 * vec2(rasgele(iz + 3.1), rasgele(iz + 7.7))) * 26.0;
	float yildiz = step(0.86, s) * smoothstep(1.9, 0.3, distance(px, yer)) * (0.5 + 0.5 * sin(TIME * (0.7 + s * 2.0) + s * 40.0));
	renk += yildiz * gece * (1.0 - h) * 0.9;

	// Bulutlar: yoğunluk farkından ışık yönü çıkar
	vec2 p = vec2(px.x, px.y * 1.75) / 720.0;
	float n = bulut(p);
	float isikli = bulut(p + vec2(0.045, -0.06) * mix(1.0, -0.6, gece));
	float esik = mix(0.535, 0.40, kapali);
	float yog = smoothstep(esik, esik + mix(0.17, 0.26, gece), n) * mix(0.92, 0.97, kapali);
	yog *= 1.0 - smoothstep(0.62, 0.95, h) * 0.85;
	float aydin = clamp(0.5 + (n - isikli) * mix(6.0, 3.6, gece), 0.0, 1.0);
	vec3 bg = mix(vec3(0.70, 0.76, 0.86), vec3(1.0, 0.985, 0.95), aydin);
	vec3 bk = mix(ton * 0.30, ton * 0.85 + 0.03, aydin);
	vec3 bulut_renk = mix(bg, bk, gece);
	float parla = simsek * exp(-abs(px.x - simsek_x) / 210.0);
	bulut_renk += vec3(0.75, 0.82, 1.0) * parla * (0.35 + aydin * 0.8);
	renk = mix(renk, bulut_renk, yog);
	renk += vec3(0.30, 0.34, 0.45) * simsek * 0.45;
	COLOR = vec4(renk, 1.0);
}
