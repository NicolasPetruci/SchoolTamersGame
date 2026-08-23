class_name CombatUnit
extends RefCounted

var creature: CreatureData
var team: int = 0
var grid_pos: Vector2i = Vector2i.ZERO
var initiative: int = 0
var has_fled: bool = false

## Raio (em celulas) de visao limpa em combate — parte do sistema de visao/
## tocha (ver player.gd:starter_torch e combat.gd:VISION_DIM_BAND/
## VISION_DARK_BAND/_vision_darkness_factor). So' usado pras unidades do
## time do jogador; alem disso a celula fica progressivamente mais escura
## pra quem esta jogando, sem esconder nada de verdade da logica do jogo.
var vision_range: int = 4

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

## Guardas (efeitos positivos do EffectCatalog) ativas nesta unidade — podem
## empilhar livremente (regra do sistema: positivos sem limite). Cada
## entrada: {"kind": EffectCatalog.Kind, "turns_left": int, "magnitude": int}.
## A logica de CADA guarda (o que ela realmente faz) mora em combat.gd
## (_apply_guard/_revert_expired_guard) — esta classe so guarda o estado.
var active_guards: Array[Dictionary] = []

## Defesas temporarias concedidas por Guardas (Resistencia Fisica/Magica/
## Arcana) — somadas as defesas permanentes da criatura (creature.defenses)
## enquanto durar. Ver combat.gd: _apply_common_defense_modifiers/_apply_arcane_modifiers.
var temp_defenses: Array[DefenseData] = []

## Regeneracao (Guarda) — cura por turno, espelhando poison_turns/poison_damage.
var regen_turns: int = 0
var regen_amount: int = 0

## O UNICO efeito negativo (Controle de Grupo/Efeito Especial) ativo nesta
## unidade agora — regra do sistema: negativos nao empilham (max 1 por vez).
## null = nenhum. Formato igual ao de active_guards quando preenchido:
## {"kind": EffectCatalog.Kind, "turns_left": int, "magnitude": int}.
## A mecanica de aplicar/tickar isso vem na proxima leva (Controles de
## Grupo/Efeitos Especiais) — por enquanto so existe pra Purificacao poder
## limpar (ver combat.gd _apply_guard, caso PURIFICACAO).
var active_negative_effect = null

## Passa 1 turno no efeito negativo ativo (se tiver); retorna o que acabou de
## expirar (pra combat.gd limpar o mecanismo por baixo, ex: poison_turns) ou
## null se nada expirou/nada estava ativo.
func tick_negative_effect_end_of_turn():
	if active_negative_effect == null:
		return null
	active_negative_effect["turns_left"] -= 1
	if active_negative_effect["turns_left"] <= 0:
		var expired = active_negative_effect
		active_negative_effect = null
		return expired
	return null

func add_guard(kind: int, turns_left: int, magnitude: int) -> Dictionary:
	var entry := {"kind": kind, "turns_left": turns_left, "magnitude": magnitude}
	active_guards.append(entry)
	return entry

func has_guard(kind: int) -> bool:
	for g in active_guards:
		if g["kind"] == kind:
			return true
	return false

## Soma a magnitude de TODAS as instancias empilhadas dessa guarda (ex: 2x
## Abencoar = bonus somado das duas).
func guard_magnitude_sum(kind: int) -> int:
	var total := 0
	for g in active_guards:
		if g["kind"] == kind:
			total += g["magnitude"]
	return total

## Remove uma unica instancia (a primeira encontrada) dessa guarda — usado
## por efeitos consumiveis como Sobrevida/Ressurreicao.
func remove_one_guard(kind: int) -> void:
	for i in active_guards.size():
		if active_guards[i]["kind"] == kind:
			active_guards.remove_at(i)
			return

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

## Espelha tick_start_of_turn(), mas pra cura (Regeneracao). Separado porque
## cura nao passa pelas mesmas regras de dano/passivas.
func tick_regen_start_of_turn() -> int:
	if regen_turns > 0:
		regen_turns -= 1
		return regen_amount
	return 0

## Chamado no fim do turno da unidade (duracao de buffs/debuffs).
func tick_end_of_turn() -> void:
	for attr in _modifiers.keys().duplicate():
		_modifiers[attr].turns_left -= 1
		if _modifiers[attr].turns_left <= 0:
			_modifiers.erase(attr)

## Passa 1 turno nas Guardas ativas; retorna as que expiraram agora, pra quem
## chamou (combat.gd) poder desfazer efeitos persistentes (ex: bonus de
## atributo maximo temporario de Sobremana/Sobrevigor/Camuflagem/Aceleracao).
func tick_guards_end_of_turn() -> Array[Dictionary]:
	for g in active_guards:
		g["turns_left"] -= 1
	var expired: Array[Dictionary] = []
	for g in active_guards.duplicate():
		if g["turns_left"] <= 0:
			expired.append(g)
			active_guards.erase(g)
	return expired

## Retorna true (e consome) se a unidade esta atordoada e deve perder o turno.
func consume_stun() -> bool:
	if stunned_turns > 0:
		stunned_turns -= 1
		return true
	return false
