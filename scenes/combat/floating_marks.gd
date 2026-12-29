extends Control
## Números e palavras sobre a criatura (Story 9.12): dano, cura, erro, esquiva,
## crítico e altura. Desenhados em coordenadas de tela (o zoom do tabuleiro não
## os encolhe), com contorno para qualquer chão. Cada marca espera o dado da
## rolagem dela assentar, sobe um pouco e fica o tempo do ritmo. O sinal (+/−) e
## a palavra dizem o mesmo que a cor. Só apresentação: nada aqui é regra.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const State := preload("res://common/access_state.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")

const NUMBER_SIZE := 22
const WORD_SIZE := 11
const OUTLINE := 6

## `func(unit) -> Vector2`: o ponto acima da cabeça da criatura, na tela.
var locate := Callable()
## `func() -> Array[Rect2]`: as peças da HUD, que as marcas não tapam.
var blocked := Callable()
## Em ordem de chegada: {unit, node, gate, shown, age, text, tag}.
var _marks: Array[Dictionary] = []


func _init() -> void:
	name = "FloatingMarks"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `number` é o valor grande (dano, cura); sem ele, `word` é a marca toda.
## `tags` vão embaixo (crítico, altura). `gate` = rolagem a esperar.
func add(unit: Variant, number: String, word: String, tags: PackedStringArray, color: Color, gate: int) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", -2)
	if number != "":
		box.add_child(_label(number, NUMBER_SIZE, color))
	if word != "":
		box.add_child(_label(word, WORD_SIZE, color))
	for tag in tags:
		box.add_child(_label(tag, WORD_SIZE, color))
	box.visible = false
	add_child(box)
	_marks.append({"unit": unit, "node": box, "gate": gate, "shown": false, "age": 0.0,
			"text": " ".join(PackedStringArray(([number, word] + Array(tags)).filter(func(t: String) -> bool: return t != "")))})


func _label(content: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UiTheme.font("numeric"))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", T.NIGHT_900)
	label.add_theme_constant_override("outline_size", OUTLINE)
	return label


## Anda o tempo: solta as marcas cujo dado assentou, apaga as vencidas e põe
## cada uma no lugar.
func tick(delta: float, settled: int) -> void:
	var life := Timing.mark_seconds()
	for mark: Dictionary in _marks.duplicate():
		var node: Control = mark.node
		if not mark.shown:
			if settled < mark.gate:
				continue
			mark.shown = true
			node.visible = true
		else:
			mark.age += delta
		if mark.age >= life + Timing.MARK_FADE_SECONDS:
			_marks.erase(mark)
			node.queue_free()
			continue
		node.modulate.a = 1.0 if State.reduce_effects else clampf((life + Timing.MARK_FADE_SECONDS - mark.age) / Timing.MARK_FADE_SECONDS, 0.0, 1.0)
	_layout()


## Alguma marca ainda não ficou na tela pelo tempo de leitura?
func is_busy() -> bool:
	var read := Timing.read_seconds()
	return _marks.any(func(m: Dictionary) -> bool: return not m.shown or m.age < read)


## O jogador adiantou a espera: as que já apareceram contam como lidas.
func finish() -> void:
	var read := Timing.read_seconds()
	for mark: Dictionary in _marks:
		if mark.shown:
			mark.age = maxf(mark.age, read)


func clear() -> void:
	for mark: Dictionary in _marks:
		(mark.node as Node).queue_free()
	_marks.clear()


## Uma por cima da outra nunca: cada uma procura o lugar livre mais perto da
## cabeça, dentro da tela e fora da HUD.
func _layout() -> void:
	if not locate.is_valid() or not is_inside_tree():
		return
	var screen := get_viewport().get_visible_rect().size
	var obstacles: Array[Rect2] = []
	if blocked.is_valid():
		obstacles.assign(blocked.call())
	for mark: Dictionary in _marks:
		if not mark.shown:
			continue
		var node: Control = mark.node
		var size := node.get_combined_minimum_size()
		var at: Vector2 = locate.call(mark.unit)
		var base := at - Vector2(size.x / 2.0, size.y)
		var rect := _free_spot(base, size, screen, obstacles)
		obstacles.append(rect)
		var rise := 0.0
		if not State.reduce_effects:
			rise = Timing.MARK_RISE_PIXELS * (clampf(mark.age / Timing.MARK_RISE_SECONDS, 0.0, 1.0) - 1.0)
		node.size = size
		node.position = (rect.position - Vector2(0, rise)).round()


## O lugar livre mais perto da cabeça. Descer por cima da criatura e pular por
## cima de um painel (fica longe de quem levou o golpe) custam mais; logo abaixo
## de um painel, ao lado dela, também é candidato.
static func _free_spot(base: Vector2, size: Vector2, screen: Vector2, obstacles: Array[Rect2]) -> Rect2:
	var limit := (screen - size - Vector2(2, 2)).max(Vector2.ZERO)
	var best := Rect2(base.clamp(Vector2(2, 2), limit), size)
	var best_cost := INF
	var penalty := size.y * 1.5
	var home := Rect2(base, size)
	## Longe demais o número parece de outra criatura: 3 passos. Só com tudo
	## tomado (criatura atrás de um painel) a busca abre.
	for reach: int in [3, 12]:
		var spots: Array[Vector2] = []
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				spots.append(base + Vector2(dx, dy) * (size + Vector2(2, 1)))
		for o: Rect2 in obstacles:
			if o.end.y > base.y and o.end.y - base.y <= size.y * 2.0:
				for dx in range(-1, 2):
					spots.append(Vector2(base.x + dx * (size.x + 2.0), o.end.y + 1.0))
		for spot: Vector2 in spots:
			var rect := Rect2(spot.clamp(Vector2(2, 2), limit), size)
			var jumps := obstacles.any(func(o: Rect2) -> bool:
					return o.intersects(home) and rect.end.y <= o.position.y)
			var covers := spot.y > base.y and rect.position.x < home.end.x and rect.end.x > home.position.x
			var cost := spot.distance_to(base) + (penalty if covers or jumps else 0.0)
			if cost >= best_cost or obstacles.any(func(o: Rect2) -> bool: return o.intersects(rect)):
				continue
			best = rect
			best_cost = cost
		if best_cost < INF:
			break
	return best


## Onde as marcas à mostra estão, com a folga da subida (o popup do dado desvia).
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for mark: Dictionary in _marks:
		if mark.shown:
			var node: Control = mark.node
			out.append(Rect2(node.position, node.size).grow_individual(0, Timing.MARK_RISE_PIXELS, 0, Timing.MARK_RISE_PIXELS))
	return out


# --- API de teste ---

## Os textos das marcas, à mostra ou à espera.
func texts(only_shown := false) -> Array[String]:
	var out: Array[String] = []
	for mark: Dictionary in _marks:
		if mark.shown or not only_shown:
			out.append(mark.text)
	return out
