@tool
extends EditorScript
## Bir kez çalıştır: bu dosya açıkken Dosya > Çalıştır (Ctrl+Shift+X).

const Ayarlar = preload("res://oyun/kurulum_ayar.gd")


func _run() -> void:
	print("Stormstack ayarları kaydedildi. F5 artık oyunu açar." if Ayarlar.uygula() == OK else "Ayarlar kaydedilemedi.")
