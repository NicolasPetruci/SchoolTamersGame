extends GdUnitTestSuite
## Story 9.7: o contexto que se ouve (período, combate, Provação, PvP), o
## crossfade de potência igual, a retomada da faixa do período, trocas rápidas e
## o silêncio sem arquivo. O tempo anda pelo advance().

const Catalog := preload("res://common/sound_catalog.gd")
const Director := preload("res://common/music_director.gd")
const CombatScene := preload("res://scenes/combat/combat.tscn")
const MANHA := CalendarState.Period.MANHA
const TARDE := CalendarState.Period.TARDE
const NOITE := CalendarState.Period.NOITE


func before_test() -> void:
	MusicDirector.set_process(false)
	MusicDirector.reset()


func after_test() -> void:
	MusicDirector.reset()
	MusicDirector.base_dir = Catalog.BASE_DIR
	MusicDirector.set_process(true)


func _owner() -> Node:
	var node: Node = auto_free(Node.new())
	add_child(node)
	return node


func _audible() -> Array:
	var out: Array = []
	for context: StringName in Catalog.MUSIC:
		var player := MusicDirector.player_of(context)
		if player != null and player.playing and not player.stream_paused and MusicDirector.gain_of(context) > 0.0:
			out.append(context)
	return out


func _settle() -> void:
	MusicDirector.advance(Director.FADE_SECONDS * 2.0)


func test_period_signal_picks_the_track_on_the_music_bus_looping() -> void:
	GameEvents.period_changed.emit(1, TARDE)
	_settle()
	assert_str(String(MusicDirector.current_context())).is_equal("tarde")
	assert_array(_audible()).contains_exactly([&"tarde"])
	var player := MusicDirector.player_of(&"tarde")
	assert_str(String(player.bus)).is_equal("Music")
	assert_bool((player.stream as AudioStreamOggVorbis).loop).is_true()
	assert_float(player.volume_db).is_equal_approx(0.0, 0.01)


func test_crossfade_keeps_equal_power() -> void:
	MusicDirector.set_period(MANHA)
	_settle()
	MusicDirector.set_period(NOITE)
	for i in 4:
		MusicDirector.advance(Director.FADE_SECONDS / 5.0)
		var a := db_to_linear(MusicDirector.player_of(&"manha").volume_db)
		var b := db_to_linear(MusicDirector.player_of(&"noite").volume_db)
		assert_float(a * a + b * b).is_equal_approx(1.0, 0.001)


func test_priority_pvp_over_trial_over_combat_over_period() -> void:
	MusicDirector.set_period(MANHA)
	var fight := _owner()
	var trial := _owner()
	var duel := _owner()
	MusicDirector.hold(&"pvp", duel)
	MusicDirector.hold(&"combate", fight)
	MusicDirector.hold(&"provacao", trial)
	assert_str(String(MusicDirector.current_context())).is_equal("pvp")
	MusicDirector.release(duel)
	assert_str(String(MusicDirector.current_context())).is_equal("provacao")
	MusicDirector.release(trial)
	assert_str(String(MusicDirector.current_context())).is_equal("combate")
	## O período muda por baixo da luta sem tirar a música dela.
	MusicDirector.set_period(TARDE)
	assert_str(String(MusicDirector.current_context())).is_equal("combate")
	MusicDirector.release(fight)
	assert_str(String(MusicDirector.current_context())).is_equal("tarde")


func test_after_the_fight_the_period_track_resumes_and_the_fight_one_stops() -> void:
	MusicDirector.set_period(MANHA)
	_settle()
	var morning := MusicDirector.player_of(&"manha")
	var fight := _owner()
	MusicDirector.hold(&"combate", fight)
	_settle()
	assert_bool(morning.stream_paused).is_true()
	assert_array(_audible()).contains_exactly([&"combate"])
	## O dono saindo da árvore solta o contexto sozinho.
	remove_child(fight)
	assert_str(String(MusicDirector.current_context())).is_equal("manha")
	_settle()
	assert_object(MusicDirector.player_of(&"manha")).is_same(morning)
	assert_bool(morning.stream_paused).is_false()
	assert_bool(MusicDirector.player_of(&"combate").playing).is_false()


func test_same_context_never_restarts() -> void:
	MusicDirector.set_period(MANHA)
	_settle()
	var changes: Array = []
	var listen := func(context: StringName) -> void: changes.append(context)
	MusicDirector.context_changed.connect(listen)
	var player := MusicDirector.player_of(&"manha")
	MusicDirector.set_period(MANHA)
	MusicDirector.play_menu()
	MusicDirector.context_changed.disconnect(listen)
	assert_array(changes).is_empty()
	assert_object(MusicDirector.player_of(&"manha")).is_same(player)


func test_fast_changes_leave_only_the_last_one() -> void:
	var fight := _owner()
	MusicDirector.set_period(MANHA)
	_settle()
	for period: int in [TARDE, NOITE, MANHA, TARDE]:
		MusicDirector.set_period(period)
		MusicDirector.advance(0.1)
	MusicDirector.hold(&"combate", fight)
	MusicDirector.advance(0.1)
	MusicDirector.release(fight)
	MusicDirector.hold(&"combate", fight)
	MusicDirector.release(fight)
	_settle()
	assert_array(_audible()).contains_exactly([&"tarde"])
	assert_int(MusicDirector.get_child_count()).is_less_equal(Catalog.MUSIC.size())


func test_missing_file_is_silence() -> void:
	MusicDirector.base_dir = "res://assets/nao_existe"
	MusicDirector.set_period(NOITE)
	MusicDirector.hold(&"combate", _owner())
	_settle()
	assert_array(_audible()).is_empty()
	assert_int(MusicDirector.get_child_count()).is_equal(0)


func _combat(mode: String, place: StringName) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = mode
	combat.arena_place = place
	return combat


func test_combat_scene_asks_for_its_own_music() -> void:
	assert_str(String(_combat("local", &"campo").music_context())).is_equal("combate")
	assert_str(String(_combat("local", &"escola").music_context())).is_equal("combate")
	assert_str(String(_combat("local", &"provacao").music_context())).is_equal("provacao")
	assert_str(String(_combat("host", &"campo").music_context())).is_equal("pvp")
	assert_str(String(_combat("client", &"campo").music_context())).is_equal("pvp")


func test_a_real_fight_holds_the_music_until_it_leaves() -> void:
	MusicDirector.set_period(NOITE)
	var previous := GameState.player
	GameState.player = null
	var combat := _combat("local", &"campo")
	combat.forced_seed = 7
	add_child(combat)
	var players: Array[CreatureData] = [CreatureFactory.from_species(&"slime")]
	var enemies: Array[CreatureData] = [CreatureFactory.from_species(&"slime")]
	combat.start_combat(players, enemies)
	assert_str(String(MusicDirector.current_context())).is_equal("combate")
	remove_child(combat)
	assert_str(String(MusicDirector.current_context())).is_equal("noite")
	GameState.player = previous
