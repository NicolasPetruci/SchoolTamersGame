class_name ModalScreen
extends CanvasLayer
## Base das telas modais por cima do mapa (Story 4.7, retro do Epic 3): reúne as regras
## de "tela por cima de outra" e do guia de foco, para as telas novas herdarem em vez
## de repetir. Dá: open()/close() com guarda de dupla chamada, fundo em tela cheia que
## pega o mouse (STOP) e escurece, entrada no grupo que trava o avatar, foco guardado e
## devolvido, ui_cancel e clique direito (sem a roda) chamando `_on_cancel()`, e os
## helpers `make_button()` e `link_focus()`. As subclasses entram por preload e só
## sobrescrevem os ganchos virtuais abaixo; nunca repetem código de input ou de foco.
## As telas que já existiam (bolsa, quiz, escolha da criatura) não migram agora.

## Sai quando a tela termina de abrir (depois do `_on_opened()`).
signal opened
## Sai quando a tela termina de fechar (depois do `_on_closed()`).
signal closed

## O avatar não anda enquanto a tela está aberta (player.gd).
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
## Cor do anel de foco (DESIGN.md: star-gold).
const COLOR_FOCUS := Color("#f2c14e")
## Espessura do anel de foco, em px.
const FOCUS_RING_WIDTH := 2

## Opacidade do escurecimento do mundo. Lida a cada abertura; a subclasse a ajusta no
## `_init()`.
var dim_alpha := 0.6

var _open := false
var _built := false
var _backdrop: ColorRect
var _previous_focus: Control


func _init() -> void:
	## Fechada até o open(): a tela não aparece sozinha ao entrar na árvore.
	visible = false


func _ready() -> void:
	_ensure_built()


## Abre a tela. Sem efeito se já está aberta.
func open() -> void:
	if _open:
		return
	_ensure_built()
	_previous_focus = null
	if is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
		## Nenhum botão da tela de baixo fica com foco (Enter não vaza).
		get_viewport().gui_release_focus()
	_open = true
	_backdrop.color = Color(0, 0, 0, dim_alpha)
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	_on_opened()
	if is_inside_tree():
		var first := _first_focus()
		if first != null and first.is_visible_in_tree():
			first.grab_focus()
	opened.emit()


## Fecha a tela e devolve o foco. Sem efeito se já está fechada.
func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	_on_closed()
	## Só devolve o foco se o controle ainda serve: o da tela de baixo pode ter sumido.
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
	closed.emit()


func is_open() -> bool:
	return _open


## O fundo que escurece e segura o mouse (para os testes e para a subclasse).
func backdrop() -> ColorRect:
	return _backdrop


## Botão com anel `star-gold` de 2 px e foco pelo mouse (o mouse sobre o item equivale
## ao foco, EXPERIENCE.md). `hover_focus` falso desliga o foco ao passar o mouse: serve a
## quem trata o foco como escolha (as abas do Caderno trocam de página ao focar, e
## passar o mouse por cima não pode trocar). O clique direito no botão cancela, como no
## fundo: o botão engoliria o clique antes de ele chegar ao fundo.
func make_button(text: String, hover_focus: bool = true) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = COLOR_FOCUS
	focus_style.set_border_width_all(FOCUS_RING_WIDTH)
	button.add_theme_stylebox_override("focus", focus_style)
	if hover_focus:
		button.mouse_entered.connect(button.grab_focus)
	button.gui_input.connect(_on_button_gui_input.bind(button))
	return button


## Anel de foco entre os controles de `ring`: vizinhos e anterior/próximo dão a volta,
## e o foco nunca escapa para a tela de baixo.
func link_focus(ring: Array[Control]) -> void:
	var count := ring.size()
	if count == 0:
		return
	for i in count:
		var prev := ring[(i - 1 + count) % count]
		var next := ring[(i + 1) % count]
		var control := ring[i]
		var prev_path := control.get_path_to(prev)
		var next_path := control.get_path_to(next)
		control.focus_neighbor_top = prev_path
		control.focus_neighbor_bottom = next_path
		control.focus_neighbor_left = prev_path
		control.focus_neighbor_right = next_path
		control.focus_previous = prev_path
		control.focus_next = next_path


# --- Ganchos virtuais: a subclasse sobrescreve ---

## Monta o conteúdo, uma vez só, depois do fundo. Os filhos entram no próprio layer.
func _build_content() -> void:
	pass


## O que fazer no ui_cancel e no clique direito. Por padrão, fecha.
func _on_cancel() -> void:
	close()


## Chamado a cada abertura, com a tela já visível e antes do foco inicial: atualize o
## conteúdo e meça o tamanho aqui.
func _on_opened() -> void:
	pass


## Chamado a cada fechamento, antes de devolver o foco.
func _on_closed() -> void:
	pass


## O controle que recebe o foco ao abrir. Nulo = ninguém (o foco fica solto).
func _first_focus() -> Control:
	return null


## As teclas da própria tela, lidas antes do ui_cancel. Devolva true para consumir o
## evento (a base chama `set_input_as_handled()`); false deixa seguir. Assim uma tecla
## da subclasse nunca briga com o cancelar da base.
func _handle_input(_event: InputEvent) -> bool:
	return false


# --- Interno ---

## Lido no _input, antes da GUI: o que a tela consome não chega à tela de baixo.
func _input(event: InputEvent) -> void:
	if not _open:
		return
	if _handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
			_on_cancel()


## Clique direito no fundo = cancelar. Esquerdo e roda não fecham nada.
func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			_backdrop.accept_event()
			_on_cancel()


## Clique direito em um botão da tela = cancelar (o botão está por cima do fundo).
func _on_button_gui_input(event: InputEvent, button: Button) -> void:
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			button.accept_event()
			_on_cancel()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = Color(0, 0, 0, dim_alpha)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	## Sem o STOP o clique cai nos botões da tela de baixo.
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)
	_build_content()
