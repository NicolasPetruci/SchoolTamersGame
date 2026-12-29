extends VBoxContainer
## Os quatro volumes (Story 9.7), usados pela aba Opções do Caderno e pela tela
## de Opções do menu principal: mouse, teclado e controle, com efeito na hora e
## um som de exemplo no barramento ajustado. Entra por preload.

const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const Catalog := preload("res://common/sound_catalog.gd")
const Loc := preload("res://common/loc.gd")
const STEP := 5
## Marca do controle com o foco: o realce do próprio Slider mal aparece.
const FOCUS_MARK := "▸ "

var sliders: Array[HSlider] = []
var _values: Array[Label] = []
var _names: Array[Label] = []


func _init() -> void:
	name = "AudioOptions"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	for key in Settings.AUDIO_KEYS:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		var label := Label.new()
		label.text = tr("OPTIONS.AUDIO." + String(key).to_upper())
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_names.append(label)
		var value := Label.new()
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		_values.append(value)
		var slider := HSlider.new()
		slider.name = "Volume" + String(key).to_pascal_case()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = STEP
		slider.focus_mode = Control.FOCUS_ALL
		## A roda do mouse é das telas (rolar), não muda volume sem querer.
		slider.scrollable = false
		slider.custom_minimum_size = Vector2(0, 16)
		slider.mouse_entered.connect(slider.grab_focus)
		slider.value_changed.connect(_on_value_changed.bind(sliders.size()))
		slider.focus_entered.connect(_mark.bind(sliders.size(), true))
		slider.focus_exited.connect(_mark.bind(sliders.size(), false))
		add_child(slider)
		sliders.append(slider)
		var hint := Label.new()
		hint.theme_type_variation = UiTheme.LABEL_MUTED
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Loc.bind(hint, "OPTIONS.AUDIO.%s_HINT" % String(key).to_upper())
		add_child(hint)
	refresh()


## Os volumes de agora, sem som nem gravação.
func refresh() -> void:
	for i in sliders.size():
		var value := Settings.volume(Settings.AUDIO_KEYS[i])
		sliders[i].set_value_no_signal(value)
		_show_value(i, value)
		## O nome guarda a marca do foco, e a troca de idioma o refaz.
		_mark(i, _names[i].text.begins_with(FOCUS_MARK))


func value_text(index: int) -> String:
	return _values[index].text


func name_text(index: int) -> String:
	return _names[index].text


func _mark(index: int, focused: bool) -> void:
	var text := tr("OPTIONS.AUDIO." + String(Settings.AUDIO_KEYS[index]).to_upper())
	_names[index].text = FOCUS_MARK + text if focused else text


func _show_value(index: int, value: int) -> void:
	_values[index].text = tr("OPTIONS.AUDIO.OFF") if value == 0 else tr("OPTIONS.AUDIO.PERCENT").format({"n": value})


func _on_value_changed(value: float, index: int) -> void:
	var key := Settings.AUDIO_KEYS[index]
	Settings.set_volume(key, roundi(value))
	_show_value(index, Settings.volume(key))
	## A música se ouve sozinha; o exemplo dela sai no barramento dela.
	Sfx.sample(Settings.BUSES[key])
