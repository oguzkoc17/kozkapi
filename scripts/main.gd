extends Node
# Kok sahne: dunya + atmosfer + HUD. Yeni bolge eklemek icin World yerine baska sahne yuklenir.

const World = preload("res://scripts/world/world.gd")
const Atmosphere = preload("res://scripts/world/atmosphere.gd")
const Hud = preload("res://scripts/ui/hud.gd")

func _ready():
	var world = World.new()
	add_child(world)
	var atmo = Atmosphere.new()
	atmo.world = world
	add_child(atmo)
	world.atmosphere = atmo
	var hud = Hud.new()
	hud.world = world
	hud.atmosphere = atmo
	add_child(hud)
	Game.chat("sistem", "Kozkapi'ya hos geldin. Meydandaki gorevliye dokun veya gorev takipcisini kullan.")
