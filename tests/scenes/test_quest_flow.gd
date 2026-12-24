extends GdUnitTestSuite
## Story 6.4 nas cenas: marcas, oferta, entrega, questionário, escolta, avisos,
## a barraca, o hub, o Caderno e o Calendário. Textos em pt-BR fixos.

const RegionScene := preload("res://scenes/region/region.tscn")
const HubScene := preload("res://scenes/school/school_hub.tscn")
const NotebookScript := preload("res://scenes/notebook/notebook_ui.gd")
const CombatScript := preload("res://scenes/combat/combat.gd")
const MapData := preload("res://resources/region/region_map_data.gd")
const ActorScript := preload("res://scenes/common/npc_actor.gd")

const NET := &"pescador_rede"
const WATER := &"pescador_sede"
const NEST := &"menino_ninho"
const ROCK := &"menino_pedra"
const WALK := &"moradora_passeio"
const QUIZ := &"moradora_perguntas"
const ERRAND := &"barraca_recado"
const MAP := &"litoral"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _previous := {}
var _player: PlayerData
var _calls: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	var config := BalanceConfig.current()
	for key: String in ["encounter_chance_per_cell", "encounter_grace_cells", "mixed_group_chance", "litter_chance"]:
		_previous[key] = config.get(key)
	config.encounter_chance_per_cell = 0.0
	config.mixed_group_chance = 0.0
	config.litter_chance = 0.0
	_calls = []
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.inventory.tamed_creatures[0].vida = Stat.new(999)
	Economy.ensure_state(_player).coins = 30


func after_test() -> void:
	for key: String in _previous:
		BalanceConfig.current().set(key, _previous[key])
	OverworldUi.cancel_dialogs(get_tree())
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	GameState.notebook_cursors.clear()
	GameState.notebook_tab = 0


func _region() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(key: String, scene: String) -> void: _calls.append([key, scene])
	add_child(region)
	return region


func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _dialogs() -> Array:
	return get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP) \
			.filter(func(n: Node) -> bool: return not n.is_queued_for_deletion() and n is ChoiceDialog and n.is_open())


func _dialog() -> ChoiceDialog:
	return null if _dialogs().is_empty() else _dialogs().back()


func _text() -> String:
	return "" if _dialog() == null else _dialog().text()


func _options() -> Array:
	return _dialog().buttons().map(func(b: Button) -> String: return b.text)


func _press(index: int = 0) -> void:
	_dialog().buttons()[index].pressed.emit()
	await _frames()


func _villager(region: Node2D, id: StringName) -> Node2D:
	for child in region.get_children():
		if child is StaticBody2D and child.get("place_id") == id:
			return child
	return null


func _talk(region: Node2D, id: StringName) -> void:
	region._on_villager_open_requested(id)
	await _frames()


func _walk_to(region: Node2D, cell: Vector2i) -> void:
	region.player.position = IsoGrid.to_world(cell.x, cell.y)
	region._process(0.016)
	await _frames()


func test_villagers_show_the_marks_and_update_by_signal() -> void:
	var region := _region()
	assert_int(_villager(region, &"fisher").quest_mark()).is_equal(Quests.Interaction.OFFER)
	assert_int(_villager(region, &"bridge").quest_mark()).is_equal(Quests.Interaction.NONE)
	Quests.accept(WATER)
	assert_int(_villager(region, &"fisher").quest_mark()).is_equal(Quests.Interaction.NONE)
	_player.inventory.add_item(ContentDB.item(&"agua_de_coco"), 3)
	GameEvents.inventory_changed.emit()
	assert_int(_villager(region, &"fisher").quest_mark()).is_equal(Quests.Interaction.READY)


func test_offer_decline_accept_remind_and_the_usual_lines_without_a_quest() -> void:
	var region := _region()
	await _talk(region, &"bridge")
	assert_array(_options()).is_equal(["OK"])
	await _press()
	await _talk(region, &"fisher")
	assert_str(_text()).contains("Pescador").contains("rasgando minha rede").contains("Recompensa: 250 moedas")
	assert_array(_options()).is_equal(["Aceitar", "Agora não"])
	assert_bool(region._can_open_return_point()).is_false()
	await _press(1)
	assert_int(Quests.state_of(NET)).is_equal(QuestState.State.AVAILABLE)
	await _talk(region, &"fisher")
	assert_str(_text()).contains("águas de coco").contains("Prazo depois de aceitar: 7 dias").contains("pago 60 moedas")
	await _press(0)
	assert_int(Quests.state_of(WATER)).is_equal(QuestState.State.ACTIVE)
	await _talk(region, &"fisher")
	assert_str(_text()).contains("virou areia").contains("0 de 3")
	await _press()
	assert_bool(region._can_open_return_point()).is_true()


func test_delivery_asks_first_and_pays() -> void:
	var region := _region()
	Quests.accept(WATER)
	_player.inventory.add_item(ContentDB.item(&"agua_de_coco"), 3)
	await _talk(region, &"fisher")
	assert_str(_text()).is_equal("Pescador: entregar 3 x Água de coco?")
	await _press(1)
	assert_int(Quests.state_of(WATER)).is_equal(QuestState.State.ACTIVE)
	await _talk(region, &"fisher")
	await _press(0)
	assert_str(_text()).contains("Geladinha").contains("Missão concluída: Sede de pescador").contains("240 moedas")
	await _press()
	assert_int(Economy.coins()).is_equal(270)
	assert_int(_player.inventory.count_of(ContentDB.item(&"agua_de_coco"))).is_equal(0)


func test_stall_offers_the_quest_and_keeps_the_shop() -> void:
	var region := _region()
	await _talk(region, &"stall")
	assert_array(_options()).is_equal(["Aceitar", "Agora não", "Ver a barraca"])
	await _press(2)
	assert_bool(region.shop_ui.is_open()).is_true()


func test_errand_targets_answer_with_their_own_line() -> void:
	var region := _region()
	Quests.accept(ERRAND)
	await _talk(region, &"boy")
	assert_str(_text()).contains("cem ondas").contains("1 de 3")
	await _press()
	## Depois do recado, o menino volta a ter a oferta dele.
	await _talk(region, &"boy")
	assert_array(_options()).is_equal(["Aceitar", "Agora não"])


func _answer_quiz(region: Node2D, hits: int) -> void:
	Quests.accept(QUIZ)
	await _talk(region, &"resident")
	assert_str(_text()).contains("acertar 2 de 3").contains("80 moedas")
	assert_array(_options()).is_equal(["Começar", "Agora não"])
	await _press(0)
	var quiz: QuizUi = region._quest_flow.quiz_ui
	assert_object(quiz).is_not_null()
	assert_bool(region._can_open_return_point()).is_false()
	for i in 3:
		var right := quiz.right_index()
		quiz.answer(right if i < hits else (right + 1) % 3)
		quiz.continue_to_next()
	await _frames(5)


func test_quiz_passed_completes() -> void:
	var region := _region()
	await _answer_quiz(region, 2)
	assert_str(_text()).contains("Calou a praça").contains("Missão concluída")
	await _press()
	assert_int(Economy.coins()).is_equal(260)
	assert_object(Quests.next_notice()).is_null()


func test_quiz_failed_charges_and_leaves_a_debt() -> void:
	var region := _region()
	await _answer_quiz(region, 1)
	assert_str(_text()).contains("Missão falhada: Prova da praça").contains("Paguei 80 moedas de indenização.")
	await _press()
	assert_int(Economy.coins()).is_equal(-50)
	assert_object(Quests.next_notice()).is_null()


func test_place_is_found_by_walking_near_it() -> void:
	var region := _region()
	Quests.accept(ROCK)
	await _walk_to(region, ContentDB.quest(ROCK).cell)
	assert_int(_villager(region, &"boy").quest_mark()).is_equal(Quests.Interaction.READY)


func test_escort_companion_follows_and_arrives() -> void:
	var region := _region()
	assert_object(region.companion).is_null()
	region.player.position = _villager(region, &"resident").position + Vector2(40, 20)
	Quests.accept(WALK)
	assert_object(region.companion).is_not_null()
	var from: Vector2 = region.companion.position
	region.player.position += Vector2(200, 0)
	for i in 20:
		region.companion._process(0.1)
	assert_float(region.companion.position.distance_to(from)).is_greater(50.0)
	assert_float(region.companion.position.distance_to(region.player.position)).is_less_equal(34.5)
	await _walk_to(region, ContentDB.quest(WALK).cell)
	assert_object(region.companion).is_null()
	assert_str(_text()).contains("Missão concluída: Passeio da Vó Nina")
	await _press()
	assert_object(Quests.next_notice()).is_null()
	assert_int(Economy.coins()).is_equal(310)


func test_returning_with_an_escort_warns_and_failing_travels_once() -> void:
	var region := _region()
	Quests.accept(WALK)
	region._on_return_point_open_requested()
	await _frames()
	assert_str(_text()).contains("Vó Nina ainda não chegou").contains("100 moedas")
	assert_array(_options()).is_equal(["Não", "Sim"])
	await _press(0)
	assert_int(Quests.state_of(WALK)).is_equal(QuestState.State.ACTIVE)
	assert_array(_calls).is_empty()
	region._on_return_point_open_requested()
	await _frames()
	await _press(1)
	assert_int(Quests.state_of(WALK)).is_equal(QuestState.State.FAILED)
	assert_int(_calls.size()).is_equal(1)
	assert_int(Economy.coins()).is_equal(-70)
	assert_object(Quests.next_notice()).is_not_null()


func test_fainting_fails_the_escort_and_the_hub_tells() -> void:
	var region := _region()
	Quests.accept(WALK)
	region._faint()
	assert_int(Quests.state_of(WALK)).is_equal(QuestState.State.FAILED)
	await _frames()
	assert_array(_dialogs()).is_empty()
	remove_child(region)
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	var seen := ""
	for i in 40:
		await _frames()
		if _dialog() == null:
			continue
		seen = _text()
		if seen.contains("Passeio"):
			break
		await _press()
	assert_str(seen).contains("Missão falhada: Passeio da Vó Nina").contains("voltou sozinha")
	await _press()
	assert_object(Quests.next_notice()).is_null()
	assert_int(Economy.coins()).is_equal(-70)


func test_expiry_in_the_region_shows_a_notice_when_the_map_is_free() -> void:
	var region := _region()
	Quests.accept(NET)
	_player.calendar.day = ContentDB.region(MAP).last_open_day + 1
	GameEvents.region_closed.emit(MAP)
	region._process(0.016)
	await _frames()
	assert_str(_text()).is_equal("A missão \"Rede em paz\" expirou.")
	await _press()
	assert_object(Quests.next_notice()).is_null()
	assert_int(_villager(region, &"boy").quest_mark()).is_equal(Quests.Interaction.NONE)


func test_wild_victory_counts_the_defeated_and_nest_counts() -> void:
	var config := BalanceConfig.current()
	config.encounter_chance_per_cell = 1.0
	config.encounter_grace_cells = 0
	var region := _region()
	Quests.accept(NET)
	Quests.accept(NEST)
	for cell in region.map.cells_of(MapData.BUSH):
		if region.map.tile_at(cell + Vector2i.RIGHT) == MapData.BUSH:
			for at: Vector2i in [cell, cell + Vector2i.RIGHT]:
				if not region.in_combat:
					region.player.position = IsoGrid.to_world(at.x, at.y)
					region._process(0.016)
			break
	assert_bool(region.in_combat).is_true()
	var combat: CanvasLayer = region.get_node("Combat")
	var enemies: Array = combat.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatScript.TEAM_ENEMY)
	for unit: CombatUnit in enemies:
		unit.creature.vida.current_value = 0
	combat.outcome = CombatScript.Outcome.VITORIA
	region._on_combat_finished(true, combat, null)
	assert_int(Quests.progress_of(ContentDB.quest(NET))).is_equal(mini(enemies.size(), 3))
	OverworldUi.cancel_dialogs(get_tree())
	await _frames()
	region._on_nest_open_requested(region.get_children().filter(
			func(n: Node) -> bool: return n.get("place_id") == &"litoral_ninho_1")[0])
	assert_int(Quests.progress_of(ContentDB.quest(NEST))).is_equal(1)


# --- Caderno e Calendário ---

func _notebook(tab: int) -> NotebookScript:
	GameState.player = _player
	var notebook: NotebookScript = auto_free(NotebookScript.new())
	add_child(notebook)
	notebook.open_on(tab)
	return notebook


func test_quests_tab_is_empty_until_an_offer_is_heard() -> void:
	var notebook := _notebook(5)
	var page = notebook.quests_page()
	assert_bool(page.visible).is_true()
	assert_str(page.empty_text()).contains("Nenhuma missão anotada")
	assert_object(page.first_focus()).is_null()


func test_quests_tab_lists_by_state_with_details() -> void:
	GameState.player = _player
	Quests.accept(WATER)
	Quests.mark_heard(NEST)
	Quests.accept(ROCK)
	Quests.report_cell(MAP, ContentDB.quest(ROCK).cell)
	Quests.complete(ROCK)
	Quests.accept(QUIZ)
	Quests.answer_quiz(QUIZ, 0)
	var notebook := _notebook(5)
	var page = notebook.quests_page()
	assert_array(page.section_texts()).is_equal(["Ativas", "Disponíveis", "Concluídas", "Falhadas"])
	assert_array(page.rows().map(func(b: Button) -> String: return b.text)) \
			.is_equal(["Sede de pescador", "O ovo do mato", "A pedra sozinha", "Prova da praça"])
	assert_str(page.detail_text()).contains("Quem pediu: Pescador · Ativa").contains("Comprar 3 águas de coco") \
			.contains("0 de 3").contains("Recompensa: 240 moedas").contains("faltam 8 dias")
	page.rows()[3].pressed.emit()
	assert_str(page.detail_text()).contains("Falhada").not_contains("Prazo:")


func _action(node: Node, action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	node.get_viewport().push_input(press)


func test_quests_tab_walks_with_direction_and_back_leaves_the_detail() -> void:
	GameState.player = _player
	Quests.accept(WATER)
	Quests.accept(ROCK)
	var notebook := _notebook(5)
	var page = notebook.quests_page()
	page.first_focus().grab_focus()
	var first: Control = get_viewport().gui_get_focus_owner()
	_action(notebook, &"ui_down")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(page.rows()[1])
	_action(notebook, &"ui_down")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(first)
	_action(notebook, &"ui_right")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(page.detail_scroll())
	_action(notebook, &"ui_cancel")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(first)
	assert_bool(notebook.is_open()).is_true()


func test_calendar_marks_a_quest_from_seven_days_before() -> void:
	GameState.player = _player
	Quests.accept(WATER)
	var notebook := _notebook(0)
	var page = notebook.calendar_page()
	assert_array(page.right_rows().filter(func(t: String) -> bool: return t.contains("Sede"))).is_empty()
	_player.calendar.day = 2
	page.refresh(_player)
	assert_array(page.right_rows()).contains(["◆ Sede de pescador: 7 dias"])
	_player.calendar.day = 8
	page.refresh(_player)
	assert_array(page.right_rows()).contains(["◆ Sede de pescador: hoje"])
	assert_str(_calendar_marks(page)).contains("◆")


func _calendar_marks(node: Node) -> String:
	var text := ""
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Label:
			text += child.text + "\n"
		text += _calendar_marks(child)
	return text


func test_a_school_npc_with_a_quest_keeps_the_conversation() -> void:
	var quest := ContentDB.quest(ERRAND)
	var giver := quest.giver_id
	var targets := quest.talk_targets
	quest.giver_id = &"teo_malaquias"
	GameState.player = _player
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	var teo: Node = hub.get_children().filter(func(n: Node) -> bool: return n is ActorScript and n.place_id == &"teo_malaquias")[0]
	assert_int(teo.quest_mark()).is_equal(Quests.Interaction.OFFER)
	assert_bool(teo.has_bubble()).is_true()
	var flow: Node = hub._talk_flow
	flow.talk(&"teo_malaquias")
	await _frames()
	assert_str(_text()).contains("coco fresco")
	await _press(1)
	await _frames(5)
	quest.giver_id = giver
	quest.talk_targets = targets
	assert_bool(flow.is_busy()).is_true()
