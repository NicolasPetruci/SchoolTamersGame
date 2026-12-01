class_name RaceBonus
extends RefCounted
## Regra pura dos bônus de raça na criação do aluno (Story 2.1). Os fixos da
## raça mais as escolhas do jogador: +1 em cada atributo de `plus_choices`
## (diferentes entre si) e −1 em cada um de `minus_choices`. O −1 à escolha
## pode cair num atributo que recebeu + (decisão do Project Lead, 2026-11-30).


## "" se as escolhas servem para a raça; senão, a chave de tradução do motivo.
static func validate(race: RaceData, plus_choices: Array, minus_choices: Array) -> String:
	if race == null:
		return "CREATION.ERR_NO_RACE"
	if plus_choices.size() != race.choice_plus_count:
		return "CREATION.ERR_PLUS_COUNT"
	if minus_choices.size() != race.choice_minus_count:
		return "CREATION.ERR_MINUS_COUNT"
	var valid := CombatAttributes.AttributeType.values()
	var seen := {}
	for attr in plus_choices:
		if not valid.has(attr):
			return "CREATION.ERR_ATTRIBUTE"
		if seen.has(attr):
			return "CREATION.ERR_PLUS_REPEATED"
		seen[attr] = true
	for attr in minus_choices:
		if not valid.has(attr):
			return "CREATION.ERR_ATTRIBUTE"
	return ""


## AttributeType → variação total (pode ser 0, quando o −1 cai sobre um +1).
## Chamar só depois de validate() == "".
static func deltas(race: RaceData, plus_choices: Array, minus_choices: Array) -> Dictionary:
	var result := {}
	for attr in race.fixed_bonuses:
		result[attr] = result.get(attr, 0) + int(race.fixed_bonuses[attr])
	for attr in race.fixed_penalties:
		result[attr] = result.get(attr, 0) - int(race.fixed_penalties[attr])
	for attr in plus_choices:
		result[attr] = result.get(attr, 0) + 1
	for attr in minus_choices:
		result[attr] = result.get(attr, 0) - 1
	return result


## Aplica os deltas (respeitando os limites de CombatAttributes).
static func apply(attributes: CombatAttributes, race_deltas: Dictionary) -> void:
	for attr in race_deltas:
		attributes.add_value(attr, race_deltas[attr])
