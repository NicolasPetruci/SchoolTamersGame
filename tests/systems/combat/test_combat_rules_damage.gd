extends GdUnitTestSuite
## Testes do dano puro (FR5/FR6, Story 1.3): um teste por modificador e combinações.
##
## Afinidades usadas (DamageType, defensor PLASMATICO):
##   IGNEO -> Resiste, AEREO -> Fraqueza, LUNAR -> Anula, SONORO -> Igualdade.
## Matriz (CreatureType, atacante BESTAS):
##   HUMANOIDES -> vantagem, CELESTIAIS -> resistência, ESPIRITUAIS -> imune.

const T := DamageType.Type
const C := CreatureType.Type


func _ctx(overrides: Dictionary = {}) -> Dictionary:
	var ctx := {
		"base": 10,
		"has_damage_type": false,
		"damage_type": T.DILACERANTE,
		"attacker_affinities": [],
		"defender_affinities": [],
		"reforco_percent": 0,
		"defense_halvings": 0,
		"specific_blocks": false,
		"vulnerability": 1.0,
		"defender_is_rei_do_fim": false,
		"attacker_types": [],
		"defender_types": [],
		"critical": false,
		"height_advantage": false,
		"rage_bonus_percent": 0.0,
	}
	ctx.merge(overrides, true)
	return ctx


func _arcane(attack_type: T, overrides: Dictionary = {}) -> Dictionary:
	var o := {"has_damage_type": true, "damage_type": attack_type, "defender_affinities": [T.PLASMATICO]}
	o.merge(overrides, true)
	return _ctx(o)


func _has_step(result: Dictionary, step: StringName) -> bool:
	for s in result.steps:
		if s.step == step:
			return true
	return false


# --- dano base ---

func test_basic_damage_minimum_one() -> void:
	assert_int(CombatRules.basic_damage(0)).is_equal(1)
	assert_int(CombatRules.basic_damage(-2)).is_equal(1)
	assert_int(CombatRules.basic_damage(4)).is_equal(4)


func test_technique_damage_ignores_negative_attribute() -> void:
	assert_int(CombatRules.technique_damage(3, -2)).is_equal(3)
	assert_int(CombatRules.technique_damage(3, 4)).is_equal(7)


# --- sem tipo ---

func test_untyped_damage_is_base() -> void:
	var r := CombatRules.resolve_damage(_ctx({"base": 7}))
	assert_int(r.damage).is_equal(7)
	assert_int(r.reflect).is_equal(0)
	assert_bool(r.nullified).is_false()
	assert_bool(r.immune).is_false()


func test_untyped_damage_minimum_one() -> void:
	assert_int(CombatRules.resolve_damage(_ctx({"base": 0})).damage).is_equal(1)


# --- tipo arcano ---

func test_same_arcane_type_bonus() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.SONORO, {"attacker_affinities": [T.SONORO]}))
	assert_int(r.damage).is_equal(13)  # 10 × 1,25 = 12,5 -> 13
	assert_bool(_has_step(r, &"same_type")).is_true()


func test_arcane_resiste_halves_and_reflects_double() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.IGNEO))
	assert_int(r.damage).is_equal(5)
	assert_int(r.reflect).is_equal(20)
	assert_bool(_has_step(r, &"resiste")).is_true()


func test_arcane_fraqueza_doubles_without_reflect() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.AEREO))
	assert_int(r.damage).is_equal(20)
	assert_int(r.reflect).is_equal(0)
	assert_bool(_has_step(r, &"fraqueza")).is_true()


func test_arcane_anula_nullifies() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.LUNAR, {"critical": true, "height_advantage": true}))
	assert_int(r.damage).is_equal(0)
	assert_bool(r.nullified).is_true()
	assert_int(r.reflect).is_equal(0)


func test_rei_do_fim_turns_fraqueza_into_anula() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.AEREO, {"defender_is_rei_do_fim": true}))
	assert_int(r.damage).is_equal(0)
	assert_bool(r.nullified).is_true()
	assert_bool(r.rage_triggered).is_true()


func test_rei_do_fim_does_not_trigger_on_resiste() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.IGNEO, {"defender_is_rei_do_fim": true}))
	assert_bool(r.rage_triggered).is_false()
	assert_int(r.damage).is_equal(5)


func test_reforco_percent() -> void:
	var r := CombatRules.resolve_damage(_ctx({"has_damage_type": true, "damage_type": T.CORTANTE, "reforco_percent": 50}))
	assert_int(r.damage).is_equal(15)
	assert_bool(_has_step(r, &"reforco")).is_true()


func test_resiste_reflect_counts_bonus_before_halving() -> void:
	# reflexo = max(1, round(10 × 1,25)) × 2 = 26
	var r := CombatRules.resolve_damage(_arcane(T.IGNEO, {"attacker_affinities": [T.IGNEO]}))
	assert_int(r.reflect).is_equal(26)
	assert_int(r.damage).is_equal(6)  # 10 × 1,25 × 0,5 = 6,25 -> 6


# --- defesas ---

func test_one_defense_halves() -> void:
	var r := CombatRules.resolve_damage(_ctx({"has_damage_type": true, "damage_type": T.CORTANTE, "defense_halvings": 1}))
	assert_int(r.damage).is_equal(5)


func test_two_defenses_quarter() -> void:
	var r := CombatRules.resolve_damage(_ctx({"has_damage_type": true, "damage_type": T.CORTANTE, "defense_halvings": 2}))
	assert_int(r.damage).is_equal(3)  # 2,5 -> round -> 3


func test_specific_defense_nullifies_physical() -> void:
	var r := CombatRules.resolve_damage(_ctx({"has_damage_type": true, "damage_type": T.CORTANTE, "specific_blocks": true}))
	assert_int(r.damage).is_equal(0)
	assert_bool(r.nullified).is_true()


func test_specific_defense_nullifies_arcane_too() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.AEREO, {"specific_blocks": true}))
	assert_int(r.damage).is_equal(0)
	assert_bool(r.nullified).is_true()


func test_specific_defense_ignored_without_damage_type() -> void:
	assert_int(CombatRules.resolve_damage(_ctx({"specific_blocks": true})).damage).is_equal(10)


func test_category_vulnerability() -> void:
	var r := CombatRules.resolve_damage(_ctx({"has_damage_type": true, "damage_type": T.CORTANTE, "vulnerability": 1.5}))
	assert_int(r.damage).is_equal(15)
	assert_bool(_has_step(r, &"vulnerability")).is_true()


func test_minimum_one_after_defenses() -> void:
	var r := CombatRules.resolve_damage(_ctx({"base": 1, "has_damage_type": true, "damage_type": T.CORTANTE, "defense_halvings": 2}))
	assert_int(r.damage).is_equal(1)


# --- matriz de tipos de criatura ---

func test_type_matrix_advantage() -> void:
	var r := CombatRules.resolve_damage(_ctx({"attacker_types": [C.BESTAS], "defender_types": [C.HUMANOIDES]}))
	assert_int(r.damage).is_equal(15)
	assert_bool(_has_step(r, &"type_matrix")).is_true()


func test_type_matrix_resistance() -> void:
	var r := CombatRules.resolve_damage(_ctx({"attacker_types": [C.BESTAS], "defender_types": [C.CELESTIAIS]}))
	assert_int(r.damage).is_equal(5)


func test_type_matrix_applies_to_untyped_attacks() -> void:
	# A matriz compara espécies: vale também para o ataque básico (sem tipo de dano).
	var r := CombatRules.resolve_damage(_ctx({"base": 4, "attacker_types": [C.BESTAS], "defender_types": [C.HUMANOIDES]}))
	assert_int(r.damage).is_equal(6)


func test_immune_target_takes_zero_even_with_critical_and_height() -> void:
	var r := CombatRules.resolve_damage(_ctx({"attacker_types": [C.BESTAS], "defender_types": [C.ESPIRITUAIS], "critical": true, "height_advantage": true, "rage_bonus_percent": 0.5}))
	assert_int(r.damage).is_equal(0)
	assert_bool(r.immune).is_true()
	assert_bool(_has_step(r, &"immune")).is_true()


# --- crítico, altura, fúria ---

func test_critical_doubles() -> void:
	var r := CombatRules.resolve_damage(_ctx({"critical": true}))
	assert_int(r.damage).is_equal(20)
	assert_bool(_has_step(r, &"critical")).is_true()


func test_height_doubles() -> void:
	var r := CombatRules.resolve_damage(_ctx({"height_advantage": true}))
	assert_int(r.damage).is_equal(20)
	assert_bool(_has_step(r, &"height")).is_true()


func test_rage_bonus() -> void:
	var r := CombatRules.resolve_damage(_ctx({"rage_bonus_percent": 0.25}))
	assert_int(r.damage).is_equal(13)  # 12,5 -> 13
	assert_bool(_has_step(r, &"rage")).is_true()


# --- combinações ---

func test_fraqueza_critical_height_combo() -> void:
	# 5 -> Fraqueza ×2 = 10 -> crítico 20 -> altura 40
	var r := CombatRules.resolve_damage(_arcane(T.AEREO, {"base": 5, "critical": true, "height_advantage": true}))
	assert_int(r.damage).is_equal(40)
	assert_int(r.reflect).is_equal(0)


func test_full_order_rounds_once_before_critical() -> void:
	# 7 × 1,25 (mesmo tipo) × 0,5 (Resiste) × 0,5 (Defesa) × 1,5 (matriz) = 3,28 -> 3; ×2 crítico = 6
	var r := CombatRules.resolve_damage(_arcane(T.IGNEO, {
		"base": 7, "attacker_affinities": [T.IGNEO], "defense_halvings": 1,
		"attacker_types": [C.BESTAS], "defender_types": [C.HUMANOIDES], "critical": true,
	}))
	assert_int(r.damage).is_equal(6)
	var order: Array = r.steps.map(func(s): return s.step)
	assert_array(order).is_equal([&"same_type", &"resiste", &"defense", &"type_matrix", &"critical"])


func test_specific_defense_cancels_resiste_reflect() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.IGNEO, {"specific_blocks": true}))
	assert_int(r.damage).is_equal(0)
	assert_int(r.reflect).is_equal(0)


# --- ajustes da revisão ---

func test_arcane_reforco_percent() -> void:
	var r := CombatRules.resolve_damage(_arcane(T.SONORO, {"reforco_percent": 20}))
	assert_int(r.damage).is_equal(12)
	assert_bool(_has_step(r, &"reforco")).is_true()


func test_immune_target_does_not_reflect_resiste() -> void:
	# Resiste arma o reflexo, mas a matriz zera o golpe: nada volta ao atacante.
	var r := CombatRules.resolve_damage(_arcane(T.IGNEO, {"attacker_types": [C.BESTAS], "defender_types": [C.ESPIRITUAIS]}))
	assert_int(r.damage).is_equal(0)
	assert_bool(r.immune).is_true()
	assert_int(r.reflect).is_equal(0)


func test_specific_defense_is_checked_before_arcane_steps() -> void:
	# Só o passo da Específica aparece; Rei do Fim não ganha fúria num golpe bloqueado.
	var r := CombatRules.resolve_damage(_arcane(T.AEREO, {"specific_blocks": true, "defender_is_rei_do_fim": true, "attacker_affinities": [T.AEREO], "reforco_percent": 50}))
	assert_bool(r.nullified).is_true()
	assert_bool(r.rage_triggered).is_false()
	assert_array(r.steps.map(func(s): return s.step)).is_equal([&"specific"])


func test_reforco_step_keeps_integer_percent() -> void:
	var r := CombatRules.resolve_damage(_ctx({"has_damage_type": true, "damage_type": T.CORTANTE, "reforco_percent": 15}))
	assert_int(r.steps[0].percent).is_equal(15)
