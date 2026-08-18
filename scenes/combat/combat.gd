extends CanvasLayer

signal finished(victory: bool)

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1
const CELL_SIZE := 48
const EFFECT_DURATION_TURNS := 3
const MAX_LOG_LINES := 8

@export var grid_size: Vector2i = Vector2i(8, 6)

var units: Array[CombatUnit] = []
var turn_order: Array[CombatUnit] = []
var turn_index: int = -1
var round_number: int = 0
var current_unit: CombatUnit
var moved_this_turn: bool = false

var pending_mode: String = ""
var pending_attack: AttackData
var pending_ability: AbilityData

var grid_container: GridContainer
var cell_buttons: Dictionary = {}
var action_panel: VBoxContainer
var log_label: Label
var turn_label: Label
var log_lines: Array[String] = []

const MAX_PLAYER_BONUS_ACTIONS := 3
var player_bonus_actions_remaining := MAX_PLAYER_BONUS_ACTIONS
var player_actions_btn: Button
var player_action_panel: VBoxContainer

func _ready() -> void:
	_build_ui()

func start_combat(player_creatures: Array[CreatureData], enemy_creatures: Array[CreatureData]) -> void:
	units.clear()
	log_lines.clear()

	var player_corners := [Vector2i(0, 0), Vector2i(0, 2), Vector2i(0, 4)]
	var enemy_corners := [Vector2i(grid_size.x - 1, 0), Vector2i(grid_size.x - 1, 2), Vector2i(grid_size.x - 1, 4)]

	for i in player_creatures.size():
		var u := CombatUnit.new()
		u.creature = player_creatures[i]
		u.team = TEAM_PLAYER
		u.grid_pos = player_corners[i % player_corners.size()]
		units.append(u)

	for i in enemy_creatures.size():
		var u := CombatUnit.new()
		u.creature = enemy_creatures[i]
		u.team = TEAM_ENEMY
		u.grid_pos = enemy_corners[i % enemy_corners.size()]
		units.append(u)

	_roll_initiative()
	turn_index = -1
	round_number = 1
	player_bonus_actions_remaining = MAX_PLAYER_BONUS_ACTIONS
	for u in units:
		u.dodges_remaining = u.creature.max_dodges
		u.is_defending = false
	_start_next_turn()

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.05, 0.05, 0.08, 1.0)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	turn_label = Label.new()
	turn_label.position = Vector2(20, 12)
	add_child(turn_label)

	grid_container = GridContainer.new()
	grid_container.columns = grid_size.x
	grid_container.position = Vector2(20, 50)
	add_child(grid_container)

	for y in grid_size.y:
		for x in grid_size.x:
			var pos := Vector2i(x, y)
			var button := Button.new()
			button.custom_minimum_size = Vector2(CELL_SIZE, CELL_SIZE)
			button.pressed.connect(_on_cell_pressed.bind(pos))
			grid_container.add_child(button)
			cell_buttons[pos] = button

	action_panel = VBoxContainer.new()
	action_panel.position = Vector2(20 + grid_size.x * (CELL_SIZE + 4) + 20, 50)
	action_panel.custom_minimum_size = Vector2(220, 0)
	add_child(action_panel)

	var player_actions_x := 20 + grid_size.x * (CELL_SIZE + 4) + 20 + 240

	player_actions_btn = Button.new()
	player_actions_btn.position = Vector2(player_actions_x, 12)
	player_actions_btn.pressed.connect(_show_player_actions_menu)
	add_child(player_actions_btn)

	player_action_panel = VBoxContainer.new()
	player_action_panel.position = Vector2(player_actions_x, 50)
	player_action_panel.custom_minimum_size = Vector2(220, 0)
	add_child(player_action_panel)

	log_label = Label.new()
	log_label.position = Vector2(20, 50 + grid_size.y * (CELL_SIZE + 4) + 20)
	log_label.custom_minimum_size = Vector2(760, 160)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(log_label)

func _log(text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > MAX_LOG_LINES:
		log_lines.pop_front()
	log_label.text = "\n".join(log_lines)

func _roll_initiative() -> void:
	for u in units:
		u.initiative = Dice.roll(20) + u.get_attribute(CombatAttributes.AttributeType.SENTIDOS)
	turn_order = units.duplicate()
	turn_order.sort_custom(func(a, b): return a.initiative > b.initiative)

	var order_text := "Ordem de turno: "
	var parts: Array[String] = []
	for u in turn_order:
		parts.append("%s(%d)" % [u.creature.creature_name, u.initiative])
	_log(order_text + ", ".join(parts))

func _start_next_turn() -> void:
	if _check_victory():
		return

	var wrapped := false
	var attempts := 0
	while attempts <= turn_order.size():
		if turn_index == turn_order.size() - 1:
			wrapped = true
		turn_index = (turn_index + 1) % turn_order.size()
		current_unit = turn_order[turn_index]
		attempts += 1
		if current_unit.is_alive():
			break

	if not current_unit.is_alive():
		return

	if wrapped:
		_start_new_round()

	current_unit.is_defending = false

	var poison_dmg := current_unit.tick_start_of_turn()
	if poison_dmg > 0:
		_log("%s sofre %d de dano de veneno." % [current_unit.creature.creature_name, poison_dmg])
		_deal_damage(current_unit, poison_dmg)
	if not current_unit.is_alive():
		if current_unit.creature.is_alive():
			_log("%s escapou da batalha antes do veneno terminar o servico." % current_unit.creature.creature_name)
		else:
			_log("%s sucumbiu ao veneno." % current_unit.creature.creature_name)
		_start_next_turn()
		return

	if current_unit.consume_stun():
		_log("%s esta atordoado e perde o turno." % current_unit.creature.creature_name)
		current_unit.tick_end_of_turn()
		_start_next_turn()
		return

	moved_this_turn = false
	pending_mode = ""
	_log("--- Turno de %s ---" % current_unit.creature.creature_name)
	_refresh_grid_ui()

	if current_unit.team == TEAM_ENEMY:
		_run_ai_turn()
	else:
		_show_action_menu()

func _start_new_round() -> void:
	round_number += 1
	for u in units:
		u.dodges_remaining = u.creature.max_dodges
	_log("--- Rodada %d ---" % round_number)

func _check_victory() -> bool:
	var player_alive := false
	var enemy_alive := false
	for u in units:
		if u.is_alive():
			if u.team == TEAM_PLAYER:
				player_alive = true
			else:
				enemy_alive = true

	if not player_alive:
		_log("Voce perdeu a luta...")
		for child in action_panel.get_children():
			child.queue_free()
		finished.emit(false)
		return true

	if not enemy_alive:
		_log("Vitoria!")
		_apply_victory_xp()
		for child in action_panel.get_children():
			child.queue_free()
		finished.emit(true)
		return true

	return false

const XP_PERCENT_OF_ENEMY_LEVEL_REQUIREMENT := 0.1

## Cada criatura do jogador que sobreviveu ganha XP pelos inimigos derrotados.
## Um inimigo de nivel N vale 10% do XP que o nivel N exige (ex: nivel 1 =
## 10% de 100 = 10 XP), somado entre todos os inimigos da luta.
func _apply_victory_xp() -> void:
	var total_xp := 0
	for u in units:
		if u.team == TEAM_ENEMY:
			total_xp += int(round(CreatureData.xp_required_for_level(u.creature.level) * XP_PERCENT_OF_ENEMY_LEVEL_REQUIREMENT))

	if total_xp <= 0:
		return

	for u in units:
		if u.team == TEAM_PLAYER and u.is_alive():
			var levels_gained := u.creature.add_xp(total_xp)
			if levels_gained > 0:
				var msg := "%s ganha %d XP e sobe para o nivel %d!" % [u.creature.creature_name, total_xp, u.creature.level]
				if u.creature.pending_attribute_points > 0:
					msg += " Tem ponto(s) de atributo pra distribuir!"
				_log(msg)
				for stage_label in u.creature.last_evolutions:
					_log("%s evolui para %s (%s)!" % [u.creature.creature_name, u.creature.species, stage_label])
			else:
				_log("%s ganha %d XP." % [u.creature.creature_name, total_xp])

func _refresh_grid_ui() -> void:
	for pos in cell_buttons.keys():
		var button: Button = cell_buttons[pos]
		var occupant := _unit_at(pos)
		if occupant != null:
			button.text = "%s\n%d/%d" % [
				occupant.creature.creature_name.left(6),
				occupant.creature.vida.current_value,
				occupant.creature.vida.max_value,
			]
			button.modulate = Color(0.45, 0.7, 1.0) if occupant.team == TEAM_PLAYER else Color(1.0, 0.45, 0.45)
		else:
			button.text = ""
			button.modulate = Color(1, 1, 1)

	if current_unit != null:
		turn_label.text = "Turno de %s (%s)" % [
			current_unit.creature.creature_name,
			"Jogador" if current_unit.team == TEAM_PLAYER else "Inimigo",
		]

	_update_player_actions_button()

## As acoes de jogador (ex: usar item da bolsa) sao bonus: nao consomem o
## turno, so podem ser usadas no turno do jogador, e tem um limite total pra
## luta inteira (nao reseta por turno/rodada).
func _update_player_actions_button() -> void:
	player_actions_btn.text = "Acoes de Jogador (%d/%d)" % [player_bonus_actions_remaining, MAX_PLAYER_BONUS_ACTIONS]
	var is_player_turn := current_unit != null and current_unit.team == TEAM_PLAYER
	player_actions_btn.disabled = player_bonus_actions_remaining <= 0 or not is_player_turn

func _close_player_actions_menu() -> void:
	for child in player_action_panel.get_children():
		child.queue_free()

func _show_player_actions_menu() -> void:
	if current_unit == null or current_unit.team != TEAM_PLAYER or player_bonus_actions_remaining <= 0:
		return

	for child in player_action_panel.get_children():
		child.queue_free()

	var bag_btn := Button.new()
	bag_btn.text = "Acessar Bolsa"
	bag_btn.pressed.connect(_open_bag_for_item_use)
	player_action_panel.add_child(bag_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.pressed.connect(_close_player_actions_menu)
	player_action_panel.add_child(cancel_btn)

func _open_bag_for_item_use() -> void:
	for child in player_action_panel.get_children():
		child.queue_free()

	var inventory: InventoryData = GameState.player.inventory
	if inventory.healing_items.is_empty():
		var lbl := Label.new()
		lbl.text = "Nenhum item de cura na bolsa."
		player_action_panel.add_child(lbl)
	else:
		for stack in inventory.healing_items:
			var btn := Button.new()
			btn.text = "%s x%d" % [stack.item.item_name, stack.quantity]
			btn.pressed.connect(_use_item_stack.bind(stack))
			player_action_panel.add_child(btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.pressed.connect(_close_player_actions_menu)
	player_action_panel.add_child(cancel_btn)

## Usa um item de cura na criatura do jogador que esta com o turno ativo.
## Nao consome o turno — o jogador continua podendo mover/agir normalmente
## (ou usar outra acao de jogador, se ainda tiver saldo).
func _use_item_stack(stack: ItemStackData) -> void:
	var healing_item := stack.item as HealingItemData
	if healing_item == null or current_unit == null:
		return

	var magnitude := healing_item.effect.magnitude
	if healing_item.effect.uses_dice:
		magnitude = Dice.roll(healing_item.effect.magnitude)

	_apply_effect(current_unit.creature.creature_name, healing_item.item_name, healing_item.effect.effect_type, magnitude, current_unit)

	stack.quantity -= 1
	if stack.quantity <= 0:
		GameState.player.inventory.healing_items.erase(stack)

	player_bonus_actions_remaining -= 1
	_close_player_actions_menu()
	_update_player_actions_button()

func _show_action_menu() -> void:
	pending_mode = ""
	for child in action_panel.get_children():
		child.queue_free()

	var move_btn := Button.new()
	move_btn.text = "Mover (%d)" % current_unit.creature.movement
	move_btn.disabled = moved_this_turn
	move_btn.pressed.connect(_enter_move_mode)
	action_panel.add_child(move_btn)

	var basic_btn := Button.new()
	basic_btn.text = "Ataque Basico"
	basic_btn.pressed.connect(_enter_target_mode.bind(null))
	action_panel.add_child(basic_btn)

	for attack in current_unit.creature.attacks:
		var btn := Button.new()
		btn.text = "%s (%s %d)" % [attack.attack_name, _cost_type_name(attack.cost_type), attack.cost_amount]
		btn.disabled = not _has_enough_resource(current_unit, attack.cost_type, attack.cost_amount)
		btn.pressed.connect(_enter_target_mode.bind(attack))
		action_panel.add_child(btn)

	if current_unit.creature.special_ability != null:
		var ability := current_unit.creature.special_ability
		var ab_btn := Button.new()
		ab_btn.text = "%s [Especial]" % ability.ability_name
		ab_btn.pressed.connect(_enter_ability_target_mode)
		action_panel.add_child(ab_btn)

	var defend_btn := Button.new()
	defend_btn.text = "Defender"
	defend_btn.pressed.connect(_use_defend)
	action_panel.add_child(defend_btn)

	var flee_btn := Button.new()
	flee_btn.text = "Fugir"
	flee_btn.pressed.connect(_try_flee)
	action_panel.add_child(flee_btn)

	var pass_btn := Button.new()
	pass_btn.text = "Passar Turno"
	pass_btn.pressed.connect(_end_action)
	action_panel.add_child(pass_btn)

func _enter_move_mode() -> void:
	pending_mode = "move"
	_log("Selecione uma celula (ate %d quadrados)." % current_unit.creature.movement)

func _enter_target_mode(attack: AttackData) -> void:
	pending_mode = "target_attack"
	pending_attack = attack
	_log("Selecione um alvo.")

func _enter_ability_target_mode() -> void:
	pending_mode = "target_ability"
	pending_ability = current_unit.creature.special_ability
	_log("Selecione um alvo para %s." % pending_ability.ability_name)

func _on_cell_pressed(pos: Vector2i) -> void:
	if current_unit == null or current_unit.team != TEAM_PLAYER:
		return

	match pending_mode:
		"move":
			if moved_this_turn or _unit_at(pos) != null:
				return
			if _grid_distance(current_unit.grid_pos, pos) > current_unit.creature.movement:
				_log("Muito longe.")
				return
			current_unit.grid_pos = pos
			moved_this_turn = true
			pending_mode = ""
			_log("%s se move." % current_unit.creature.creature_name)
			_refresh_grid_ui()
			_show_action_menu()

		"target_attack":
			var target := _unit_at(pos)
			if target == null or not target.is_alive():
				return
			var max_range := pending_attack.range_squares if pending_attack != null else 1
			if _grid_distance(current_unit.grid_pos, pos) > max_range:
				_log("Alvo fora de alcance.")
				return
			pending_mode = ""
			if pending_attack == null:
				_use_basic_attack(target)
			else:
				_use_attack(pending_attack, target)

		"target_ability":
			var target := _unit_at(pos)
			if target == null:
				return
			if _grid_distance(current_unit.grid_pos, pos) > pending_ability.range_squares:
				_log("Alvo fora de alcance.")
				return
			pending_mode = ""
			_use_special_ability(pending_ability, target)

## Resolve se um ataque acerta o alvo, dado o "natural" (1-20) ja rolado pelo
## atacante (o chamador trata 1/20 natural do ATACANTE antes de chegar aqui).
## Consome a esquiva do alvo se ele tiver. Sem esquivas restantes na rodada:
## acerta automatico. Com esquivas e "Defender" ativo: rolagem opostas
## (atacante vs 1d20+Resistencia do alvo, que tambem testa 1/20 natural).
## Caso contrario: atacante precisa alcancar a Classe de Esquiva do alvo.
func _resolve_attack_hit(natural: int, attacker: CombatUnit, target: CombatUnit, attack_attribute: CombatAttributes.AttributeType) -> bool:
	var atk_roll := natural + attacker.get_attribute(attack_attribute)

	if target.dodges_remaining <= 0:
		_log("%s ja esgotou as esquivas da rodada e e atingido em cheio." % target.creature.creature_name)
		return true

	target.dodges_remaining -= 1

	if target.is_defending:
		var def_natural := Dice.roll(20)
		if def_natural == 1:
			_log("%s tira 1 na defesa — falha critica, o ataque acerta em cheio!" % target.creature.creature_name)
			return true
		if def_natural == 20:
			_log("%s tira 20 na defesa — bloqueio perfeito!" % target.creature.creature_name)
			return false
		var def_roll := def_natural + target.get_attribute(CombatAttributes.AttributeType.RESISTENCIA)
		return atk_roll >= def_roll
	else:
		return atk_roll >= target.creature.dodge_class

## Ponto central de aplicacao de dano de combate. Toda fonte de dano (ataques,
## contra-ataques, veneno) passa por aqui, pra respeitar passivas de evolucao
## como Portal do Fim (escapar de um golpe fatal).
func _deal_damage(target: CombatUnit, amount: int) -> void:
	if amount <= 0 or not target.is_alive():
		return

	var would_die := target.creature.vida.current_value - amount <= 0
	if would_die and _get_passive_kind(target.creature) == PassiveTraitData.Kind.PORTAL_DO_FIM:
		var roll := Dice.roll(20)
		if roll > target.creature.passive_trait.escape_dc:
			target.has_fled = true
			_log("%s ativa Portal do Fim e escapa da batalha com vida! (rolou %d)" % [target.creature.creature_name, roll])
			_refresh_grid_ui()
			return
		else:
			_log("%s tenta escapar pelo Portal do Fim mas falha! (rolou %d)" % [target.creature.creature_name, roll])

	target.creature.vida.modify(-amount)

func _get_passive_kind(creature: CreatureData) -> int:
	if creature.passive_trait == null:
		return -1
	return creature.passive_trait.kind

## Rei do Fim: dano de saida aumentado pelo acumulo de furia daquela unidade.
## Nao afeta dano ja zerado (imunidade continua zerando).
func _apply_rage_bonus(damage: int, unit: CombatUnit) -> int:
	if damage <= 0 or unit.rage_bonus_percent <= 0.0:
		return damage
	return maxi(1, int(round(damage * (1.0 + unit.rage_bonus_percent))))

## Garras do Fim: recupera 25% (configuravel) do maximo de cada energia.
func _refund_all_energy(creature: CreatureData, percent: float) -> void:
	for stat in [creature.energia.mana, creature.energia.ki, creature.energia.usos, creature.energia.runas, creature.energia.bruxarias, creature.energia.feiticarias]:
		stat.modify(int(round(stat.max_value * percent)))

## Ataque basico normalmente usa Combate. Garras do Fim troca por Combate,
## Fortuna ou Magia — o que for maior.
func _get_basic_attack_attribute_value(unit: CombatUnit) -> int:
	if _get_passive_kind(unit.creature) == PassiveTraitData.Kind.GARRAS_DO_FIM:
		var combate := unit.get_attribute(CombatAttributes.AttributeType.COMBATE)
		var fortuna := unit.get_attribute(CombatAttributes.AttributeType.FORTUNA)
		var magia := unit.get_attribute(CombatAttributes.AttributeType.MAGIA)
		return maxi(combate, maxi(fortuna, magia))
	return unit.get_attribute(CombatAttributes.AttributeType.COMBATE)

## Ataque garantido usado como punicao de 1 natural: sem esquiva, sem tipo, sem custo.
func _guaranteed_counter_attack(beneficiary: CombatUnit, victim: CombatUnit) -> void:
	if beneficiary == null or not beneficiary.is_alive() or not victim.is_alive():
		return
	var attr_value := _get_basic_attack_attribute_value(beneficiary)
	var dmg := _apply_rage_bonus(attr_value if attr_value > 0 else 1, beneficiary)
	_deal_damage(victim, dmg)
	_log("%s aproveita a falha critica e acerta um ataque garantido em %s (%d de dano)." % [beneficiary.creature.creature_name, victim.creature.creature_name, dmg])
	_refresh_grid_ui()

func _use_basic_attack(target: CombatUnit) -> void:
	var natural := Dice.roll(20)
	var attr_value := _get_basic_attack_attribute_value(current_unit)

	if natural == 1:
		_log("%s tira 1 no ataque basico — falha critica!" % current_unit.creature.creature_name)
		_guaranteed_counter_attack(target, current_unit)
		_end_action()
		return

	if natural == 20:
		var dmg := _apply_rage_bonus((attr_value if attr_value > 0 else 1) * 2, current_unit)
		_deal_damage(target, dmg)
		_log("%s tira 20 — acerto critico garantido no ataque basico em %s (%d de dano)!" % [current_unit.creature.creature_name, target.creature.creature_name, dmg])
		_on_basic_attack_hit(current_unit, target)
		_refresh_grid_ui()
		_end_action()
		return

	if _resolve_attack_hit(natural, current_unit, target, CombatAttributes.AttributeType.COMBATE):
		var dmg := _apply_rage_bonus(attr_value if attr_value > 0 else 1, current_unit)
		_deal_damage(target, dmg)
		_log("%s acerta um ataque basico em %s (%d de dano)." % [current_unit.creature.creature_name, target.creature.creature_name, dmg])
		_on_basic_attack_hit(current_unit, target)
	else:
		_log("%s erra o ataque em %s." % [current_unit.creature.creature_name, target.creature.creature_name])
	_refresh_grid_ui()
	_end_action()

## Garras do Fim: abater um alvo com ataque basico recupera energia.
func _on_basic_attack_hit(attacker: CombatUnit, target: CombatUnit) -> void:
	if not target.creature.is_alive() and _get_passive_kind(attacker.creature) == PassiveTraitData.Kind.GARRAS_DO_FIM:
		_refund_all_energy(attacker.creature, attacker.creature.passive_trait.energy_refund_percent)
		_log("%s abate %s e recupera energia (Garras do Fim)." % [attacker.creature.creature_name, target.creature.creature_name])

## Ataque basico nunca usa tipo (sempre neutro). Ja um ataque com "has_damage_type"
## ganha +25% se bater com um dos tipos da propria criatura (mesmo tipo/STAB), e
## ainda sofre a vantagem/resistencia/imunidade normal do tipo contra o alvo.
## Rei do Fim converte uma fraqueza (Vantagem) do alvo em Imunidade, e cada vez
## que isso acontece o alvo acumula furia (dano de saida futuro maior).
## Retorna {"damage": int, "notes": PackedStringArray} pra poder logar o motivo.
func _apply_attack_type_modifiers(base_damage: int, attacker: CombatUnit, target: CombatUnit, attack: AttackData) -> Dictionary:
	if not attack.has_damage_type:
		return {"damage": maxi(1, base_damage), "notes": PackedStringArray()}

	var multiplier := 1.0
	var notes := PackedStringArray()

	if attacker.creature.types.has(attack.damage_type):
		multiplier *= 1.25
		notes.append("mesmo tipo (+25%)")

	var rei_do_fim := _get_passive_kind(target.creature) == PassiveTraitData.Kind.REI_DO_FIM

	for d in target.creature.types:
		var relation := CreatureType.get_relation(attack.damage_type, d)

		if rei_do_fim and relation == CreatureType.Relation.VANTAGEM:
			relation = CreatureType.Relation.IMUNE
			var trait_data := target.creature.passive_trait
			target.rage_bonus_percent = minf(target.rage_bonus_percent + trait_data.rage_increment_percent, trait_data.rage_cap_percent)
			notes.append("%s vira imunidade em %s (Rei do Fim) e fica com +%d%% de dano (total %d%%)" % [
				target.creature.creature_name,
				CreatureType.type_name(attack.damage_type),
				int(trait_data.rage_increment_percent * 100),
				int(target.rage_bonus_percent * 100),
			])

		multiplier *= CreatureType.get_multiplier(relation)
		match relation:
			CreatureType.Relation.VANTAGEM:
				notes.append("%s e fraco a %s (+50%%)" % [target.creature.creature_name, CreatureType.type_name(attack.damage_type)])
			CreatureType.Relation.RESISTENCIA:
				notes.append("%s resiste a %s (-50%%)" % [target.creature.creature_name, CreatureType.type_name(attack.damage_type)])
			CreatureType.Relation.IMUNE:
				if not rei_do_fim:
					notes.append("%s e imune a %s" % [target.creature.creature_name, CreatureType.type_name(attack.damage_type)])

	if multiplier <= 0.0:
		return {"damage": 0, "notes": notes}
	return {"damage": maxi(1, int(round(base_damage * multiplier))), "notes": notes}

func _format_notes(notes: PackedStringArray) -> String:
	if notes.is_empty():
		return ""
	return " [%s]" % ", ".join(notes)

func _use_attack(attack: AttackData, target: CombatUnit) -> void:
	if not _has_enough_resource(current_unit, attack.cost_type, attack.cost_amount):
		_log("Recursos insuficientes para %s." % attack.attack_name)
		_show_action_menu()
		return

	var natural := Dice.roll(20)

	if natural == 1:
		_spend_resource(current_unit, attack.cost_type, attack.cost_amount)
		_log("%s tira 1 usando %s — falha critica!" % [current_unit.creature.creature_name, attack.attack_name])
		_guaranteed_counter_attack(target, current_unit)
		_end_action()
		return

	if natural == 20:
		var base_dmg := Dice.roll(attack.damage_dice) + maxi(current_unit.get_attribute(attack.attribute_used), 0)
		var result := _apply_attack_type_modifiers(base_dmg, current_unit, target, attack)
		var dmg: int = _apply_rage_bonus(int(result["damage"]) * 2, current_unit)
		_deal_damage(target, dmg)
		var suffix := _format_notes(result["notes"])
		_log("%s tira 20 — acerto critico gratuito e garantido com %s em %s (%d de dano)%s!" % [current_unit.creature.creature_name, attack.attack_name, target.creature.creature_name, dmg, suffix])
		_refresh_grid_ui()
		_end_action()
		return

	_spend_resource(current_unit, attack.cost_type, attack.cost_amount)

	if _resolve_attack_hit(natural, current_unit, target, attack.attribute_used):
		var base_dmg := Dice.roll(attack.damage_dice) + maxi(current_unit.get_attribute(attack.attribute_used), 0)
		var result := _apply_attack_type_modifiers(base_dmg, current_unit, target, attack)
		var dmg: int = _apply_rage_bonus(int(result["damage"]), current_unit)
		var suffix := _format_notes(result["notes"])
		_deal_damage(target, dmg)
		if dmg == 0:
			_log("%s usa %s, mas %s e imune a esse tipo!%s" % [current_unit.creature.creature_name, attack.attack_name, target.creature.creature_name, suffix])
		else:
			_log("%s usa %s em %s (%d de dano)%s." % [current_unit.creature.creature_name, attack.attack_name, target.creature.creature_name, dmg, suffix])
	else:
		_log("%s usa %s mas erra." % [current_unit.creature.creature_name, attack.attack_name])
	_refresh_grid_ui()
	_end_action()

func _use_defend() -> void:
	current_unit.is_defending = true
	_log("%s entra em posicao de defesa (usara Resistencia contra ataques ate agir de novo)." % current_unit.creature.creature_name)
	_end_action()

## Aplica um efeito da lista compartilhada (Guarda/Efeito Negativo/Controle)
## com um valor final ja resolvido (chamador rola o dado se for o caso).
## Usado tanto pela habilidade especial da criatura quanto por itens.
func _apply_effect(user_name: String, source_label: String, effect_type: EffectData.EffectType, magnitude: int, target: CombatUnit) -> void:
	match effect_type:
		EffectData.EffectType.CURA:
			target.creature.vida.modify(magnitude)
			_log("%s usa %s e cura %d de vida em %s." % [user_name, source_label, magnitude, target.creature.creature_name])
		EffectData.EffectType.BUFF_ATAQUE:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, magnitude, EFFECT_DURATION_TURNS)
			_log("%s usa %s: +%d de Combate em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, EFFECT_DURATION_TURNS])
		EffectData.EffectType.DEBUFF_ATAQUE:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, EFFECT_DURATION_TURNS)
			_log("%s usa %s: -%d de Combate em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, EFFECT_DURATION_TURNS])
		EffectData.EffectType.BUFF_DEFESA:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, magnitude, EFFECT_DURATION_TURNS)
			_log("%s usa %s: +%d de Resistencia em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, EFFECT_DURATION_TURNS])
		EffectData.EffectType.DEBUFF_DEFESA:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, -magnitude, EFFECT_DURATION_TURNS)
			_log("%s usa %s: -%d de Resistencia em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, EFFECT_DURATION_TURNS])
		EffectData.EffectType.ATORDOAR:
			target.stunned_turns += 1
			_log("%s usa %s e atordoa %s." % [user_name, source_label, target.creature.creature_name])
		EffectData.EffectType.ENVENENAR:
			target.poison_turns += EFFECT_DURATION_TURNS
			target.poison_damage = magnitude
			_log("%s usa %s e envenena %s." % [user_name, source_label, target.creature.creature_name])

	_refresh_grid_ui()

func _use_special_ability(ability: AbilityData, target: CombatUnit) -> void:
	_apply_effect(current_unit.creature.creature_name, ability.ability_name, ability.effect, ability.magnitude, target)
	_end_action()

func _try_flee() -> void:
	var roll := Dice.roll(20)
	if roll == 1:
		_log("%s tira 1 tentando fugir — falha critica!" % current_unit.creature.creature_name)
		_guaranteed_counter_attack(_closest_enemy_of(current_unit), current_unit)
	elif roll == 20:
		current_unit.has_fled = true
		_log("%s tira 20 e foge do combate com sucesso garantido!" % current_unit.creature.creature_name)
	elif roll > 10:
		current_unit.has_fled = true
		_log("%s fugiu do combate! (rolou %d)" % [current_unit.creature.creature_name, roll])
	else:
		_log("%s tentou fugir mas falhou. (rolou %d)" % [current_unit.creature.creature_name, roll])
	_end_action()

func _end_action() -> void:
	for child in action_panel.get_children():
		child.queue_free()
	if current_unit != null:
		current_unit.tick_end_of_turn()
	_start_next_turn()

func _run_ai_turn() -> void:
	var target := _closest_enemy_of(current_unit)
	if target == null:
		_end_action()
		return

	var dist := _grid_distance(current_unit.grid_pos, target.grid_pos)
	if dist > 1:
		current_unit.grid_pos = _step_towards(current_unit.grid_pos, target.grid_pos, current_unit.creature.movement)
		_log("%s se aproxima." % current_unit.creature.creature_name)
		_refresh_grid_ui()
		dist = _grid_distance(current_unit.grid_pos, target.grid_pos)

	if dist <= 1:
		_use_basic_attack(target)
	else:
		_end_action()

func _closest_enemy_of(unit: CombatUnit) -> CombatUnit:
	var best: CombatUnit = null
	var best_dist := 9999
	for u in units:
		if u.team != unit.team and u.is_alive():
			var d := _grid_distance(unit.grid_pos, u.grid_pos)
			if d < best_dist:
				best_dist = d
				best = u
	return best

func _step_towards(from: Vector2i, to: Vector2i, max_steps: int) -> Vector2i:
	var pos := from
	for i in max_steps:
		if pos == to:
			break
		var dx := clampi(to.x - pos.x, -1, 1)
		var dy := clampi(to.y - pos.y, -1, 1)
		var next_pos := pos + Vector2i(dx, dy)
		if next_pos == to or _unit_at(next_pos) != null:
			break
		pos = next_pos
	return pos

func _grid_distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))

func _unit_at(pos: Vector2i) -> CombatUnit:
	for u in units:
		if u.is_alive() and u.grid_pos == pos:
			return u
	return null

func _get_resource_stat(unit: CombatUnit, cost_type: AttackData.CostType) -> Stat:
	match cost_type:
		AttackData.CostType.VIGOR: return unit.creature.vigor
		AttackData.CostType.MANA: return unit.creature.energia.mana
		AttackData.CostType.KI: return unit.creature.energia.ki
		AttackData.CostType.USOS: return unit.creature.energia.usos
		AttackData.CostType.RUNAS: return unit.creature.energia.runas
		AttackData.CostType.BRUXARIAS: return unit.creature.energia.bruxarias
		AttackData.CostType.FEITICARIAS: return unit.creature.energia.feiticarias
		_: return null

func _has_enough_resource(unit: CombatUnit, cost_type: AttackData.CostType, amount: int) -> bool:
	var stat := _get_resource_stat(unit, cost_type)
	return stat == null or stat.current_value >= amount

func _spend_resource(unit: CombatUnit, cost_type: AttackData.CostType, amount: int) -> void:
	var stat := _get_resource_stat(unit, cost_type)
	if stat != null:
		stat.modify(-amount)

func _cost_type_name(cost_type: AttackData.CostType) -> String:
	match cost_type:
		AttackData.CostType.NENHUM: return "Gratis"
		AttackData.CostType.VIGOR: return "Vigor"
		AttackData.CostType.MANA: return "Mana"
		AttackData.CostType.KI: return "Ki"
		AttackData.CostType.USOS: return "Usos"
		AttackData.CostType.RUNAS: return "Runas"
		AttackData.CostType.BRUXARIAS: return "Bruxarias"
		AttackData.CostType.FEITICARIAS: return "Feiticarias"
		_: return ""
