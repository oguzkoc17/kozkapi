extends RefCounted
# Tek hasar cozum noktasi. Cevrimici surumde yalniz sunucu calistirir.

# Izometrik zemin mesafesi: ekran y ekseni 2 kat sayilir
static func ground(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y * 2.0)

static func dist(a: Vector2, b: Vector2) -> float:
	return ground(b - a).length()

static func targets_of(tree: SceneTree, team: int) -> Array:
	if team == 0:
		return tree.get_nodes_in_group("enemies") + tree.get_nodes_in_group("breakables")
	return tree.get_nodes_in_group("heroes")

static func area(source: Node, center: Vector2, radius: float, damage: float, opts: Dictionary = {}) -> int:
	var count = 0
	var team = opts.get("team", 0)
	for t in targets_of(source.get_tree(), team):
		if not t.alive() or dist(center, t.global_position) > radius + t.body_radius:
			continue
		if opts.has("dir"):
			var to = ground(t.global_position - center)
			if to.length() > 24.0 and absf(ground(opts["dir"]).angle_to(to)) > opts.get("arc", 1.2):
				continue
		t.take_hit(damage, source, opts)
		count += 1
	return count
