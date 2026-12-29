extends Node
## A Provação no mapa (Story 7.1): a escolha ao falar com o xamã (ou a oferta
## obrigatória da primeira vez, 7.3), a confirmação com as regras, o banner, a luta, a fala dele na volta e as rolagens dos
## pontos da maestria (7.2) e do Pergaminho (7.4). É filho do
## NpcTalkFlow, que segura o mapa até `done`. A regra é do TrialService.

const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const TrainingFightScript := preload("res://scenes/common/training_fight.gd")
const BannerScript := preload("res://scenes/common/diagonal_banner.gd")
const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const DicePopupScript := preload("res://scenes/combat/dice_popup.gd")
const TrialServiceScript := preload("res://systems/trials/trial_service.gd")
const TrialScript := preload("res://resources/trial/trial_data.gd")

var _host: Node
var _npc: NpcData
var _trial: TrialScript
var _enter := Callable()
var _exit := Callable()
var _converse := Callable()
var _done := Callable()
## O banner da luta que começou (para os testes).
var banner: BannerScript
## As rolagens da última luta (pontos e Pergaminho); somem sozinhas (para os testes).
var roll_popup: DicePopupScript
## O time do xamã na luta em curso, para conferir a maestria.
var _enemies: Array[CreatureData] = []
## A luta em curso é a tentativa da história (Story 10.3): tem as cenas.
var _story := false

## Cada rolagem fica mais tempo que uma do combate, e no alto, sem cobrir
## a fala do xamã.
const ROLL_SECONDS := 3.0
const ROLL_TOP := 8
const AccessState := preload("res://common/access_state.gd")


func setup(host: Node) -> void:
	_host = host


## Conversar, Provação ou nada: a conversa e a missão do xamã seguem em
## `converse`, a Provação não as substitui. `enter` e `exit` preparam o mapa
## para a luta; `done` é chamado quando a Provação (ou a recusa) acaba.
## Na espera da semana a escolha continua, e "Provação" diz quando voltar.
func open(npc: NpcData, trial: TrialScript, converse: Callable, enter: Callable, exit: Callable, done: Callable) -> void:
	_prepare(npc, trial, enter, exit, done)
	_converse = converse
	_story = false
	var key := trial.offer_key
	if TrialServiceScript.status(GameState.player, trial) == TrialServiceScript.Status.AVAILABLE \
			and TrialServiceScript.last_attempt_day(GameState.player, trial) > 0:
		key = trial.retry_key
	OverworldUiScript.open_choice(_host, _spoken(key),
			[tr("TRIAL.BUTTON.TALK"), tr("TRIAL.BUTTON.TRIAL"), tr("FRIEND.BUTTON.NOT_NOW")], _on_offer_chosen)


## A primeira tentativa (Story 7.3): as regras e só "Encarar". Cancelar também
## começa a luta.
func open_mandatory(npc: NpcData, trial: TrialScript, enter: Callable, exit: Callable, done: Callable) -> void:
	_prepare(npc, trial, enter, exit, done)
	_story = true
	var scene := _play_story(trial.story_before_cutscene, [])
	if scene == null:
		_ask_mandatory("%s\n\n%s" % [_spoken(trial.first_key), tr("TRIAL.RULES")])
		return
	## A cena já chamou: aqui só as regras. Interrompida, nada foi gasto.
	scene.finished.connect(func(_skipped: bool) -> void: _ask_mandatory(tr("TRIAL.RULES")))
	scene.aborted.connect(func() -> void: _done.call_deferred())


func _ask_mandatory(text: String) -> void:
	OverworldUiScript.open_choice(_host, text, [tr("TRIAL.BUTTON.ACCEPT")], _on_mandatory_chosen)


## A cena da história sobre o mapa; null sem cena. `result` são as situações da
## luta (CutsceneRules.FLAGS).
func _play_story(id: StringName, result: Array) -> CutscenePlayer:
	if id == &"":
		return null
	var data := GameState.player
	var flags := result.duplicate()
	if Friendship.turn_of(_npc.id, data) > 0:
		flags.append(&"conhece_tobias")
	return CutscenePlayer.start(_host, id, {"student": data.student, "period": data.calendar.period,
			"flags": flags}) as CutscenePlayer


func _prepare(npc: NpcData, trial: TrialScript, enter: Callable, exit: Callable, done: Callable) -> void:
	_npc = npc
	_trial = trial
	_enter = enter
	_exit = exit
	_done = done


func _on_mandatory_chosen(_index: int) -> void:
	_start.call_deferred()


func _on_offer_chosen(index: int) -> void:
	match index:
		0:
			_converse.call_deferred()
		1:
			if TrialServiceScript.status(GameState.player, _trial) == TrialServiceScript.Status.WAIT_WEEK:
				_show_wait.call_deferred()
			else:
				_confirm.call_deferred()
		_:
			_done.call_deferred()


func _show_wait() -> void:
	var key := _trial.last_key if TrialServiceScript.is_last_week(GameState.player, _trial) else _trial.wait_key
	OverworldUiScript.open_choice(_host, _spoken(key), [tr("COMMON.OK")], _on_result_chosen)


func _confirm() -> void:
	OverworldUiScript.open_choice(_host, tr("TRIAL.RULES"),
			[tr("TRIAL.BUTTON.ACCEPT"), tr("FRIEND.BUTTON.NOT_NOW")], _on_rules_chosen)


func _on_rules_chosen(index: int) -> void:
	if index == 0:
		_start.call_deferred()
	else:
		_done.call_deferred()


func _start() -> void:
	var enemies: Array[CreatureData] = []
	if TrialServiceScript.can_offer(GameState.player, _trial):
		enemies = TrialServiceScript.enemies(_trial)
	if enemies.is_empty():
		_done.call()
		return
	_enemies = enemies
	TrialServiceScript.register_attempt(GameState.player, _trial)
	## Antes da luta: o inimigo pode agir primeiro e acabá-la dentro do start.
	banner = BannerScript.new()
	add_child(banner)
	banner.show_text(tr("TRIAL.BANNER"), tr(_npc.name_key))
	TrainingFightScript.start(self, enemies, _enter, _exit, _on_fight_ended, _configure_fight)


## Sem itens e, ao contrário do treino, a vitória dá XP às criaturas.
func _configure_fight(combat: CanvasLayer) -> void:
	combat.items_allowed = false
	combat.grants_creature_xp = true
	combat.arena_place = &"provacao"


## Maestria e Pergaminho entram no estado antes das animações: fechar o jogo no
## meio delas não perde nem repete nada. O Pergaminho não pede vitória.
func _on_fight_ended(won: bool) -> void:
	var rolled := 0
	if won:
		rolled = TrialServiceScript.claim_mastery(GameState.player, _trial, _enemies)
	var scroll := TrialServiceScript.claim_scroll(GameState.player, _trial, _enemies)
	_enemies = [] as Array[CreatureData]
	## Tudo já está no estado; a cena vem antes dos dados e dos prêmios.
	if _story:
		_story = false
		var outcome := &"provacao_perdida" if not won else (&"provacao_maestria" if rolled > 0 else &"provacao_vencida")
		var scene := _play_story(_trial.story_after_cutscene, [outcome])
		if scene != null:
			scene.finished.connect(func(_skipped: bool) -> void: _show_result("", rolled, scroll))
			scene.aborted.connect(func() -> void: _done.call_deferred())
			return
	_show_result(_spoken(TrialServiceScript.result_key(_trial, won)), rolled, scroll)


## A fala do resultado (vazia depois da cena, que já falou) e os prêmios.
func _show_result(spoken: String, rolled: int, scroll: Dictionary) -> void:
	var rolls: Array[Dictionary] = []
	## Os prêmios vão num bloco só: em 640×360 o diálogo não pode subir até o dado.
	var prizes: Array[String] = []
	if rolled > 0:
		prizes.append(tr("TRIAL.MASTERY").format({"roll": rolled, "total": TrialPoints.balance(GameState.player)}))
		rolls.append({"kind": &"trial_points", "natural": rolled})
	if not scroll.is_empty():
		var key := "TRIAL.SCROLL_WON" if scroll["won"] else "TRIAL.SCROLL_NONE"
		prizes.append(tr(key).format({"roll": scroll["rolled"], "chance": scroll["chance"]}))
		rolls.append({"kind": &"scroll_drop", "natural": scroll["rolled"], "against": {"value": scroll["chance"]},
				"outcome": &"scroll" if scroll["won"] else &"none"})
	var text := spoken
	if not rolls.is_empty():
		text = "\n".join(prizes) if spoken.is_empty() else spoken + "\n\n" + "\n".join(prizes)
		_show_rolls(rolls)
	if text.is_empty():
		_done.call_deferred()
		return
	var dialog := OverworldUiScript.open_choice(_host, text, [tr("COMMON.OK")], _on_result_chosen)
	if not scroll.is_empty() and scroll["won"]:
		dialog.show_icons([ItemIcon.of(TrialServiceScript.scroll_of(_trial))])


## O mesmo dado do combate, sem o log de rolagens. Uma rolagem de cada vez, para
## a segunda não apagar a primeira antes de ela ser lida.
func _show_rolls(rolls: Array[Dictionary]) -> void:
	var student := GameState.player.student
	var actor := student.student_name if student != null else GameState.player.player_name
	for roll in rolls:
		roll["actor_name"] = actor
	var popup := DicePopupScript.new()
	roll_popup = popup
	add_child(popup)
	popup.set_top(ROLL_TOP)
	## Quem tem outra na fila fica um pouco mais, para não sumir antes da troca.
	popup.show_roll(rolls[0], ROLL_SECONDS if rolls.size() == 1 else ROLL_SECONDS + 1.0)
	## Sai da árvore quando a última sumir, e o botão do log nem aparece.
	popup.release()
	if rolls.size() == 1:
		return
	var queue := popup.create_tween()
	for i in range(1, rolls.size()):
		## Mesma velocidade do popup: a fila não passa na frente nem atrás dele.
		queue.tween_interval(ROLL_SECONDS * AccessState.dice_factor())
		queue.tween_callback(popup.show_roll.bind(rolls[i], ROLL_SECONDS))


func _on_result_chosen(_index: int) -> void:
	_done.call_deferred()


func _spoken(key: String) -> String:
	return "%s\n\n%s" % [tr(_npc.name_key), tr(key)]
