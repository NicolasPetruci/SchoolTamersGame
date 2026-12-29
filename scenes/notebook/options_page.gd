extends Control
## Página Opções do Caderno (Story 9.7), aba 7: os volumes à esquerda; a direita
## fica para as próximas seções (9.8 e 9.9). Mesmo contrato das outras páginas:
## `refresh(data)`, `layout(left, right)`, `first_focus()`, `handle_left()`.

const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const PageStyle := preload("res://scenes/notebook/page_style.gd")
const AudioOptions := preload("res://scenes/ui/audio_options.gd")

var audio: AudioOptions
var _hint: Label


func _init() -> void:
	name = "OptionsPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	audio = AudioOptions.new()
	add_child(audio)
	_hint = PageStyle.label("", UiTheme.LABEL_MUTED)
	add_child(_hint)


## `on_cancel`: o clique direito num controle volta um nível, como no resto do
## Caderno.
func setup(on_cancel: Callable) -> void:
	for slider in audio.sliders:
		slider.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
				slider.accept_event()
				on_cancel.call())
	var count := audio.sliders.size()
	for i in count:
		var slider := audio.sliders[i]
		var previous := slider.get_path_to(audio.sliders[(i - 1 + count) % count])
		var next := slider.get_path_to(audio.sliders[(i + 1) % count])
		slider.focus_neighbor_top = previous
		slider.focus_neighbor_bottom = next
		slider.focus_previous = previous
		slider.focus_next = next


func refresh(_data: PlayerData) -> void:
	audio.refresh()
	_hint.text = tr("OPTIONS.AUDIO.HINT")


func layout(left: Rect2, right: Rect2) -> void:
	audio.position = left.position
	audio.size = left.size
	_hint.position = right.position
	_hint.size = right.size


func first_focus() -> Control:
	return audio.sliders[0]


## Na página, esquerda e direita mexem no volume em vez de voltar às abas.
func keeps_horizontal() -> bool:
	return true


func handle_left() -> bool:
	return true
