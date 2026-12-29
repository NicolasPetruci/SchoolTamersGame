extends RefCounted
## Story 9.9, AC 3: o que as telas modais fazem para caber com o texto maior:
## quebrar as linhas e rolar o miolo, com o título e os botões de baixo à vista.
## Só static; entra por preload.

const AccessState := preload("res://common/access_state.gd")
## Respiro do painel até a borda da janela.
const MARGIN := 8.0


static func on() -> bool:
	return AccessState.text_size != AccessState.TextSize.NORMAL


## Botões e rótulos abaixo de `root` passam a quebrar em vez de alargar o painel.
static func wrap(root: Node) -> void:
	for node in root.find_children("*", "Control", true, false):
		if node is Button:
			(node as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		elif node is Label:
			(node as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			(node as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## A altura da rolagem é a do conteúdo, até o que sobra da janela descontado o
## resto do painel; o item com foco volta para a vista.
## Os parâmetros não têm tipo porque as duas funções também são chamadas de
## forma adiada: a tela pode ser liberada antes, e um argumento tipado com um nó
## liberado vira erro no log antes de a função rodar (Story 10.8).
static func fit(scroll: Variant, content: Variant, panel: Variant) -> void:
	if not is_instance_valid(scroll) or not is_instance_valid(content) or not is_instance_valid(panel) \
			or not scroll.is_inside_tree():
		return
	var chrome: float = panel.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y
	var limit: float = scroll.get_viewport_rect().size.y - chrome - MARGIN
	var height := floorf(maxf(0.0, minf(content.get_combined_minimum_size().y, limit)))
	if scroll.custom_minimum_size.y != height:
		scroll.custom_minimum_size.y = height
	reveal_focus.bind(scroll).call_deferred()


static func reveal_focus(scroll: Variant) -> void:
	if not is_instance_valid(scroll) or not scroll.is_inside_tree():
		return
	var focused: Control = scroll.get_viewport().gui_get_focus_owner()
	if focused != null and scroll.is_ancestor_of(focused):
		scroll.ensure_control_visible(focused)
