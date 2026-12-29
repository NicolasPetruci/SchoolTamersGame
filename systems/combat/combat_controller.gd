class_name CombatController
extends RefCounted
## Fluxo de turno e comandos do combate (arquitetura D2).
##
## Toda ação (jogador local, IA, cliente remoto via host) chega como comando
## Dictionary em submit(). O controlador valida a vez, resolve e avança o
## turno pela máquina de fases. As ações da criatura (ataque básico, Técnica,
## área, habilidade, defender, bolsa, mover e desfazer) e o dano moram aqui.
## Ainda é handler de transição da cena: fugir (Story 1.10);
## os efeitos moram no CombatEffects (Story 1.8).
##
## Não conhece a UI: pede log por CombatEvents.message_logged e avisa a cena
## por sinais (turn_ready, turn_ending); as reversões dos efeitos expirados
## vão direto para o CombatEffects.

const Loc := preload("res://common/loc.gd")
const EquipmentServiceScript := preload("res://systems/progression/equipment_service.gd")

## REACTION_WINDOW (Story 2.5, arquitetura P1): a janela de reação do aluno
## está aberta e o combate espera a resposta (no fim: valor novo, enum por int).
enum Phase { TURN_START, AWAITING_COMMAND, RESOLVING, TURN_END, FINISHED, REACTION_WINDOW }

## Transições permitidas. TURN_START -> TURN_END cobre o turno perdido
## (atordoado ou caído por veneno); RESOLVING -> AWAITING_COMMAND cobre as
## ações que não encerram o turno (mover, bolsa).
## Janela de reação (Story 2.5): AWAITING_COMMAND -> REACTION_WINDOW abre antes
## do comando (a Defesa Rápida precisa anular o dano antes de ele entrar);
## RESOLVING -> REACTION_WINDOW abre depois do comando, no ponto de
## interrupção (Ataque Rápido, Atrapalhar); REACTION_WINDOW -> RESOLVING
## resolve a resposta (a única saída: a luta não acaba com a janela aberta,
## o fim vem pelo portão depois da resposta).
const ALLOWED := {
	Phase.TURN_START: [Phase.AWAITING_COMMAND, Phase.TURN_END, Phase.FINISHED],
	Phase.AWAITING_COMMAND: [Phase.RESOLVING, Phase.FINISHED, Phase.REACTION_WINDOW],
	Phase.RESOLVING: [Phase.AWAITING_COMMAND, Phase.TURN_END, Phase.FINISHED, Phase.REACTION_WINDOW],
	Phase.TURN_END: [Phase.TURN_START, Phase.FINISHED],
	Phase.FINISHED: [],
	Phase.REACTION_WINDOW: [Phase.RESOLVING],
}

## Comando da ação do aluno (Story 2.4, arquitetura P1): Intervir.
const STUDENT_ACTION := &"student_action"
## Ações do aluno: Atacar (ataque básico, Combate), skill ativa, item da bolsa.
const STUDENT_ATTACK := &"attack"
const STUDENT_SKILL := &"skill"
const STUDENT_ITEM := &"item"
## Resposta à janela de reação (Story 2.5): {type, actor = -1, side, skill_id, accept}.
const STUDENT_REACTION := &"student_reaction"
## Troca obrigatória em rede (Story 8.5): {type, actor = -1, side, bench_index}.
const FORCED_SWAP := &"forced_swap"
## Valor de `action` no student_acted quando a ação foi uma reação.
const STUDENT_REACTED := &"reaction"
## A janela abre antes do comando guardado ou depois do comando resolvido.
const WINDOW_BEFORE := &"before"
const WINDOW_AFTER := &"after"

## Mudez/Inutilização: silenciado, só ataque básico, defender e fugir.
const SILENCE_NEGATIVE_KINDS: Array = [EffectCatalog.Kind.MUDEZ, EffectCatalog.Kind.INUTILIZACAO]

## Efeitos negativos que fazem qualquer ataque acertar em cheio.
const AUTO_HIT_NEGATIVE_KINDS: Array = [EffectCatalog.Kind.CEGUEIRA, EffectCatalog.Kind.ILUSORIO, EffectCatalog.Kind.FLUTUAR]

## Resultado do portão de começo de turno (turn_gate da cena).
const GATE_CONTINUE := &"continue"
const GATE_PAUSE := &"pause"
const GATE_FINISHED := &"finished"

signal phase_changed(phase: Phase)
## Vez de `unit` pedir comando. first = true no começo do turno; false quando
## uma ação que não encerra o turno terminou (a IA decide o próximo passo).
signal turn_ready(unit: CombatUnit, first: bool)
## O turno de `unit` vai acabar (antes dos tiques de fim de turno).
signal turn_ending(unit: CombatUnit)
## Janela de reação aberta (Story 2.5): {side, options: Array[StringName],
## triggers: Array[{trigger, ctx}]} (um gatilho por opção, na mesma ordem). A
## cena mostra o prompt e responde com reaction_command().
signal reaction_window_opened(ctx: Dictionary)
## A janela fechou (resposta resolvida); o fluxo do combate já continuou.
signal reaction_window_closed
## Só em rede (Story 8.5): a ação do aluno derrubou a criatura de quem não está
## na vez; o combate espera a escolha antes de o turno continuar.
signal forced_swap_needed
## Um relógio estourou (Story 9.13): sai ANTES do comando que o controlador
## manda, para a tela fechar o que estiver aberto e avisar o jogador.
signal reaction_timed_out(side: int)
signal turn_timed_out(unit: CombatUnit)
signal forced_swap_timed_out(side: int)

var state: CombatState
var events: CombatEvents
## Chamado no começo de cada turno, antes de avançar a vez. Devolve
## GATE_CONTINUE, GATE_PAUSE (troca obrigatória aberta) ou GATE_FINISHED.
var turn_gate: Callable = func() -> StringName: return GATE_CONTINUE
## Os 64 efeitos do SoH (Story 1.8).
var effects: CombatEffects
## Decisão dos inimigos (Story 1.9): devolve comandos para o submit().
var ai: CombatAI
## Gatilhos das skills de reação do aluno (Story 2.5).
var reactions: ReactionSystem

var _phase: Phase = Phase.TURN_END
var _handlers: Dictionary = {}
var _queue: Array[Dictionary] = []
var _draining := false
## true enquanto uma ação do aluno resolve (recusa outra no meio dela).
var _student_acting := false
## end_turn() pedido de dentro de um handler: o fim de turno roda depois do
## command_resolved, para os ouvintes verem o comando terminar antes do
## próximo turno começar.
var _end_requested := false
## Janela de reação aberta (Story 2.5): {kind, side, options, triggers,
## command (WINDOW_BEFORE), unit, end_turn e queue (WINDOW_AFTER), id, limit e
## left}. Vazio = fechada.
var _window: Dictionary = {}
## Número da última janela aberta: a resposta atrasada de uma janela anterior
## não responde a próxima.
var _window_serial := 0
## Tempo de cada janela em rede (Story 8.5); no solo não há limite. Os testes e
## a fumaça encurtam.
var reaction_time_limit: float = BalanceConfig.current().reaction_window_sec
## Segundos da janela no solo (0 = espera sem limite). Quem liga é a tela, com a
## escolha de "Tempo para reagir" (Story 9.13): sem ela a regra não muda.
var solo_reaction_time_limit := 0.0
## Relógios do host em rede (Story 9.13), em segundos; 0 = desligado. Nenhum lê
## o relógio de parede: o tempo entra por tick_turn().
var turn_time_limit := 0.0
var swap_time_limit := 0.0
## Quanto falta do turno atual e o número dele, que o pedido do cliente leva
## para um comando atrasado não valer no turno seguinte.
var turn_left := 0.0
var turn_serial := 0
## Quanto falta para cada lado escolher a substituta: lado -> segundos.
var _swap_left := {}
## O último estouro, para o cliente avisar: {n, side, kind}.
var _last_timeout := {}
var _timeout_count := 0
## Defesa Rápida aceita para o comando que vai rodar: {skill, attacker, side}.
## Vale para um golpe na criatura do lado; limpa no fim do comando.
var _pending_defense: Dictionary = {}


func _init(p_state: CombatState, p_events: CombatEvents) -> void:
	state = p_state
	events = p_events
	effects = CombatEffects.new(self)
	ai = CombatAI.new(self)
	reactions = ReactionSystem.new(self)
	register_handler(&"basic_attack", _handle_basic_attack)
	register_handler(&"technique", _handle_technique)
	register_handler(&"area_attack", _handle_area_attack)
	register_handler(&"ability", _handle_ability)
	register_handler(&"defend", _handle_defend)
	register_handler(&"move", _handle_move)
	register_handler(&"undo_move", _handle_undo_move)
	register_handler(&"use_item", _handle_use_item)
	register_handler(&"swap", _handle_swap)
	register_handler(&"attack_tree", _handle_attack_tree)
	register_handler(&"flee", _handle_flee)
	register_handler(&"pass", _handle_pass)
	## O comando do aluno não passa pela tabela de handlers: tem validação e
	## fim próprios (não tem vez nem encerra turno), ver _execute_student.


# --- Fases ---

static func can_transition(from: Phase, to: Phase) -> bool:
	return ALLOWED.get(from, []).has(to)


func phase() -> Phase:
	return _phase


func _set_phase(next: Phase) -> void:
	assert(can_transition(_phase, next), "transicao invalida %s -> %s" % [Phase.keys()[_phase], Phase.keys()[next]])
	_phase = next
	phase_changed.emit(next)


# --- Comandos ---

## Monta um comando no formato da arquitetura: {type, actor, ...extra}.
static func command(type: StringName, actor: int, extra: Dictionary = {}) -> Dictionary:
	var cmd := {"type": type, "actor": actor}
	cmd.merge(extra)
	return cmd


func register_handler(type: StringName, handler: Callable) -> void:
	_handlers[type] = handler


## Recebe um comando. Recusa (false + aviso) fora da vez, fora da fase ou sem
## handler. Enfileira e, se ninguém está drenando a fila, drena: um comando
## enviado de dentro de outro (a IA começando o turno seguinte) espera o
## atual terminar, sem recursão.
## O comando do aluno (Story 2.4) não tem vez: entra na FRENTE da fila, para
## rodar no próximo ponto de interrupção (logo depois do comando que está
## resolvendo e antes do próximo).
func submit(cmd: Dictionary) -> bool:
	var reason := _rejection_reason(cmd)
	if reason != "":
		Log.warn("combat", "Comando %s recusado: %s" % [cmd.get("type", "?"), reason])
		return false
	if _draining:
		if is_student_command(cmd):
			_queue.push_front(cmd)
		else:
			_queue.append(cmd)
		return true
	_queue.append(cmd)
	_draining = true
	while not _queue.is_empty():
		var next: Dictionary = _queue.pop_front()
		var stale := _rejection_reason(next, true)
		if stale != "":
			Log.warn("combat", "Comando %s descartado na fila: %s" % [next.get("type", "?"), stale])
			if is_student_command(next) and _phase != Phase.FINISHED:
				_say(tr("COMBAT.STUDENT.LOG_NOT_DONE"))
			continue
		_execute(next)
	_draining = false
	return true


## `at_execution`: revalidação ao sair da fila (o comando vai rodar agora).
func _rejection_reason(cmd: Dictionary, at_execution: bool = false) -> String:
	if is_student_command(cmd):
		return _student_rejection_reason(cmd, at_execution)
	if is_reaction_command(cmd):
		return _reaction_rejection_reason(cmd)
	if cmd.get("type", &"") == FORCED_SWAP:
		return _forced_swap_rejection_reason(cmd)
	if not pending_forced_swaps().is_empty():
		return "troca obrigatoria pendente"
	if _phase != Phase.AWAITING_COMMAND:
		return "fase %s" % Phase.keys()[_phase]
	if not _handlers.has(cmd.get("type", &"")):
		return "tipo desconhecido"
	if state.current_unit == null or int(cmd.get("actor", -1)) != state.index_of(state.current_unit):
		return "nao e' a vez desse ator"
	return ""


func _execute(cmd: Dictionary) -> void:
	if is_student_command(cmd):
		_execute_student(cmd)
		return
	if is_reaction_command(cmd):
		_execute_reaction(cmd)
		return
	if cmd.type == FORCED_SWAP:
		_execute_forced_swap(cmd)
		return
	## Story 2.5: Técnica/Magia inimiga que vai atingir a aliada abre a janela
	## ANTES do d20 (Defesa Rápida); o comando fica guardado até a resposta.
	var before := reactions.pre_command_options(cmd)
	if not before.options.is_empty():
		_open_reaction_window(WINDOW_BEFORE, before, {"command": cmd})
		return
	_run_command(cmd)


func _run_command(cmd: Dictionary) -> void:
	var unit := state.current_unit
	_end_requested = false
	_set_phase(Phase.RESOLVING)
	_handlers[cmd.type].call(cmd)
	## Defesa Rápida aceita que o golpe não exigiu (erro, 1 natural): o gasto
	## fica (decisão da revisão: aceitou, consumiu), mas o log explica.
	if not _pending_defense.is_empty():
		_say(tr("COMBAT.REACTION.LOG_DEFENSE_UNUSED").format({"student": _student_of(_pending_defense.get("side", CombatState.TEAM_PLAYER)).student_name, "action": tr(_pending_defense.skill.name_key)}))
		_pending_defense = {}
	events.command_resolved.emit(cmd)
	var end := _end_requested
	_end_requested = false
	## Story 2.5: ponto de interrupção depois do comando. Gatilhos anotados
	## durante a resolução (erro, 2 acertos seguidos) abrem a janela antes do
	## fim do turno; a resposta continua daqui.
	var after := reactions.take_post_command_windows()
	if not after.is_empty():
		_open_reaction_window(WINDOW_AFTER, after[0], {"unit": unit, "end_turn": end, "queue": after.slice(1)})
		return
	_continue_after_command(unit, end)


## O handler pede o fim do turno com end_turn(); se não pediu, a mesma
## unidade continua escolhendo.
func _continue_after_command(unit: CombatUnit, end: bool) -> void:
	if end:
		_finish_turn()
	else:
		_set_phase(Phase.AWAITING_COMMAND)
		turn_ready.emit(unit, false)


# --- Turno ---

## Encerra o turno da unidade atual (chamado pelos handlers ao fim da ação).
## Dentro de uma resolução, só marca: o fim de turno roda quando o handler
## terminar (depois do command_resolved).
func end_turn() -> void:
	if _phase == Phase.RESOLVING:
		_end_requested = true
		return
	_finish_turn()


func _finish_turn() -> void:
	_set_phase(Phase.TURN_END)
	var unit := state.current_unit
	turn_ending.emit(unit)
	if unit != null:
		unit.tick_end_of_turn()
		for expired_guard in unit.tick_guards_end_of_turn():
			effects.revert_expired_guard(unit, expired_guard)
		var expired_negative = unit.tick_negative_effect_end_of_turn()
		if expired_negative != null:
			effects.revert_expired_negative_effect(unit, expired_negative)
	start_next_turn()


## Avança para a próxima unidade viva e começa o turno dela (mesma lógica do
## protótipo, em laço em vez de recursão quando o turno é perdido).
func start_next_turn() -> void:
	while true:
		var gate: StringName = turn_gate.call()
		if gate == GATE_PAUSE:
			return
		if gate == GATE_FINISHED:
			_set_phase(Phase.FINISHED)
			return

		var wrapped := false
		var attempts := 0
		while attempts <= state.turn_order.size():
			if state.turn_index == state.turn_order.size() - 1:
				wrapped = true
			state.turn_index = (state.turn_index + 1) % state.turn_order.size()
			state.current_unit = state.turn_order[state.turn_index]
			attempts += 1
			if state.current_unit.is_alive():
				break

		var unit := state.current_unit
		if not unit.is_alive():
			return

		_set_phase(Phase.TURN_START)

		if wrapped:
			start_new_round()

		unit.is_defending = false

		var regen_heal := unit.tick_regen_start_of_turn()
		if regen_heal > 0:
			unit.creature.vida.modify(regen_heal)
			_say(Loc.t("%s regenera %d de vida.") % [Loc.t(unit.creature.creature_name), regen_heal])

		var poison_dmg := unit.tick_start_of_turn()
		if poison_dmg > 0:
			_say(Loc.t("%s sofre %d de dano de veneno.") % [Loc.t(unit.creature.creature_name), poison_dmg])
			deal_damage(unit, poison_dmg)
		if not unit.is_alive():
			if unit.creature.is_alive():
				_say(Loc.t("%s escapou da batalha antes do veneno terminar o servico.") % Loc.t(unit.creature.creature_name))
			else:
				_say(Loc.t("%s sucumbiu ao veneno.") % Loc.t(unit.creature.creature_name))
			_set_phase(Phase.TURN_END)
			continue

		if unit.consume_stun():
			_say(Loc.t("%s esta atordoado e perde o turno.") % Loc.t(unit.creature.creature_name))
			unit.tick_end_of_turn()
			_set_phase(Phase.TURN_END)
			continue

		state.movement_used_this_turn = 0
		state.turn_start_pos = unit.grid_pos
		turn_serial += 1
		turn_left = turn_time_limit
		_say(Loc.t("--- Turno de %s ---") % Loc.t(unit.creature.creature_name))
		events.turn_started.emit({"unit": unit, "round": state.round_number})
		_set_phase(Phase.AWAITING_COMMAND)
		turn_ready.emit(unit, true)
		return


## Nova rodada: esquivas de todos e ação do aluno renovadas.
func start_new_round() -> void:
	state.round_number += 1
	for u in state.units:
		u.dodges_remaining = u.effective_max_dodges()
	_say(Loc.t("--- Rodada %d ---") % state.round_number)
	_renew_student_action()
	events.round_started.emit({"round": state.round_number})


## A rodada 1 não passa por start_new_round (a cena já põe round_number = 1
## antes do primeiro turno). Sem linha de log, para o log das lutas sem aluno
## (e o hash das fumaças) não mudar.
func begin_first_round() -> void:
	_renew_student_action()
	events.round_started.emit({"round": state.round_number})


## Story 2.3: 1 ação por rodada para o aluno de cada lado.
func _renew_student_action() -> void:
	for side in 2:
		if state.has_student(side):
			state.student_action_available[side] = true


# --- Ação do aluno (Story 2.4, FR17/FR19) ---

## Comando do aluno: {type = student_action, actor = -1 (o aluno não é
## CombatUnit), side, action, ...}. Extra: skill_id (skill), target (índice em
## state.units; ataque), item (ItemStackData; item).
static func student_command(side: int, action: StringName, extra: Dictionary = {}) -> Dictionary:
	var cmd := {"type": STUDENT_ACTION, "actor": -1, "side": side, "action": action}
	cmd.merge(extra)
	return cmd


static func is_student_command(cmd: Dictionary) -> bool:
	return cmd.get("type", &"") == STUDENT_ACTION


## O aluno age a qualquer momento (inclusive no turno inimigo), mas só com a
## luta esperando comando: não com ela acabada nem com a troca obrigatória
## aberta. Uma ação por rodada e um comando do aluno na fila por vez.
## Pedido no meio de uma resolução (fila drenando) é aceito em qualquer fase
## menos FINISHED e espera a vez na fila; para rodar, a fase tem de ser
## AWAITING_COMMAND (senão é descartado sem gastar a ação).
func _student_rejection_reason(cmd: Dictionary, at_execution: bool = false) -> String:
	var waits_in_queue := _draining and not at_execution
	if _phase == Phase.FINISHED or (not waits_in_queue and _phase != Phase.AWAITING_COMMAND):
		return "fase %s" % Phase.keys()[_phase]
	if _student_acting:
		return "acao do aluno resolvendo"
	## Com a janela de reação aberta o combate está pausado: um Intervir que
	## saia da fila agora é descartado sem gastar a ação (como fora de fase).
	if _phase == Phase.REACTION_WINDOW:
		return "janela de reacao aberta"
	var side := int(cmd.get("side", -1))
	if side < 0 or side > 1 or not state.has_student(side):
		return "sem aluno"
	if not pending_forced_swaps().is_empty():
		return "troca obrigatoria pendente"
	if not state.student_action_ready(side):
		return "acao do aluno ja' gasta"
	if _queue.any(func(other: Dictionary) -> bool: return is_student_command(other) and int(other.side) == side):
		return "ja' ha' acao do aluno na fila"
	return ""


## Resolve o comando do aluno sem trocar a vez. Ação tentada (inclusive erro e
## 1 natural) gasta a ação da rodada; pedido inválido (alvo, recurso, skill)
## não gasta. Se a ação derrubou a criatura da vez ou acabou a luta, o turno
## termina pelo caminho normal (o portão decide vitória/troca obrigatória);
## senão a mesma unidade continua escolhendo.
## Pedido que não aconteceu avisa no log (LOG_NOT_DONE) e não chama
## turn_ready: nada mudou, quem esperava (IA, menu de ações) segue como estava.
func _execute_student(cmd: Dictionary) -> void:
	var unit := state.current_unit
	_set_phase(Phase.RESOLVING)
	_student_acting = true
	var side := int(cmd.get("side", CombatState.TEAM_PLAYER))
	var target := _student_target(cmd)
	var acted := _resolve_student_action(cmd, target, side)
	_student_acting = false
	if acted:
		state.student_action_available[side] = false
		events.student_acted.emit({"side": side, "action": cmd.get("action", &""), "skill_id": cmd.get("skill_id", &""), "target": target})
	else:
		_say(tr("COMBAT.STUDENT.LOG_NOT_DONE"))
	events.command_resolved.emit(cmd)
	_changed()
	if acted and (unit == null or not unit.is_alive() or state.is_over()):
		_finish_turn()
		return
	_set_phase(Phase.AWAITING_COMMAND)
	if not pending_forced_swaps().is_empty():
		forced_swap_needed.emit()
	elif acted:
		turn_ready.emit(unit, false)


func _student_target(cmd: Dictionary) -> CombatUnit:
	var idx := int(cmd.get("target", -1))
	if idx < 0 or idx >= state.units.size():
		return null
	return state.units[idx]


func _student_of(side: int) -> StudentData:
	return state.side_state(side).student


func _resolve_student_action(cmd: Dictionary, target: CombatUnit, side: int) -> bool:
	match cmd.get("action", &""):
		STUDENT_ATTACK:
			if not _is_student_enemy_target(target, side):
				Log.warn("combat", "Ataque do aluno sem alvo valido")
				return false
			return resolve_student_attack(Dice.roll(20), target, CombatAttributes.AttributeType.COMBATE, 0, null, side)
		STUDENT_SKILL:
			return _resolve_student_skill(StringName(cmd.get("skill_id", &"")), target, side)
		STUDENT_ITEM:
			return _resolve_student_item(cmd.get("item") as ItemStackData, side)
	Log.warn("combat", "Acao do aluno desconhecida: %s" % [cmd.get("action")])
	return false


## O aluno fora da grade ataca qualquer criatura viva do outro lado (sem
## alcance).
func _is_student_enemy_target(target: CombatUnit, side: int = CombatState.TEAM_PLAYER) -> bool:
	return target != null and target.is_alive() and target.team != side


## Skill ativa entre as 4 da luta; as de Reação disparam sozinhas (2.5).
func _resolve_student_skill(skill_id: StringName, target: CombatUnit, side: int) -> bool:
	var student := _student_of(side)
	if not student.active_skill_ids().has(skill_id) or not ContentDB.has_student_skill(skill_id):
		Log.warn("combat", "Skill do aluno fora das ativas: %s" % skill_id)
		return false
	var skill: StudentSkillData = ContentDB.student_skill(skill_id)
	if skill.kind != StudentSkillData.Kind.ATIVA:
		Log.warn("combat", "Skill de reacao nao sai pelo Intervir: %s" % skill_id)
		return false
	match skill.effect:
		StudentSkillData.Effect.CURA_PERCENTUAL:
			return _student_heal(skill, side)
		StudentSkillData.Effect.AUXILIO:
			## Só em luta selvagem no solo (charm_block_reason recusa o resto).
			return side == CombatState.TEAM_PLAYER and _student_charm(skill, target)
		StudentSkillData.Effect.ATAQUE:
			if not _is_student_enemy_target(target, side):
				Log.warn("combat", "Skill de ataque do aluno sem alvo valido")
				return false
			## Custo conferido antes do d20: sem recurso, nada é rolado.
			if not student_can_pay(student, skill):
				_say_no_resource(skill, side)
				return false
			return resolve_student_attack(Dice.roll(20), target, skill.attack_attribute, skill.damage_die, skill, side)
	Log.warn("combat", "Skill do aluno sem efeito implementado: %s" % skill_id)
	return false


# --- Ser auxiliado (Story 5.4, FR23) ---

## A troca de lado (o `side_switch` da arquitetura), usada pela rivalidade e
## pelo Apaziguar. A selvagem entra no time do jogador como ajudante; a ordem de
## turno não muda. Recusa (false) fora de luta selvagem no solo ou se `unit` não
## é uma inimiga em pé.
func side_switch(unit: CombatUnit, reason: StringName) -> bool:
	if not state.allows_helper() or unit == null or unit.team != CombatState.TEAM_ENEMY or not unit.is_alive():
		return false
	unit.team = CombatState.TEAM_PLAYER
	unit.is_helper = true
	## O que não faz sentido entre aliados: Provocar entre ela e o jogador, a
	## penalidade do Atrapalhar e a contagem de acertos das reações.
	for u in state.units:
		if u.active_negative_effect == null or u.active_negative_effect["kind"] != EffectCatalog.Kind.PROVOCAR:
			continue
		var source: Variant = u.active_negative_effect.get("source")
		if source is CombatUnit and source.team == u.team and (u == unit or source == unit):
			u.active_negative_effect = null
	unit.hit_penalty = 0
	reactions.forget(unit)
	if not _pending_defense.is_empty() and _pending_defense.attacker == unit:
		_pending_defense = {}
	## Na vez dela, a IA tinha um plano do lado antigo (alvo: a criatura do
	## jogador): recomeça do zero.
	if unit == state.current_unit:
		ai.begin_turn()
	events.side_switched.emit({"unit": unit, "reason": reason})
	return true


## Começo da luta, depois da iniciativa e antes do primeiro turno: com duas
## espécies rivais entre os inimigos, uma das criaturas envolvidas troca de
## lado. Sem par rival não rola nada (a sequência do seed fica igual).
func apply_rivalry() -> CombatUnit:
	if not state.allows_helper() or state.has_helper():
		return null
	var enemies := state.standing_enemies()
	if enemies.size() < 2:
		return null
	var candidates: Array[CombatUnit] = []
	var rival_of := {}  ## CombatUnit -> a primeira rival presente (para o log)
	for unit in enemies:
		for other in enemies:
			if other != unit and unit.creature.rivals.has(other.creature.species_id):
				candidates.append(unit)
				rival_of[unit] = other
				break
	if candidates.is_empty():
		return null
	var chosen: CombatUnit = candidates[Dice.range_i(0, candidates.size() - 1)]
	var rival: CombatUnit = rival_of[chosen]
	side_switch(chosen, &"rivalry")
	_say(tr("COMBAT.ALLY.LOG_RIVALRY").format({"name": Loc.t(chosen.creature.creature_name), "rival": Loc.t(rival.creature.creature_name)}))
	_changed()
	return chosen


## Por que o Apaziguar não pode sair agora (chave de tradução); "" = pode. O
## menu do Intervir e a regra usam a mesma resposta.
func charm_block_reason() -> String:
	if not state.allows_helper():
		return "COMBAT.STUDENT.REASON_NOT_WILD"
	if state.has_helper():
		return "COMBAT.STUDENT.REASON_HAS_HELPER"
	## Com um inimigo só, a ajudante venceria a luta sozinha.
	if state.standing_enemies().size() < 2:
		return "COMBAT.STUDENT.REASON_LONE_ENEMY"
	return ""


## Pedido inválido (regra, alvo ou recurso) não rola nem gasta.
func _student_charm(skill: StudentSkillData, target: CombatUnit) -> bool:
	var reason := charm_block_reason()
	if reason != "" or not _is_student_enemy_target(target):
		Log.warn("combat", "Apaziguar recusado: %s" % (reason if reason != "" else "sem alvo"))
		return false
	if not student_can_pay(state.student, skill):
		_say_no_resource(skill)
		return false
	return resolve_charm(Dice.roll(20), target, skill)


## O atributo do aluno na luta: base + equipamento (Story 5.6). Todo teste dele
## passa por aqui; progressão e ficha seguem no atributo base.
func _student_attribute(attribute: int, side: int = CombatState.TEAM_PLAYER) -> int:
	return EquipmentServiceScript.attribute_total(_student_of(side), attribute)


## Teste de 1d20 + atributo da skill (Carisma) contra a CD do alvo. 20 natural
## sempre convence e 1 sempre falha; o custo é pago nos dois casos. `natural` é
## rolado por quem chama (teste com valor fixo). false = nada aconteceu.
func resolve_charm(natural: int, target: CombatUnit, skill: StudentSkillData) -> bool:
	if charm_block_reason() != "" or not _is_student_enemy_target(target) or not student_can_pay(state.student, skill):
		return false
	_student_spend(skill)
	var attr := _student_attribute(skill.attack_attribute)
	var total := natural + attr
	var dc := BalanceConfig.current().charm_dc(target.creature.level)
	var success := total >= dc
	var outcome: StringName = &"charmed" if success else &"not_charmed"
	if CombatRules.is_critical(natural):
		success = true
		outcome = &"charm_critical"
	elif CombatRules.is_fumble(natural):
		success = false
		outcome = &"charm_fumble"
	events.roll_made.emit({
		"kind": &"charm", "actor": null, "actor_name": state.student.student_name, "target": target, "natural": natural,
		"terms": [{"label": StringName(CombatAttributes.AttributeType.keys()[skill.attack_attribute]), "value": attr}],
		"total": total, "against": {"label": &"dc", "value": dc}, "outcome": outcome,
	})
	var texts := {"student": state.student.student_name, "action": tr(skill.name_key), "target": Loc.t(target.creature.creature_name)}
	if success:
		side_switch(target, &"charm")
		_say(tr("COMBAT.ALLY.LOG_CHARM").format(texts))
	else:
		_say(tr("COMBAT.ALLY.LOG_CHARM_FAIL").format(texts))
	return true


## Ninguém ataca a própria aliada: nem a criatura do jogador a ajudante, nem o
## contrário. (O PvP não tem ajudante.)
static func is_helper_friendly_fire(attacker: CombatUnit, target: CombatUnit) -> bool:
	return attacker.team == target.team and (attacker.is_helper or target.is_helper)


## Cura heal_percent da Vida máxima da criatura do lado em campo (mínimo 1).
## Com a Vida cheia é recusada sem gastar nada (revisão da 2.4).
func _student_heal(skill: StudentSkillData, side: int) -> bool:
	var ally := state.side_unit(side)
	if ally == null or not ally.is_alive():
		Log.warn("combat", "Cura do aluno sem criatura em campo")
		return false
	if student_heal_target_full(ally):
		_say(tr("COMBAT.STUDENT.LOG_FULL_HP").format({"target": Loc.t(ally.creature.creature_name)}))
		return false
	if not _student_pay(skill, side):
		return false
	var amount := maxi(1, int(round(ally.creature.vida.max_value * skill.heal_percent)))
	ally.creature.vida.modify(amount)
	_say(tr("COMBAT.STUDENT.LOG_HEAL").format({"student": _student_of(side).student_name, "action": tr(skill.name_key), "amount": amount, "target": Loc.t(ally.creature.creature_name)}))
	return true


## Item pelo aluno: na criatura do lado em campo (mesmo no turno do outro);
## gasta 1 ação bônus da bolsa além da ação do aluno (GDD M1).
func _resolve_student_item(stack: ItemStackData, side: int) -> bool:
	if _refuse_forbidden_item():
		return false
	var own := state.side_state(side)
	var ally := state.side_unit(side)
	if stack == null or own.bonus_actions <= 0 or stack.quantity <= 0 or ally == null or not ally.is_alive():
		Log.warn("combat", "Item do aluno recusado (sem acao bonus, pilha vazia ou sem criatura)")
		return false
	var healing_item := stack.item as HealingItemData
	if healing_item == null:
		Log.warn("combat", "Item do aluno recusado: nao e' item de cura")
		return false
	var restoring := ItemUse.restores_resource(healing_item)
	if restoring and _refuse_useless_item(healing_item, ally):
		return false
	var magnitude := healing_item.effect.magnitude
	if healing_item.effect.uses_dice:
		magnitude = Dice.roll(healing_item.effect.magnitude)
	var user := _student_of(side).student_name
	_say(tr("COMBAT.STUDENT.LOG_ITEM").format({"student": user, "item": Loc.t(healing_item.item_name), "target": Loc.t(ally.creature.creature_name)}))
	if restoring:
		_restore_with_item(user, healing_item, ally, magnitude)
	else:
		effects.apply_effect(user, Loc.t(healing_item.item_name), healing_item.effect.effect_type, magnitude, ally, -1)
	_spend_stack(own, stack)
	own.bonus_actions -= 1
	return true


## Gasta uma unidade da pilha. No solo quem tira a pilha vazia do inventário é
## a cena; no PvP a bolsa é só daqui.
func _spend_stack(side: CombatState.SideState, stack: ItemStackData) -> void:
	stack.quantity -= 1
	events.item_consumed.emit(stack)
	if stack.quantity <= 0 and state.network_mode != "local":
		side.bag.erase(stack)


## Acerto do aluno (FR19): d20 + atributo do aluno contra a CE do alvo, com as
## regras das criaturas (esquivas, defesa oposta, 20 = crítico ×2 sem custo,
## 1 = falha gastando o custo). O aluno não é alvo: o 1 não dá contra-ataque.
## `natural` é rolado por quem chama (teste com valor fixo). `damage_die` 0 =
## dano do ataque básico (o atributo); `skill` null = sem custo (Atacar).
## Devolve false (nada acontece) se o aluno não paga o custo.
func resolve_student_attack(natural: int, target: CombatUnit, attribute: int, damage_die: int, skill: StudentSkillData,
		side: int = CombatState.TEAM_PLAYER) -> bool:
	var student := _student_of(side)
	if skill != null and not student_can_pay(student, skill):
		_say_no_resource(skill, side)
		return false
	var attr := _student_attribute(attribute, side)
	var action_label := tr(skill.name_key) if skill != null else tr("COMBAT.STUDENT.ATTACK")
	var texts := {"student": student.student_name, "action": action_label, "target": Loc.t(target.creature.creature_name)}

	if CombatRules.is_fumble(natural):
		_emit_student_roll(target, natural, [], {}, &"fumble", side)
		_student_spend(skill, side)
		_say(tr("COMBAT.STUDENT.LOG_FUMBLE").format(texts))
		return true

	var critical := CombatRules.is_critical(natural)
	var hit := true
	if critical:
		_emit_student_roll(target, natural, [], {}, &"critical", side)
	else:
		_student_spend(skill, side)
		hit = _student_hit(natural, attr, attribute, target, side)

	if not hit:
		_say(tr("COMBAT.STUDENT.LOG_MISS").format(texts))
		return true

	var base := CombatRules.basic_damage(attr) if damage_die <= 0 else CombatRules.technique_damage(Dice.roll(damage_die), attr)
	## Sem tipo de criatura nem tipo de dano: o aluno não tem matriz de tipos.
	var result := CombatRules.resolve_damage({"base": base, "defender_types": target.creature.types, "critical": critical})
	var dmg: int = result["damage"]
	deal_damage(target, dmg)
	texts["damage"] = dmg
	_say(tr("COMBAT.STUDENT.LOG_CRITICAL" if critical else "COMBAT.STUDENT.LOG_HIT").format(texts))
	return true


## Mesma regra do resolve_attack_hit, com o bônus = atributo do aluno (sem
## altura nem Abençoar: ele não está na grade nem recebe Guardas). O d20 de
## defesa só é rolado quando a regra usa (mesma ordem de rolagens).
func _student_hit(natural: int, attr: int, attribute: int, target: CombatUnit, side: int) -> bool:
	var terms: Array = [{"label": StringName(CombatAttributes.AttributeType.keys()[attribute]), "value": attr}]
	var target_name := Loc.t(target.creature.creature_name)
	if target.active_negative_effect != null and AUTO_HIT_NEGATIVE_KINDS.has(target.active_negative_effect["kind"]):
		_emit_student_roll(target, natural, terms, {}, &"auto_hit", side)
		_say(tr("COMBAT.STUDENT.LOG_AUTO_HIT").format({"target": target_name, "effect": EffectCatalog.name_of(target.active_negative_effect["kind"]).to_lower()}))
		return true
	var def_natural := 0
	if target.dodges_remaining > 0 and target.is_defending:
		def_natural = Dice.roll(20)
	var resistencia := target.get_attribute(CombatAttributes.AttributeType.RESISTENCIA)
	var result := CombatRules.resolve_hit(natural, attr, target.dodges_remaining, target.creature.dodge_class, target.is_defending, def_natural, resistencia)
	if result.dodge_used:
		target.dodges_remaining -= 1
	match result.reason:
		&"no_dodges":
			_emit_student_roll(target, natural, terms, {}, &"no_dodges", side)
			_say(tr("COMBAT.STUDENT.LOG_NO_DODGES").format({"target": target_name}))
		&"dodge_class":
			_emit_student_roll(target, natural, terms, {"label": &"dodge_class", "value": target.creature.dodge_class}, &"hit" if result.hit else &"miss", side)
		_:
			var defense := {"label": &"defense", "actor": target, "natural": def_natural, "terms": [{"label": &"RESISTENCIA", "value": resistencia}], "total": def_natural + resistencia}
			var outcome: StringName = result.reason if result.reason != &"opposed" else (&"hit" if result.hit else &"miss")
			_emit_student_roll(target, natural, terms, defense, outcome, side)
			if result.reason == &"defense_fumble":
				_say(tr("COMBAT.STUDENT.LOG_DEFENSE_FUMBLE").format({"target": target_name}))
			elif result.reason == &"perfect_block":
				_say(tr("COMBAT.STUDENT.LOG_PERFECT_BLOCK").format({"target": target_name}))
	return result.hit


## Registro da rolagem do aluno: sem CombatUnit, o texto usa actor_name.
func _emit_student_roll(target: CombatUnit, natural: int, terms: Array, against: Dictionary, outcome: StringName, side: int) -> void:
	var total := natural
	for term in terms:
		total += int(term.value)
	events.roll_made.emit({
		"kind": &"opposed" if against.get("label", &"") == &"defense" else &"hit",
		"actor": null, "actor_name": _student_of(side).student_name, "target": target,
		"natural": natural, "terms": terms, "total": total, "against": against, "outcome": outcome,
	})


## Stat do aluno que paga o custo (Vigor ou a Energia da classe); null = grátis.
static func student_resource(student: StudentData, cost_resource: StudentSkillData.CostResource) -> Stat:
	match cost_resource:
		StudentSkillData.CostResource.VIGOR: return student.vigor
		StudentSkillData.CostResource.ENERGIA: return student.energia
	return null


## A Cura Rápida não sai com a criatura aliada de Vida cheia (menu e controlador).
static func student_heal_target_full(ally: CombatUnit) -> bool:
	return ally != null and ally.creature.vida.current_value >= ally.creature.vida.max_value


static func student_can_pay(student: StudentData, skill: StudentSkillData) -> bool:
	var stat := student_resource(student, skill.cost_resource)
	return stat == null or stat.current_value >= skill.cost_amount


## Paga o custo ou avisa no log (false) se não dá.
func _student_pay(skill: StudentSkillData, side: int = CombatState.TEAM_PLAYER) -> bool:
	if not student_can_pay(_student_of(side), skill):
		_say_no_resource(skill, side)
		return false
	_student_spend(skill, side)
	return true


func _student_spend(skill: StudentSkillData, side: int = CombatState.TEAM_PLAYER) -> void:
	if skill == null:
		return
	var stat := student_resource(_student_of(side), skill.cost_resource)
	if stat != null:
		stat.modify(-skill.cost_amount)


func _say_no_resource(skill: StudentSkillData, side: int = CombatState.TEAM_PLAYER) -> void:
	var student := _student_of(side)
	var stat_key := "RESOURCE.VIGOR" if skill.cost_resource == StudentSkillData.CostResource.VIGOR else student.energy_resource_key
	if stat_key == "":
		stat_key = "RESOURCE.ENERGY"
	_say(tr("COMBAT.STUDENT.LOG_NO_RESOURCE").format({"student": student.student_name, "resource": tr(stat_key), "action": tr(skill.name_key)}))


# --- Janela de reação (Story 2.5, FR18/FR21, arquitetura P1) ---

## `window` é o número da janela respondida; -1 (solo) = a que estiver aberta.
static func reaction_command(side: int, skill_id: StringName, accept: bool, window: int = -1) -> Dictionary:
	return {"type": STUDENT_REACTION, "actor": -1, "side": side, "skill_id": skill_id, "accept": accept, "window": window}


static func is_reaction_command(cmd: Dictionary) -> bool:
	return cmd.get("type", &"") == STUDENT_REACTION


func is_reaction_window_open() -> bool:
	return _phase == Phase.REACTION_WINDOW


## Opções da janela aberta (cópia; vazia com ela fechada).
func reaction_options() -> Array[StringName]:
	var options: Array[StringName] = []
	options.assign(_window.get("options", []))
	return options


## A janela aberta, para a tela e a rede: {side, id, options, triggers, limit,
## left} (limit 0 = sem relógio); vazio com ela fechada.
func window_info() -> Dictionary:
	if _phase != Phase.REACTION_WINDOW or _window.is_empty():
		return {}
	return {"side": _window.side, "id": _window.id, "options": reaction_options(), "triggers": _window.triggers.duplicate(),
			"limit": _window.limit, "left": _window.left}


## Relógio da janela (Story 8.5 e 9.13): o host o chama a cada quadro e o solo
## só enquanto o botão está à vista e nada está por cima. No estouro a resposta
## é a recusa, pelo mesmo submit() de todo mundo.
func tick_reaction(delta: float) -> void:
	if _phase != Phase.REACTION_WINDOW or _window.is_empty() or _window.limit <= 0.0:
		return
	_window.left = maxf(0.0, _window.left - delta)
	if _window.left <= 0.0:
		var side: int = _window.side
		_note_timeout(side, &"reaction")
		reaction_timed_out.emit(side)
		submit(reaction_command(side, &"", false, _window.id))


# --- Tempo do turno em rede (Story 9.13) ---

## Relógios do host: o do turno só anda quando a criatura da vez pode receber
## comando (nem na janela de reação, nem com troca pendente) e o da troca
## obrigatória, enquanto o host espera a escolha.
func tick_turn(delta: float) -> void:
	if _phase == Phase.FINISHED:
		return
	var waiting := swap_waiting()
	if not waiting.is_empty():
		if swap_time_limit > 0.0:
			_tick_swaps(delta, waiting)
		return
	if not turn_clock_running():
		return
	turn_left = maxf(0.0, turn_left - delta)
	if turn_left <= 0.0:
		_expire_turn()


func turn_clock_running() -> bool:
	return turn_time_limit > 0.0 and _phase == Phase.AWAITING_COMMAND and state.current_unit != null \
			and pending_forced_swaps().is_empty()


## Os relógios como a tela e a rede os mostram: {turn, side, left, limit,
## running, swaps {lado -> segundos}, expired {n, side, kind}}. Vazio desligado.
func clock_info() -> Dictionary:
	if turn_time_limit <= 0.0:
		return {}
	var swaps := {}
	if swap_time_limit > 0.0:
		for side in swap_waiting():
			swaps[side] = _swap_left.get(side, swap_time_limit)
	return {"turn": turn_serial, "side": state.current_unit.team if state.current_unit != null else -1,
			"left": turn_left, "limit": turn_time_limit, "running": turn_clock_running(), "swaps": swaps,
			"expired": _last_timeout.duplicate()}


func _tick_swaps(delta: float, waiting: Array[int]) -> void:
	for side in waiting:
		## A escolha de um lado pode ter encerrado a espera do outro.
		if not swap_waiting().has(side):
			continue
		var left: float = maxf(0.0, _swap_left.get(side, swap_time_limit) - delta)
		_swap_left[side] = left
		if left > 0.0:
			continue
		var bench := state.side_state(side).bench
		var index := bench.find(state.eligible_bench_creature(side))
		_note_timeout(side, &"swap")
		_say(tr("COMBAT.TURN.LOG_TIME_UP").format({"name": Loc.t(state.side_unit(side).creature.creature_name)}))
		forced_swap_timed_out.emit(side)
		submit(forced_swap_command(side, index))


## Defende, se puder; senão só passa o turno. O mesmo caminho dos comandos do
## jogador, para um pedido que cruze com o estouro ser recusado como qualquer
## outro fora da vez.
func _expire_turn() -> void:
	var unit := state.current_unit
	var actor := state.index_of(unit)
	_note_timeout(unit.team, &"turn")
	_say(tr("COMBAT.TURN.LOG_TIME_UP").format({"name": Loc.t(unit.creature.creature_name)}))
	turn_timed_out.emit(unit)
	if not submit(command(&"defend", actor)):
		submit(command(&"pass", actor))


func _note_timeout(side: int, kind: StringName) -> void:
	_timeout_count += 1
	_last_timeout = {"n": _timeout_count, "side": side, "kind": String(kind)}


## Resposta só com a janela aberta, do lado dela, para a janela certa e,
## aceitando, com uma skill que está entre as opções.
func _reaction_rejection_reason(cmd: Dictionary) -> String:
	if _phase != Phase.REACTION_WINDOW or _window.is_empty():
		return "sem janela de reacao aberta"
	if int(cmd.get("side", -1)) != int(_window.side):
		return "lado errado"
	if not state.has_student(_window.side):
		return "sem aluno"
	var id := int(cmd.get("window", -1))
	if id >= 0 and id != int(_window.id):
		return "janela de reacao antiga"
	if bool(cmd.get("accept", false)) and not _window.options.has(StringName(cmd.get("skill_id", &""))):
		return "skill fora das opcoes"
	return ""


## Abre a janela: guarda o que fazer depois e pausa (fase REACTION_WINDOW).
## O limite é o do solo ou o da rede, que o host decide.
func _open_reaction_window(kind: StringName, found: Dictionary, extra: Dictionary) -> void:
	_window_serial += 1
	var limit := reaction_time_limit if state.network_mode != "local" else solo_reaction_time_limit
	_window = {"kind": kind, "side": found.side, "options": found.options, "triggers": found.triggers,
			"id": _window_serial, "limit": limit, "left": limit}
	_window.merge(extra)
	_set_phase(Phase.REACTION_WINDOW)
	reaction_window_opened.emit(window_info())


## Resolve a resposta e continua o fluxo de onde parou: antes do comando
## guardado (roda o comando) ou depois do comando (a janela do outro lado, se
## houver; depois o fim do turno ou a mesma unidade continua). Se a reação
## acabou a luta ou derrubou a criatura da vez, o turno fecha pelo portão (o
## comando guardado, se houver, é descartado).
func _execute_reaction(cmd: Dictionary) -> void:
	var window := _window
	_window = {}
	_set_phase(Phase.RESOLVING)
	var side := int(window.side)
	var skill_id := StringName(cmd.get("skill_id", &""))
	var acted := false
	var target: CombatUnit = null
	if bool(cmd.get("accept", false)):
		var trigger: Dictionary = window.triggers[window.options.find(skill_id)]
		target = trigger.ctx.get("attacker") as CombatUnit
		_student_acting = true
		acted = _resolve_reaction(skill_id, trigger, side)
		_student_acting = false
		if acted:
			state.student_action_available[side] = false
			events.student_acted.emit({"side": side, "action": STUDENT_REACTED, "skill_id": skill_id, "target": target})
		else:
			_say(tr("COMBAT.STUDENT.LOG_NOT_DONE"))
	else:
		_say(tr("COMBAT.REACTION.LOG_DECLINED").format({"student": _student_of(side).student_name}))
	events.command_resolved.emit(cmd)
	_changed()
	reaction_window_closed.emit()

	var unit: CombatUnit = state.current_unit if window.kind == WINDOW_BEFORE else window.get("unit")
	## O mesmo golpe deu reação aos dois lados: a do outro abre agora, se ainda
	## vale (a primeira reação pode ter derrubado quem a disparou).
	var queue: Array = window.get("queue", [])
	while not queue.is_empty():
		var next := reactions.refresh_window(queue.pop_front())
		if not next.options.is_empty():
			_open_reaction_window(WINDOW_AFTER, next, {"unit": unit, "end_turn": window.end_turn, "queue": queue})
			return
	if state.is_over() or unit == null or not unit.is_alive():
		if window.kind == WINDOW_BEFORE:
			Log.warn("combat", "Comando guardado descartado: a luta acabou ou o atacante caiu na reacao")
		_pending_defense = {}
		_finish_turn()
		return
	if window.kind == WINDOW_BEFORE:
		_set_phase(Phase.AWAITING_COMMAND)
		_run_command(window.command)
	else:
		_continue_after_command(unit, bool(window.end_turn))


## Efeito da skill de reação aceita (custo conferido antes; nada gasto se não
## der). `trigger` = {trigger, ctx}; ctx.attacker = a criatura inimiga do gatilho.
func _resolve_reaction(skill_id: StringName, trigger: Dictionary, side: int) -> bool:
	var student := _student_of(side)
	if not state.student_action_ready(side):
		Log.warn("combat", "Reacao recusada: acao do aluno ja' gasta")
		return false
	if not ContentDB.has_student_skill(skill_id):
		Log.warn("combat", "Reacao com skill desconhecida: %s" % skill_id)
		return false
	var skill: StudentSkillData = ContentDB.student_skill(skill_id)
	if not student_can_pay(student, skill):
		_say_no_resource(skill, side)
		return false
	var enemy := trigger.ctx.get("attacker") as CombatUnit
	if not _is_student_enemy_target(enemy, side):
		Log.warn("combat", "Reacao sem criatura inimiga viva no gatilho")
		return false
	var texts := {"student": student.student_name, "action": tr(skill.name_key), "enemy": Loc.t(enemy.creature.creature_name)}
	match skill.effect:
		StudentSkillData.Effect.ATAQUE:
			_say(tr("COMBAT.REACTION.LOG_ATTACK").format(texts))
			return resolve_student_attack(Dice.roll(20), enemy, skill.attack_attribute, skill.damage_die, skill, side)
		StudentSkillData.Effect.DEFESA_OPOSTA:
			_student_spend(skill, side)
			_pending_defense = {"skill": skill, "attacker": enemy, "side": side}
			_say(tr("COMBAT.REACTION.LOG_DEFENSE_READY").format(texts))
			return true
		StudentSkillData.Effect.PENALIDADE_ACERTO:
			_student_spend(skill, side)
			var amount := Dice.roll(skill.penalty_die)
			## Não acumula (decisão da revisão): fica a maior penalidade.
			enemy.hit_penalty = maxi(enemy.hit_penalty, amount)
			texts["amount"] = amount
			_say(tr("COMBAT.REACTION.LOG_HINDER").format(texts))
			return true
	Log.warn("combat", "Reacao sem efeito implementado: %s" % skill_id)
	return false


## Técnica/Magia que a criatura da vez declarou e que vai resolver e atingir a
## criatura em campo do lado `side` (as mesmas checagens do handler: silêncio,
## ataque, recurso, alcance/área). Puro: não rola dado nem muda estado.
func enemy_technique_hits_player(cmd: Dictionary, side: int = CombatState.TEAM_PLAYER) -> bool:
	var unit := state.current_unit
	var ally := state.side_unit(side)
	if unit == null or unit.team == side or ally == null or not ally.is_alive():
		return false
	var idx: int = cmd.get("attack_index", -1)
	if is_silenced(unit) or idx < 0 or idx >= unit.creature.attacks.size():
		return false
	var attack := unit.creature.attacks[idx]
	if not has_enough_resource(unit, attack.cost_type, attack.cost_amount):
		return false
	match cmd.get("type", &""):
		&"technique":
			var target := state.unit_at(cmd.get("cell", Vector2i(-1, -1)))
			return not attack.is_area_effect and target == ally and CombatState.grid_distance(unit.grid_pos, ally.grid_pos) <= attack.range_squares
		&"area_attack":
			return attack.is_area_effect and state.area_targets(unit, attack.range_squares).has(ally)
	return false


## Defesa Rápida (GDD M1): o golpe ia acertar a aliada; o aluno faz o teste
## oposto 1d20 + atributo da skill (Resistência) contra o acerto total do
## inimigo. true = dano anulado. Vale uma vez, só para o atacante e a aliada
## da reação. A conta vai para o popup/log de rolagens com o nome do aluno.
func _quick_defense_blocks(attacker: CombatUnit, target: CombatUnit, natural: int, attack_attribute: CombatAttributes.AttributeType) -> bool:
	if _pending_defense.is_empty():
		return false
	var side: int = _pending_defense.get("side", CombatState.TEAM_PLAYER)
	if _pending_defense.attacker != attacker or target != state.side_unit(side):
		return false
	var skill: StudentSkillData = _pending_defense.skill
	var student := _student_of(side)
	_pending_defense = {}
	var terms := hit_terms(attacker, target, attack_attribute)
	var attack_total := natural
	for term in terms:
		attack_total += int(term.value)
	var def_natural := Dice.roll(20)
	var attr := _student_attribute(skill.attack_attribute, side)
	var def_total := def_natural + attr
	var blocked := CombatRules.quick_defense_wins(def_natural, def_total, attack_total)
	events.roll_made.emit({
		"kind": &"opposed", "actor": attacker, "target": target, "natural": natural, "terms": terms, "total": attack_total,
		"against": {"label": &"defense", "actor": null, "actor_name": student.student_name, "natural": def_natural,
			"terms": [{"label": StringName(CombatAttributes.AttributeType.keys()[skill.attack_attribute]), "value": attr}], "total": def_total},
		"outcome": &"nullified" if blocked else &"hit",
	})
	var texts := {"student": student.student_name, "action": tr(skill.name_key), "enemy": Loc.t(attacker.creature.creature_name), "target": Loc.t(target.creature.creature_name)}
	_say(tr("COMBAT.REACTION.LOG_DEFENSE_WIN" if blocked else "COMBAT.REACTION.LOG_DEFENSE_LOSE").format(texts))
	return blocked


## Atrapalhar: a penalidade vale para um golpe com d20 (qualquer resultado).
static func consume_hit_penalty(attacker: CombatUnit) -> void:
	attacker.hit_penalty = 0


# --- Ataque básico ---

func _handle_basic_attack(cmd: Dictionary) -> void:
	var attacker := state.current_unit
	var target := state.unit_at(cmd.get("cell", Vector2i(-1, -1)))
	if target == null or not target.is_alive() or target == attacker or is_helper_friendly_fire(attacker, target) or CombatState.grid_distance(attacker.grid_pos, target.grid_pos) > 1:
		Log.warn("combat", "Ataque basico sem alvo valido em %s" % [cmd.get("cell")])
		return
	basic_attack(attacker, target)


func basic_attack(attacker: CombatUnit, target: CombatUnit) -> void:
	var natural := Dice.roll(20)
	var attr_value := basic_attack_attribute_value(attacker)

	if CombatRules.is_fumble(natural):
		_emit_natural_roll(attacker, target, natural)
		_say(Loc.t("%s tira 1 no ataque basico — falha critica!") % Loc.t(attacker.creature.creature_name))
		consume_hit_penalty(attacker)
		events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"basic"})
		guaranteed_counter_attack(target, attacker)
		end_turn()
		return

	if CombatRules.is_critical(natural):
		_emit_natural_roll(attacker, target, natural)
		var result := resolve_damage(attacker, target, null, CombatRules.basic_damage(attr_value), true)
		var dmg: int = result["damage"]
		var applied := deal_damage(target, dmg, attacker)
		_say(Loc.t("%s tira 20 — acerto critico garantido no ataque basico em %s (%d de dano)%s%s!") % [Loc.t(attacker.creature.creature_name), Loc.t(target.creature.creature_name), dmg, format_notes(result["notes"]), terrain_note(attacker, target, dmg > 0)])
		events.hit_landed.emit({"attacker": attacker, "target": target, "damage": applied, "critical": true, "kind": &"basic"})
		_on_basic_attack_hit(attacker, target)
		consume_hit_penalty(attacker)
		_changed()
		end_turn()
		return

	var hit := resolve_attack_hit(natural, attacker, target, CombatAttributes.AttributeType.COMBATE)
	consume_hit_penalty(attacker)
	if hit:
		var result := resolve_damage(attacker, target, null, CombatRules.basic_damage(attr_value), false)
		var dmg: int = result["damage"]
		var applied := deal_damage(target, dmg, attacker)
		_say(Loc.t("%s acerta um ataque basico em %s (%d de dano)%s%s.") % [Loc.t(attacker.creature.creature_name), Loc.t(target.creature.creature_name), dmg, format_notes(result["notes"]), terrain_note(attacker, target, dmg > 0)])
		events.hit_landed.emit({"attacker": attacker, "target": target, "damage": applied, "critical": false, "kind": &"basic"})
		_on_basic_attack_hit(attacker, target)
	else:
		_say(Loc.t("%s erra o ataque em %s%s.") % [Loc.t(attacker.creature.creature_name), Loc.t(target.creature.creature_name), terrain_note(attacker, target, false)])
		events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"basic"})
	_changed()
	end_turn()


## Ataque garantido usado como punição de 1 natural: sem esquiva, sem tipo, sem custo.
func guaranteed_counter_attack(beneficiary: CombatUnit, victim: CombatUnit) -> void:
	if beneficiary == null or not beneficiary.is_alive() or not victim.is_alive():
		return
	var result := resolve_damage(beneficiary, victim, null, CombatRules.basic_damage(basic_attack_attribute_value(beneficiary)), false)
	var dmg: int = result["damage"]
	var applied := deal_damage(victim, dmg, beneficiary)
	var height_suffix := Loc.t(" [dano dobrado por altura]") if state.has_height_advantage(beneficiary, victim) and dmg > 0 else ""
	_say(Loc.t("%s aproveita a falha critica e acerta um ataque garantido em %s (%d de dano)%s%s.") % [Loc.t(beneficiary.creature.creature_name), Loc.t(victim.creature.creature_name), dmg, format_notes(result["notes"]), height_suffix])
	events.hit_landed.emit({"attacker": beneficiary, "target": victim, "damage": applied, "critical": false, "kind": &"counter"})
	_changed()


## Garras do Fim: abater um alvo com ataque básico recupera energia.
func _on_basic_attack_hit(attacker: CombatUnit, target: CombatUnit) -> void:
	if not target.creature.is_alive() and passive_kind(attacker.creature) == PassiveTraitData.Kind.GARRAS_DO_FIM:
		refund_all_energy(attacker.creature, attacker.creature.passive_trait.energy_refund_percent)
		_say(Loc.t("%s abate %s e recupera energia (Garras do Fim).") % [Loc.t(attacker.creature.creature_name), Loc.t(target.creature.creature_name)])


## Ataque básico normalmente usa Combate. Garras do Fim troca por Combate,
## Fortuna ou Magia — o que for maior.
static func basic_attack_attribute_value(unit: CombatUnit) -> int:
	if passive_kind(unit.creature) == PassiveTraitData.Kind.GARRAS_DO_FIM:
		var combate := unit.get_attribute(CombatAttributes.AttributeType.COMBATE)
		var fortuna := unit.get_attribute(CombatAttributes.AttributeType.FORTUNA)
		var magia := unit.get_attribute(CombatAttributes.AttributeType.MAGIA)
		return maxi(combate, maxi(fortuna, magia))
	return unit.get_attribute(CombatAttributes.AttributeType.COMBATE)


# --- Técnica / Magia ---

func _handle_technique(cmd: Dictionary) -> void:
	var unit := state.current_unit
	var idx: int = cmd.get("attack_index", -1)
	var target := state.unit_at(cmd.get("cell", Vector2i(-1, -1)))
	if _refuse_if_silenced(unit):
		return
	if target == null or not target.is_alive() or is_helper_friendly_fire(unit, target) or idx < 0 or idx >= unit.creature.attacks.size():
		Log.warn("combat", "Tecnica recusada (alvo ou ataque)")
		return
	var attack := unit.creature.attacks[idx]
	if attack.is_area_effect or CombatState.grid_distance(unit.grid_pos, target.grid_pos) > attack.range_squares:
		Log.warn("combat", "Tecnica recusada (alcance ou ataque em area)")
		return
	use_attack(unit, attack, target)


func use_attack(attacker: CombatUnit, attack: AttackData, target: CombatUnit) -> void:
	if not has_enough_resource(attacker, attack.cost_type, attack.cost_amount):
		## Não encerra o turno: o jogador escolhe outra ação.
		_say(Loc.t("Recursos insuficientes para %s.") % Loc.t(attack.attack_name))
		_changed()
		return

	var natural := Dice.roll(20)

	if CombatRules.is_fumble(natural):
		_emit_natural_roll(attacker, target, natural)
		spend_resource(attacker, attack.cost_type, attack.cost_amount)
		_say(Loc.t("%s tira 1 usando %s — falha critica!") % [Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name)])
		consume_hit_penalty(attacker)
		events.technique_used.emit({"attacker": attacker, "attack": attack, "targets": [target]})
		events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"technique"})
		guaranteed_counter_attack(target, attacker)
		end_turn()
		return

	if CombatRules.is_critical(natural):
		_emit_natural_roll(attacker, target, natural)
		if _quick_defense_blocks(attacker, target, natural, attack.attribute_used):
			consume_hit_penalty(attacker)
			events.technique_used.emit({"attacker": attacker, "attack": attack, "targets": [target]})
			events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"technique", "blocked": true})
			_changed()
			end_turn()
			return
		consume_hit_penalty(attacker)
		var base_dmg := CombatRules.technique_damage(Dice.roll(attack.damage_dice), attacker.get_attribute(attack.attribute_used))
		var result := resolve_damage(attacker, target, attack, base_dmg, true)
		var dmg: int = result["damage"]
		events.technique_used.emit({"attacker": attacker, "attack": attack, "targets": [target]})
		var applied := deal_damage(target, dmg, attacker)
		var suffix := format_notes(result["notes"]) + terrain_note(attacker, target, dmg > 0)
		_say(Loc.t("%s tira 20 — acerto critico gratuito e garantido com %s em %s (%d de dano)%s!") % [Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name), Loc.t(target.creature.creature_name), dmg, suffix])
		events.hit_landed.emit({"attacker": attacker, "target": target, "damage": applied, "critical": true, "kind": &"technique"})
		apply_reflect_damage(int(result["reflect"]), attacker, target)
		if dmg > 0:
			apply_attack_bonus_effect(attacker, target, attack)
		_changed()
		end_turn()
		return

	spend_resource(attacker, attack.cost_type, attack.cost_amount)
	events.technique_used.emit({"attacker": attacker, "attack": attack, "targets": [target]})

	var hit := resolve_attack_hit(natural, attacker, target, attack.attribute_used)
	var blocked := hit and _quick_defense_blocks(attacker, target, natural, attack.attribute_used)
	consume_hit_penalty(attacker)
	if blocked:
		events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"technique", "blocked": true})
	elif hit:
		var base_dmg := CombatRules.technique_damage(Dice.roll(attack.damage_dice), attacker.get_attribute(attack.attribute_used))
		var result := resolve_damage(attacker, target, attack, base_dmg, false)
		var dmg: int = result["damage"]
		var suffix := format_notes(result["notes"]) + terrain_note(attacker, target, dmg > 0)
		var applied := deal_damage(target, dmg, attacker)
		events.hit_landed.emit({"attacker": attacker, "target": target, "damage": applied, "critical": false, "kind": &"technique"})
		if dmg == 0:
			_say(Loc.t("%s usa %s, mas %s e imune a esse tipo!%s") % [Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name), Loc.t(target.creature.creature_name), suffix])
		else:
			_say(Loc.t("%s usa %s em %s (%d de dano)%s.") % [Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name), Loc.t(target.creature.creature_name), dmg, suffix])
			apply_attack_bonus_effect(attacker, target, attack)
		apply_reflect_damage(int(result["reflect"]), attacker, target)
	else:
		_say(Loc.t("%s usa %s mas erra%s.") % [Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name), terrain_note(attacker, target, false)])
		events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"technique"})
	_changed()
	end_turn()


# --- Área ---

func _handle_area_attack(cmd: Dictionary) -> void:
	var unit := state.current_unit
	var idx: int = cmd.get("attack_index", -1)
	if _refuse_if_silenced(unit):
		return
	if idx < 0 or idx >= unit.creature.attacks.size():
		Log.warn("combat", "Area recusada (ataque)")
		return
	var attack := unit.creature.attacks[idx]
	if not attack.is_area_effect:
		Log.warn("combat", "Area recusada: %s nao e' de area" % attack.attack_name)
		return
	use_area_attack(unit, attack)


## Um único d20 para o feitiço inteiro: 1 natural falha em todos (gasta o
## custo); 20 natural acerta todos em dobro sem esquiva e sem gastar; fora
## isso, o mesmo d20 vai contra a esquiva de cada alvo. Um dado de dano só.
func use_area_attack(attacker: CombatUnit, attack: AttackData) -> void:
	if not has_enough_resource(attacker, attack.cost_type, attack.cost_amount):
		_say(Loc.t("Recursos insuficientes para %s.") % Loc.t(attack.attack_name))
		_changed()
		return

	var targets := state.area_targets(attacker, attack.range_squares)

	if targets.is_empty():
		spend_resource(attacker, attack.cost_type, attack.cost_amount)
		_say(Loc.t("%s usa %s, mas ninguem esta dentro do alcance de %d quadrados.") % [Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name), attack.range_squares])
		_changed()
		end_turn()
		return

	var natural := Dice.roll(20)

	if CombatRules.is_fumble(natural):
		## Um d20 para o feitiço inteiro: um registro só (sem alvo).
		_emit_natural_roll(attacker, null, natural)
		spend_resource(attacker, attack.cost_type, attack.cost_amount)
		consume_hit_penalty(attacker)
		_say(Loc.t("%s tira 1 conjurando %s — o feitico fraqueja e nao causa dano!") % [Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name)])
		events.technique_used.emit({"attacker": attacker, "attack": attack, "targets": targets})
		## O 1 natural é erro em todos os alvos (Story 2.5: o Ataque Rápido vale
		## também para o 1 da área, como no básico e na Técnica).
		for target in targets:
			events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"area"})
		_changed()
		end_turn()
		return

	var critical := CombatRules.is_critical(natural)
	if not critical:
		spend_resource(attacker, attack.cost_type, attack.cost_amount)

	var base_dmg := CombatRules.technique_damage(Dice.roll(attack.damage_dice), attacker.get_attribute(attack.attribute_used))
	_say(Loc.t("%s conjura %s, atingindo %d alvo(s) num raio de %d quadrados%s!") % [
		Loc.t(attacker.creature.creature_name), Loc.t(attack.attack_name), targets.size(), attack.range_squares,
		Loc.t(" (critico gratuito!)") if critical else "",
	])
	events.technique_used.emit({"attacker": attacker, "attack": attack, "targets": targets})

	if critical:
		_emit_natural_roll(attacker, null, natural)
	for target in targets:
		if not critical and not resolve_attack_hit(natural, attacker, target, attack.attribute_used):
			_say(Loc.t("  %s desvia de %s.") % [Loc.t(target.creature.creature_name), Loc.t(attack.attack_name)])
			events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"area"})
			continue
		if _quick_defense_blocks(attacker, target, natural, attack.attribute_used):
			events.attack_missed.emit({"attacker": attacker, "target": target, "natural": natural, "kind": &"area", "blocked": true})
			continue

		var result := resolve_damage(attacker, target, attack, base_dmg, critical)
		var dmg: int = result["damage"]
		var suffix := format_notes(result["notes"])
		var applied := deal_damage(target, dmg, attacker)
		events.hit_landed.emit({"attacker": attacker, "target": target, "damage": applied, "critical": critical, "kind": &"area"})
		if dmg == 0:
			_say(Loc.t("  %s e imune a esse tipo!%s") % [Loc.t(target.creature.creature_name), suffix])
		else:
			_say(Loc.t("  %d de dano em %s%s.") % [dmg, Loc.t(target.creature.creature_name), suffix])
			apply_attack_bonus_effect(attacker, target, attack)
		apply_reflect_damage(int(result["reflect"]), attacker, target)

	## Um d20 para o feitiço inteiro: a penalidade do Atrapalhar valeu para
	## todos os alvos e acaba aqui.
	consume_hit_penalty(attacker)
	_changed()
	end_turn()


## Reflexo de dano arcano (só Resiste): o atacante recebe de volta uma parte
## do próprio ataque, pelo deal_damage (respeita Portal do Fim etc.).
func apply_reflect_damage(amount: int, attacker: CombatUnit, target: CombatUnit) -> void:
	if amount <= 0 or not attacker.is_alive():
		return
	deal_damage(attacker, amount, target)
	_say(Loc.t("%s reflete %d de dano de volta em %s!") % [Loc.t(target.creature.creature_name), amount, Loc.t(attacker.creature.creature_name)])


## Efeito bônus do ataque (has_bonus_effect) depois de um acerto com dano;
## escala por nível se marcado. Aplicação pelo gancho (Story 1.8).
func apply_attack_bonus_effect(attacker: CombatUnit, target: CombatUnit, attack: AttackData) -> void:
	if not attack.has_bonus_effect:
		return
	var magnitude := attack.bonus_effect_magnitude
	var duration_turns := BalanceConfig.current().effect_duration_turns
	if attack.bonus_effect_use_level_scaling:
		magnitude = EffectLevelScaling.scale_magnitude(attack.bonus_effect_magnitude, attacker.creature.level)
		duration_turns = EffectLevelScaling.scale_duration_turns(attacker.creature.level)
	effects.apply_catalog_effect(attacker, target, attack.bonus_effect, magnitude, duration_turns)


# --- Habilidade especial e Defender ---

func _handle_ability(cmd: Dictionary) -> void:
	var unit := state.current_unit
	var ability := unit.creature.special_ability
	var target := state.unit_at(cmd.get("cell", Vector2i(-1, -1)))
	if _refuse_if_silenced(unit):
		return
	if ability == null or target == null or CombatState.grid_distance(unit.grid_pos, target.grid_pos) > ability.range_squares:
		Log.warn("combat", "Habilidade recusada (sem habilidade, alvo ou alcance)")
		return
	var magnitude := ability.magnitude
	var duration_turns := BalanceConfig.current().effect_duration_turns
	if ability.use_level_scaling:
		magnitude = EffectLevelScaling.scale_magnitude(ability.magnitude, unit.creature.level)
		duration_turns = EffectLevelScaling.scale_duration_turns(unit.creature.level)
	if ability.has_catalog_reference:
		effects.apply_catalog_effect(unit, target, ability.catalog_effect, magnitude, duration_turns)
	else:
		effects.apply_effect(Loc.t(unit.creature.creature_name), Loc.t(ability.ability_name), ability.effect, magnitude, target, duration_turns)
	end_turn()


func _handle_defend(_cmd: Dictionary) -> void:
	var unit := state.current_unit
	unit.is_defending = true
	_say(Loc.t("%s entra em posicao de defesa (usara Resistencia contra ataques ate agir de novo).") % Loc.t(unit.creature.creature_name))
	end_turn()


# --- Movimento ---

## Uma regra para jogador, rede e IA: célula da arena, livre e não bloqueada.
## Todos andam dentro do que sobrou no turno (Chebyshev), a IA também (Story
## 1.9); o `ai_reason` da IA só escolhe o texto do log.
func _handle_move(cmd: Dictionary) -> void:
	var unit := state.current_unit
	var pos: Vector2i = cmd.get("cell", Vector2i(-1, -1))
	if state.is_movement_blocked(pos) or state.unit_at(pos) != null:
		Log.warn("combat", "Movimento recusado: celula %s bloqueada ou ocupada" % [pos])
		return
	var remaining := unit.effective_movement() - state.movement_used_this_turn
	var dist := CombatState.grid_distance(unit.grid_pos, pos)
	if remaining <= 0 or dist > remaining:
		Log.warn("combat", "Movimento recusado: %d de distancia, %d restante" % [dist, remaining])
		return
	unit.grid_pos = pos
	state.movement_used_this_turn += dist
	## `ai_reason` (movimento da IA) só escolhe o texto; o orçamento é o mesmo.
	match cmd.get("ai_reason", &""):
		&"height":
			_say(Loc.t("%s busca uma posicao elevada pra atacar com vantagem.") % Loc.t(unit.creature.creature_name))
		&"chase":
			_say(Loc.t("%s se aproxima.") % Loc.t(unit.creature.creature_name))
		_:
			_say(Loc.t("%s se move.") % Loc.t(unit.creature.creature_name))
	_changed()


func _handle_undo_move(_cmd: Dictionary) -> void:
	var unit := state.current_unit
	if state.movement_used_this_turn <= 0:
		return
	unit.grid_pos = state.turn_start_pos
	state.movement_used_this_turn = 0
	_say(Loc.t("%s desfaz a movimentacao e volta pra posicao inicial do turno.") % Loc.t(unit.creature.creature_name))
	_changed()


# --- Árvore (Story 1.7, FR9) ---

## Só o ataque básico atinge a árvore: acerto garantido (sem d20), 1 HP por
## golpe, qualquer que seja o atributo. Recusa célula sem árvore em pé ou
## longe (o protótipo encerrava o turno à toa nesse caso).
func _handle_attack_tree(cmd: Dictionary) -> void:
	var unit := state.current_unit
	var tree_pos: Vector2i = cmd.get("cell", Vector2i(-1, -1))
	if not state.is_standing_tree(tree_pos) or CombatState.grid_distance(unit.grid_pos, tree_pos) > 1:
		Log.warn("combat", "Ataque a arvore recusado em %s" % [tree_pos])
		return
	state.trees[tree_pos].hp -= 1
	_say(Loc.t("%s acerta a arvore (%d/%d de vida restante).") % [Loc.t(unit.creature.creature_name), state.trees[tree_pos].hp, state.trees[tree_pos].max_hp])
	if state.trees[tree_pos].hp <= 0:
		fell_tree(unit, tree_pos)
	_changed()
	end_turn()


## A árvore cai no sentido oposto a quem deu o golpe final e ocupa também a
## célula da queda (tronco), se ela estiver livre de obstáculo. Quem estiver
## lá leva o dano da queda e é empurrado (obrigatório se o tronco bloquear).
func fell_tree(attacker: CombatUnit, tree_pos: Vector2i) -> void:
	state.trees[tree_pos].hp = 0
	state.trees[tree_pos].fallen = true

	var fall_dir := CombatArena.fall_direction(attacker.grid_pos, tree_pos)
	_say(Loc.t("A arvore desaba, caindo para o %s!") % CombatArena.direction_name(fall_dir))

	var landing_pos := tree_pos + fall_dir
	## O tronco só se estende para uma célula da arena (não para buraco ou canto
	## cortado) que ainda não tenha obstáculo.
	var trunk_blocks_landing := state.valid_cells.has(landing_pos) and not state.terrain_obstacles.has(landing_pos)
	if trunk_blocks_landing:
		state.terrain_obstacles[landing_pos] = "arvore_caida"
		_say(Loc.t("O tronco se estende e bloqueia a celula vizinha tambem."))

	var victim := state.unit_at(landing_pos)
	if victim == null:
		return

	var fall_damage := Dice.roll(BalanceConfig.current().tree_fall_damage_dice)
	var applied := deal_damage(victim, fall_damage, attacker)
	_say(Loc.t("%s e' esmagado pela queda da arvore (%d de dano)!") % [Loc.t(victim.creature.creature_name), fall_damage])
	events.hit_landed.emit({"attacker": attacker, "target": victim, "damage": applied, "critical": false, "kind": &"tree_fall"})

	if not victim.is_alive():
		return

	if trunk_blocks_landing:
		_knock_unit_out_of(victim, landing_pos, fall_dir)
	else:
		var knockback_pos := landing_pos + fall_dir
		if state.is_valid_cell(knockback_pos) and state.unit_at(knockback_pos) == null and not state.is_movement_blocked(knockback_pos):
			victim.grid_pos = knockback_pos
			_say(Loc.t("%s e' arremessado para tras pela queda!") % Loc.t(victim.creature.creature_name))


## Empurra a unidade para fora da célula que virou tronco: reto na direção da
## queda, depois para os lados e, por último, qualquer vizinha livre.
func _knock_unit_out_of(unit: CombatUnit, from_pos: Vector2i, fall_dir: Vector2i) -> void:
	var side_a := Vector2i(-fall_dir.y, fall_dir.x)
	var side_b := Vector2i(fall_dir.y, -fall_dir.x)
	var candidates: Array[Vector2i] = [from_pos + fall_dir, from_pos + side_a, from_pos + side_b]
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var extra := from_pos + Vector2i(dx, dy)
			if not candidates.has(extra):
				candidates.append(extra)
	for candidate in candidates:
		if state.is_valid_cell(candidate) and state.unit_at(candidate) == null and not state.is_movement_blocked(candidate):
			unit.grid_pos = candidate
			_say(Loc.t("%s e' arremessado para fora do caminho da arvore!") % Loc.t(unit.creature.creature_name))
			return
	_say(Loc.t("%s fica sem espaco pra ser empurrado — preso junto ao tronco!") % Loc.t(unit.creature.creature_name))


# --- Bolsa (ações bônus; não encerram o turno) ---

## Item de Vigor ou Energia que não recuperaria nada (cheio ou sem reserva): avisa
## no log e devolve true, para não gastar item nem ação.
func _refuse_useless_item(item: HealingItemData, unit: CombatUnit) -> bool:
	if ItemUse.target_error(item, unit.creature) == &"":
		return false
	var args := {"item": Loc.t(item.item_name), "target": Loc.t(unit.creature.creature_name)}
	## Em rede a recusa é privada: o log diria ao adversário o que há na bolsa.
	if state.network_mode == "local":
		_say(tr("COMBAT.ITEM.LOG_NOTHING").format(args))
	else:
		events.action_refused.emit(unit.team, "COMBAT.ITEM.LOG_NOTHING", args)
	return true


## Luta sem itens (Story 7.1): recusa com uma linha no log, sem gastar nada.
func _refuse_forbidden_item() -> bool:
	if state.items_allowed:
		return false
	_say(tr("COMBAT.ITEM.LOG_FORBIDDEN"))
	return true


func _restore_with_item(user_name: String, item: HealingItemData, unit: CombatUnit, amount: int) -> void:
	var healed := ItemUse.restore(unit.creature, item.target, amount)
	var key := "COMBAT.ITEM.LOG_VIGOR" if item.target == HealingItemData.Target.VIGOR else "COMBAT.ITEM.LOG_ENERGY"
	_say(tr(key).format({"user": user_name, "item": Loc.t(item.item_name), "amount": healed, "target": Loc.t(unit.creature.creature_name)}))
	_changed()


## O comando leva o id do item, nunca o objeto (Story 8.4): a pilha é a da
## bolsa do lado de quem age.
func _handle_use_item(cmd: Dictionary) -> void:
	if _refuse_forbidden_item():
		## A vez continua: a bolsa já fechou quando o pedido chegou.
		_changed()
		return
	var unit := state.current_unit
	var side := state.side_state(unit.team)
	var stack := side.stack_of(StringName(cmd.get("item_id", &"")))
	## A bolsa é do jogador: nunca na vez da ajudante.
	if side.bonus_actions <= 0 or stack == null or unit.is_helper:
		Log.warn("combat", "Item recusado (sem acao bonus ou fora da bolsa)")
		return
	var healing_item := stack.item as HealingItemData
	if healing_item == null:
		Log.warn("combat", "Item recusado: nao e' item de cura")
		return
	var restoring := ItemUse.restores_resource(healing_item)
	if restoring and _refuse_useless_item(healing_item, unit):
		## A bolsa já fechou quando o pedido chega: a recusa vai para o log.
		_changed()
		return
	var magnitude := healing_item.effect.magnitude
	if healing_item.effect.uses_dice:
		magnitude = Dice.roll(healing_item.effect.magnitude)
	if restoring:
		_restore_with_item(Loc.t(unit.creature.creature_name), healing_item, unit, magnitude)
	else:
		effects.apply_effect(Loc.t(unit.creature.creature_name), Loc.t(healing_item.item_name), healing_item.effect.effect_type, magnitude, unit, -1)
	_spend_stack(side, stack)
	side.bonus_actions -= 1
	_changed()


## O comando leva a posição no banco do lado de quem age, nunca a criatura.
func _handle_swap(cmd: Dictionary) -> void:
	var unit := state.current_unit
	var side := state.side_state(unit.team)
	var index := int(cmd.get("bench_index", -1))
	if side.bonus_actions <= 0 or index < 0 or index >= side.bench.size() or unit.is_helper:
		Log.warn("combat", "Troca recusada (sem acao bonus ou fora do banco)")
		return
	var creature := side.bench[index]
	if side.creatures_out.has(creature):
		## Recusa visível: a bolsa já fechou quando o pedido chega.
		_say(Loc.t("%s saiu pelo Portal do Fim e nao volta a esta luta.") % Loc.t(creature.creature_name))
		_changed()
		return
	var leaving := Loc.t(unit.creature.creature_name)
	if replace_creature(unit, creature) == null:
		Log.warn("combat", "Troca recusada: criatura caida")
		return
	side.bonus_actions -= 1
	if state.network_mode == "local":
		_say(Loc.t("Voce troca para %s!") % Loc.t(creature.creature_name))
	else:
		## O log é o mesmo nas duas telas: "você" valeria para quem não trocou.
		_say(tr("PVP.LOG_SWAP").format({"old": leaving, "new": Loc.t(creature.creature_name)}))
	_changed()


## Núcleo da troca voluntária e da obrigatória: o banco do lado recebe a que
## estava em campo e o estado de batalha é zerado (mesma célula e mesma
## iniciativa). Recusa criatura fora do banco, sem vida ou que saiu pelo Portal
## do Fim (devolve null).
func replace_creature(unit: CombatUnit, new_creature: CreatureData) -> CombatUnit:
	if unit == null:
		return null
	var side := state.side_state(unit.team)
	if not side.bench.has(new_creature) or not state.is_eligible_substitute(new_creature, unit.team):
		return null
	side.bench.erase(new_creature)
	side.bench.append(unit.creature)
	unit.creature = new_creature
	unit.reset_battle_state()
	side.creatures_used[new_creature] = true
	return unit


## A troca obrigatória do solo: na criatura do jogador em campo.
func replace_player_creature(new_creature: CreatureData) -> CombatUnit:
	return replace_creature(state.player_unit(), new_creature)


## Pode entrar em campo: viva e não saiu pelo Portal do Fim (FR14).
func is_eligible_substitute(creature: CreatureData) -> bool:
	return state.is_eligible_substitute(creature)


## Primeira criatura do banco que pode entrar, ou null.
func eligible_bench_creature() -> CreatureData:
	return state.eligible_bench_creature()


## Troca obrigatória (FR13): a criatura em campo do lado está fora (caiu ou
## saiu pelo Portal), o lado não fugiu, a luta não acabou e há substituta
## elegível no banco. No solo só o jogador troca, e "não acabou" é haver
## inimigo vivo (senão é vitória).
func needs_forced_swap(side: int = CombatState.TEAM_PLAYER) -> bool:
	if state.side_state(side).fled:
		return false
	var unit := state.side_unit(side)
	if unit == null or unit.is_alive():
		return false
	if state.network_mode == "local":
		if side != CombatState.TEAM_PLAYER or state.standing_enemies().is_empty():
			return false
	elif state.winner_side() >= 0:
		return false
	return state.eligible_bench_creature(side) != null


## Só em rede: os lados que têm de escolher a substituta. No solo quem cuida é
## o portão da cena (needs_forced_swap).
func pending_forced_swaps() -> Array[int]:
	var out: Array[int] = []
	if state.network_mode == "local":
		return out
	for side in 2:
		if needs_forced_swap(side):
			out.append(side)
	return out


## Os lados cuja escolha o host está esperando agora. Vazio no meio de uma
## resolução ou de uma janela: o estado ainda pode mudar.
func swap_waiting() -> Array[int]:
	var none: Array[int] = []
	if _phase != Phase.TURN_END and _phase != Phase.AWAITING_COMMAND:
		return none
	return pending_forced_swaps()


static func forced_swap_command(side: int, bench_index: int) -> Dictionary:
	return {"type": FORCED_SWAP, "actor": -1, "side": side, "bench_index": bench_index}


func _forced_swap_rejection_reason(cmd: Dictionary) -> String:
	var side := int(cmd.get("side", -1))
	if not swap_waiting().has(side):
		return "troca obrigatoria nao esta pendente"
	var bench := state.side_state(side).bench
	var index := int(cmd.get("bench_index", -1))
	if index < 0 or index >= bench.size() or not state.is_eligible_substitute(bench[index], side):
		return "substituta invalida"
	return ""


## A escolha não gasta ação bônus. Com todas feitas, o combate continua de onde
## parou: no portão do turno seguinte, ou no meio do turno de quem derrubou.
func _execute_forced_swap(cmd: Dictionary) -> void:
	var side := int(cmd.side)
	_swap_left.erase(side)
	var creature: CreatureData = state.side_state(side).bench[int(cmd.bench_index)]
	replace_creature(state.side_unit(side), creature)
	_say(tr("PVP.LOG_ENTER").format({"name": Loc.t(creature.creature_name)}))
	events.command_resolved.emit(cmd)
	_changed()
	if not pending_forced_swaps().is_empty():
		return
	if _phase == Phase.TURN_END:
		start_next_turn()
	else:
		turn_ready.emit(state.current_unit, false)


# --- Fugir / passar ---

## Fugir (FR7): 1d20 > BalanceConfig.flee_threshold ou 20 natural foge; 1
## natural dá ao inimigo mais próximo um ataque garantido; senão falha. A fuga
## do jogador encerra a luta como fuga (sem troca obrigatória).
func _handle_flee(_cmd: Dictionary) -> void:
	var unit := state.current_unit
	var roll := Dice.roll(20)
	var threshold: int = BalanceConfig.current().flee_threshold
	## Um resultado só decide a fuga e vai para o registro da rolagem.
	var flee_outcome: StringName = &"fumble" if CombatRules.is_fumble(roll) else (&"critical" if CombatRules.is_critical(roll) else (&"fled" if roll > threshold else &"flee_failed"))
	events.roll_made.emit({"kind": &"flee", "actor": unit, "target": null, "natural": roll, "terms": [], "total": roll, "against": {"label": &"flee_threshold", "value": threshold}, "outcome": flee_outcome})
	if flee_outcome == &"fumble":
		_say(Loc.t("%s tira 1 tentando fugir — falha critica!") % Loc.t(unit.creature.creature_name))
		guaranteed_counter_attack(ai.closest_enemy_of(unit), unit)
	elif flee_outcome == &"critical":
		unit.has_fled = true
		if not unit.is_helper:
			state.side_state(unit.team).fled = true
		_say(Loc.t("%s tira 20 e foge do combate com sucesso garantido!") % Loc.t(unit.creature.creature_name))
	elif flee_outcome == &"fled":
		unit.has_fled = true
		if not unit.is_helper:
			state.side_state(unit.team).fled = true
		_say(Loc.t("%s fugiu do combate! (rolou %d)") % [Loc.t(unit.creature.creature_name), roll])
	else:
		_say(Loc.t("%s tentou fugir mas falhou. (rolou %d)") % [Loc.t(unit.creature.creature_name), roll])
	end_turn()


func _handle_pass(_cmd: Dictionary) -> void:
	end_turn()


# --- Recursos ---

## Silenciado (Mudez/Inutilização): recusa a Técnica, a área ou a habilidade
## com uma linha de log, para o jogador (e o cliente, pelo estado do host)
## saber por que nada aconteceu. Devolve true se recusou.
func _refuse_if_silenced(unit: CombatUnit) -> bool:
	if not is_silenced(unit):
		return false
	_say(Loc.t("%s esta silenciado e so' pode usar ataque basico, defender ou fugir.") % Loc.t(unit.creature.creature_name))
	_changed()
	return true


static func is_silenced(unit: CombatUnit) -> bool:
	return unit.active_negative_effect != null and SILENCE_NEGATIVE_KINDS.has(unit.active_negative_effect["kind"])


static func resource_stat(unit: CombatUnit, cost_type: AttackData.CostType) -> Stat:
	match cost_type:
		AttackData.CostType.VIGOR: return unit.creature.vigor
		AttackData.CostType.MANA: return unit.creature.energia.mana
		AttackData.CostType.KI: return unit.creature.energia.ki
		AttackData.CostType.USOS: return unit.creature.energia.usos
		AttackData.CostType.RUNAS: return unit.creature.energia.runas
		AttackData.CostType.BRUXARIAS: return unit.creature.energia.bruxarias
		AttackData.CostType.FEITICARIAS: return unit.creature.energia.feiticarias
		_: return null


## Guarda cuja reserva temporária cobre esse custo (Sobremana → Mana,
## Sobrevigor → Vigor), ou -1 se nenhuma.
static func reserve_guard_for(cost_type: AttackData.CostType) -> int:
	match cost_type:
		AttackData.CostType.MANA: return EffectCatalog.Kind.SOBREMANA
		AttackData.CostType.VIGOR: return EffectCatalog.Kind.SOBREVIGOR
		_: return -1


static func has_enough_resource(unit: CombatUnit, cost_type: AttackData.CostType, amount: int) -> bool:
	var stat := resource_stat(unit, cost_type)
	if stat == null:
		return true
	var reserve_kind := reserve_guard_for(cost_type)
	var reserve := unit.reserve_total(reserve_kind) if reserve_kind >= 0 else 0
	return stat.current_value + reserve >= amount


## A reserva temporária (Sobremana/Sobrevigor) é gasta primeiro; só o que
## sobrar sai do recurso base da criatura.
static func spend_resource(unit: CombatUnit, cost_type: AttackData.CostType, amount: int) -> void:
	var stat := resource_stat(unit, cost_type)
	if stat == null:
		return
	var reserve_kind := reserve_guard_for(cost_type)
	var rest := unit.consume_reserve(reserve_kind, amount) if reserve_kind >= 0 else amount
	stat.modify(-rest)


static func cost_type_name(cost_type: AttackData.CostType) -> String:
	match cost_type:
		AttackData.CostType.NENHUM: return Loc.t("Gratis")
		AttackData.CostType.VIGOR: return Loc.t("Vigor")
		AttackData.CostType.MANA: return Loc.t("Mana")
		AttackData.CostType.KI: return Loc.t("Ki")
		AttackData.CostType.USOS: return Loc.t("Usos")
		AttackData.CostType.RUNAS: return Loc.t("Runas")
		AttackData.CostType.BRUXARIAS: return Loc.t("Bruxarias")
		AttackData.CostType.FEITICARIAS: return Loc.t("Feiticarias")
		_: return ""


# --- Acerto ---

## Resolve se um ataque acerta (o chamador já tratou o 1/20 natural do
## atacante). Consome a esquiva do alvo se ele tiver.
func resolve_attack_hit(natural: int, attacker: CombatUnit, target: CombatUnit, attack_attribute: CombatAttributes.AttributeType) -> bool:
	var terms := hit_terms(attacker, target, attack_attribute)
	if target.active_negative_effect != null and AUTO_HIT_NEGATIVE_KINDS.has(target.active_negative_effect["kind"]):
		_emit_roll(&"hit", attacker, target, natural, terms, {}, &"auto_hit")
		_say(Loc.t("%s esta %s e e' atingido em cheio!") % [Loc.t(target.creature.creature_name), EffectCatalog.name_of(target.active_negative_effect["kind"]).to_lower()])
		return true

	## O bônus do acerto é a soma dos termos mostrados: uma fonte só para a
	## regra e para a conta na tela.
	var attack_bonus := 0
	for term in terms:
		attack_bonus += int(term.value)

	## O d20 de defesa só é rolado quando a regra o usa (alvo com esquiva e
	## defendendo), para não mudar a sequência de rolagens do seed.
	var def_natural := 0
	if target.dodges_remaining > 0 and target.is_defending:
		def_natural = Dice.roll(20)

	var resistencia := target.get_attribute(CombatAttributes.AttributeType.RESISTENCIA)
	var result := CombatRules.resolve_hit(natural, attack_bonus, target.dodges_remaining, target.creature.dodge_class, target.is_defending, def_natural, resistencia)
	if result.dodge_used:
		target.dodges_remaining -= 1

	match result.reason:
		&"no_dodges":
			_emit_roll(&"hit", attacker, target, natural, terms, {}, &"no_dodges")
		&"dodge_class":
			_emit_roll(&"hit", attacker, target, natural, terms, {"label": &"dodge_class", "value": target.creature.dodge_class}, &"hit" if result.hit else &"miss")
		&"opposed", &"defense_fumble", &"perfect_block":
			var defense := {"label": &"defense", "actor": target, "natural": def_natural, "terms": [{"label": &"RESISTENCIA", "value": resistencia}], "total": def_natural + resistencia}
			var outcome: StringName = result.reason if result.reason != &"opposed" else (&"hit" if result.hit else &"miss")
			_emit_roll(&"opposed", attacker, target, natural, terms, defense, outcome)
		_:
			Log.warn("combat", "Rolagem de acerto sem registro: motivo %s" % result.reason)

	match result.reason:
		&"no_dodges":
			_say(Loc.t("%s ja esgotou as esquivas da rodada e e atingido em cheio.") % Loc.t(target.creature.creature_name))
		&"defense_fumble":
			_say(Loc.t("%s tira 1 na defesa — falha critica, o ataque acerta em cheio!") % Loc.t(target.creature.creature_name))
		&"perfect_block":
			_say(Loc.t("%s tira 20 na defesa — bloqueio perfeito!") % Loc.t(target.creature.creature_name))
	return result.hit


## Sufixo de log explicando o efeito da altura numa ação (vazio se não há diferença).
func terrain_note(attacker: CombatUnit, target: CombatUnit, include_damage: bool) -> String:
	var parts: Array[String] = []
	var mod := state.height_to_hit_modifier(attacker, target)
	if mod != 0:
		parts.append(Loc.t("%+d de acerto por altura") % mod)
	if include_damage and state.has_height_advantage(attacker, target):
		parts.append(Loc.t("dano dobrado por altura"))
	if parts.is_empty():
		return ""
	return " [%s]" % ", ".join(parts)


static func format_notes(notes: PackedStringArray) -> String:
	if notes.is_empty():
		return ""
	return " [%s]" % ", ".join(notes)


# --- Dano ---

## Ponto central de dano de combate. Toda fonte de dano (ataques,
## contra-ataques, veneno, reflexo, árvore, efeitos) passa por aqui, para
## respeitar Ressurreição, Sobrevida e Portal do Fim.
## Devolve a vida que o alvo de fato perdeu: no máximo a vida que tinha; 0 se
## o Portal do Fim o tirou da luta ou se já estava fora; com Sobrevida, até
## ficar com 1; com Ressurreição, a diferença para a metade da vida (0 se
## voltou com mais do que tinha).
func deal_damage(target: CombatUnit, amount: int, source: CombatUnit = null) -> int:
	if amount <= 0 or not target.is_alive():
		return 0

	var before := target.creature.vida.current_value
	var would_die := target.creature.vida.current_value - amount <= 0

	## Guardas de "nao morrer" tem prioridade sobre a passiva Portal do Fim
	## (sao um recurso escolhido taticamente pelo jogador, entao consomem
	## primeiro). Ressurreicao (mais forte, volta com metade da vida) checa
	## antes de Sobrevida (mais fraca, so 1 HP).
	if would_die and target.has_guard(EffectCatalog.Kind.RESSURREICAO):
		target.remove_one_guard(EffectCatalog.Kind.RESSURREICAO)
		target.creature.vida.current_value = maxi(1, int(round(target.creature.vida.max_value * 0.5)))
		_say(Loc.t("%s cairia, mas Ressurreicao o traz de volta com metade da vida!") % Loc.t(target.creature.creature_name))
		_changed()
		return maxi(0, before - target.creature.vida.current_value)

	if would_die and target.has_guard(EffectCatalog.Kind.SOBREVIDA):
		target.remove_one_guard(EffectCatalog.Kind.SOBREVIDA)
		target.creature.vida.current_value = 1
		_say(Loc.t("%s sobrevive com 1 de vida gracas a Sobrevida!") % Loc.t(target.creature.creature_name))
		_changed()
		return maxi(0, before - target.creature.vida.current_value)

	if would_die and passive_kind(target.creature) == PassiveTraitData.Kind.PORTAL_DO_FIM:
		var roll := Dice.roll(20)
		if roll > target.creature.passive_trait.escape_dc:
			## INTERPRETACAO da regra do Son of History pra' combate com time:
			## na criatura ativa do jogador (solo), escapar = sair de campo. Se
			## o banco tem substituta elegivel (viva e nao saiu pelo Portal),
			## abre a troca obrigatoria; senao a luta acaba como FUGA. A
			## substituta entra sem has_fled.
			## FR14: a criatura do jogador que sai pelo Portal fica fora até o
			## fim da luta (não volta por troca, mesmo com vida).
			if not target.is_helper:
				state.side_state(target.team).creatures_out[target.creature] = true
			target.has_fled = true
			_say(Loc.t("%s ativa Portal do Fim e escapa da batalha com vida! (rolou %d)") % [Loc.t(target.creature.creature_name), roll])
			_changed()
			return 0
		else:
			_say(Loc.t("%s tenta escapar pelo Portal do Fim mas falha! (rolou %d)") % [Loc.t(target.creature.creature_name), roll])

	target.creature.vida.modify(-amount)
	if not target.creature.is_alive():
		events.unit_fell.emit({"unit": target, "by": source})
	return before - target.creature.vida.current_value


## Dano de um golpe que acertou: monta a entrada do CombatRules.resolve_damage
## (regra pura, ordem do FR5) a partir do estado da luta, aplica o efeito
## colateral do Rei do Fim (fúria no alvo) e devolve o resultado com as notas
## de log. `attack` null = golpe sem tipo de dano (básico, contra-ataque).
## Retorna as chaves do resolve_damage mais "notes".
func resolve_damage(attacker: CombatUnit, target: CombatUnit, attack: AttackData, base: int, critical: bool) -> Dictionary:
	var result := CombatRules.resolve_damage(damage_context(attacker, target, attack, base, critical))
	if result.rage_triggered:
		var trait_data := target.creature.passive_trait
		target.rage_bonus_percent = minf(target.rage_bonus_percent + trait_data.rage_increment_percent, trait_data.rage_cap_percent)
	result["notes"] = format_damage_steps(result.steps, attacker, target, attack)
	return result


func damage_context(attacker: CombatUnit, target: CombatUnit, attack: AttackData, base: int, critical: bool) -> Dictionary:
	var ctx := {
		"base": base,
		"attacker_types": attacker.creature.types,
		"defender_types": target.creature.types,
		"critical": critical,
		"height_advantage": state.has_height_advantage(attacker, target),
		"rage_bonus_percent": attacker.rage_bonus_percent,
	}
	if attack == null or not attack.has_damage_type:
		return ctx
	var category := DamageType.category_of(attack.damage_type)
	ctx["has_damage_type"] = true
	ctx["damage_type"] = attack.damage_type
	ctx["attacker_affinities"] = attacker.creature.arcane_affinities
	ctx["defender_affinities"] = target.creature.arcane_affinities
	ctx["reforco_percent"] = attacker.guard_magnitude_sum(reforco_kind(category))
	ctx["defense_halvings"] = count_matching_defenses(target, defense_kind(category))
	ctx["specific_blocks"] = has_specific_defense(target, attack.damage_type)
	ctx["vulnerability"] = vulnerability_multiplier(target, category)
	ctx["defender_is_rei_do_fim"] = passive_kind(target.creature) == PassiveTraitData.Kind.REI_DO_FIM
	return ctx


static func reforco_kind(category: DamageType.Category) -> EffectCatalog.Kind:
	match category:
		DamageType.Category.FISICO: return EffectCatalog.Kind.REFORCO_FISICO
		DamageType.Category.MAGICO: return EffectCatalog.Kind.REFORCO_MAGICO
		_: return EffectCatalog.Kind.REFORCO_ARCANO


static func defense_kind(category: DamageType.Category) -> DefenseData.Kind:
	match category:
		DamageType.Category.FISICO: return DefenseData.Kind.FISICA
		DamageType.Category.MAGICO: return DefenseData.Kind.MAGICA
		_: return DefenseData.Kind.ARCANA


## Defesa Específica (permanente ou temporária) que cobre o tipo exato do ataque.
static func has_specific_defense(unit: CombatUnit, damage_type: DamageType.Type) -> bool:
	for defense in unit.creature.defenses + unit.temp_defenses:
		if defense.kind == DefenseData.Kind.ESPECIFICA and defense.blocked_damage_types.has(damage_type):
			return true
	return false


## Defesas de um tipo, somando as permanentes (creature.defenses) e as
## temporárias concedidas por Guardas (temp_defenses).
static func count_matching_defenses(unit: CombatUnit, kind: DefenseData.Kind) -> int:
	var count := 0
	for defense in unit.creature.defenses:
		if defense.kind == kind:
			count += 1
	for defense in unit.temp_defenses:
		if defense.kind == kind:
			count += 1
	return count


## Fraqueza Física/Mágica/Arcana (Efeito Especial): dano recebido daquela
## categoria × BalanceConfig.category_weakness_multiplier enquanto durar.
static func vulnerability_multiplier(target: CombatUnit, category: DamageType.Category) -> float:
	if target.active_negative_effect == null:
		return 1.0
	var kind: int = target.active_negative_effect["kind"]
	var matches: bool = (
		(kind == EffectCatalog.Kind.FRAQUEZA_FISICA and category == DamageType.Category.FISICO)
		or (kind == EffectCatalog.Kind.FRAQUEZA_MAGICA and category == DamageType.Category.MAGICO)
		or (kind == EffectCatalog.Kind.FRAQUEZA_ARCANA and category == DamageType.Category.ARCANO)
	)
	return BalanceConfig.current().category_weakness_multiplier if matches else 1.0


## Traduz a conta do resolve_damage em notas de log (mesmos textos de antes
## onde a regra não mudou). Crítico e altura já aparecem na mensagem da ação.
static func format_damage_steps(steps: Array, attacker: CombatUnit, target: CombatUnit, attack: AttackData) -> PackedStringArray:
	var notes := PackedStringArray()
	var target_name := Loc.t(target.creature.creature_name)
	var type_label := DamageType.type_name(attack.damage_type) if attack != null else ""
	var category := DamageType.category_of(attack.damage_type) if attack != null else DamageType.Category.FISICO
	for s in steps:
		var percent := int(round((float(s.mult) - 1.0) * 100.0))
		match s.step:
			&"same_type":
				notes.append(Loc.t("mesmo tipo arcano (+25%)"))
			&"reforco":
				if category == DamageType.Category.ARCANO:
					notes.append(Loc.t("Reforco Arcano (+%d%%)") % s.percent)
				else:
					notes.append("%s (+%d%%)" % [EffectCatalog.name_of(reforco_kind(category)), s.percent])
			&"rei_do_fim":
				var trait_data := target.creature.passive_trait
				notes.append(Loc.t("%s vira Anula por Rei do Fim e fica com +%d%% de dano (total %d%%)") % [target_name, int(trait_data.rage_increment_percent * 100), int(target.rage_bonus_percent * 100)])
			&"anula":
				notes.append(Loc.t("%s anula %s") % [target_name, type_label])
			&"resiste":
				notes.append(Loc.t("%s resiste a %s (dano pela metade, reflete o dobro)") % [target_name, type_label])
			&"fraqueza":
				notes.append(Loc.t("%s tem fraqueza a %s (dano em dobro)") % [target_name, type_label])
			&"specific":
				notes.append(Loc.t("%s tem Defesa Especifica contra %s — dano anulado") % [target_name, type_label])
			&"defense":
				var category_label := DamageType.category_name(category)
				var defense_label := Loc.t("Arcana") if category == DamageType.Category.ARCANO else category_label
				notes.append(Loc.t("%s reduz dano %s pela metade (%dx, Defesa %s)") % [target_name, category_label, s.count, defense_label])
			&"vulnerability":
				var weakness_label := Loc.t("Fraqueza Arcana") if category == DamageType.Category.ARCANO else Loc.t("Fraqueza %s") % DamageType.category_name(category)
				notes.append(Loc.t("%s esta com %s (+%d%% de dano)") % [target_name, weakness_label, percent])
			&"type_matrix":
				var kind_label := Loc.t("vantagem") if float(s.mult) > 1.0 else Loc.t("desvantagem")
				notes.append(Loc.t("%s de tipo de criatura (x%s)") % [kind_label, String.num(float(s.mult), 2)])
			&"immune":
				notes.append(Loc.t("%s e imune a %s") % [target_name, creature_types_label(attacker.creature)])
	return notes


static func creature_types_label(creature: CreatureData) -> String:
	var names: Array[String] = []
	for creature_type in creature.types:
		names.append(CreatureType.type_name(creature_type))
	return "/".join(names)


static func passive_kind(creature: CreatureData) -> int:
	if creature.passive_trait == null:
		return -1
	return creature.passive_trait.kind


## Garras do Fim: recupera uma fração do máximo de cada energia.
static func refund_all_energy(creature: CreatureData, percent: float) -> void:
	for stat in [creature.energia.mana, creature.energia.ki, creature.energia.usos, creature.energia.runas, creature.energia.bruxarias, creature.energia.feiticarias]:
		stat.modify(int(round(stat.max_value * percent)))


# --- Registro de rolagens (Story 1.6) ---

## Só monta e emite o registro com números já calculados: nada de Dice aqui.
func _emit_roll(kind: StringName, actor: CombatUnit, target: CombatUnit, natural: int, terms: Array, against: Dictionary, outcome: StringName) -> void:
	var total := natural
	for term in terms:
		total += int(term.value)
	events.roll_made.emit({
		"kind": kind, "actor": actor, "target": target, "natural": natural,
		"terms": terms, "total": total, "against": against, "outcome": outcome,
	})


## Termos do acerto: atributo usado, altura (±5, se houver), Abençoar, a
## sinergia espécie × classe (Story 2.7) e a penalidade do Atrapalhar.
func hit_terms(attacker: CombatUnit, target: CombatUnit, attack_attribute: CombatAttributes.AttributeType) -> Array:
	var terms: Array = [{"label": StringName(CombatAttributes.AttributeType.keys()[attack_attribute]), "value": attacker.get_attribute(attack_attribute)}]
	var height := state.height_to_hit_modifier(attacker, target)
	if height != 0:
		terms.append({"label": &"HEIGHT", "value": height})
	var blessing := attacker.guard_magnitude_sum(EffectCatalog.Kind.ABENCOAR)
	if blessing != 0:
		terms.append({"label": &"BLESSING", "value": blessing})
	var synergy := _synergy_bonus(attacker)
	if synergy != 0:
		terms.append({"label": &"SYNERGY", "value": synergy})
	## Atrapalhar do aluno (Story 2.5): −1d4 já rolado, no próximo golpe.
	if attacker.hit_penalty > 0:
		terms.append({"label": &"HINDER", "value": -attacker.hit_penalty})
	return terms


## Sinergia espécie × classe (FR22): só a criatura de um lado com aluno (nunca a
## ajudante); a classe é a desse aluno e a espécie é o species_id da criatura.
func _synergy_bonus(unit: CombatUnit) -> int:
	var student := state.side_state(unit.team).student
	if student == null or unit.is_helper:
		return 0
	return BalanceConfig.current().synergy_bonus(unit.creature.species_id, student.student_class_id)


## 1 ou 20 natural do atacante, tratados antes do acerto (sem conta de CE).
func _emit_natural_roll(attacker: CombatUnit, target: CombatUnit, natural: int) -> void:
	_emit_roll(&"hit", attacker, target, natural, [], {}, &"critical" if CombatRules.is_critical(natural) else &"fumble")


# --- Saída para a cena ---

func _say(text: String) -> void:
	events.message_logged.emit(text)


func _changed() -> void:
	events.state_changed.emit()
