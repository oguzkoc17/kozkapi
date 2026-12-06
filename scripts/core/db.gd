extends RefCounted
# Veri tablolari. Yeni esya/gorev = yeni satir.

const RARITY = ["Siradan", "Iyi", "Nadir", "Destansi", "Efsanevi"]
const RARITY_COLOR = [Color("b8b8b8"), Color("6fd36f"), Color("5aa9ff"), Color("c07bff"), Color("ffa63d")]
const SLOTS = ["helmet", "armor", "cape", "weapon", "mount"]
const SLOT_NAME = {"helmet": "Kask", "armor": "Zirh", "cape": "Pelerin", "weapon": "Silah", "mount": "Binek"}
const SLOT_ITEM = {"helmet": "Migfer", "armor": "Gogusluk", "cape": "Pelerin", "weapon": "Kilic", "mount": "Kul Kurdu"}
const TINT = [Color("8d8f99"), Color("5f9e6e"), Color("4a78c2"), Color("8a56b8"), Color("e0872f")]

# Agirliklar: [siradan, iyi, nadir, destansi, efsanevi, hic]
const DROPS = {
	"breakable": [15.0, 4.0, 1.0, 0.0, 0.0, 80.0],
	"enemy": [22.0, 10.0, 3.0, 0.5, 0.0, 64.5],
	"boss": [0.0, 0.0, 55.0, 37.0, 8.0, 0.0],
}

const QUESTS = [
	{"title": "Ilk Koz", "event": "talk", "need": 1, "xp": 50, "reward": "weapon", "tile": Vector2(26, 23)},
	{"title": "Surlarin Otesi", "event": "kill", "need": 5, "xp": 150, "reward": "armor", "tile": Vector2(42, 34)},
	{"title": "Kirik Erzak", "event": "break", "need": 4, "xp": 200, "reward": "helmet", "tile": Vector2(36, 28)},
	{"title": "Boynuzlu Golge", "event": "boss", "need": 1, "xp": 900, "reward": "mount", "tile": Vector2(50, 50)},
]

static func make_item(slot: String, rarity: int) -> Dictionary:
	var power = (rarity + 1) * 4 + randi_range(0, 3)
	return {
		"slot": slot, "rarity": rarity,
		"name": "%s %s" % [RARITY[rarity], SLOT_ITEM[slot]],
		"atk": power if slot == "weapon" else (rarity if slot == "cape" else 0),
		"def": power if slot in ["helmet", "armor"] else (rarity + 1 if slot == "cape" else 0),
		"speed": 0.6 + rarity * 0.05 if slot == "mount" else 0.0,
	}

static func roll(table: String, luck: float = 0.0) -> Dictionary:
	var w = DROPS[table].duplicate()
	w[3] += luck
	var total = 0.0
	for v in w:
		total += v
	var r = randf() * total
	for i in w.size():
		r -= w[i]
		if r <= 0.0:
			if i == 5:
				return {}
			return make_item(SLOTS[randi() % 4], i)
	return {}
