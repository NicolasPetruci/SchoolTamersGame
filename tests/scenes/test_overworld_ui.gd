extends GdUnitTestSuite
## OverworldUi (Story 4.3, revisão): o banner da semana que vira durante a
## viagem (guardado em GameState.pending_week_banner e mostrado no hub depois
## da chegada), as guardas do diálogo e da bolsa, e os helpers comuns do hub e
## da região (abrir diálogo, cancelar diálogos).

const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const ChoiceDialogScript := preload("res://scenes/common/choice_dialog.gd")
const TravelTransitionScript := preload("res://scenes/common/travel_transition.gd")

var _previous_player: PlayerData
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	GameState.player = PlayerData.new()
	GameState.pending_week_banner = 0


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.pending_week_banner = 0


func _ui() -> OverworldUi:
	var ui: OverworldUi = auto_free(OverworldUiScript.new())
	add_child(ui)
	return ui


func test_week_started_shows_the_banner_normally() -> void:
	var ui := _ui()
	GameEvents.week_started.emit(3)
	assert_bool(ui.has_banner()).is_true()
	assert_str(ui.banner_subtitle()).is_equal("Semana 3")
	assert_int(GameState.pending_week_banner).is_equal(0)


func test_week_started_while_leaving_the_scene_is_kept_for_the_next_one() -> void:
	var ui := _ui()
	ui.defer_banners = true
	GameEvents.week_started.emit(2)
	assert_bool(ui.has_banner()).is_false()
	assert_int(GameState.pending_week_banner).is_equal(2)


func test_pending_banner_is_shown_when_the_next_scene_starts_and_cleared() -> void:
	GameState.pending_week_banner = 2
	var ui := _ui()
	assert_bool(ui.has_banner()).is_true()
	assert_str(ui.banner_subtitle()).is_equal("Semana 2")
	assert_int(GameState.pending_week_banner).is_equal(0)


func test_pending_banner_waits_for_the_arrival_transition_to_leave() -> void:
	var transition: TravelTransition = auto_free(TravelTransitionScript.new())
	get_tree().root.add_child(transition)
	transition.start("TRAVEL.ARRIVING", func() -> void: pass, 50.0)
	GameState.pending_week_banner = 2
	var ui := _ui()
	assert_bool(ui.has_banner()).is_false()
	assert_int(GameState.pending_week_banner).is_equal(0)
	await await_millis(400)
	assert_bool(ui.has_banner()).is_true()
	assert_str(ui.banner_subtitle()).is_equal("Semana 2")


func test_dialog_open_sees_a_choice_dialog() -> void:
	assert_bool(OverworldUiScript.dialog_open(get_tree())).is_false()
	var dialog := OverworldUiScript.open_choice(self, "Texto", ["OK"])
	assert_bool(dialog.is_open()).is_true()
	assert_bool(OverworldUiScript.dialog_open(get_tree())).is_true()
	dialog.cancel()


func test_open_choice_connects_the_callback() -> void:
	var picked: Array[int] = []
	var dialog := OverworldUiScript.open_choice(self, "Texto", ["Sim", "Não"], func(index: int) -> void: picked.append(index))
	dialog.buttons()[1].pressed.emit()
	assert_array(picked).is_equal([1])


func test_cancel_dialogs_closes_every_open_dialog_as_cancelled() -> void:
	var picked: Array[int] = []
	OverworldUiScript.open_choice(self, "A", ["OK"], func(index: int) -> void: picked.append(index))
	OverworldUiScript.cancel_dialogs(get_tree())
	assert_array(picked).is_equal([-1])
	assert_bool(OverworldUiScript.dialog_open(get_tree())).is_false()


func test_bag_toggle_is_allowed_with_the_map_free() -> void:
	assert_bool(OverworldUiScript.bag_toggle_allowed(get_tree())).is_true()


func test_bag_toggle_is_blocked_by_a_dialog() -> void:
	var dialog := OverworldUiScript.open_choice(self, "A", ["OK"])
	assert_bool(OverworldUiScript.bag_toggle_allowed(get_tree())).is_false()
	dialog.cancel()


func test_bag_toggle_is_blocked_by_a_travel_transition() -> void:
	var marker: Node = auto_free(Node.new())
	add_child(marker)
	marker.add_to_group(TravelTransitionScript.GROUP)
	assert_bool(OverworldUiScript.bag_toggle_allowed(get_tree())).is_false()


func test_bag_toggle_is_blocked_by_any_screen_that_blocks_the_avatar() -> void:
	var marker: Node = auto_free(Node.new())
	add_child(marker)
	marker.add_to_group(&"blocks_player_movement")
	assert_bool(OverworldUiScript.bag_toggle_allowed(get_tree())).is_false()
