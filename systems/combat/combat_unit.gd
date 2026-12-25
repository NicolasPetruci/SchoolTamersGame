class_name CombatUnit
extends RefCounted

const EquipmentServiceScript := preload("res://systems/progression/equipment_service.gd")

var creature: CreatureData
var team: int = 0
var grid_pos: Vector2i = Vector2i.ZERO
var initiative: int = 0
var has_fled: bool = false

## Selvagem que passou para o lado do jogador (Story 5.4). `team` fica igual ao
## do jogador (ela mira e é mirada como aliada), mas NÃO é a criatura dele: não
## conta no fim da luta, na cura, na bolsa, nas reações, na sinergia nem no XP.
var is_helper: bool = false

## Raio (em celulas) de visao limpa em combate — parte do sistema de visao/
## tocha (ver player.gd:TORCH_ITEM e CombatArena.VISION_DIM_BAND/
## VISION_DARK_BAND/vision_factor). So' usado pras unidades do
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

## Atrapalhar do aluno (Story 2.5): valor já rolado (1d4) que sai do acerto do
## próximo golpe com d20 desta unidade; zerado nesse golpe. Estado da luta.
var hit_penalty: int = 0

## Acumulo de dano extra (Rei do Fim): sobe quando apanha de um tipo que virou
## imunidade. Dura o combate inteiro (nao reseta por turno/rodada).
var rage_bonus_percent: float = 0.0

var _modifiers: Dictionary = {}

## Guardas (efeitos positivos do EffectCatalog) ativas nesta unidade — podem
## empilhar livremente (regra do sistema: positivos sem limite). Cada
## entrada: {"kind": EffectCatalog.Kind, "turns_left": int, "magnitude": int}.
## Em Sobremana/Sobrevigor, "magnitude" e' o quanto AINDA RESTA da reserva
## (consume_reserve debita direto da entrada). A aplicacao de cada guarda mora
## no CombatEffects (_apply_guard/revert_expired_guard); os bonus derivados delas
## (esquivas, movimento, reserva) sao calculados aqui — ver effective_*().
var active_guards: Array[Dictionary] = []

## Defesas temporarias concedidas por Guardas (Resistencia Fisica/Magica/
## Arcana) — somadas as defesas permanentes da criatura (creature.defenses)
## enquanto durar. Ver CombatController.count_matching_defenses (conta as Defesas para o CombatRules.resolve_damage).
var temp_defenses: Array[DefenseData] = []

## Regeneracao (Guarda) — cura por turno, espelhando poison_turns/poison_damage.
var regen_turns: int = 0
var regen_amount: int = 0

## O UNICO efeito negativo (Controle de Grupo/Efeito Especial) ativo nesta
## unidade agora — regra do sistema: negativos nao empilham (max 1 por vez).
## null = nenhum. Formato igual ao de active_guards quando preenchido:
## {"kind": EffectCatalog.Kind, "turns_left": int, "magnitude": int}.
## Marcador do unico efeito negativo persistente (Controle de Grupo/Efeito
## Especial): {kind, turns_left, magnitude, source}. Aplicado, substituido e
## purificado no CombatEffects.
var active_negative_effect = null

## Passa 1 turno no efeito negativo ativo (se tiver); retorna o que acabou de
## expirar (pro CombatEffects limpar o mecanismo por baixo, ex: poison_turns) ou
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
			remove_guard_at(i)
			return

## Unico jeito de tirar uma guarda da lista fora da expiracao (ver tambem
## tick_guards_end_of_turn) — garante que bonus derivados dela (ex: esquiva
## extra da Camuflagem) somem junto, sem precisar de reversao nenhuma.
func remove_guard_at(index: int) -> void:
	active_guards.remove_at(index)
	_clamp_dodges_to_effective_max()

## --- Valores efetivos de combate (bonus derivados de guardas/negativo) ---
## Camuflagem/Aceleracao/Lentidao/Sobremana/Sobrevigor NUNCA escrevem no
## CreatureData (que e' a criatura domada persistente, salva em disco) — o
## bonus e' recalculado a partir de active_guards/active_negative_effect a
## cada leitura. Assim, qualquer caminho que tire a guarda/efeito da lista
## (expiracao, fim da luta, troca, guarda consumida pra resistir, Purificacao,
## substituicao de negativo) tira o bonus junto, sem reversao pareada.

## max_dodges da criatura + 1 por Camuflagem ativa (empilha).
func effective_max_dodges() -> int:
	var bonus := 0
	for g in active_guards:
		if g["kind"] == EffectCatalog.Kind.CAMUFLAGEM:
			bonus += 1
	return creature.max_dodges + bonus

## Movimento da criatura + Aceleracoes ativas - Lentidao ativa, nunca abaixo de 0.
func effective_movement() -> int:
	return maxi(0, creature.movement + movement_bonus())

## So o delta (pode ser negativo) — usado pra exibir "4 (3 +1)" na bolsa.
func movement_bonus() -> int:
	var delta := guard_magnitude_sum(EffectCatalog.Kind.ACELERACAO)
	if active_negative_effect != null and active_negative_effect["kind"] == EffectCatalog.Kind.LENTIDAO:
		delta -= int(active_negative_effect["magnitude"])
	return delta

## Reserva temporaria de Sobremana (mana) / Sobrevigor (vigor): a magnitude
## de cada entrada da guarda e' o quanto ainda resta da reserva dela.
## INTERPRETACAO PROVISORIA da regra do Son of History: a fonte so diz
## "+mana/+vigor"; aqui virou uma reserva gasta antes do recurso base, que
## some quando a guarda sai (expiracao ou descarte) e nunca mexe no maximo
## salvo da criatura. Energizacao/Revigor recarregam so o recurso base.
func reserve_total(kind: int) -> int:
	return guard_magnitude_sum(kind)

## Debita amount das reservas dessa guarda (mais antigas primeiro) e devolve
## o que FALTOU cobrir — o chamador cobra esse resto do recurso base.
## Entradas zeradas continuam ate expirar (ainda contam como "qualquer Guarda").
func consume_reserve(kind: int, amount: int) -> int:
	var remaining := amount
	for g in active_guards:
		if remaining <= 0:
			break
		if g["kind"] != kind:
			continue
		var used := mini(int(g["magnitude"]), remaining)
		g["magnitude"] -= used
		remaining -= used
	return remaining

## Camuflagem saindo (qualquer caminho) nao deixa sobrar esquiva acima do
## novo maximo efetivo.
func _clamp_dodges_to_effective_max() -> void:
	dodges_remaining = mini(dodges_remaining, effective_max_dodges())

## Zera tudo que pertence a criatura que estava nesta unidade (efeitos,
## guardas, modificadores, regeneracao, raiva, defesa) — usado quando outra
## criatura assume a mesma unidade (troca). Posicao, time e iniciativa ficam.
## Chamar DEPOIS de trocar `creature`, pra as esquivas usarem o novo maximo.
## has_fled tambem zera: quem fugiu (Portal do Fim) foi a criatura ANTERIOR —
## sem isso a substituta entraria "ja fugida" e a unidade nunca voltaria a agir.
func reset_battle_state() -> void:
	has_fled = false
	is_defending = false
	active_guards.clear()
	temp_defenses.clear()
	active_negative_effect = null
	stunned_turns = 0
	poison_turns = 0
	poison_damage = 0
	regen_turns = 0
	regen_amount = 0
	rage_bonus_percent = 0.0
	hit_penalty = 0
	_modifiers.clear()
	dodges_remaining = effective_max_dodges()

func is_alive() -> bool:
	return creature.is_alive() and not has_fled

## O atributo que a luta usa: base + equipamento (Story 5.6, sem o teto de +5,
## que é só do atributo base) + modificador temporário. Todo acerto, dano,
## defesa e iniciativa da criatura passa por aqui.
func get_attribute(attr: CombatAttributes.AttributeType) -> int:
	var base := EquipmentServiceScript.attribute_total(creature, attr)
	if _modifiers.has(attr):
		base += _modifiers[attr].amount
	return base

func apply_modifier(attr: CombatAttributes.AttributeType, amount: int, turns: int) -> void:
	_modifiers[attr] = {"amount": amount, "turns_left": turns}

## Os modificadores temporários como [atributo, valor, turnos], e a volta: é o
## que o estado em rede leva (Story 8.4).
func modifier_list() -> Array:
	var out := []
	for attr: int in _modifiers:
		out.append([attr, int(_modifiers[attr].amount), int(_modifiers[attr].turns_left)])
	return out

func set_modifier_list(list: Array) -> void:
	_modifiers.clear()
	for entry: Array in list:
		apply_modifier(entry[0], entry[1], entry[2])

## Tira o modificador do atributo se ainda for o mesmo valor (um buff posterior
## no mesmo atributo já o substituiu e fica).
func remove_modifier(attr: CombatAttributes.AttributeType, amount: int) -> void:
	if _modifiers.has(attr) and _modifiers[attr].amount == amount:
		_modifiers.erase(attr)

## Chamado no inicio do turno da unidade. Retorna o dano de veneno pendente
## (0 se nao tiver) — o chamador aplica via CombatController.deal_damage() pra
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
## chamou (CombatEffects) poder desfazer o que ainda e' persistente (ex: defesa
## temporaria de Resistencia Fisica/Magica/Arcana) e logar o fim.
func tick_guards_end_of_turn() -> Array[Dictionary]:
	for g in active_guards:
		g["turns_left"] -= 1
	var expired: Array[Dictionary] = []
	for i in range(active_guards.size() - 1, -1, -1):
		if active_guards[i]["turns_left"] <= 0:
			expired.push_front(active_guards[i])
			active_guards.remove_at(i)
	_clamp_dodges_to_effective_max()
	return expired

## Retorna true (e consome) se a unidade esta atordoada e deve perder o turno.
func consume_stun() -> bool:
	if stunned_turns > 0:
		stunned_turns -= 1
		return true
	return false
