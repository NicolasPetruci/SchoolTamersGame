extends Control
## Página Opções do Caderno (Story 9.7), aba 7: o componente das Opções (Story
## 9.9) em duas colunas, uma por página. Mesmo contrato das outras páginas:
## `refresh(data)`, `layout(left, right)`, `first_focus()`, `handle_left()`.

const OptionsPanel := preload("res://scenes/ui/options_panel.gd")
const AudioOptions := preload("res://scenes/ui/audio_options.gd")
const ControlOptions := preload("res://scenes/ui/control_options.gd")

var panel: OptionsPanel
var audio: AudioOptions
var controls: ControlOptions


func _init() -> void:
	name = "OptionsPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = OptionsPanel.new(2)
	add_child(panel)
	audio = panel.audio
	controls = panel.controls


## `on_cancel`: o clique direito num controle volta um nível, como no resto do
## Caderno.
func setup(on_cancel: Callable) -> void:
	for item in panel.ring():
		item.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
				item.accept_event()
				on_cancel.call())
	panel.link()


func refresh(_data: PlayerData) -> void:
	panel.refresh()


func layout(left: Rect2, right: Rect2) -> void:
	panel.place([left, right])


func first_focus() -> Control:
	return audio.sliders[0]


## Na página, esquerda e direita mexem no valor em vez de voltar às abas.
func keeps_horizontal() -> bool:
	return true


func handle_left() -> bool:
	return true
