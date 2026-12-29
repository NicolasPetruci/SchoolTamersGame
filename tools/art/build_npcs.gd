extends SceneTree
## Grava os NPCs, os moradores da vila e quem é acompanhado numa escolta (Story
## 9.4). Cabelo, pele, roupa e olhos saem dos dados (NpcData e QuestData), então
## o boneco e o retrato continuam com as mesmas cores; a forma segue os traços.
## ATENÇÃO: rodar de novo SOBRESCREVE os PNGs. Depois, reimportar:
##   godot --headless --path . -s tools/art/build_npcs.gd
##   godot --headless --path . --import

const Tools := preload("res://tools/art/sheet_tools.gd")
const ArtCanvas := preload("res://tools/art/art_canvas.gd")

const DIR := "res://assets/art/npcs/"
## Quem anda numa cena ganha também a folha de andar (Story 10.1).
const WALKERS: Array[String] = ["liriel", "nyx", "mae", "aurelio_montclair", "tessalia_ceres",
		"cassio_valmont", "guto_pedreira", "dabih",
		"teo_malaquias", "tobias_brisamar", "agatha_belvedere", "sadal", "icaro_penna", "shaula"]
const COMPANION_QUEST := "res://data/quests/moradora_passeio.tres"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	## H/i cabelo, S/s pele, C/c roupa, E olho; o resto é da paleta comum.
	var art: GDScript = load("res://tools/art/npc_drawings.gd")
	await process_frame
	for id: String in art.ART:
		var colors: Dictionary
		if art.VILLAGERS.has(id):
			var v: Array = art.VILLAGERS[id]
			colors = _colors(Color(v[0]), Color(v[1]), Color(v[2]), ArtCanvas.color("o"))
		else:
			var path := "res://data/npcs/%s.tres" % id
			if not ResourceLoader.exists(path):
				path = "res://data/story/characters/%s.tres" % id
			var npc: NpcData = load(path)
			colors = _colors(npc.cloth_color, npc.skin_color, npc.hair_color, npc.eye_color)
		var base := Tools.place(art.ART[id], 15 - (art.ART[id] as Array).size(), colors)
		if WALKERS.has(id):
			var low := Tools.breathe(base, 12)
			_save(id, [[Tools.step(low, true), base.duplicate(), Tools.step(low, false), base.duplicate()]], "walk")
		_save(id, [[base, Tools.breathe(base, 11)]], "idle")
	var quest: QuestData = load(COMPANION_QUEST)
	var colors := _colors(quest.companion_cloth, quest.companion_skin, quest.companion_hair, ArtCanvas.color("o"))
	var idle: Array = []
	var walk: Array = []
	for rows: Array in [art.COMPANION_FRONT, art.COMPANION_BACK]:
		var base := Tools.place(rows, 15 - rows.size(), colors)
		var low := Tools.breathe(base, 12)
		idle.append([base, Tools.breathe(base, 11)])
		walk.append([Tools.step(low, true), base, Tools.step(low, false), base])
	_save(String(quest.id), idle, "idle")
	_save(String(quest.id), walk, "walk")
	quit()


func _colors(cloth: Color, skin: Color, hair: Color, eye: Color) -> Dictionary:
	return {"C": cloth, "c": cloth.darkened(0.3), "S": skin, "s": skin.darkened(0.22),
		"H": hair, "i": hair.darkened(0.3), "J": hair.lightened(0.3), "E": eye}


func _save(id: String, rows: Array, state: String) -> void:
	for frames: Array in rows:
		for i in frames.size():
			var canvas := ArtCanvas.new(Tools.FRAME, Tools.FRAME)
			canvas.image.blit_rect(frames[i], Rect2i(0, 0, Tools.FRAME, Tools.FRAME), Vector2i.ZERO)
			canvas.outline()
			frames[i] = canvas.image
	Tools.save(Tools.sheet(rows), "%s%s_%s.png" % [DIR, id, state])
