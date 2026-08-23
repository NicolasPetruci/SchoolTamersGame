class_name SaveSlotsUI
extends CanvasLayer

## Tela de 3 slots reutilizavel — a mesma UI serve pra CARREGAR (chamada pelo
## menu principal, "Continuar") e pra SALVAR (chamada de dentro do jogo pela
## bolsa, "Salvar"). Sempre usada como overlay: quem a instancia so' precisa
## dar add_child() e chamar open_for_load()/open_for_save(); "Voltar" so'
## remove este overlay (queue_free), nunca troca de cena sozinho — quem
## chamou continua por baixo. Carregar um slot troca de cena; salvar so'
## atualiza o resumo do slot e deixa a tela aberta.
signal closed

enum Mode { LOAD, SAVE }

var mode: Mode = Mode.LOAD
## So' usado em modo SAVE: funcao que retorna a posicao atual do jogador no
## overworld, pra gravar junto com o save (ver open_for_save()).
var _position_provider: Callable = Callable()

var _title_label: Label
var _slot_buttons: Array[Button] = []
var _status_label: Label

func _ready() -> void:
	_build_ui()
	_refresh()

func open_for_load() -> void:
	mode = Mode.LOAD
	_refresh()

func open_for_save(position_provider: Callable) -> void:
	mode = Mode.SAVE
	_position_provider = position_provider
	_refresh()

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.05, 0.05, 0.08, 0.92)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)

	var panel := VBoxContainer.new()
	panel.position = Vector2(60, 40)
	panel.custom_minimum_size = Vector2(420, 0)
	add_child(panel)

	_title_label = Label.new()
	panel.add_child(_title_label)
	panel.add_child(Label.new())

	for slot in SaveManager.SLOT_COUNT:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(400, 48)
		btn.pressed.connect(_on_slot_pressed.bind(slot))
		panel.add_child(btn)
		_slot_buttons.append(btn)

	_status_label = Label.new()
	panel.add_child(_status_label)

	var back_btn := Button.new()
	back_btn.text = "Voltar"
	back_btn.pressed.connect(_on_back_pressed)
	panel.add_child(back_btn)

func _refresh() -> void:
	if not is_inside_tree():
		return

	_title_label.text = "Salvar Jogo" if mode == Mode.SAVE else "Carregar Jogo"
	_status_label.text = ""

	var action_label := "Salvar" if mode == Mode.SAVE else "Carregar"
	for slot in SaveManager.SLOT_COUNT:
		var summary := SaveManager.slot_summary(slot)
		_slot_buttons[slot].text = "Slot %d — %s\n[%s]" % [slot + 1, summary, action_label]
		_slot_buttons[slot].disabled = mode == Mode.LOAD and not SaveManager.has_save(slot)

func _on_slot_pressed(slot: int) -> void:
	match mode:
		Mode.LOAD:
			if not SaveManager.has_save(slot):
				return
			SaveManager.pending_load_data = SaveManager.load_slot(slot)
			get_tree().change_scene_to_file("res://scenes/main/main.tscn")
		Mode.SAVE:
			var pos := Vector2.ZERO
			if _position_provider.is_valid():
				pos = _position_provider.call()
			var ok := SaveManager.save_game(slot, pos)
			_status_label.text = "Jogo salvo!" if ok else "Erro ao salvar."
			_refresh()

func _on_back_pressed() -> void:
	closed.emit()
	queue_free()
