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
## Sem aluno ou fora do solo nada é anotado nem contado: a luta é a mesma.

const TRIGGER_ATTACK_MISSED := &"attack_missed"
const TRIGGER_TECHNIQUE_USED := &"technique_used"
const TRIGGER_HIT_STREAK_2 := &"hit_streak_2"
## Acertos seguidos do mesmo inimigo na aliada que disparam o Atrapalhar.
const HIT_STREAK_LENGTH := 2

var _controller: CombatController
## Gatilhos anotados no comando que está resolvendo: [{trigger, ctx}].
var _pending: Array[Dictionary] = []
## Acertos seguidos de cada criatura inimiga na aliada: CombatUnit ->
## {creature, count}. Atravessa turnos e rodadas; zera no erro dela, no
## disparo e quando a criatura aliada atingida muda (troca: decisão da
## revisão — "2 vezes seguidas" é na mesma criatura). O contra-ataque conta.
var _hit_streak: Dictionary = {}


func _init(controller: CombatController) -> void:
	_controller = controller
	controller.events.attack_missed.connect(_on_attack_missed)
	controller.events.hit_landed.connect(_on_hit_landed)


## Reações só no solo e com aluno (o aluno em rede é do Epic 8).
func is_active() -> bool:
	var state := _controller.state
	return state.has_student() and state.network_mode == "local"


## Skills de reação entre as 4 ativas do aluno com esse gatilho que dá para
## usar agora: ação da rodada livre e recurso suficiente. Cada skill uma vez.
func eligible_options(trigger: StringName) -> Array[StringName]:
	var options: Array[StringName] = []
	if not is_active():
		return options
	var state := _controller.state
	if not state.student_action_ready(CombatState.TEAM_PLAYER):
		return options
	for skill_id in state.student.active_skill_ids():
		if options.has(skill_id) or not ContentDB.has_student_skill(skill_id):
			continue
		var skill: StudentSkillData = ContentDB.student_skill(skill_id)
		if skill.kind == StudentSkillData.Kind.REACAO and skill.trigger == trigger and CombatController.student_can_pay(state.student, skill):
			options.append(skill_id)
	return options


## Antes do comando: Técnica/Magia da criatura inimiga da vez que vai resolver
## e atingir a aliada abre a janela da Defesa Rápida. {options, triggers}.
func pre_command_options(cmd: Dictionary) -> Dictionary:
	var found := {"options": [] as Array[StringName], "triggers": [] as Array[Dictionary]}
	if not is_active():
		return found
	var type: StringName = cmd.get("type", &"")
	if type != &"technique" and type != &"area_attack":
		return found
	if not _controller.enemy_technique_hits_player(cmd):
		return found
	var attacker := _controller.state.current_unit
	var attack: AttackData = attacker.creature.attacks[int(cmd.attack_index)]
	_add_options(found, TRIGGER_TECHNIQUE_USED, {"attacker": attacker, "attack": attack, "target": _controller.state.player_unit()})
	return found


## Depois do comando: as opções dos gatilhos anotados (atacante ainda vivo) e
## limpa as anotações. Vários gatilhos = uma janela só, com as opções juntas.
func take_post_command_options() -> Dictionary:
	var found := {"options": [] as Array[StringName], "triggers": [] as Array[Dictionary]}
	var pending := _pending
	_pending = []
	## Luta já decidida (derrota, fuga): nada de janela nem de gasto à toa.
	if _controller.state.battle_outcome() != &"ongoing":
		return found
	for entry in pending:
		var attacker := entry.ctx.get("attacker") as CombatUnit
		if attacker == null or not attacker.is_alive() or attacker.team == CombatState.TEAM_PLAYER:
			continue
		_add_options(found, entry.trigger, entry.ctx)
	return found


## Acertos seguidos que `unit` tem na aliada agora (para os testes).
func streak_of(unit: CombatUnit) -> int:
	return int(_hit_streak.get(unit, {}).get("count", 0))


## `unit` mudou de lado (Story 5.4): a sequência de acertos dela e os gatilhos
## anotados contra ela deixam de valer.
func forget(unit: CombatUnit) -> void:
	_hit_streak.erase(unit)
	_pending = _pending.filter(func(entry: Dictionary) -> bool: return entry.ctx.get("attacker") != unit)


func _add_options(found: Dictionary, trigger: StringName, ctx: Dictionary) -> void:
	for skill_id in eligible_options(trigger):
		if found.options.has(skill_id):
			continue
		found.options.append(skill_id)
		found.triggers.append({"trigger": trigger, "ctx": ctx})


## Golpe de criatura inimiga na aliada (o derrubar de árvore não é golpe).
static func _enemy_on_ally(ctx: Dictionary) -> bool:
	var attacker := ctx.get("attacker") as CombatUnit
	var target := ctx.get("target") as CombatUnit
	## Golpe na ajudante (Story 5.4) não dispara reação: só na criatura do jogador.
	return attacker != null and target != null and attacker.team != CombatState.TEAM_PLAYER and CombatState.is_player_creature(target)


func _on_attack_missed(ctx: Dictionary) -> void:
	if not is_active() or not _enemy_on_ally(ctx):
		return
	_hit_streak.erase(ctx.attacker)
	_pending.append({"trigger": TRIGGER_ATTACK_MISSED, "ctx": ctx})


func _on_hit_landed(ctx: Dictionary) -> void:
	if not is_active() or not _enemy_on_ally(ctx) or ctx.get("kind", &"") == &"tree_fall":
		return
	var victim: CreatureData = ctx.target.creature
	var entry: Dictionary = _hit_streak.get(ctx.attacker, {})
	var streak := 1 if entry.get("creature") != victim else int(entry.count) + 1
	if streak < HIT_STREAK_LENGTH:
		_hit_streak[ctx.attacker] = {"creature": victim, "count": streak}
		return
	## No 2º acerto o gatilho dispara e a sequência volta a 0, com ou sem reação.
	_hit_streak.erase(ctx.attacker)
	_pending.append({"trigger": TRIGGER_HIT_STREAK_2, "ctx": ctx})
