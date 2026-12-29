extends ScrollContainer
## Menu de ações no miolo de baixo (Story 9.5): lista curta que não cobre os
## painéis e rola quando passa do espaço. É só o recipiente: quem cria os botões
## e emite os comandos é o combate.
## `context` leva o que vem antes (desfazer, confirmação de área, espera) e
## `options` os botões do menu; as setas ficam dentro dele.

const T := preload("res://resources/ui/ui_tokens.gd")
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")

var context: VBoxContainer
var options: GridContainer
var _content: VBoxContainer
## Outra tela (Intervir) está no lugar do menu.
var _covered := false


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_content)
	context = VBoxContainer.new()
	_content.add_child(context)
	options = GridContainer.new()
	_content.add_child(options)
	_content.minimum_size_changed.connect(_fit)
	## Escondido, o recipiente não avisa que o conteúdo mudou.
	for parent: Container in [context, options]:
		parent.child_entered_tree.connect(_fit_later.unbind(1))
		parent.child_exiting_tree.connect(_fit_later.unbind(1))


func _fit_later() -> void:
	_fit.call_deferred()


## `left` e `width` são o miolo da tela.
func place(left: float, width: float) -> void:
	offset_left = left
	offset_right = left + width
	offset_bottom = -T.SAFE_MARGIN
	_fit()


func _fit() -> void:
	var height := minf(_content.get_combined_minimum_size().y, HudLayout.ACTION_MAX_HEIGHT)
	## Sem nada dentro (janela de reação, vez do inimigo) o recipiente sai.
	visible = not _covered and _has_items()
	custom_minimum_size.y = height
	offset_top = offset_bottom - height


func _has_items() -> bool:
	for parent: Container in [context, options]:
		for child in parent.get_children():
			if not child.is_queued_for_deletion():
				return true
	return false


## Sai da frente sem perder o que tem (o menu do Intervir usa o mesmo lugar).
func set_covered(covered: bool) -> void:
	_covered = covered
	_fit()


## Botões vivos do menu, de cima para baixo (contexto e opções).
func buttons() -> Array[Button]:
	var out: Array[Button] = []
	for parent: Container in [context, options]:
		for child in parent.get_children():
			if child is Button and not child.is_queued_for_deletion():
				out.append(child)
	return out


## Liga o anel do foco: cima/baixo e Tab dão a volta, o foco não escapa para a
## grade. Os botões quebram o texto em vez de cortar o nome.
func link() -> void:
	## O recipiente volta a aparecer já: o foco não entra em botão escondido.
	_fit()
	var list := buttons()
	var count := list.size()
	for i in count:
		var button := list[i]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		## O mouse sobre um item equivale ao foco; ao sair, o direcional volta
		## para a câmera.
		if not button.mouse_entered.is_connected(button.grab_focus):
			button.mouse_entered.connect(button.grab_focus)
			button.mouse_exited.connect(button.release_focus)
		var prev := button.get_path_to(list[(i - 1 + count) % count])
		var next := button.get_path_to(list[(i + 1) % count])
		var columns := options.columns if button.get_parent() == options else 1
		button.focus_previous = prev
		button.focus_next = next
		button.focus_neighbor_left = prev
		button.focus_neighbor_right = next
		button.focus_neighbor_top = button.get_path_to(list[(i - columns + count) % count])
		button.focus_neighbor_bottom = button.get_path_to(list[(i + columns) % count])


func focus_first() -> void:
	for button in buttons():
		if not button.disabled and button.is_visible_in_tree():
			button.grab_focus()
			return
