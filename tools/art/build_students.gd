extends SceneTree
## Grava as camadas do aluno (Story 9.4): corpo e traços por raça, roupa e arma
## por classe e as peças que se vestem. Cada arquivo tem 2 linhas (frente,
## costas) e todos usam os mesmos movimentos, para os quadros casarem. ATENÇÃO:
## rodar de novo SOBRESCREVE os PNGs. Depois, reimportar:
##   godot --headless --path . -s tools/art/build_students.gd
##   godot --headless --path . --import

const Tools := preload("res://tools/art/sheet_tools.gd")
const StudentArt := preload("res://common/student_art.gd")
const Races := preload("res://tools/art/student_races.gd")
const Gear := preload("res://tools/art/student_gear.gd")


func _init() -> void:
	for race: StringName in Races.ART:
		var art: Dictionary = Races.ART[race]
		var colors: Dictionary = art["colors"]
		var body := [_base(Races.BODY_FRONT, colors), _base(Races.BODY_BACK, colors)]
		if art.has("behind"):
			body[0] = _over(_base(art["behind"], colors), body[0])
		_write("corpo_%s" % race, body, true, race)
		if art.has("front"):
			_write("tracos_%s" % race, [_base(art["front"], colors), _base(art["back"], colors)], false, race)
	for layer_name: String in Gear.ART:
		var art: Dictionary = Gear.ART[layer_name]
		var front := _base(art["front"], Gear.COLORS)
		## Arma e escudo de costas são o espelho: a mão troca de lado na tela.
		var back := _base(art["back"], Gear.COLORS) if art.has("back") else Tools.mirrored(front)
		_write(layer_name, [front, back], layer_name.begins_with("roupa_"), &"")
	quit()


## `rows`: linha do quadro -> desenho.
func _base(rows: Dictionary, colors: Dictionary) -> Image:
	return Tools.patch(Image.create_empty(Tools.FRAME, Tools.FRAME, false, Image.FORMAT_RGBA8), rows, colors)


func _over(under: Image, top: Image) -> Image:
	var result := under.duplicate() as Image
	result.blend_rect(top, Rect2i(0, 0, Tools.FRAME, Tools.FRAME), Vector2i.ZERO)
	return result


## Parado (2 quadros) e andando (4). Só o corpo e a roupa levantam os pés.
func _write(layer_name: String, bases: Array, feet: bool, race: StringName) -> void:
	var idle: Array = []
	var walk: Array = []
	for base: Image in bases:
		var low := Tools.breathe(base, 12)
		idle.append(_fitted([base, Tools.breathe(base, 11)], race))
		walk.append(_fitted([Tools.step(low, true) if feet else low, base, Tools.step(low, false) if feet else low, base], race))
	Tools.save(Tools.sheet(idle), "%s%s_idle.png" % [StudentArt.DIR, layer_name])
	Tools.save(Tools.sheet(walk), "%s%s_walk.png" % [StudentArt.DIR, layer_name])


## Raça baixa ou alta: o mesmo corte que a montagem dá à roupa.
func _fitted(frames: Array, race: StringName) -> Array:
	return frames.map(func(image: Image) -> Image: return StudentArt.fit(image, race))
