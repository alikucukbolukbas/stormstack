extends RefCounted
## Proje ayarlarını telefon oyununa göre düzenler. kurulum.gd çağırır.

const AYARLAR: Dictionary = {
	"application/config/name": "Stormstack",
	"application/config/icon": "res://oyun/simge/simge_512.png",
	"application/run/main_scene": "res://oyun/oyun.tscn",
	"application/boot_splash/bg_color": Color(0.02, 0.01, 0.025),
	"application/boot_splash/show_image": false,
	"display/window/size/viewport_width": 720,
	"display/window/size/viewport_height": 1280,
	"display/window/size/window_width_override": 495,
	"display/window/size/window_height_override": 880,
	"display/window/stretch/mode": "canvas_items",
	"display/window/stretch/aspect": "expand",
	"display/window/handheld/orientation": 1,
}


static func uygula() -> int:
	for a: String in AYARLAR:
		ProjectSettings.set_setting(a, AYARLAR[a])
	return ProjectSettings.save()
