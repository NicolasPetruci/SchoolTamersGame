class_name ReactionSystem
extends RefCounted
## Gatilhos das skills de reação do aluno (Story 2.5, FR18; arquitetura P1).
##
## Liga o `trigger` de cada StudentSkillData de Reação aos eventos do combate.
## Só decide QUAIS reações estão disponíveis; quem abre a janela, pausa e
## resolve é o CombatController. Skill de reação nova só declara o `trigger`.
##
## Dois momentos (ver Dev Notes da Story 2.5):
## - depois do comando (`attack_missed`, `hit_streak_2`): durante a resolução
##   os ouvintes só ANOTAM os gatilhos; o controlador pede as opções no ponto
##   de interrupção (take_post_command_options), antes do fim do turno;
## - antes do comando (`technique_used`): a Técnica/Magia inimiga declarada
##   que vai atingir a aliada (pre_command_options), para a Defesa Rápida
##   anular o dano antes de ele entrar.
##
## Vale para o aluno de cada lado (Story 8.5): quem reage é o lado atingido.
## Sem aluno nesse lado nada é anotado nem contado: a luta é a mesma.

const TRIGGER_ATTACK_MISSED := &"attack_missed"
const TRIGGER_TECHNIQUE_USED := &"technique_used"
const TRIGGER_HIT_STREAK_2 := &"hit_streak_2"
## Acertos seguidos do mesmo inimigo na aliada que disparam o Atrapalhar.
const HIT_STREAK_LENGTH := 2

var _controller: CombatController
## Gatilhos anotados no comando que está resolvendo: [{trigger, ctx, side}].
var _pending: Array[Dictionary] = []
## Acertos seguidos de cada criatura atacante na do outro lado: CombatUnit ->
## {creature, source, count}. Atravessa turnos e rodadas; zera no erro dela, no
## disparo e quando a criatura aliada atingida muda (troca: decisão da
## revisão — "2 vezes seguidas" é na mesma criatura). O contra-ataque conta.
var _hit_streak: Dictionary = {}
## Lados cuja criatura levou um golpe neste comando, na ordem: a janela deles
## abre primeiro.
var _struck: Array[int] = []


func _init(controller: CombatController) -> void:
	_controller = controller
	controller.events.attack_missed.connect(_on_attack_missed)
	controller.events.hit_landed.connect(_on_hit_landed)


## Há aluno em algum lado.
func is_active() -> bool:
	return _controller.state.any_student()


## Skills de reação entre as 4 ativas do aluno de `side` com esse gatilho que dá
## para usar agora: ação da rodada livre e recurso suficiente. Cada skill uma vez.
func eligible_options(trigger: StringName, side: int = CombatState.TEAM_PLAYER) -> Array[StringName]:
	var options: Array[StringName] = []
	var state := _controller.state
	if not state.has_student(side) or not state.student_action_ready(side):
		return options
	var student := state.side_state(side).student
	for skill_id in student.active_skill_ids():
		if options.has(skill_id) or not ContentDB.has_student_skill(skill_id):
			continue
		var skill: StudentSkillData = ContentDB.student_skill(skill_id)
		if skill.kind == StudentSkillData.Kind.REACAO and skill.trigger == trigger and CombatController.student_can_pay(student, skill):
			options.append(skill_id)
	return options


## Antes do comando: Técnica/Magia que vai resolver e atingir a criatura do outro
## lado abre a janela da Defesa Rápida dele. {side, options, triggers}.
func pre_command_options(cmd: Dictionary) -> Dictionary:
	var attacker := _controller.state.current_unit
	var found := _window_for(CombatState.TEAM_ENEMY if attacker != null and attacker.team == CombatState.TEAM_PLAYER else CombatState.TEAM_PLAYER)
	var type: StringName = cmd.get("type", &"")
	if (type != &"technique" and type != &"area_attack") or not _controller.state.has_student(found.side):
		return found
	if not _controller.enemy_technique_hits_player(cmd, found.side):
		return found
	var attack: AttackData = attacker.creature.attacks[int(cmd.attack_index)]
	_add_options(found, TRIGGER_TECHNIQUE_USED, {"attacker": attacker, "attack": attack, "target": _controller.state.side_unit(found.side)})
	return found


## Depois do comando: uma janela por lado com opções nos gatilhos anotados
## (atacante ainda vivo), primeiro a de quem sofreu o golpe, e limpa as
## anotações. Vários gatilhos do mesmo lado = uma janela só.
func take_post_command_windows() -> Array[Dictionary]:
	var windows: Array[Dictionary] = []
	var pending := _pending
	var struck := _struck
	_pending = []
	_struck = []
	## Luta já decidida (derrota, fuga): nada de janela nem de gasto à toa.
	if _controller.state.is_over():
		return windows
	var order: Array[int] = []
	order.assign(struck)
	for side in 2:
		if not order.has(side):
			order.append(side)
	for side in order:
		var found := _window_for(side)
		for entry in pending:
			if entry.side != side:
				continue
			var attacker := entry.ctx.get("attacker") as CombatUnit
			if attacker == null or not attacker.is_alive() or attacker.team == side:
				continue
			_add_options(found, entry.trigger, entry.ctx)
		if not found.options.is_empty():
			windows.append(found)
	return windows


## A janela que esperava na fila, conferida de novo na hora de abrir.
func refresh_window(window: Dictionary) -> Dictionary:
	var found := _window_for(window.side)
	if _controller.state.is_over():
		return found
	for trigger: Dictionary in window.triggers:
		var attacker := trigger.ctx.get("attacker") as CombatUnit
		if attacker != null and attacker.is_alive():
			_add_options(found, trigger.trigger, trigger.ctx)
	return found


## Acertos seguidos que `unit` tem na criatura do outro lado (para os testes).
func streak_of(unit: CombatUnit) -> int:
	return int(_hit_streak.get(unit, {}).get("count", 0))


## `unit` mudou de lado (Story 5.4): a sequência de acertos dela e os gatilhos
## anotados contra ela deixam de valer.
func forget(unit: CombatUnit) -> void:
	_hit_streak.erase(unit)
	_pending = _pending.filter(func(entry: Dictionary) -> bool: return entry.ctx.get("attacker") != unit)


static func _window_for(side: int) -> Dictionary:
	return {"side": side, "options": [] as Array[StringName], "triggers": [] as Array[Dictionary]}


func _add_options(found: Dictionary, trigger: StringName, ctx: Dictionary) -> void:
	for skill_id in eligible_options(trigger, found.side):
		if found.options.has(skill_id):
			continue
		found.options.append(skill_id)
		found.triggers.append({"trigger": trigger, "ctx": ctx})


## O lado que reage a um golpe de criatura: o do alvo, se tem aluno (o derrubar
## de árvore não é golpe). -1 = ninguém. Golpe na ajudante (Story 5.4) não
## dispara reação.
func _reactor(ctx: Dictionary) -> int:
	var attacker := ctx.get("attacker") as CombatUnit
	var target := ctx.get("target") as CombatUnit
	if attacker == null or target == null or target.is_helper or attacker.team == target.team:
		return -1
	return target.team if _controller.state.has_student(target.team) else -1


func _on_attack_missed(ctx: Dictionary) -> void:
	var side := _reactor(ctx)
	if side < 0:
		return
	_hit_streak.erase(ctx.attacker)
	_pending.append({"trigger": TRIGGER_ATTACK_MISSED, "ctx": ctx, "side": side})


func _on_hit_landed(ctx: Dictionary) -> void:
	if not is_active() or ctx.get("kind", &"") == &"tree_fall":
		return
	var target := ctx.get("target") as CombatUnit
	if target != null and not _struck.has(target.team):
		_struck.append(target.team)
	var side := _reactor(ctx)
	if side < 0:
		return
	var victim: CreatureData = target.creature
	## Em rede o atacante também pode trocar: a sequência é da criatura.
	var source: CreatureData = ctx.attacker.creature
	var entry: Dictionary = _hit_streak.get(ctx.attacker, {})
	var streak := 1 if entry.get("creature") != victim or entry.get("source") != source else int(entry.count) + 1
	if streak < HIT_STREAK_LENGTH:
		_hit_streak[ctx.attacker] = {"creature": victim, "source": source, "count": streak}
		return
	## No 2º acerto o gatilho dispara e a sequência volta a 0, com ou sem reação.
	_hit_streak.erase(ctx.attacker)
	_pending.append({"trigger": TRIGGER_HIT_STREAK_2, "ctx": ctx, "side": side})
