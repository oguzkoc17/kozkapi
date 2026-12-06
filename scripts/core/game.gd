extends Node
# Oyuncu ilerlemesi, canta, gorev ve sohbet. Cevrimici surumde sunucuya tasinir.

signal chat_added(channel, text)
signal changed

const DB = preload("res://scripts/core/db.gd")
const BAG_SIZE = 30

var bag: Array = []
var equipment: Dictionary = {}
var potions = {"hp": 5, "mp": 5}
var gold = 0
var xp = 0
var level = 1
var quest_index = 0
var quest_progress = 0
var daily_kills = 0
var pity = 0.0
var history: Array = []

func _ready():
	equipment = {
		"helmet": DB.make_item("helmet", 0), "armor": DB.make_item("armor", 0),
		"cape": DB.make_item("cape", 0), "weapon": DB.make_item("weapon", 0),
		"mount": DB.make_item("mount", 0),
	}
	bag = [DB.make_item("weapon", 1), DB.make_item("helmet", 2)]

func chat(channel: String, text: String):
	history.append([channel, text])
	if history.size() > 40:
		history.pop_front()
	chat_added.emit(channel, text)

func stat(key: String) -> float:
	var total = 0.0
	for item in equipment.values():
		total += item.get(key, 0)
	return total

func add_item(item: Dictionary):
	if item.is_empty():
		return
	if bag.size() >= BAG_SIZE:
		gold += 10
		chat("sistem", "Canta dolu, esya 10 altina cevrildi.")
	else:
		bag.append(item)
		chat("sistem", "Ganimet: " + item["name"])
		Sfx.play("loot")
	changed.emit()

func equip(index: int):
	if index < 0 or index >= bag.size():
		return
	var item = bag[index]
	var old = equipment[item["slot"]]
	equipment[item["slot"]] = item
	bag[index] = old
	changed.emit()

func sell(index: int):
	if index < 0 or index >= bag.size():
		return
	gold += 10 * (bag[index]["rarity"] + 1)
	bag.remove_at(index)
	changed.emit()

func current_quest() -> Dictionary:
	if quest_index >= DB.QUESTS.size():
		return {}
	return DB.QUESTS[quest_index]

func quest_event(event: String):
	if event == "kill":
		daily_kills += 1
		if daily_kills == 15:
			gold += 100
			chat("sistem", "Gunluk gorev 'Devriye' tamamlandi: +100 altin.")
	var q = current_quest()
	if q.is_empty() or q["event"] != event:
		changed.emit()
		return
	quest_progress += 1
	if quest_progress >= q["need"]:
		chat("sistem", "Gorev tamamlandi: " + q["title"])
		gain_xp(q["xp"])
		add_item(DB.make_item(q["reward"], 2))
		quest_index += 1
		quest_progress = 0
	changed.emit()

func gain_xp(amount: int):
	xp += amount
	while xp >= level * 200:
		xp -= level * 200
		level += 1
		chat("sistem", "Seviye atladin: %d" % level)
		Sfx.play("loot")
	changed.emit()
