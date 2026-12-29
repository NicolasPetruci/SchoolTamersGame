extends Node
## O confronto final no hub (Story 10.5): a cena de antes, a luta contra os
## herdeiros, a cena do desfecho e o cartão de fim da v1.0. A regra é do
## Confrontation (systems/story/). É filho do hub, que segura o mapa até
## `finished`; na derrota quem leva o aluno ao dormitório é o próprio hub.
## O beat só é dado por visto no fim: interrompido em qualquer ponto, ele volta.

## O confronto acabou (ou foi interrompido, ou adiado): o mapa está livre.
signal finished
## Perdeu ou fugiu: a derrota normal, e o beat já está remarcado.
signal lost

const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const TrainingFightScript := preload("res://scenes/common/training_fight.gd")
const BannerScript := preload("res://scenes/common/diagonal_banner.gd")
const EndingCard := preload("res://scenes/common/ending_card.gd")

var _host: Node
var _enter := Callable()
var _exit := Callable()
## () -> Dictionary: o contexto das cenas, montado na hora (o ovo pode ter voltado).
var _context := Callable()


func setup(host: Node, enter: Callable, exit: Callable, context: Callable) -> void:
	_host = host
	_enter = enter
	_exit = exit
	_context = context


## O beat do confronto chegou ao hub.
func open() -> void:
	var data := GameState.player
	## Vitória interrompida antes do fecho: retoma nele, sem lutar de novo.
	if Confrontation.victory_pending_ending(data):
		_play_ending()
		return
	if not Confrontation.can_fight(data):
		OverworldUiScript.open_choice(_host, tr("CONFRONT.NO_TEAM"), [tr("COMMON.OK")], _on_no_team_chosen)
		return
	_play(Confrontation.BEFORE, _start_fight)


func _on_no_team_chosen(_index: int) -> void:
	_give_up_for_today()
	finished.emit()


## O beat volta no dia seguinte.
func _give_up_for_today() -> void:
	var data := GameState.player
	StoryDirector.mark_seen(data, Confrontation.BEAT)
	StoryDirector.resolve_beat(data, Confrontation.BEAT, false)


## Toca a cena e segue em `next`, vista ou pulada; sem a cena, segue direto.
func _play(scene_id: StringName, next: Callable) -> void:
	var scene := CutscenePlayer.start(_host, scene_id, _context.call()) as CutscenePlayer
	if scene == null:
		next.call()
		return
	scene.finished.connect(func(_skipped: bool) -> void: next.call_deferred())
	scene.aborted.connect(func() -> void: finished.emit())


func _start_fight() -> void:
	var data := GameState.player
	var enemies := Confrontation.enemies(Confrontation.team_of(data))
	var banner := BannerScript.new()
	add_child(banner)
	banner.show_text(tr("CONFRONT.BANNER"), tr("CONFRONT.BANNER_SUB"))
	TrainingFightScript.start(self, enemies, _enter, _exit, _on_fight_ended, _configure_fight)


## As regras de sempre (itens, fuga, troca) e XP na vitória; o chão e a música
## são os do confronto.
func _configure_fight(combat: CanvasLayer) -> void:
	combat.grants_creature_xp = true
	combat.arena_place = &"confronto"


## O ovo volta antes de qualquer tela; o beat continua pendente até o fecho.
func _on_fight_ended(won: bool) -> void:
	if not won:
		_give_up_for_today()
		lost.emit()
		return
	EggTheft.give_back(GameState.player)
	_play_ending()


func _play_ending() -> void:
	_play(Confrontation.AFTER, _show_card)


func _show_card() -> void:
	var card := EndingCard.new()
	var context: Dictionary = _context.call()
	_host.add_child(card)
	card.open(context.get("tint", null))
