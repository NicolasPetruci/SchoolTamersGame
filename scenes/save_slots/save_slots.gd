class_name SaveSlotsUI
extends CanvasLayer

const Loc := preload("res://common/loc.gd")
const LoadTimer := preload("res://common/load_timer.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const HoldButton := preload("res://scenes/ui/hold_button.gd")
const AccessState := preload("res://common/access_state.gd")
## Tela de 3 slots reutilizavel — a mesma UI serve pra CARREGAR (chamada pelo
## menu principal, "Continuar") e pra SALVAR (chamada de dentro do jogo pelo
## dormitório da escola, "Salvar"). Sempre usada como overlay: quem a instancia
## so' precisa dar add_child() e chamar open_for_load()/open_for_save(); "Voltar" so'
## remove este overlay (queue_free), nunca troca de cena sozinho — quem
## chamou continua por baixo. Carregar um slot troca de cena; salvar so'
## atualiza o resumo do slot e deixa a tela aberta.
## Story 4.1: slots 1..3, textos pelo tr() (SAVE.*), "Página rasgada" e o
## "Usar o backup" ao lado do slot rasgado que tem .bak legível (UX-DR21).
signal closed
## Uma gravação deu certo (Story 10.9): quem abriu sabe que há o que manter.
signal saved

enum Mode { LOAD, SAVE }

const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
const TravelArrivalScript := preload("res://systems/exploration/travel_arrival.gd")

var mode: Mode = Mode.LOAD
## So' usado em modo SAVE: funcao que retorna a posicao atual do jogador no
## overworld, pra gravar junto com o save (ver open_for_save()).
var _position_provider: Callable = Callable()

var _title_label: Label
## Por slot (1..SLOT_COUNT).
var _slot_buttons: Dictionary = {}
var _backup_buttons: Dictionary = {}
var _status_label: Label
var _back_button: Button

func _ready() -> void:
	## Aberta no mapa (o save do dormitório), segura o avatar e as teclas de
	## debug enquanto durar (project-context, "Direcional").
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	_build_ui()
	Settings.language_changed.connect(_on_language_changed)
	## Tela por cima (project-context): o Enter não pode apertar o botão com
	## foco embaixo (o "Salvar Jogo" da bolsa). O foco vem para esta tela.
	get_viewport().gui_release_focus()
	_refresh()
	_focus_first()

## Os resumos dos espaços são montados à mão: refeitos na troca de idioma.
func _on_language_changed(_locale: String) -> void:
	_status_label.text = ""
	_refresh()

func open_for_load() -> void:
	mode = Mode.LOAD
	_status_label.text = ""
	_refresh()
	_focus_first()

func open_for_save(position_provider: Callable) -> void:
	mode = Mode.SAVE
	_position_provider = position_provider
	_status_label.text = ""
	_refresh()
	_focus_first()

## Esc fecha, antes da GUI de baixo (regra de tela sobreposta).
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()

## Foco no primeiro slot que dá para usar; sem nenhum, no "Voltar".
func _focus_first() -> void:
	if not is_inside_tree():
		return
	for slot in _slot_buttons:
		var btn: Button = _slot_buttons[slot]
		if not btn.disabled:
			btn.grab_focus()
			return
	_back_button.grab_focus()

func title_label() -> Label:
	return _title_label

func slot_button(slot: int) -> Button:
	return _slot_buttons[slot]

func backup_button(slot: int) -> Button:
	return _backup_buttons[slot]

func status_label() -> Label:
	return _status_label

func back_button() -> Button:
	return _back_button

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = T.scrim(0.92)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)

	var panel := VBoxContainer.new()
	panel.position = Vector2(48, 32)
	panel.custom_minimum_size = Vector2(420, 0)
	add_child(panel)

	_title_label = Label.new()
	_title_label.theme_type_variation = UiTheme.LABEL_TITLE
	panel.add_child(_title_label)
	panel.add_child(Label.new())

	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var row := HBoxContainer.new()
		panel.add_child(row)
		var btn := HoldButton.new()
		btn.hold_required = false
		btn.custom_minimum_size = Vector2(400, 36)
		btn.pressed.connect(_on_slot_pressed.bind(slot))
		row.add_child(btn)
		_slot_buttons[slot] = btn
		var backup := Button.new()
		Loc.bind(backup, "SAVE.USE_BACKUP")
		backup.visible = false
		backup.pressed.connect(_on_backup_pressed.bind(slot))
		row.add_child(backup)
		_backup_buttons[slot] = backup

	_status_label = Label.new()
	panel.add_child(_status_label)

	_back_button = Button.new()
	Loc.bind(_back_button, "SAVE.BACK")
	_back_button.pressed.connect(_on_back_pressed)
	panel.add_child(_back_button)

## Lê cada slot uma vez (slot_info) por atualização: nada de disco por frame.
func _refresh() -> void:
	if not is_inside_tree():
		return

	_title_label.text = tr("SAVE.TITLE_SAVE") if mode == Mode.SAVE else tr("SAVE.TITLE_LOAD")

	var action_label := tr("SAVE.ACTION_SAVE") if mode == Mode.SAVE else tr("SAVE.ACTION_LOAD")
	for slot in _slot_buttons:
		var info := SaveManager.slot_info(slot)
		var btn: Button = _slot_buttons[slot]
		## Gravar por cima de um save que existe apaga o que estava: pede segurar.
		var overwrite: bool = mode == Mode.SAVE and info.state == SaveService.STATE_OK
		(btn as HoldButton).hold_required = overwrite
		var overwrite_key := "SAVE.ACTION_OVERWRITE_TOGGLE" if AccessState.hold_toggle else "SAVE.ACTION_OVERWRITE"
		btn.text = "%s\n[%s]" % [tr("SAVE.SLOT").format({"n": slot, "summary": SaveManager.summary_text(info)}),
				tr(overwrite_key) if overwrite else action_label]
		## Salvar por cima de um rasgado pode: o rasgado vai para .torn.
		btn.disabled = mode == Mode.LOAD and info.state != SaveService.STATE_OK
		_backup_buttons[slot].visible = info.state == SaveService.STATE_TORN and info.has_backup

func _on_slot_pressed(slot: int) -> void:
	match mode:
		Mode.LOAD:
			var began := Time.get_ticks_msec()
			var data := SaveManager.load_slot(slot)
			if data == null:
				return
			SaveManager.pending_load_data = data
			## Um load não é de viagem: sem chegada velha de uma partida anterior.
			GameState.travel_arrival = TravelArrivalScript.NONE
			LoadTimer.after_scene_change(get_tree(), "save", "Slot %d carregado" % slot, began)
			get_tree().change_scene_to_file("res://scenes/school/school_hub.tscn")
		Mode.SAVE:
			var pos := Vector2.ZERO
			if _position_provider.is_valid():
				pos = _position_provider.call()
			var ok := SaveManager.save_game(slot, pos)
			if ok:
				saved.emit()
			_refresh()
			_status_label.text = tr("SAVE.SAVED") if ok else tr("SAVE.SAVE_FAILED")

func _on_backup_pressed(slot: int) -> void:
	var ok := SaveManager.restore_backup(slot)
	_refresh()
	## O botão do backup some: o foco volta para o slot.
	_focus_first()
	_status_label.text = tr("SAVE.BACKUP_RESTORED") if ok else tr("SAVE.BACKUP_FAILED")

func _on_back_pressed() -> void:
	## Sai do grupo já: o queue_free só tira da árvore no fim do frame.
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	closed.emit()
	queue_free()
