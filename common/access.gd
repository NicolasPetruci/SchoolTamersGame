extends Node
## Autoload Access (Story 9.9): lê e grava a seção "accessibility" do
## settings.cfg e aplica cada opção na hora. Valor ausente ou que não se entende
## vale o padrão. São preferências desta máquina: nada vai pela rede nem entra em
## regra, RNG ou save.

## Uma opção mudou (`key` é uma das chaves abaixo; &"" = o arquivo foi relido).
signal changed(key: StringName)

const State := preload("res://common/access_state.gd")
const Captions := preload("res://common/captions.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const SECTION := "accessibility"
## As que têm mais de dois valores, com a quantidade deles.
const CHOICES := {&"colorblind": 4, &"text_size": 3, &"dice_speed": 3, &"rhythm": 3, &"reaction_time": 3}
## Padrão das escolhas que não começam na primeira.
const DEFAULTS := {&"rhythm": State.Rhythm.MEDIUM}
const TOGGLES: Array[StringName] = [&"reduce_effects", &"captions", &"hold_toggle", &"auto_dialogue"]
## As fontes de texto: o tema, as placas e os desenhos leem estes mesmos
## recursos, então mudá-los muda o jogo inteiro. Título (22) e número do dado
## (22) já são maiores que o maior nível e não crescem.
const TEXT_FONTS: Array[String] = ["body", "label", "numeric"]
## Avanço de um caractere e altura acima e abaixo da linha da Departure Mono a 11 px.
const CHAR_ADVANCE := 7.0

var captions_layer: Captions


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var body := UiTheme.font("body") as FontVariation
	var narrow := FontVariation.new()
	narrow.base_font = body.base_font
	narrow.fallbacks = body.fallbacks
	State.narrow_font = narrow
	var plain := FontVariation.new()
	plain.base_font = body.base_font
	plain.fallbacks = body.fallbacks
	State.plain_font = plain
	State.narrow_theme = _narrow_theme(narrow)
	captions_layer = Captions.new()
	add_child(captions_layer)
	Settings.loaded.connect(reload)
	Sfx.important_sound.connect(captions_layer.on_sound)
	get_tree().root.size_changed.connect(_apply_text)
	reload()


## O mesmo tipo de letra em todas as variações de texto do tema do projeto (os
## títulos, de outra fonte, ficam de fora). No tamanho normal e no médio ela é
## igual à de corpo.
func _narrow_theme(narrow: Font) -> Theme:
	var project := load(UiTheme.NIGHT_PATH) as Theme
	var texts: Array[Font] = []
	for role in TEXT_FONTS:
		texts.append(UiTheme.font(role))
	var theme := Theme.new()
	theme.default_font = narrow
	theme.set_font("font", &"Label", narrow)
	theme.set_font("font", &"Button", narrow)
	for type in project.get_font_type_list():
		if project.has_font("font", type) and texts.has(project.get_font("font", type)):
			theme.set_font("font", type, narrow)
	return theme


## Relê o arquivo e aplica tudo.
func reload() -> void:
	State.colorblind = _read_choice(&"colorblind") as State.Colorblind
	State.text_size = _read_choice(&"text_size") as State.TextSize
	State.dice_speed = _read_choice(&"dice_speed") as State.DiceSpeed
	State.rhythm = _read_choice(&"rhythm") as State.Rhythm
	State.reaction_time = _read_choice(&"reaction_time") as State.ReactionTime
	State.reduce_effects = _read_toggle(&"reduce_effects")
	State.captions = _read_toggle(&"captions")
	State.hold_toggle = _read_toggle(&"hold_toggle")
	State.auto_dialogue = _read_toggle(&"auto_dialogue")
	_apply_text()
	_apply_colors()
	captions_layer.apply()
	_redraw()
	changed.emit(&"")


## O valor de agora (int para as escolhas, bool para as caixas).
func value(key: StringName) -> Variant:
	return _current(key)


## Aplica na hora e grava. Fora da faixa, nada muda.
func set_value(key: StringName, new_value: Variant) -> void:
	if CHOICES.has(key):
		if not new_value is int or new_value < 0 or new_value >= CHOICES[key]:
			return
	elif not TOGGLES.has(key) or not new_value is bool:
		return
	Settings.set_value(SECTION, String(key), new_value)
	match key:
		&"colorblind":
			State.colorblind = new_value as State.Colorblind
			_apply_colors()
		&"text_size":
			State.text_size = new_value as State.TextSize
			_apply_text()
		&"dice_speed":
			State.dice_speed = new_value as State.DiceSpeed
		&"rhythm":
			State.rhythm = new_value as State.Rhythm
		&"reaction_time":
			State.reaction_time = new_value as State.ReactionTime
		&"reduce_effects":
			State.reduce_effects = new_value
		&"captions":
			State.captions = new_value
			captions_layer.apply()
		&"hold_toggle":
			State.hold_toggle = new_value
		&"auto_dialogue":
			State.auto_dialogue = new_value
	_redraw()
	changed.emit(key)


func _current(key: StringName) -> Variant:
	match key:
		&"colorblind":
			return State.colorblind
		&"text_size":
			return State.text_size
		&"dice_speed":
			return State.dice_speed
		&"rhythm":
			return State.rhythm
		&"reaction_time":
			return State.reaction_time
		&"reduce_effects":
			return State.reduce_effects
		&"captions":
			return State.captions
		&"hold_toggle":
			return State.hold_toggle
		&"auto_dialogue":
			return State.auto_dialogue
	return 0


func _read_choice(key: StringName) -> int:
	var fallback: int = DEFAULTS.get(key, 0)
	var raw: Variant = Settings.get_value(SECTION, String(key), fallback)
	return raw if raw is int and raw >= 0 and raw < CHOICES[key] else fallback


func _read_toggle(key: StringName) -> bool:
	var raw: Variant = Settings.get_value(SECTION, String(key), false)
	return raw if raw is bool else false


## Médio: letra mais alta, na mesma largura. Grande: mais alta e mais larga.
func _apply_text() -> void:
	var window := get_tree().root
	var content := window.content_scale_size
	var scale := 1
	if content.x > 0 and content.y > 0:
		scale = maxi(1, mini(window.size.x / content.x, window.size.y / content.y))
	var factor := State.text_factor(scale)
	var tall := factor if State.text_size != State.TextSize.NORMAL else 1.0
	var wide := factor if State.text_size == State.TextSize.LARGE else 1.0
	for role in TEXT_FONTS:
		_shape_font(UiTheme.font(role) as FontVariation, wide, tall)
	_shape_font(State.narrow_font as FontVariation, 1.0, tall)


## A transformação estica o desenho, mas não o avanço nem a altura da linha: o
## espaçamento devolve o que falta.
func _shape_font(font: FontVariation, wide: float, tall: float) -> void:
	var shape := Transform2D(Vector2(wide, 0), Vector2(0, tall), Vector2.ZERO)
	if font.variation_transform.is_equal_approx(shape):
		return
	font.variation_transform = shape
	font.spacing_glyph = floori(CHAR_ADVANCE * (wide - 1.0))
	font.spacing_top = 4 if tall > 1.0 else 0
	font.spacing_bottom = 1 if tall > 1.0 else 0


## As barras são do tema: trocam o preenchimento no próprio recurso.
func _apply_colors() -> void:
	var theme := load(UiTheme.NIGHT_PATH) as Theme
	var bars := {UiTheme.BAR_HEALTH: &"health", UiTheme.BAR_HEALTH_LOW: &"health_low",
			UiTheme.BAR_VIGOR: &"vigor", UiTheme.BAR_ENERGY: &"energy", &"ProgressBar": &"vigor"}
	for variation: StringName in bars:
		var fill := theme.get_stylebox("fill", variation) as StyleBoxFlat
		var wanted: Color = State.color(bars[variation])
		if fill.bg_color != wanted:
			fill.bg_color = wanted
			fill.border_color = wanted


## O que é desenhado em `_draw` não sabe que a fonte ou a cor mudaram.
func _redraw() -> void:
	var pending: Array[Node] = [get_tree().root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is CanvasItem:
			(node as CanvasItem).queue_redraw()
		pending.append_array(node.get_children())
