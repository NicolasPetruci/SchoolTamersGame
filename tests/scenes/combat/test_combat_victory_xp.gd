extends GdUnitTestSuite
## Story 3.5 pela cena de combate de verdade: o XP da vitória (10 × nível do
## inimigo) é dividido entre todas as criaturas que entraram em campo, inclusive
## as caídas; a caída que sobe de nível volta com 1 de Vida; uma vitória com
## subida ou evolução mostra o banner e só termina a luta quando ele fecha.

const CombatScene := preload("res://scenes/combat/combat.tscn")

var _finished: Array = []


func before_test() -> void:
	_finished.clear()


func _creature(name: String) -> CreatureData:
	var c := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	c.creature_name = name
	return c


func _combat(team: Array[CreatureData]) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = "local"
	combat.forced_seed = 7
	add_child(combat)
	var enemies: Array[CreatureData] = [_creature("inimiga")]
	combat.start_combat(team, enemies)
	combat.finished.connect(func(victory: bool) -> void: _finished.append(victory))
	return combat


func _defeat_enemies(combat: Node) -> void:
	for u: CombatUnit in combat.state.units:
		if u.team == CombatState.TEAM_ENEMY:
			u.creature.vida.current_value = 0


func _log_has(combat: Node, text: String) -> bool:
	for line in combat.log_lines:
		if str(line).contains(text):
			return true
	return false


func test_xp_is_split_among_used_creatures_including_fallen() -> void:
	var a := _creature("Breu")
	var b := _creature("Maré")
	var team: Array[CreatureData] = [a, b]
	var combat := _combat(team)
	## Maré entrou em campo (troca) e caiu antes da vitória.
	combat.state.player_creatures_used[b] = true
	b.vida.current_value = 0
	var xp_a := a.current_xp
	var xp_b := b.current_xp
	var enemy_level: int = combat.state.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_ENEMY)[0].creature.level
	var share := XpCurve.victory_xp(enemy_level) / 2
	_defeat_enemies(combat)
	assert_bool(combat._check_victory()).is_true()
	assert_int(a.current_xp - xp_a).is_equal(share)
	assert_int(b.current_xp - xp_b).is_equal(share)
	## Sem subir de nível, a caída continua caída e a luta acaba direto.
	assert_int(b.vida.current_value).is_equal(0)
	assert_array(_finished).is_equal([true])
	assert_object(combat.level_up_banner).is_null()


func test_fallen_creature_that_levels_up_stands_and_banner_waits() -> void:
	var a := _creature("Breu")
	var b := _creature("Maré")
	var team: Array[CreatureData] = [a, b]
	var combat := _combat(team)
	combat.state.player_creatures_used[b] = true
	b.vida.current_value = 0
	b.current_xp = XpCurve.total_for_level(b.level + 1) - 1
	var next_level := b.level + 1
	_defeat_enemies(combat)
	assert_bool(combat._check_victory()).is_true()
	assert_int(b.level).is_equal(next_level)
	assert_int(b.vida.current_value).is_equal(1)
	assert_bool(_log_has(combat, "Maré se levanta com 1 de Vida!")).is_true()
	## O banner segura o fim da luta até o jogador fechar.
	assert_array(_finished).is_empty()
	var banner: LevelUpBanner = combat.level_up_banner
	assert_object(banner).is_not_null()
	assert_bool(banner.visible).is_true()
	assert_int(banner.layer).is_greater(combat.layer)
	assert_str(banner.text()).is_equal("SUBIU DE NÍVEL! Maré → Nv %d" % next_level)
	banner.close()
	banner.close()
	assert_array(_finished).is_equal([true])


func _open_banner() -> Node:
	var a := _creature("Breu")
	var team: Array[CreatureData] = [a]
	var combat := _combat(team)
	a.current_xp = XpCurve.total_for_level(a.level + 1) - 1
	_defeat_enemies(combat)
	combat._check_victory()
	assert_array(_finished).is_empty()
	return combat


## Pelo roteamento de input de verdade (push_input), não chamando o handler:
## um botão do combate com foco pegaria o Enter antes do banner.
func test_banner_closes_with_accept_key_even_with_a_focused_button() -> void:
	var combat := _open_banner()
	var focused := Button.new()
	combat.add_child(focused)
	focused.grab_focus()
	var pressed := [0]
	focused.pressed.connect(func() -> void: pressed[0] += 1)
	var ev := InputEventAction.new()
	ev.action = &"ui_accept"
	ev.pressed = true
	get_viewport().push_input(ev)
	var release := InputEventAction.new()
	release.action = &"ui_accept"
	release.pressed = false
	get_viewport().push_input(release)
	assert_array(_finished).is_equal([true])
	## O Enter fecha o banner e não aperta o botão do combate por baixo.
	assert_int(pressed[0]).is_equal(0)


## O headless não faz picking de mouse na GUI (o controle sob o cursor fica
## null), então o clique é conferido pelo filtro do fundo (STOP: pega o clique
## antes da grade do combate) e pelo gui_input dele.
func test_banner_backdrop_takes_the_click_and_ignores_the_wheel() -> void:
	var combat := _open_banner()
	var backdrop: Control = combat.level_up_banner.backdrop()
	assert_int(backdrop.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_bool(backdrop.get_global_rect().has_point(get_viewport().get_visible_rect().size / 2.0)).is_true()
	backdrop.gui_input.emit(_mouse(MOUSE_BUTTON_WHEEL_UP))
	assert_array(_finished).is_empty()
	backdrop.gui_input.emit(_mouse(MOUSE_BUTTON_LEFT))
	assert_array(_finished).is_equal([true])


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	return ev


func test_evolution_lines_name_each_stage() -> void:
	## Do Nv 8 ao 16 numa vitória: os dois estágios, cada um com o seu nome.
	var lobo := CreatureFactory.from_species(&"lobo_negro_do_mar", 8)
	lobo.creature_name = "Breu"
	lobo.current_xp = XpCurve.total_for_level(16) - 1
	var team: Array[CreatureData] = [lobo]
	var combat := _combat(team)
	_defeat_enemies(combat)
	combat._check_victory()
	assert_int(lobo.level).is_equal(16)
	assert_str(combat.level_up_banner.text()).is_equal("
".join([
		"SUBIU DE NÍVEL! Breu → Nv 16",
		"EVOLUIU! Breu virou Lobo Negro do Mar (Desenvolvido) (Desenvolvido)",
		"EVOLUIU! Breu virou Lobo Negro do Mar (Alfa) (Alfa)",
	]))
	assert_bool(_log_has(combat, "Breu evolui para Lobo Negro do Mar (Desenvolvido) (Desenvolvido)!")).is_true()


func test_training_fight_does_not_give_creature_xp() -> void:
	var a := _creature("Breu")
	var team: Array[CreatureData] = [a]
	var combat := _combat(team)
	assert_bool(combat.grants_creature_xp).is_true()
	combat.grants_creature_xp = false
	var xp_a := a.current_xp
	var level_a := a.level
	_defeat_enemies(combat)
	assert_bool(combat._check_victory()).is_true()
	assert_int(a.current_xp).is_equal(xp_a)
	assert_int(a.level).is_equal(level_a)
	assert_int(combat.outcome).is_equal(combat.Outcome.VITORIA)
	assert_array(_finished).is_equal([true])
	assert_object(combat.level_up_banner).is_null()


## Story 4.9, AC 4: vencer uma luta não dá moedas.
func test_victory_gives_no_coins() -> void:
	var previous := GameState.player
	var data := PlayerData.new()
	GameState.player = data
	Economy.ensure_state(data)
	var totals: Array[int] = []
	var listener := func(total: int) -> void: totals.append(total)
	GameEvents.coins_changed.connect(listener)
	var team: Array[CreatureData] = [_creature("Breu")]
	var combat := _combat(team)
	_defeat_enemies(combat)
	assert_bool(combat._check_victory()).is_true()
	GameEvents.coins_changed.disconnect(listener)
	GameState.player = previous
	assert_int(data.economy.coins).is_equal(BalanceConfig.current().starting_coins)
	assert_array(totals).is_empty()
