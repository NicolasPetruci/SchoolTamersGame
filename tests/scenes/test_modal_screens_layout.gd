extends GdUnitTestSuite
## Story 9.9, AC 3: as telas modais nos três tamanhos de texto e nas três
## janelas. Nada sai da tela, nada fica um sobre o outro, a rolagem é só
## vertical, o foco leva cada item inteiro para a área visível e todo texto de
## uma rolagem dá para ler sem mouse.

const States := preload("res://tests/fixtures/modal_screen_states.gd")
const BannerScript := preload("res://scenes/common/diagonal_banner.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const Pseudo := preload("res://tests/fixtures/pseudo_locale.gd")
const SIZES: Array[Vector2i] = [Vector2i(640, 360), Vector2i(680, 384), Vector2i(683, 384)]

var _previous_path := ""
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_path = Settings.path
	Settings.path = "user://test_settings_modals.cfg"
	Settings.load_file()


func after_test() -> void:
	DirAccess.remove_absolute(Settings.path)
	Settings.path = _previous_path
	Settings.load_file()
	TranslationServer.set_locale(_previous_locale)


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame


func _describe(control: Control) -> String:
	var text: String = str(control.get("text")) if "text" in control else ""
	return "%s '%s' %s" % [control.get_class(), text.left(40), control.get_global_rect()]


func _scroll_of(control: Control) -> ScrollContainer:
	var parent := control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return parent
		parent = parent.get_parent()
	return null


func _leaves(root: Node) -> Array[Control]:
	var result: Array[Control] = []
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		## O aviso diagonal entra deslizando de fora da tela.
		if _layer_of(control) is BannerScript:
			continue
		if not (control is Label or control is BaseButton or control is LineEdit or control is TextureRect):
			continue
		if control.is_visible_in_tree() and not (control is Label and (control as Label).text == ""):
			result.append(control)
	return result


## O retângulo que aparece de fato (o que a rolagem corta não conta).
func _shown(control: Control) -> Rect2:
	var rect := control.get_global_rect()
	var scroll := _scroll_of(control)
	return rect if scroll == null else rect.intersection(scroll.get_global_rect())


func _problems(screen: Node, size: Vector2i, where: String) -> Array[String]:
	var found: Array[String] = []
	var area := Rect2(Vector2.ZERO, size).grow(0.5)
	var leaves := _leaves(screen)
	for i in leaves.size():
		var control := leaves[i]
		var rect := control.get_global_rect()
		if rect.position.x < area.position.x or rect.end.x > area.end.x:
			found.append("%s: sai pelo lado %s" % [where, _describe(control)])
		var shown := _shown(control)
		if shown.has_area() and not area.encloses(shown):
			found.append("%s: fora da tela %s" % [where, _describe(control)])
		if control is Label and (control as Label).get_visible_line_count() < (control as Label).get_line_count():
			found.append("%s: texto cortado %s" % [where, _describe(control)])
		for j in range(i + 1, leaves.size()):
			## Camadas diferentes (o aviso por cima) podem se cobrir.
			if _layer_of(control) != _layer_of(leaves[j]):
				continue
			if shown.grow(-0.5).intersects(_shown(leaves[j]).grow(-0.5)):
				found.append("%s: %s sobre %s" % [where, _describe(control), _describe(leaves[j])])
	for node in screen.find_children("*", "ScrollContainer", true, false):
		var scroll := node as ScrollContainer
		if not scroll.is_visible_in_tree() or scroll.get_child_count() == 0:
			continue
		if not area.encloses(scroll.get_global_rect()):
			found.append("%s: rolagem fora da tela %s" % [where, scroll.get_global_rect()])
		var content := (scroll.get_child(0) as Control).get_combined_minimum_size()
		if content.x > scroll.size.x + 0.5:
			found.append("%s: rolagem de lado %s em %s" % [where, content, scroll.size])
	return found


func _layer_of(node: Node) -> Node:
	while node != null and not node is CanvasLayer:
		node = node.get_parent()
	return node


## Anda por todos os itens: cada um aparece inteiro, e todo texto dentro de uma
## rolagem aparece em algum momento (ou a rolagem anda pelo controle).
func _walk(screen: Node, size: Vector2i, where: String) -> Array[String]:
	var found: Array[String] = []
	var area := Rect2(Vector2.ZERO, size).grow(0.5)
	var seen := {}
	var texts: Array[Control] = []
	for control in _leaves(screen):
		if control is Label and _scroll_of(control) != null:
			texts.append(control)
	var see := func() -> void:
		for label in texts:
			if _scroll_of(label).get_global_rect().grow(0.5).encloses(label.get_global_rect()):
				seen[label] = true
	see.call()
	var items: Array[Control] = []
	for control in _leaves(screen):
		if control.focus_mode == Control.FOCUS_ALL and not (control is BaseButton and (control as BaseButton).disabled):
			items.append(control)
	for item in items:
		item.grab_focus()
		await _settle()
		see.call()
		var scroll := _scroll_of(item)
		var allowed := area if scroll == null else area.intersection(scroll.get_global_rect().grow(0.5))
		if not allowed.encloses(item.get_global_rect()):
			found.append("%s: focado e escondido %s" % [where, _describe(item)])
	for label in texts:
		var scroll := _scroll_of(label)
		if not seen.has(label) and not _scrolls_by_keys(screen, scroll):
			found.append("%s: nunca aparece sem mouse %s" % [where, _describe(label)])
	return found


## O analógico, o W/S ou o direcional da própria tela andam pela rolagem.
func _scrolls_by_keys(screen: Node, scroll: ScrollContainer) -> bool:
	if screen is LevelUpBanner:
		return true
	if screen.get_script() == States.Letter and screen.step() == States.Letter.Step.KEEP:
		return true
	return scroll.get_children(true).any(func(child: Node) -> bool: return child.get_script() == StickScroll)


func _check_group(group: StringName) -> void:
	var problems: Array[String] = []
	## A última passada (Story 10.7) é o texto normal com 30% a mais de largura.
	var pseudo: Translation = null
	for level: int in [0, 1, 2, -1]:
		Access.set_value(&"text_size", maxi(level, 0))
		if level < 0:
			pseudo = Pseudo.install()
		for size in SIZES:
			for state: Array in States.states(group):
				var viewport := SubViewport.new()
				viewport.size = size
				add_child(viewport)
				var screen: Node = (state[1] as Callable).call(viewport)
				await _settle()
				var where := "%s/%s %s texto %d" % [group, state[0], size, level]
				problems.append_array(_problems(screen, size, where))
				problems.append_array(await _walk(screen, size, where))
				remove_child(viewport)
				viewport.free()
	TranslationServer.remove_translation(pseudo)
	assert_int(States.states(group).size()).is_greater(2)
	assert_array(problems).override_failure_message("\n".join(problems)).is_empty()


func test_incubator_fits() -> void:
	await _check_group(&"incubadora")


func test_stable_fits() -> void:
	await _check_group(&"estabulo")


func test_quiz_fits() -> void:
	await _check_group(&"quiz")


func test_letter_fits() -> void:
	await _check_group(&"carta")


func test_trial_shop_fits() -> void:
	await _check_group(&"tenda")


func test_level_up_fits() -> void:
	await _check_group(&"nivel")


func test_repertoire_fits() -> void:
	await _check_group(&"repertorio")


func test_pvp_result_fits() -> void:
	await _check_group(&"pvp")
