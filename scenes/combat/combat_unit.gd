class_name CombatUnit
extends RefCounted

var creature: CreatureData
var team: int = 0
var grid_pos: Vector2i = Vector2i.ZERO
var initiative: int = 0
var has_fled: bool = false

var stunned_turns: int = 0
var poison_turns: int = 0
var poison_damage: int = 0

## Reiniciado no comeco de cada rodada (ver EnergyPool/CreatureData.max_dodges).
var dodges_remaining: int = 0

## Ativo apos escolher "Defender"; some quando a unidade age de novo.
var is_defending: bool = false

## Acumulo de dano extra (Rei do Fim): sobe quando apanha de um tipo que virou
## imunidade. Dura o combate inteiro (nao reseta por turno/rodada).
var rage_bonus_percent: float = 0.0

var _modifiers: Dictionary = {}

func is_alive() -> bool:
	return creature.is_alive() and not has_fled

func get_attribute(attr: CombatAttributes.AttributeType) -> int:
	var base := creature.attributes.get_value(attr)
	if _modifiers.has(attr):
		base += _modifiers[attr].amount
	return base

func apply_modifier(attr: CombatAttributes.AttributeType, amount: int, turns: int) -> void:
	_modifiers[attr] = {"amount": amount, "turns_left": turns}

## Chamado no inicio do turno da unidade. Retorna o dano de veneno pendente
## (0 se nao tiver) — o chamador aplica via Combat._deal_damage() pra
## respeitar passivas como Portal do Fim.
func tick_start_of_turn() -> int:
	if poison_turns > 0:
		poison_turns -= 1
		return poison_damage
	return 0

## Chamado no fim do turno da unidade (duracao de buffs/debuffs).
func tick_end_of_turn() -> void:
	for attr in _modifiers.keys().duplicate():
		_modifiers[attr].turns_left -= 1
		if _modifiers[attr].turns_left <= 0:
			_modifiers.erase(attr)

## Retorna true (e consome) se a unidade esta atordoada e deve perder o turno.
func consume_stun() -> bool:
	if stunned_turns > 0:
		stunned_turns -= 1
		return true
	return false
