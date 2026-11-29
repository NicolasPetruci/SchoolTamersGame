extends GdUnitTestSuite
## Integração da Story 1.3: o controlador (antes o combat.gd) monta a entrada
## do resolve_damage a partir do estado da luta e a IA pula alvo imune. Usa o
## script do combate sem a cena (o controlador vem junto).

const CombatScript := preload("res://scenes/combat/combat.gd")


func _unit(team: int, types: Array, pos: Vector2i) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "u%d" % pos.x
	u.creature.types.assign(types)
	u.creature.vida = Stat.new(10)
	u.team = team
	u.grid_pos = pos
	return u


func _attack(damage_type: DamageType.Type) -> AttackData:
	var a := AttackData.new()
	a.has_damage_type = true
	a.damage_type = damage_type
	return a


func _defense(kind: DefenseData.Kind) -> DefenseData:
	var d := DefenseData.new()
	d.kind = kind
	return d


func test_category_maps_to_reforco_and_defense_kinds() -> void:
	var combat: Node = auto_free(CombatScript.new())
	assert_int(CombatController.reforco_kind(DamageType.Category.FISICO)).is_equal(EffectCatalog.Kind.REFORCO_FISICO)
	assert_int(CombatController.reforco_kind(DamageType.Category.MAGICO)).is_equal(EffectCatalog.Kind.REFORCO_MAGICO)
	assert_int(CombatController.reforco_kind(DamageType.Category.ARCANO)).is_equal(EffectCatalog.Kind.REFORCO_ARCANO)
	assert_int(CombatController.defense_kind(DamageType.Category.FISICO)).is_equal(DefenseData.Kind.FISICA)
	assert_int(CombatController.defense_kind(DamageType.Category.MAGICO)).is_equal(DefenseData.Kind.MAGICA)
	assert_int(CombatController.defense_kind(DamageType.Category.ARCANO)).is_equal(DefenseData.Kind.ARCANA)


func test_context_counts_only_defenses_of_the_attack_category() -> void:
	var combat: Node = auto_free(CombatScript.new())
	var attacker := _unit(0, [CreatureType.Type.BESTAS], Vector2i(0, 0))
	var target := _unit(1, [CreatureType.Type.HUMANOIDES], Vector2i(5, 0))
	target.creature.defenses.append(_defense(DefenseData.Kind.FISICA))
	target.creature.defenses.append(_defense(DefenseData.Kind.MAGICA))
	target.temp_defenses.append(_defense(DefenseData.Kind.FISICA))
	var ctx: Dictionary = combat.controller.damage_context(attacker, target, _attack(DamageType.Type.CORTANTE), 10, false)
	assert_int(ctx.defense_halvings).is_equal(2)
	assert_bool(ctx.has_damage_type).is_true()
	assert_array(ctx.attacker_types).is_equal([CreatureType.Type.BESTAS])
	# 10 × 0,25 (2 Defesas Físicas) × 1,5 (Bestas -> Humanoides) = 3,75 -> 4
	assert_int(combat.controller.resolve_damage(attacker, target, _attack(DamageType.Type.CORTANTE), 10, false).damage).is_equal(4)


func test_context_without_attack_is_untyped() -> void:
	var combat: Node = auto_free(CombatScript.new())
	var ctx: Dictionary = combat.controller.damage_context(_unit(0, [], Vector2i(0, 0)), _unit(1, [], Vector2i(3, 0)), null, 4, true)
	assert_bool(ctx.get("has_damage_type", false)).is_false()
	assert_bool(ctx.critical).is_true()


func test_ai_target_skips_immune_enemy() -> void:
	var combat: Node = auto_free(CombatScript.new())
	var fera := _unit(1, [CreatureType.Type.BESTAS], Vector2i(0, 0))
	var lobo := _unit(0, [CreatureType.Type.BESTAS, CreatureType.Type.ESPIRITUAIS], Vector2i(1, 0))
	var humano := _unit(0, [CreatureType.Type.HUMANOIDES], Vector2i(4, 0))
	combat.units.assign([fera, lobo, humano])
	assert_object(combat.controller.ai.closest_enemy_of(fera)).is_same(lobo)
	assert_object(combat.controller.ai.closest_enemy_of(fera, true)).is_same(humano)
	combat.units.assign([fera, lobo])
	assert_object(combat.controller.ai.closest_enemy_of(fera, true)).is_null()
