extends GdUnitTestSuite
## SaveSerializer (Story 4.1): PlayerData ↔ Dictionary para o save em JSON.
## Só ids e números da instância; conteúdo vem do ContentDB no load.

const A := CombatAttributes.AttributeType


## Um jogo no meio: aluno, time de 2, estábulo, bolsa nas 3 abas, dia 4 e
## ovos na chocadeira.
func _player() -> PlayerData:
	var p := PlayerData.new()
	p.player_name = "Lia"
	p.student = StudentFactory.create("Lia", 2, &"fada", [], [], &"defensor", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	StudentProgression.ensure_resources(p.student)
	p.student.vida.current_value = 3
	p.student.pending_attribute_points = 2
	var lobo := CreatureFactory.from_species(&"lobo_negro_do_mar", 9)
	lobo.creature_name = "Breu"
	lobo.add_xp(37)
	lobo.vida.current_value = 4
	lobo.apply_attribute_point(A.SENTIDOS)
	var serpente := CreatureFactory.from_species(&"serpente_basilisco")
	serpente.creature_name = "Maré"
	p.inventory.tamed_creatures.append(lobo)
	p.inventory.tamed_creatures.append(serpente)
	var tartaruga := CreatureFactory.from_species(&"tartaruga_de_cristal", 3)
	tartaruga.creature_name = "Pedra"
	p.inventory.stable_creatures.append(tartaruga)
	p.inventory.add_item(ContentDB.item(&"pocao_pequena"), 3)
	p.inventory.add_item(ContentDB.item(&"tocha"))
	p.inventory.add_item(ContentDB.item(&"entalhe_de_bestas"), 2)
	p.calendar.day = 4
	var egg := EggState.new()
	egg.species_id = &"lobo_negro_do_mar"
	egg.days_left = 2
	egg.incubator_type = 1
	egg.adornment_id = &"entalhe_de_bestas"
	p.hatchery.eggs.append(egg)
	p.hatchery.rented_incubators.append(1)
	return p


## Ida e volta pelo texto JSON, como no disco (números voltam float).
func _through_json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


func test_round_trip_is_stable() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_dict(SaveSerializer.player_to_dict(back)).is_equal(d)


func test_round_trip_keeps_creatures_order_and_combat_numbers() -> void:
	var original := _player()
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.inventory.tamed_creatures.size()).is_equal(2)
	assert_int(back.inventory.stable_creatures.size()).is_equal(1)
	var a: CreatureData = original.inventory.tamed_creatures[0]
	var b: CreatureData = back.inventory.tamed_creatures[0]
	assert_str(b.creature_name).is_equal("Breu")
	assert_str(String(b.species_id)).is_equal("lobo_negro_do_mar")
	assert_int(b.level).is_equal(a.level)
	assert_int(b.current_xp).is_equal(a.current_xp)
	assert_str(b.species).is_equal(a.species)
	assert_array(b.types).is_equal(a.types)
	assert_int(b.attacks.size()).is_equal(a.attacks.size())
	assert_int(b.evolution_stage_index).is_equal(a.evolution_stage_index)
	for attr in A.values():
		assert_int(b.attributes.get_value(attr)).is_equal(a.attributes.get_value(attr))
	assert_int(b.vida.current_value).is_equal(4)
	assert_int(b.vida.max_value).is_equal(a.vida.max_value)
	assert_int(b.vigor.max_value).is_equal(a.vigor.max_value)
	assert_str(back.inventory.tamed_creatures[1].creature_name).is_equal("Maré")
	assert_str(back.inventory.stable_creatures[0].creature_name).is_equal("Pedra")


func test_round_trip_keeps_student_bag_calendar_and_eggs() -> void:
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(_player())))
	assert_str(back.player_name).is_equal("Lia")
	assert_str(back.student.student_name).is_equal("Lia")
	assert_str(String(back.student.race_id)).is_equal("fada")
	assert_str(String(back.student.student_class_id)).is_equal("defensor")
	assert_int(back.student.ambition).is_equal(StudentData.Ambition.MILITAR)
	assert_array(back.student.known_skills).is_equal([&"defesa_rapida"])
	assert_int(back.student.vida.current_value).is_equal(3)
	assert_int(back.student.pending_attribute_points).is_equal(2)
	assert_object(back.inventory.healing_items[0].item).is_same(ContentDB.item(&"pocao_pequena"))
	assert_int(back.inventory.healing_items[0].quantity).is_equal(3)
	assert_object(back.inventory.key_items[0].item).is_same(ContentDB.item(&"tocha"))
	assert_object(back.inventory.general_items[0].item).is_same(ContentDB.item(&"entalhe_de_bestas"))
	assert_int(back.inventory.general_items[0].quantity).is_equal(2)
	assert_int(back.calendar.day).is_equal(4)
	var egg: EggState = back.hatchery.eggs[0]
	assert_str(String(egg.species_id)).is_equal("lobo_negro_do_mar")
	assert_int(egg.days_left).is_equal(2)
	assert_int(egg.incubator_type).is_equal(1)
	assert_str(String(egg.adornment_id)).is_equal("entalhe_de_bestas")
	assert_array(back.hatchery.rented_incubators).is_equal([1])


func test_json_has_only_ids_no_resources() -> void:
	var text := JSON.stringify(SaveSerializer.player_to_dict(_player()))
	assert_str(text).not_contains("res://")
	assert_str(text).not_contains("uid://")
	assert_str(text).not_contains("Resource")
	assert_str(text).contains("\"species_id\":\"lobo_negro_do_mar\"")
	assert_str(text).contains("\"id\":\"pocao_pequena\"")


func test_unknown_ids_are_dropped_not_fatal() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["inventory"]["tamed_creatures"][1]["species_id"] = "especie_sumida"
	d["inventory"]["healing_items"][0]["id"] = "item_sumido"
	d["student"]["known_skills"].append("skill_sumida")
	d["student"]["active_skills"].append("skill_sumida")
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.inventory.tamed_creatures.size()).is_equal(1)
	assert_str(back.inventory.tamed_creatures[0].creature_name).is_equal("Breu")
	assert_array(back.inventory.healing_items).is_empty()
	assert_array(back.student.known_skills).is_equal([&"defesa_rapida"])
	assert_array(back.student.active_skills).is_equal([&"defesa_rapida"])


func test_missing_keys_fall_back_to_defaults() -> void:
	## Save antigo: sem aluno, sem estábulo, sem calendário nem chocadeira,
	## criatura com XP abaixo do piso do nível.
	var lobo := SaveSerializer.creature_to_dict(CreatureFactory.from_species(&"lobo_negro_do_mar", 5))
	lobo.erase("birth_adornment_id")
	lobo["current_xp"] = 0
	var d := {"player_name": "Velho", "inventory": {"tamed_creatures": [lobo]}}
	var back := SaveSerializer.player_from_dict(d)
	assert_object(back.student).is_null()
	assert_array(back.inventory.stable_creatures).is_empty()
	assert_array(back.inventory.healing_items).is_empty()
	assert_int(back.calendar.day).is_equal(1)
	assert_array(back.hatchery.eggs).is_empty()
	assert_int(back.inventory.tamed_creatures[0].level).is_equal(5)
	assert_int(back.inventory.tamed_creatures[0].current_xp).is_equal(XpCurve.total_for_level(5))


func test_student_without_resources_gets_the_class_ones() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["student"].erase("vida")
	d["student"].erase("vigor")
	d["student"].erase("energia")
	var back := SaveSerializer.player_from_dict(d)
	assert_int(back.student.vida.max_value).is_greater(0)
	assert_int(back.student.vigor.max_value).is_greater(0)


func test_skill_adornment_is_reapplied_from_birth_adornment_id() -> void:
	var c := CreatureFactory.from_species(&"dragao_do_fim_filhote")
	c.creature_name = "Fagulha"
	c.birth_adornment_id = &"amuleto_draconico"
	c.special_ability = ContentDB.adornment(&"amuleto_draconico").ability.duplicate(true)
	var back := SaveSerializer.creature_from_dict(_through_json(SaveSerializer.creature_to_dict(c)))
	assert_str(String(back.birth_adornment_id)).is_equal("amuleto_draconico")
	assert_str(back.special_ability.ability_name).is_equal("Sopro Quente")


func test_attribute_adornment_is_not_applied_twice() -> void:
	var c := CreatureFactory.from_species(&"lobo_negro_do_mar")
	c.birth_adornment_id = &"entalhe_de_bestas"
	c.attributes.add_value(A.COMBATE, 1)
	var combate := c.attributes.combate
	var back := SaveSerializer.creature_from_dict(_through_json(SaveSerializer.creature_to_dict(c)))
	assert_int(back.attributes.combate).is_equal(combate)


func test_hatch_records_the_birth_adornment() -> void:
	var state := HatcheryState.new()
	var inv := InventoryData.new()
	inv.tamed_creatures.append(CreatureFactory.from_species(&"serpente_basilisco"))
	var egg := EggState.new()
	egg.species_id = &"dragao_do_fim_filhote"
	egg.days_left = 0
	egg.incubator_type = 0
	egg.adornment_id = &"amuleto_draconico"
	state.eggs.append(egg)
	var born := Hatchery.hatch(state, egg, "Fagulha", inv)
	assert_object(born).is_not_null()
	assert_str(String(born.birth_adornment_id)).is_equal("amuleto_draconico")


func test_actives_survive_and_the_lock_is_not_saved() -> void:
	var s := StudentData.new()
	for id in [&"defesa_rapida", &"ataque_rapido", &"cura_rapida"]:
		s.learn_skill(id)
	var ids: Array[StringName] = [&"cura_rapida"]
	s.set_active_skills(ids)
	s.lock_repertoire(self)
	var back := SaveSerializer.student_from_dict(_through_json(SaveSerializer.student_to_dict(s)))
	assert_array(back.active_skill_ids()).is_equal([&"cura_rapida"])
	assert_bool(back.active_skills_locked).is_false()


# --- Revisão da 4.1 ---

func _log_text() -> String:
	return FileAccess.get_file_as_string(Log._file.get_path_absolute())


func test_wrong_value_types_fall_back_instead_of_crashing() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["player_name"] = null
	d["calendar"]["day"] = {}
	var lobo: Dictionary = d["inventory"]["tamed_creatures"][0]
	lobo["level"] = null
	lobo["current_xp"] = {}
	lobo["creature_name"] = null
	lobo["attributes"]["combate"] = []
	lobo["vida"] = {"max": null, "current": "x"}
	d["inventory"]["healing_items"][0]["quantity"] = null
	d["student"]["level"] = null
	d["hatchery"]["eggs"][0]["days_left"] = null
	var back := SaveSerializer.player_from_dict(d)
	assert_str(back.player_name).is_equal("")
	assert_int(back.calendar.day).is_equal(1)
	var c: CreatureData = back.inventory.tamed_creatures[0]
	assert_str(c.creature_name).is_equal("")
	assert_int(c.level).is_greater_equal(1)
	assert_int(back.inventory.healing_items[0].quantity).is_equal(1)
	assert_int(back.student.level).is_equal(1)
	assert_int(back.hatchery.eggs[0].days_left).is_equal(0)


func test_load_keeps_the_bag_and_hatchery_rules() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	var inv: Dictionary = d["inventory"]
	inv["healing_items"].append({"id": "pocao_pequena", "quantity": 0})
	inv["healing_items"].append({"id": "pocao_pequena", "quantity": -4})
	## Tocha salva na aba errada volta para a dos itens chave.
	inv["key_items"] = []
	inv["general_items"].append({"id": "tocha", "quantity": 1})
	## Time com 4: a quarta vai para o estábulo.
	var extra := SaveSerializer.creature_to_dict(CreatureFactory.from_species(&"slime"))
	extra["creature_name"] = "Quarta"
	inv["tamed_creatures"].append(inv["tamed_creatures"][0].duplicate(true))
	inv["tamed_creatures"].append(extra)
	inv["tamed_creatures"][0]["level"] = 99
	d["student"]["pending_attribute_points"] = -5
	d["hatchery"]["eggs"][0]["days_left"] = -3
	d["hatchery"]["eggs"][0]["incubator_type"] = 77
	d["hatchery"]["rented_incubators"] = [1, 1, 77]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.inventory.healing_items.size()).is_equal(1)
	assert_int(back.inventory.healing_items[0].quantity).is_equal(3)
	assert_object(back.inventory.key_items[0].item).is_same(ContentDB.item(&"tocha"))
	assert_int(back.inventory.general_items.size()).is_equal(1)
	assert_int(back.inventory.tamed_creatures.size()).is_equal(InventoryData.MAX_TAMED_CREATURES)
	assert_str(back.inventory.stable_creatures.back().creature_name).is_equal("Quarta")
	assert_int(back.inventory.tamed_creatures[0].level).is_equal(CreatureData.MAX_LEVEL)
	assert_int(back.student.pending_attribute_points).is_equal(0)
	assert_int(back.hatchery.eggs[0].days_left).is_equal(0)
	assert_int(back.hatchery.eggs[0].incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_array(back.hatchery.rented_incubators).is_equal([1])


func test_unknown_class_and_egg_ids_are_warned() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["student"]["student_class_id"] = "classe_sumida"
	d["hatchery"]["eggs"][0]["species_id"] = "ovo_sumido"
	d["hatchery"]["eggs"][0]["adornment_id"] = "adorno_sumido"
	var back := SaveSerializer.player_from_dict(_through_json(d))
	var text := _log_text()
	assert_str(text).contains("[WARN][save] Classe 'classe_sumida'")
	assert_str(text).contains("[WARN][save] Ovo de espécie 'ovo_sumido'")
	assert_str(text).contains("[WARN][save] Adorno 'adorno_sumido' do ovo")
	## O ovo fica (o Hatchery recusa chocar com motivo).
	assert_int(back.hatchery.eggs.size()).is_equal(1)


# --- Story 4.2 (T4): período do calendário no save ---

func test_period_round_trip_keeps_day_and_period() -> void:
	var original := _player()
	original.calendar.day = 9
	original.calendar.period = CalendarState.Period.NOITE
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.calendar.day).is_equal(9)
	assert_int(back.calendar.period).is_equal(CalendarState.Period.NOITE)


func test_save_without_period_opens_in_the_morning() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3}})
	assert_int(back.calendar.day).is_equal(3)
	assert_int(back.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_invalid_period_falls_back_to_morning() -> void:
	for raw in [7, -1, "x", null]:
		var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "period": raw}})
		assert_int(back.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_period_as_json_float_is_read_as_int() -> void:
	## O JSON devolve números como float: 1.0 tem que virar 1 (TARDE).
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "period": 1.0}})
	assert_int(back.calendar.period).is_equal(CalendarState.Period.TARDE)


# --- Story 4.3 (T2): último dia de exploração no save ---

func test_last_exploration_day_round_trip() -> void:
	var original := _player()
	original.calendar.last_exploration_day = 5
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.calendar.last_exploration_day).is_equal(5)


func test_save_without_last_exploration_day_is_zero() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3}})
	assert_int(back.calendar.last_exploration_day).is_equal(0)


func test_invalid_last_exploration_day_falls_back_to_zero() -> void:
	for raw in [-3, "x", null]:
		var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "last_exploration_day": raw}})
		assert_int(back.calendar.last_exploration_day).is_equal(0)


func test_last_exploration_day_as_json_float_is_read_as_int() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "last_exploration_day": 5.0}})
	assert_int(back.calendar.last_exploration_day).is_equal(5)


# --- Story 4.4 (T5): beats da história no calendário ---

func test_beat_state_round_trip() -> void:
	var original := _player()
	original.calendar.fired_beats = [&"demo_primeiro_aviso"]
	original.calendar.pending_beats = [&"outro_beat"]
	original.calendar.beat_retry_days = {&"terceiro": 4}
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_array(back.calendar.fired_beats).is_equal([&"demo_primeiro_aviso"])
	assert_array(back.calendar.pending_beats).is_equal([&"outro_beat"])
	assert_int(back.calendar.beat_retry_days.size()).is_equal(1)
	assert_int(int(back.calendar.beat_retry_days.get(&"terceiro", -1))).is_equal(4)


func test_save_without_beat_keys_opens_empty() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3}})
	assert_array(back.calendar.fired_beats).is_empty()
	assert_array(back.calendar.pending_beats).is_empty()
	assert_bool(back.calendar.beat_retry_days.is_empty()).is_true()


func test_unknown_beat_ids_are_kept_for_later_content() -> void:
	## O conteúdo pode chegar depois: id que ainda não existe não some do save.
	var back := SaveSerializer.player_from_dict({"calendar": {"fired_beats": ["id_do_futuro"]}})
	assert_array(back.calendar.fired_beats).is_equal([&"id_do_futuro"])


func test_garbage_beat_keys_are_ignored_without_crashing() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {
		"day": 3,
		"fired_beats": 5,
		"pending_beats": ["ok", 7, null, {"x": 1}],
		"beat_retry_days": {"a": "x", "b": 2.0, "c": null},
	}})
	assert_array(back.calendar.fired_beats).is_empty()
	assert_array(back.calendar.pending_beats).is_equal([&"ok"])
	assert_int(back.calendar.beat_retry_days.size()).is_equal(1)
	assert_int(int(back.calendar.beat_retry_days.get(&"b", -1))).is_equal(2)


func test_beat_retry_days_as_a_list_is_ignored() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"beat_retry_days": [1, 2]}})
	assert_bool(back.calendar.beat_retry_days.is_empty()).is_true()


func test_duplicate_beat_ids_become_one() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"fired_beats": ["a", "a"], "pending_beats": ["b", "b"]}})
	assert_array(back.calendar.fired_beats).is_equal([&"a"])
	assert_array(back.calendar.pending_beats).is_equal([&"b"])


func test_beat_in_fired_and_pending_loads_only_as_fired() -> void:
	## Save de outra versão ou editado à mão: o beat visto não pode tocar de novo.
	var back := SaveSerializer.player_from_dict({"calendar": {"fired_beats": ["a", "b"], "pending_beats": ["b", "c"]}})
	assert_array(back.calendar.fired_beats).is_equal([&"a", &"b"])
	assert_array(back.calendar.pending_beats).is_equal([&"c"])


func test_beat_retry_day_below_one_is_discarded() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"beat_retry_days": {"zero": 0, "negativo": -3, "um": 1, "quatro": 4.0}}})
	assert_bool(back.calendar.beat_retry_days.has(&"zero")).is_false()
	assert_bool(back.calendar.beat_retry_days.has(&"negativo")).is_false()
	assert_int(int(back.calendar.beat_retry_days.get(&"um", -1))).is_equal(1)
	assert_int(int(back.calendar.beat_retry_days.get(&"quatro", -1))).is_equal(4)
	assert_int(back.calendar.beat_retry_days.size()).is_equal(2)


# --- Story 4.5 (T4): XP do aluno, grade da semana e evento no save ---

## Aula da grade montada à mão, para os testes.
func _scheduled(day: int, period: int, lesson_id: StringName, skill_id: StringName, status: ScheduledLesson.Status) -> ScheduledLesson:
	var lesson := ScheduledLesson.new()
	lesson.day = day
	lesson.period = period
	lesson.lesson_id = lesson_id
	lesson.skill_id = skill_id
	lesson.status = status
	return lesson


## Jogo na manhã do dia 8 (começo da semana 2, dias 8 a 14) com grade de 4 aulas em
## situações diferentes. Nenhuma aula pendente é de período já passado.
func _player_in_week_two() -> PlayerData:
	var p := _player()
	p.calendar.day = 8
	p.calendar.schedule_week = 2
	p.calendar.lessons = [
		_scheduled(8, CalendarState.Period.MANHA, &"medicina", &"cura_rapida", ScheduledLesson.Status.PENDENTE),
		_scheduled(9, CalendarState.Period.TARDE, &"historia", &"", ScheduledLesson.Status.ASSISTIDA),
		_scheduled(12, CalendarState.Period.NOITE, &"alquimia", &"", ScheduledLesson.Status.PERDIDA),
		_scheduled(14, CalendarState.Period.MANHA, &"tatica_militar", &"defesa_rapida", ScheduledLesson.Status.PENDENTE),
	]
	return p


func test_student_xp_round_trip() -> void:
	var original := _player()
	original.student.level = 3
	original.student.current_xp = 200
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.student.level).is_equal(3)
	assert_int(back.student.current_xp).is_equal(200)


func test_schedule_round_trip_keeps_the_four_lessons() -> void:
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(_player_in_week_two())))
	assert_int(back.calendar.schedule_week).is_equal(2)
	assert_int(back.calendar.lessons.size()).is_equal(4)
	var first: ScheduledLesson = back.calendar.lessons[0]
	assert_str(String(first.lesson_id)).is_equal("medicina")
	assert_str(String(first.skill_id)).is_equal("cura_rapida")
	assert_int(first.status).is_equal(ScheduledLesson.Status.PENDENTE)
	var second: ScheduledLesson = back.calendar.lessons[1]
	assert_int(second.day).is_equal(9)
	assert_int(second.period).is_equal(CalendarState.Period.TARDE)
	assert_str(String(second.skill_id)).is_equal("")
	assert_int(second.status).is_equal(ScheduledLesson.Status.ASSISTIDA)
	var third: ScheduledLesson = back.calendar.lessons[2]
	assert_int(third.status).is_equal(ScheduledLesson.Status.PERDIDA)
	var fourth: ScheduledLesson = back.calendar.lessons[3]
	assert_str(String(fourth.skill_id)).is_equal("defesa_rapida")


func test_seen_disciplines_and_done_week_event_round_trip() -> void:
	var original := _player_in_week_two()
	original.calendar.seen_disciplines = [&"medicina", &"historia"]
	var event := ScheduledEvent.new()
	event.day = 10
	event.period = CalendarState.Period.TARDE
	event.event_id = &"feira_da_cantina"
	event.done = true
	original.calendar.week_event = event
	var d := SaveSerializer.player_to_dict(original)
	assert_int(int(d["calendar"]["week_event"]["done"])).is_equal(1)
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_array(back.calendar.seen_disciplines).is_equal([&"medicina", &"historia"])
	assert_str(String(back.calendar.week_event.event_id)).is_equal("feira_da_cantina")
	assert_int(back.calendar.week_event.day).is_equal(10)
	assert_int(back.calendar.week_event.period).is_equal(CalendarState.Period.TARDE)
	assert_bool(back.calendar.week_event.done).is_true()


func test_not_done_week_event_round_trip() -> void:
	var original := _player_in_week_two()
	var event := ScheduledEvent.new()
	event.day = 10
	event.period = CalendarState.Period.MANHA
	event.event_id = &"feira_da_cantina"
	event.done = false
	original.calendar.week_event = event
	var d := SaveSerializer.player_to_dict(original)
	assert_int(int(d["calendar"]["week_event"]["done"])).is_equal(0)
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_bool(back.calendar.week_event.done).is_false()


func test_null_week_event_is_saved_as_empty_and_loads_null() -> void:
	var original := _player_in_week_two()
	original.calendar.week_event = null
	var d := SaveSerializer.player_to_dict(original)
	assert_bool(d["calendar"]["week_event"].is_empty()).is_true()
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_object(back.calendar.week_event).is_null()


func test_old_save_without_xp_and_schedule_keys_loads_defaults() -> void:
	## Save da 4.4: sem XP do aluno, sem grade, sem disciplinas vistas e sem evento.
	var d := SaveSerializer.player_to_dict(_player())
	d["student"].erase("current_xp")
	d["student"]["level"] = 3
	d["calendar"].erase("schedule_week")
	d["calendar"].erase("lessons")
	d["calendar"].erase("seen_disciplines")
	d["calendar"].erase("week_event")
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.student.level).is_equal(3)
	assert_int(back.student.current_xp).is_equal(180)
	assert_int(back.calendar.schedule_week).is_equal(0)
	assert_array(back.calendar.lessons).is_empty()
	assert_array(back.calendar.seen_disciplines).is_empty()
	assert_object(back.calendar.week_event).is_null()


func test_student_level_above_the_max_is_capped() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["student"]["level"] = 40
	d["student"]["current_xp"] = 999999
	var back := SaveSerializer.player_from_dict(_through_json(d))
	var max_level := BalanceConfig.current().student_max_level
	assert_int(back.student.level).is_equal(max_level)
	assert_int(back.student.current_xp).is_equal(StudentProgression.xp_for_level(max_level))


func test_garbage_in_xp_and_schedule_does_not_crash() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["student"]["level"] = "x"
	d["student"]["current_xp"] = {}
	d["calendar"]["schedule_week"] = "x"
	d["calendar"]["lessons"] = 5
	d["calendar"]["seen_disciplines"] = null
	d["calendar"]["week_event"] = "lixo"
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.student.level).is_equal(1)
	assert_int(back.student.current_xp).is_equal(0)
	assert_int(back.calendar.schedule_week).is_equal(0)
	assert_array(back.calendar.lessons).is_empty()
	assert_array(back.calendar.seen_disciplines).is_empty()
	assert_object(back.calendar.week_event).is_null()


func test_garbage_lesson_items_are_ignored() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = [
		5,
		null,
		"x",
		{"day": "x", "period": {}, "lesson_id": 7},
		{"day": 0, "period": 0, "lesson_id": "medicina", "skill_id": "", "status": 0},
		{"day": 8, "period": 5, "lesson_id": "medicina", "skill_id": "", "status": 0},
	]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_array(back.calendar.lessons).is_empty()
	## Lista com itens dos quais nada sobrou: a grade é gerada de novo no hub.
	assert_int(back.calendar.schedule_week).is_equal(0)


func test_status_out_of_enum_is_pending_and_first_of_a_slot_stays() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = [
		{"day": 8, "period": 0, "lesson_id": "medicina", "skill_id": "", "status": 9},
		{"day": 8, "period": 0, "lesson_id": "historia", "skill_id": "", "status": 1},
	]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.lessons.size()).is_equal(1)
	assert_str(String(back.calendar.lessons[0].lesson_id)).is_equal("medicina")
	assert_int(back.calendar.lessons[0].status).is_equal(ScheduledLesson.Status.PENDENTE)


func test_unknown_lesson_is_dropped_with_warning() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = [
		{"day": 8, "period": 0, "lesson_id": "disciplina_sumida", "skill_id": "", "status": 0},
		{"day": 8, "period": 1, "lesson_id": "historia", "skill_id": "", "status": 0},
	]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.lessons.size()).is_equal(1)
	assert_str(String(back.calendar.lessons[0].lesson_id)).is_equal("historia")
	assert_str(_log_text()).contains("[WARN][save] Aula 'disciplina_sumida'")


func test_unknown_skill_turns_the_lesson_into_xp() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = [
		{"day": 8, "period": 0, "lesson_id": "medicina", "skill_id": "skill_sumida", "status": 0},
	]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.lessons.size()).is_equal(1)
	assert_str(String(back.calendar.lessons[0].skill_id)).is_equal("")
	assert_str(_log_text()).contains("[WARN][save] Skill 'skill_sumida'")


func test_lesson_from_another_week_is_dropped() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = [
		{"day": 3, "period": 0, "lesson_id": "medicina", "skill_id": "", "status": 0},
		{"day": 8, "period": 0, "lesson_id": "historia", "skill_id": "", "status": 0},
	]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.lessons.size()).is_equal(1)
	assert_str(String(back.calendar.lessons[0].lesson_id)).is_equal("historia")


func test_lessons_missing_or_not_a_list_regenerate_the_week() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"].erase("lessons")
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.schedule_week).is_equal(0)
	assert_array(back.calendar.lessons).is_empty()
	d = SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = "lixo"
	back = SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.schedule_week).is_equal(0)


func test_non_empty_lessons_that_all_belong_to_another_week_regenerate_the_week() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = [{"day": 3, "period": 0, "lesson_id": "medicina", "skill_id": "", "status": 0}]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.schedule_week).is_equal(0)
	assert_array(back.calendar.lessons).is_empty()


func test_legitimately_empty_lessons_keep_the_week() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["lessons"] = []
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.schedule_week).is_equal(2)
	assert_array(back.calendar.lessons).is_empty()


func test_pending_lesson_of_a_past_period_loads_as_missed_without_a_signal() -> void:
	var emitted: Array[StringName] = []
	var on_missed := func(lesson_id: StringName) -> void: emitted.append(lesson_id)
	GameEvents.lesson_missed.connect(on_missed)
	var original := _player_in_week_two()
	original.calendar.day = 9
	original.calendar.period = CalendarState.Period.TARDE
	original.calendar.lessons = [
		_scheduled(8, CalendarState.Period.TARDE, &"alquimia", &"", ScheduledLesson.Status.PENDENTE),
		_scheduled(9, CalendarState.Period.MANHA, &"historia", &"", ScheduledLesson.Status.PENDENTE),
		_scheduled(9, CalendarState.Period.TARDE, &"medicina", &"", ScheduledLesson.Status.PENDENTE),
		_scheduled(10, CalendarState.Period.MANHA, &"engenharia", &"", ScheduledLesson.Status.PENDENTE),
		_scheduled(8, CalendarState.Period.MANHA, &"ferraria", &"", ScheduledLesson.Status.ASSISTIDA),
	]
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	GameEvents.lesson_missed.disconnect(on_missed)
	var status := {}
	for lesson in back.calendar.lessons:
		status[lesson.lesson_id] = lesson.status
	assert_int(status[&"alquimia"]).is_equal(ScheduledLesson.Status.PERDIDA)
	assert_int(status[&"historia"]).is_equal(ScheduledLesson.Status.PERDIDA)
	assert_int(status[&"medicina"]).is_equal(ScheduledLesson.Status.PENDENTE)
	assert_int(status[&"engenharia"]).is_equal(ScheduledLesson.Status.PENDENTE)
	assert_int(status[&"ferraria"]).is_equal(ScheduledLesson.Status.ASSISTIDA)
	assert_array(emitted).is_empty()


func test_schedule_week_ahead_of_the_day_falls_back_to_zero() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["schedule_week"] = 5
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.schedule_week).is_equal(0)
	assert_array(back.calendar.lessons).is_empty()


func test_unknown_week_event_loads_as_null_with_warning() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["week_event"] = {"day": 10, "period": 0, "event_id": "evento_sumido", "done": 0}
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_object(back.calendar.week_event).is_null()
	assert_str(_log_text()).contains("[WARN][save] Evento 'evento_sumido'")


func test_week_event_with_invalid_day_loads_as_null() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["week_event"] = {"day": 0, "period": 0, "event_id": "feira_da_cantina", "done": 0}
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_object(back.calendar.week_event).is_null()


func test_seen_disciplines_drop_unknown_garbage_and_repeats() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["seen_disciplines"] = ["medicina", "medicina", "disciplina_sumida", 7]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_array(back.calendar.seen_disciplines).is_equal([&"medicina"])


## Punição no meio: time e estábulo recolhidos (confiscadas), aula obrigatória e contador.
func _player_in_detention() -> PlayerData:
	var p := _player_in_week_two()
	p.calendar.day = 9
	p.calendar.schedule_week = CalendarRules.week_of(9)
	p.calendar.warnings = 10
	p.calendar.warnings_seen = 7
	p.calendar.detention_until = 14
	p.calendar.detention_announced = true
	p.calendar.lessons = [_scheduled(9, CalendarState.Period.MANHA, &"medicina", &"", ScheduledLesson.Status.PENDENTE)]
	p.calendar.lessons[0].mandatory = true
	for creature in p.inventory.tamed_creatures + p.inventory.stable_creatures:
		p.inventory.seized_creatures.append(creature)
	p.inventory.tamed_creatures.clear()
	p.inventory.stable_creatures.clear()
	return p


func test_detention_round_trip_keeps_seized_creatures_counter_and_mandatory_lesson() -> void:
	var original := _player_in_detention()
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.calendar.warnings).is_equal(10)
	assert_int(back.calendar.warnings_seen).is_equal(7)
	assert_int(back.calendar.detention_until).is_equal(14)
	assert_bool(back.calendar.detention_announced).is_true()
	assert_int(back.calendar.lessons.size()).is_equal(1)
	assert_bool(back.calendar.lessons[0].mandatory).is_true()
	assert_array(back.inventory.tamed_creatures).is_empty()
	assert_array(back.inventory.stable_creatures).is_empty()
	assert_int(back.inventory.seized_creatures.size()).is_equal(3)
	var lobo: CreatureData = back.inventory.seized_creatures[0]
	assert_str(lobo.creature_name).is_equal("Breu")
	assert_int(lobo.level).is_equal(original.inventory.seized_creatures[0].level)
	assert_str(String(lobo.species_id)).is_equal("lobo_negro_do_mar")


func test_save_without_the_new_keys_opens_without_punishment() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	for key in ["warnings", "warnings_seen", "detention_until", "detention_announced"]:
		d["calendar"].erase(key)
	d["inventory"].erase("seized_creatures")
	for lesson in d["calendar"]["lessons"]:
		lesson.erase("mandatory")
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.warnings).is_equal(0)
	assert_int(back.calendar.warnings_seen).is_equal(0)
	assert_int(back.calendar.detention_until).is_equal(0)
	assert_bool(back.calendar.detention_announced).is_false()
	assert_array(back.inventory.seized_creatures).is_empty()
	assert_bool(back.calendar.lessons[0].mandatory).is_false()


func test_negative_warnings_fall_to_zero() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["warnings"] = -3
	d["calendar"]["warnings_seen"] = -1
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.warnings).is_equal(0)
	assert_int(back.calendar.warnings_seen).is_equal(0)


func test_warnings_above_the_limit_without_punishment_stop_at_nine() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["warnings"] = 99
	d["calendar"]["detention_until"] = 0
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.warnings).is_equal(9)


func test_warnings_during_detention_can_reach_the_limit_and_no_further() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_detention())
	d["calendar"]["warnings"] = 99
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.warnings).is_equal(BalanceConfig.current().warnings_limit)


func test_warnings_seen_never_passes_warnings() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["warnings"] = 3
	d["calendar"]["warnings_seen"] = 50
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.warnings_seen).is_equal(3)


func test_detention_until_is_capped_at_the_day_plus_detention_days() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["day"] = 8
	d["calendar"]["detention_until"] = 999999
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.detention_until).is_equal(8 + BalanceConfig.current().detention_days)


func test_negative_detention_until_falls_to_zero() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["detention_until"] = -5
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.calendar.detention_until).is_equal(0)


func test_garbage_detention_flags_are_ignored() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_detention())
	d["calendar"]["detention_announced"] = "sim"
	d["calendar"]["lessons"][0]["mandatory"] = "sim"
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_bool(back.calendar.detention_announced).is_false()
	assert_bool(back.calendar.lessons[0].mandatory).is_false()


func test_announced_flag_without_punishment_is_false() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_week_two())
	d["calendar"]["detention_announced"] = true
	d["calendar"]["detention_until"] = 0
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_bool(back.calendar.detention_announced).is_false()


func test_expired_detention_without_seized_creatures_is_cleared() -> void:
	var original := _player_in_detention()
	original.calendar.day = 15
	original.calendar.detention_until = 14
	original.inventory.seized_creatures.clear()
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.calendar.detention_until).is_equal(0)
	assert_int(back.calendar.warnings).is_equal(0)
	assert_int(back.calendar.warnings_seen).is_equal(0)
	assert_bool(back.calendar.detention_announced).is_false()


func test_expired_detention_with_seized_creatures_stays_for_the_choice() -> void:
	var original := _player_in_detention()
	original.calendar.day = 15
	original.calendar.detention_until = 14
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.calendar.detention_until).is_equal(14)
	assert_int(back.calendar.warnings).is_equal(10)
	assert_int(back.inventory.seized_creatures.size()).is_equal(3)


func test_empty_team_loads_empty_without_a_starter_creature() -> void:
	var original := _player_in_detention()
	original.inventory.seized_creatures.clear()
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_array(back.inventory.tamed_creatures).is_empty()
	assert_array(back.inventory.stable_creatures).is_empty()
	assert_array(back.inventory.seized_creatures).is_empty()


func test_garbage_seized_creatures_are_dropped() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_detention())
	var valid: Dictionary = d["inventory"]["seized_creatures"][0]
	var unknown := valid.duplicate(true)
	unknown["species_id"] = "especie_sumida"
	d["inventory"]["seized_creatures"] = [valid, "lixo", unknown, null]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.inventory.seized_creatures.size()).is_equal(1)
	assert_str(back.inventory.seized_creatures[0].creature_name).is_equal("Breu")


func test_seized_creatures_not_a_list_load_empty() -> void:
	var d := SaveSerializer.player_to_dict(_player_in_detention())
	d["inventory"]["seized_creatures"] = "lixo"
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_array(back.inventory.seized_creatures).is_empty()


func test_revealed_areas_round_trip() -> void:
	var player := PlayerData.new()
	player.revealed_areas.append(&"litoral")
	var loaded := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(player)))
	assert_array(loaded.revealed_areas).is_equal([&"litoral"])


func test_save_without_revealed_areas_or_with_garbage_opens_safely() -> void:
	assert_array(SaveSerializer.player_from_dict({}).revealed_areas).is_empty()
	assert_array(SaveSerializer.player_from_dict({"revealed_areas": "litoral"}).revealed_areas).is_empty()
	var loaded := SaveSerializer.player_from_dict({"revealed_areas": ["litoral", 3, "", null, "litoral"]})
	assert_array(loaded.revealed_areas).is_equal([&"litoral"])


func test_trial_last_attempt_round_trip_and_bad_values() -> void:
	var player := _player()
	player.calendar.day = 20
	player.trials.last_attempt_days = {&"vila_allegria": 17}
	var data := _through_json(SaveSerializer.player_to_dict(player))
	assert_dict(SaveSerializer.player_from_dict(data).trials.last_attempt_days).is_equal({&"vila_allegria": 17})
	for bad: Variant in [{"vila_allegria": 21}, {"vila_allegria": 0}, {"vila_allegria": "ontem"},
			{"sumiu": 3}, [], null, "x"]:
		data["trials"]["last_attempts"] = bad
		assert_dict(SaveSerializer.player_from_dict(data).trials.last_attempt_days).is_empty()
	## Save de antes da 7.3.
	data["trials"].erase("last_attempts")
	assert_dict(SaveSerializer.player_from_dict(data).trials.last_attempt_days).is_empty()
