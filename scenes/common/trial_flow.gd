extends Node
## A Provação no mapa (Story 7.1): a escolha ao falar com o xamã, a confirmação
## com as regras, o banner, a luta e a fala dele na volta. É filho do
## NpcTalkFlow, que segura o mapa até `done`. A regra é do TrialService.

const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const TrainingFightScript := preload("res://scenes/common/training_fight.gd")
const BannerScript := preload("res://scenes/common/diagonal_banner.gd")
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


func setup(host: Node) -> void:
	_host = host


## Conversar, Provação ou nada: a conversa e a missão do xamã seguem em
## `converse`, a Provação não as substitui. `enter` e `exit` preparam o mapa
## para a luta; `done` é chamado quando a Provação (ou a recusa) acaba.
func open(npc: NpcData, trial: TrialScript, converse: Callable, enter: Callable, exit: Callable, done: Callable) -> void:
	_npc = npc
	_trial = trial
	_converse = converse
	_enter = enter
	_exit = exit
	_done = done
	OverworldUiScript.open_choice(_host, _spoken(trial.offer_key),
			[tr("TRIAL.BUTTON.TALK"), tr("TRIAL.BUTTON.TRIAL"), tr("FRIEND.BUTTON.NOT_NOW")], _on_offer_chosen)


func _on_offer_chosen(index: int) -> void:
	match index:
		0:
			_converse.call_deferred()
		1:
			_confirm.call_deferred()
		_:
			_done.call_deferred()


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
	## Antes da luta: o inimigo pode agir primeiro e acabá-la dentro do start.
	banner = BannerScript.new()
	add_child(banner)
	banner.show_text(tr("TRIAL.BANNER"), tr(_npc.name_key))
	TrainingFightScript.start(self, enemies, _enter, _exit, _on_fight_ended, _configure_fight)


## Sem itens e, ao contrário do treino, a vitória dá XP às criaturas.
func _configure_fight(combat: CanvasLayer) -> void:
	combat.items_allowed = false
	combat.grants_creature_xp = true


func _on_fight_ended(won: bool) -> void:
	OverworldUiScript.open_choice(_host, _spoken(TrialServiceScript.result_key(_trial, won)),
			[tr("COMMON.OK")], _on_result_chosen)


func _on_result_chosen(_index: int) -> void:
	_done.call_deferred()


func _spoken(key: String) -> String:
	return "%s\n\n%s" % [tr(_npc.name_key), tr(key)]
