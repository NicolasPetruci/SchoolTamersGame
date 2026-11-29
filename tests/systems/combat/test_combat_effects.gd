extends GdUnitTestSuite
## CombatEffects (Story 1.8, FR10): os 64 efeitos aplicam, escalam por nível,
## resistem por CD, seguem as regras de pilha e não vazam para o CreatureData.

var state: CombatState
var events: CombatEvents
var controller: CombatController
var caster: CombatUnit
var target: CombatUnit
var lines: Array = []


func _creature(name: String, level: int = 3) -> CreatureData:
	var c := CreatureData.new()
	c.creature_name = name
	c.level = level
	c.vida = Stat.new(200)
	c.vigor = Stat.new(50)
	c.energia.mana = Stat.new(50)
	c.energia.ki = Stat.new(50)
	return c


func _unit(team: int, pos: Vector2i, name: String) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = _creature(name)
	u.team = team
	u.grid_pos = pos
	return u


func before_test() -> void:
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	caster = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0), "Lia")
	target = _unit(CombatState.TEAM_ENEMY, Vector2i(1, 0), "Lobo")
	state.units.assign([caster, target])
	for x in 4:
		for y in 4:
			state.valid_cells[Vector2i(x, y)] = true
	lines = []
	events.message_logged.connect(func(t: String) -> void: lines.append(t))


func _snapshot(c: CreatureData) -> Dictionary:
	var attrs := []
	for a in CombatAttributes.AttributeType.values():
		attrs.append(c.attributes.get_value(a))
	return {
		"attrs": attrs,
		"defenses": c.defenses.map(func(d): return d.kind),
		"movement": c.movement, "max_dodges": c.max_dodges, "dodge_class": c.dodge_class,
		"types": c.types.duplicate(), "arcane": c.arcane_affinities.duplicate(), "level": c.level,
		"passive": c.passive_trait,
		"max": [c.vida.max_value, c.vigor.max_value, c.energia.mana.max_value, c.energia.ki.max_value,
			c.energia.usos.max_value, c.energia.runas.max_value, c.energia.bruxarias.max_value, c.energia.feiticarias.max_value],
	}


## Um fim de turno da unidade, como o controlador faz (tiques + reversões).
func _tick(u: CombatUnit) -> void:
	u.tick_end_of_turn()
	for g in u.tick_guards_end_of_turn():
		controller.effects.revert_expired_guard(u, g)
	var neg = u.tick_negative_effect_end_of_turn()
	if neg != null:
		controller.effects.revert_expired_negative_effect(u, neg)


# --- os 64 ---

func test_catalog_has_64_effects_in_three_groups() -> void:
	var count := {}
	for kind in EffectCatalog.Kind.values():
		var g := EffectCatalog.group_of(kind)
		count[g] = count.get(g, 0) + 1
	assert_int(EffectCatalog.Kind.size()).is_equal(64)
	assert_int(count[EffectCatalog.Group.GUARDA]).is_equal(20)
	assert_int(count[EffectCatalog.Group.CONTROLE_DE_GRUPO]).is_equal(26)
	assert_int(count[EffectCatalog.Group.EFEITO_ESPECIAL]).is_equal(18)


func test_every_effect_has_a_mechanic() -> void:
	for kind in EffectCatalog.Kind.values():
		before_test()
		controller.effects.apply_catalog_effect(caster, target, kind, 3, 2)
		var unimplemented := lines.filter(func(l: String) -> bool: return l.contains("nao tem mecanica"))
		assert_array(unimplemented).override_failure_message("%s sem mecanica" % EffectCatalog.name_of(kind)).is_empty()
		assert_array(lines).override_failure_message("%s nao fez nada" % EffectCatalog.name_of(kind)).is_not_empty()


func test_creature_data_is_untouched_after_all_effects_expire() -> void:
	var caster_before := _snapshot(caster.creature)
	var target_before := _snapshot(target.creature)
	for kind in EffectCatalog.Kind.values():
		# alvo e lançador revezam para cobrir efeitos em si mesmo e no inimigo
		controller.effects.apply_catalog_effect(caster, target, kind, 3, 2)
		controller.effects.apply_catalog_effect(target, caster, kind, 3, 2)
	for t in EffectData.EffectType.values():
		controller.effects.apply_effect("Lia", "Teste", t, 2, target, 2)
	for i in 1000:
		_tick(caster)
		_tick(target)
	assert_dict(_snapshot(caster.creature)).is_equal(caster_before)
	assert_dict(_snapshot(target.creature)).is_equal(target_before)
	assert_array(target.active_guards).is_empty()
	assert_object(target.active_negative_effect).is_null()
	# temp_defenses pode sobrar no CombatUnit (Guarda de Resistência consumida
	# para resistir, ou defesa roubada): regra do protótipo, mantida. Fica só
	# na unidade de combate, que é descartada; o CreatureData acima está intacto.


# --- regras de pilha ---

func test_new_negative_replaces_the_old_one() -> void:
	controller.effects.apply_catalog_effect(caster, target, EffectCatalog.Kind.MUDEZ, 1, 3)
	controller.effects.apply_catalog_effect(caster, target, EffectCatalog.Kind.PROVOCAR, 1, 3)
	assert_int(target.active_negative_effect.kind).is_equal(EffectCatalog.Kind.PROVOCAR)
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("substitui o efeito anterior"))).is_true()


func test_guards_stack() -> void:
	controller.effects.apply_catalog_effect(caster, caster, EffectCatalog.Kind.ABENCOAR, 2, 3)
	controller.effects.apply_catalog_effect(caster, caster, EffectCatalog.Kind.ABENCOAR, 3, 3)
	assert_int(caster.guard_magnitude_sum(EffectCatalog.Kind.ABENCOAR)).is_equal(5)


func test_any_guard_blocks_and_is_consumed() -> void:
	controller.effects.apply_catalog_effect(target, target, EffectCatalog.Kind.ABENCOAR, 1, 3)
	controller.effects.apply_catalog_effect(caster, target, EffectCatalog.Kind.MUDEZ, 1, 3)
	assert_object(target.active_negative_effect).is_null()
	assert_array(target.active_guards).is_empty()


# --- expiração ---

func test_temporary_defense_leaves_on_expiry() -> void:
	controller.effects.apply_catalog_effect(caster, caster, EffectCatalog.Kind.RESISTENCIA_FISICA, 0, 2)
	assert_int(CombatController.count_matching_defenses(caster, DefenseData.Kind.FISICA)).is_equal(1)
	_tick(caster)
	_tick(caster)
	assert_int(CombatController.count_matching_defenses(caster, DefenseData.Kind.FISICA)).is_equal(0)
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("termina"))).is_true()


func test_attribute_debuff_leaves_on_expiry() -> void:
	controller.effects.apply_effect("Lia", "Grito", EffectData.EffectType.DEBUFF_ATAQUE, 2, target, 2)
	assert_int(target.get_attribute(CombatAttributes.AttributeType.COMBATE)).is_equal(-2)
	_tick(target)
	_tick(target)
	assert_int(target.get_attribute(CombatAttributes.AttributeType.COMBATE)).is_equal(0)


# --- CD por nível ---

func _seed_for_natural(predicate: Callable) -> int:
	for s in range(1, 2000):
		Dice.set_seed(s)
		if predicate.call(Dice.roll(20)):
			return s
	return -1


func test_blindness_resisted_by_dc_with_level() -> void:
	# Cegueira: 1d20 + Sentidos contra CD 5 + nível do alvo (3) = 8
	Dice.set_seed(_seed_for_natural(func(n: int) -> bool: return n >= 8))
	controller.effects.apply_catalog_effect(caster, target, EffectCatalog.Kind.CEGUEIRA, 1, 2)
	assert_object(target.active_negative_effect).is_null()
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("contra CD 8"))).is_true()


func test_blindness_lands_when_roll_is_below_dc() -> void:
	Dice.set_seed(_seed_for_natural(func(n: int) -> bool: return n < 8))
	controller.effects.apply_catalog_effect(caster, target, EffectCatalog.Kind.CEGUEIRA, 1, 2)
	assert_int(target.active_negative_effect.kind).is_equal(EffectCatalog.Kind.CEGUEIRA)


func test_dc_grows_with_target_level() -> void:
	target.creature.level = 10
	# CD 15: o mesmo d20 que resistiria no nível 3 (>= 8) pode falhar agora
	Dice.set_seed(_seed_for_natural(func(n: int) -> bool: return n >= 8 and n < 15))
	controller.effects.apply_catalog_effect(caster, target, EffectCatalog.Kind.CEGUEIRA, 1, 2)
	assert_int(target.active_negative_effect.kind).is_equal(EffectCatalog.Kind.CEGUEIRA)


# --- escala por nível ---

func test_bonus_effect_scales_with_attacker_level() -> void:
	var a := AttackData.new()
	a.has_bonus_effect = true
	a.bonus_effect = EffectCatalog.Kind.ABENCOAR
	a.bonus_effect_magnitude = 2
	a.bonus_effect_use_level_scaling = true
	caster.creature.level = 12
	controller.apply_attack_bonus_effect(caster, caster, a)
	var expected := EffectLevelScaling.scale_magnitude(2, 12)
	assert_int(caster.guard_magnitude_sum(EffectCatalog.Kind.ABENCOAR)).is_equal(expected)
	assert_int(caster.active_guards[0].turns_left).is_equal(EffectLevelScaling.scale_duration_turns(12))


# --- EffectData antigo ---

func test_legacy_effect_data_types() -> void:
	target.creature.vida = Stat.new(50, 30)
	controller.effects.apply_effect("Lia", "Pocao", EffectData.EffectType.CURA, 5, target)
	assert_int(target.creature.vida.current_value).is_equal(35)
	controller.effects.apply_effect("Lia", "Grito", EffectData.EffectType.BUFF_ATAQUE, 2, target, 2)
	assert_int(target.get_attribute(CombatAttributes.AttributeType.COMBATE)).is_equal(2)
	controller.effects.apply_effect("Lia", "Escudo", EffectData.EffectType.BUFF_DEFESA, 3, target, 2)
	assert_int(target.get_attribute(CombatAttributes.AttributeType.RESISTENCIA)).is_equal(3)
	controller.effects.apply_effect("Lia", "Golpe", EffectData.EffectType.DEBUFF_DEFESA, 1, target, 2)
	assert_int(target.get_attribute(CombatAttributes.AttributeType.RESISTENCIA)).is_equal(-1)
	controller.effects.apply_effect("Lia", "Golpe", EffectData.EffectType.ATORDOAR, 1, target, 2)
	assert_int(target.stunned_turns).is_equal(1)
	controller.effects.apply_effect("Lia", "Picada", EffectData.EffectType.ENVENENAR, 4, target, 3)
	assert_int(target.poison_turns).is_equal(3)
	assert_int(target.poison_damage).is_equal(4)


# --- dano que entrou ---

func test_deal_damage_reports_applied_damage() -> void:
	assert_int(controller.deal_damage(target, 30)).is_equal(30)
	target.add_guard(EffectCatalog.Kind.SOBREVIDA, 3, 0)
	target.creature.vida = Stat.new(200, 10)
	assert_int(controller.deal_damage(target, 50)).is_equal(9)  # fica com 1
	target.creature.vida = Stat.new(200, 0)
	assert_int(controller.deal_damage(target, 50)).is_equal(0)  # já estava fora
