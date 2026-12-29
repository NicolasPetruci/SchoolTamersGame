extends GdUnitTestSuite
## Story 9.2 pela cena de combate: quem tem arte vira sprite com anel do time,
## quem não tem continua com o quadrado, e o painel do aluno mostra o sprite.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const ArtLibrary := preload("res://common/art_library.gd")
const PanelScript := preload("res://scenes/combat/student_panel.gd")
const DRAGON := &"dragao_do_fim_filhote"

var _previous_player: PlayerData


func before_test() -> void:
	_previous_player = GameState.player
	GameState.player = null


func after_test() -> void:
	GameState.player = _previous_player


func _creature(species: StringName, sex: CreatureData.Sex = CreatureData.Sex.NONE) -> CreatureData:
	var c := CreatureFactory.from_species(species)
	c.sex = sex
	c.vida.max_value = 999
	c.vida.current_value = 999
	return c


func _combat(own: StringName, enemy: StringName, sex: CreatureData.Sex = CreatureData.Sex.NONE) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = "local"
	combat.forced_seed = 7
	add_child(combat)
	var players: Array[CreatureData] = [_creature(own)]
	var enemies: Array[CreatureData] = [_creature(enemy, sex)]
	combat.start_combat(players, enemies)
	return combat


func _unit(combat: Node, team: int) -> CombatUnit:
	for unit: CombatUnit in combat.state.units:
		if unit.team == team:
			return unit
	return null


func _marker(combat: Node, unit: CombatUnit) -> Polygon2D:
	return combat.cell_markers[unit.grid_pos]


func test_a_unit_with_art_shows_the_sprite_in_its_team_color() -> void:
	var combat := _combat(DRAGON, DRAGON, CreatureData.Sex.FEMALE)
	var own := _marker(combat, _unit(combat, combat.local_side))
	var enemy := _marker(combat, _unit(combat, 1 - combat.local_side))
	for marker: Polygon2D in [own, enemy]:
		assert_bool(marker.visible).is_true()
		## O quadrado deixa de se desenhar, sem levar o sprite junto.
		assert_float(marker.self_modulate.a).is_equal(0.0)
		assert_bool(marker.get_node("Art").visible).is_true()
		assert_that(marker.get_node("Art").ring_color()).is_equal(marker.color)
	## Macho/sem sexo na linha 0 olhando para a direita; fêmea inimiga, linha 1.
	assert_int(own.get_node("Art").row()).is_equal(0)
	assert_bool(own.get_node("Art").flipped()).is_false()
	assert_int(enemy.get_node("Art").row()).is_equal(1)
	assert_bool(enemy.get_node("Art").flipped()).is_true()


func test_a_unit_without_art_keeps_the_drawn_marker() -> void:
	## Toda espécie tem desenho: sem arte é só um id que o jogo não conhece.
	var combat := _combat(&"slime", &"slime")
	var unit := _unit(combat, combat.local_side)
	unit.creature.species_id = &"sem_arte"
	combat._refresh_grid_ui()
	var marker := _marker(combat, unit)
	assert_float(marker.self_modulate.a).is_equal(1.0)
	assert_bool(marker.get_node("Art").visible).is_false()


func test_the_sprite_leaves_the_cell_with_the_unit() -> void:
	var combat := _combat(DRAGON, &"slime")
	var unit := _unit(combat, combat.local_side)
	var old := _marker(combat, unit)
	var from := unit.grid_pos
	for pos: Vector2i in combat.cell_markers:
		if combat._unit_at(pos) == null and not combat.terrain_obstacles.has(pos):
			unit.grid_pos = pos
			break
	combat._refresh_grid_ui()
	assert_that(unit.grid_pos).is_not_equal(from)
	assert_bool(old.visible and old.get_node("Art").visible).is_false()
	assert_bool(_marker(combat, unit).get_node("Art").visible).is_true()


func test_student_panel_shows_the_sprite_only_with_art() -> void:
	var panel: PanelContainer = auto_free(PanelScript.new())
	add_child(panel)
	var student := StudentData.new()
	student.race_id = &"humano"
	student.student_class_id = &"espadachim"
	panel.bind(student)
	var art := panel.find_child("Art", true, false) as TextureRect
	assert_object(art.texture).is_not_null()
	student.race_id = &"gnomo"
	panel.refresh(false)
	assert_object(art.texture).is_null()
