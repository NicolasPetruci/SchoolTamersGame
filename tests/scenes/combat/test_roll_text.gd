extends GdUnitTestSuite
## Texto das rolagens (Story 1.6): a conta no formato do épico, por chave de
## tradução (pt_BR de data/localization/ui.csv).


var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _unit(name: String) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = name
	return u


func test_translation_is_loaded() -> void:
	assert_str(String(TranslationServer.translate("ATTR.RESISTENCIA"))).is_equal("Resistência")


func test_hit_matches_epic_format() -> void:
	var text := RollText.format({"kind": &"hit", "actor": _unit("Lia"), "target": _unit("Lobo"), "natural": 14,
		"terms": [{"label": &"COMBATE", "value": 3}], "total": 17, "against": {"label": &"dodge_class", "value": 15}, "outcome": &"hit"})
	assert_str(text).is_equal("Lia: d20 (14) + Combate 3 = 17 vs CE 15: acerto!")


func test_miss_and_negative_height() -> void:
	var text := RollText.format({"kind": &"hit", "actor": _unit("Lia"), "target": _unit("Lobo"), "natural": 8,
		"terms": [{"label": &"COMBATE", "value": 3}, {"label": &"HEIGHT", "value": -5}], "total": 6, "against": {"label": &"dodge_class", "value": 10}, "outcome": &"miss"})
	assert_str(text).is_equal("Lia: d20 (8) + Combate 3 − Altura 5 = 6 vs CE 10: errou.")


func test_opposed_shows_both_sides() -> void:
	var text := RollText.format({"kind": &"opposed", "actor": _unit("Lobo"), "target": _unit("Slime"), "natural": 12,
		"terms": [{"label": &"COMBATE", "value": 2}], "total": 14, "outcome": &"hit",
		"against": {"label": &"defense", "actor": _unit("Slime"), "natural": 9, "terms": [{"label": &"RESISTENCIA", "value": 3}], "total": 12}})
	assert_str(text).is_equal("Lobo: d20 (12) + Combate 2 = 14 vs Slime: d20 (9) + Resistência 3 = 12: acerto!")


func test_naturals_have_their_own_text() -> void:
	assert_str(RollText.format({"kind": &"hit", "actor": _unit("Lia"), "natural": 20, "outcome": &"critical"})).is_equal("Lia: d20 (20): crítico! Dano em dobro.")
	assert_str(RollText.format({"kind": &"hit", "actor": _unit("Lia"), "natural": 1, "outcome": &"fumble"})).is_equal("Lia: d20 (1): falha crítica!")


func test_initiative_and_flee() -> void:
	assert_str(RollText.format({"kind": &"initiative", "actor": _unit("Slime"), "natural": 7, "terms": [{"label": &"SENTIDOS", "value": 1}], "total": 8, "outcome": &"initiative"})) \
		.is_equal("Slime: d20 (7) + Sentidos 1 = 8 (iniciativa)")
	assert_str(RollText.format({"kind": &"flee", "actor": _unit("Slime"), "natural": 13, "total": 13, "against": {"label": &"flee_threshold", "value": 10}, "outcome": &"fled"})) \
		.is_equal("Slime: d20 (13) vs 10: fugiu!")
	assert_str(RollText.format({"kind": &"flee", "actor": _unit("Slime"), "natural": 4, "total": 4, "against": {"label": &"flee_threshold", "value": 10}, "outcome": &"flee_failed"})) \
		.is_equal("Slime: d20 (4) vs 10: não conseguiu fugir.")
	assert_str(RollText.format({"kind": &"flee", "actor": _unit("Slime"), "natural": 20, "outcome": &"critical"})).is_equal("Slime: d20 (20): fuga garantida!")


func test_history_keeps_last_20_newest_first() -> void:
	var history: Array[String] = []
	for i in 25:
		RollText.push_history(history, "r%d" % i)
	assert_int(history.size()).is_equal(20)
	assert_str(history[0]).is_equal("r24")
	assert_str(history[19]).is_equal("r5")


func test_natural_colors() -> void:
	assert_object(DicePopup.natural_color(20)).is_equal(DicePopup.COLOR_NATURAL_20)
	assert_object(DicePopup.natural_color(1)).is_equal(DicePopup.COLOR_NATURAL_1)
	assert_object(DicePopup.natural_color(10)).is_equal(DicePopup.COLOR_TEXT)


func _hit(outcome: StringName, kind: StringName = &"hit") -> Dictionary:
	return {"kind": kind, "actor": _unit("Lia"), "target": _unit("Lobo"), "natural": 9,
		"terms": [{"label": &"COMBATE", "value": 3}], "total": 12, "against": {"label": &"dodge_class", "value": 10}, "outcome": outcome}


func test_no_dodges_and_auto_hit() -> void:
	assert_str(RollText.format(_hit(&"no_dodges"))).is_equal("Lia: d20 (9) + Combate 3 = 12: Lobo está sem esquivas, acerto!")
	assert_str(RollText.format(_hit(&"auto_hit"))).is_equal("Lia: d20 (9) + Combate 3 = 12: Lobo não consegue se defender, acerto!")


func _opposed(outcome: StringName, def_natural: int) -> Dictionary:
	return {"kind": &"opposed", "actor": _unit("Lobo"), "natural": 10, "terms": [{"label": &"COMBATE", "value": 2}], "total": 12, "outcome": outcome,
		"against": {"label": &"defense", "actor": _unit("Slime"), "natural": def_natural, "terms": [{"label": &"RESISTENCIA", "value": 3}], "total": def_natural + 3}}


func test_opposed_miss_and_defense_naturals() -> void:
	assert_str(RollText.format(_opposed(&"miss", 15))).ends_with(": errou.")
	assert_str(RollText.format(_opposed(&"defense_fumble", 1))).ends_with(": 1 natural na defesa, acerto!")
	assert_str(RollText.format(_opposed(&"perfect_block", 20))).ends_with(": 20 natural na defesa, bloqueio perfeito!")


func test_flee_fumble() -> void:
	assert_str(RollText.format({"kind": &"flee", "actor": _unit("Slime"), "natural": 1, "outcome": &"fumble"})).is_equal("Slime: d20 (1): falha crítica!")


func test_initiative_naturals_have_own_text() -> void:
	var r := {"kind": &"initiative", "actor": _unit("Slime"), "natural": 20, "terms": [{"label": &"SENTIDOS", "value": 1}], "total": 21, "outcome": &"initiative"}
	assert_str(RollText.format(r)).is_equal("Slime: d20 (20) + Sentidos 1 = 21 (iniciativa, 20 natural!)")
	r.natural = 1
	r.total = 2
	assert_str(RollText.format(r)).is_equal("Slime: d20 (1) + Sentidos 1 = 2 (iniciativa, 1 natural)")


## Story 2.4: o aluno não é CombatUnit; a rolagem dele vem com actor_name.
func test_student_roll_uses_actor_name() -> void:
	var text := RollText.format({"kind": &"hit", "actor": null, "actor_name": "Aluna Bia", "target": _unit("Lobo"), "natural": 14,
		"terms": [{"label": &"COMBATE", "value": 3}], "total": 17, "against": {"label": &"dodge_class", "value": 15}, "outcome": &"hit"})
	assert_str(text).is_equal("Aluna Bia: d20 (14) + Combate 3 = 17 vs CE 15: acerto!")


## Story 2.5: Defesa Rápida — a defesa é do aluno (actor_name) e, vencendo,
## o resultado é "dano anulado"; o Atrapalhar aparece como termo negativo.
func test_student_quick_defense_uses_actor_name_and_nullified() -> void:
	var text := RollText.format({"kind": &"opposed", "actor": _unit("Lobo"), "target": _unit("Slime"), "natural": 12,
		"terms": [{"label": &"COMBATE", "value": 2}, {"label": &"HINDER", "value": -3}], "total": 11, "outcome": &"nullified",
		"against": {"label": &"defense", "actor": null, "actor_name": "Lia", "natural": 15, "terms": [{"label": &"RESISTENCIA", "value": 1}], "total": 16}})
	assert_str(text).is_equal("Lobo: d20 (12) + Combate 2 − Atrapalhar 3 = 11 vs Lia: d20 (15) + Resistência 1 = 16: dano anulado!")


func test_synergy_term_in_expression() -> void:
	var terms := [{"label": &"COMBATE", "value": 2}, {"label": &"SYNERGY", "value": 3}]
	assert_str(RollText.expression(14, terms)).is_equal("d20 (14) + Combate 2 + Sinergia 3")
