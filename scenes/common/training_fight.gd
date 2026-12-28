extends Node
## Luta de treino por cima de um mapa (Story 4.5; extraída na 6.3 para a aula e a
## missão de grau usarem a mesma): time e aluno curados antes e depois, sem XP de
## criatura e sem punição na derrota. `done` recebe se venceu, só DEPOIS de o
## combate sair da árvore e o mapa voltar (até lá o repertório do aluno está
## travado). Se quem a abriu sai da árvore no meio, `done` não é chamado.
## A Provação (Story 7.1) usa a mesma regra e ajusta a luta por `configure`.

const CombatScript := preload("res://scenes/combat/combat.gd")
const CombatScene := preload("res://scenes/combat/combat.tscn")

var _exit := Callable()
var _done := Callable()


## Abre a luta do time do GameState contra `enemies`, como filha de `parent` (o
## combate se chama "Combat"). `enter` e `exit` são o preparo do mapa;
## `configure` recebe o combate antes de ele começar (regras a mais da luta).
static func start(parent: Node, enemies: Array[CreatureData], enter: Callable, exit: Callable, done: Callable,
		configure: Callable = Callable()) -> void:
	var fight: Node = load("res://scenes/common/training_fight.gd").new()
	parent.add_child(fight)
	fight._exit = exit
	fight._done = done
	var data := GameState.player
	_heal_everyone(data)
	if enter.is_valid():
		enter.call()
	var combat: CanvasLayer = CombatScene.instantiate()
	combat.name = "Combat"
	combat.grants_creature_xp = false
	combat.student = data.student
	## O chão da arena (Story 9.3): o treino é na escola; a Provação troca no
	## `configure`.
	combat.arena_place = &"escola"
	if configure.is_valid():
		configure.call(combat)
	parent.add_child(combat)
	combat.finished.connect(fight._on_combat_finished.bind(combat))
	## O inimigo pode agir primeiro e acabar a luta aqui dentro.
	combat.start_combat(data.inventory.tamed_creatures, enemies)


static func _heal_everyone(data: PlayerData) -> void:
	Stable.heal_all(data.inventory)
	StudentProgression.restore(data.student)


## Vitória = outcome VITORIA; fuga e derrota não mandam o aluno ao dormitório.
func _on_combat_finished(_victory: bool, combat: CanvasLayer) -> void:
	var won: bool = combat.outcome == CombatScript.Outcome.VITORIA
	combat.tree_exited.connect(_on_combat_tree_exited.bind(won), CONNECT_ONE_SHOT)
	combat.queue_free()


func _on_combat_tree_exited(won: bool) -> void:
	if not is_inside_tree():
		return
	if _exit.is_valid():
		_exit.call()
	_heal_everyone(GameState.player)
	queue_free()
	_done.call(won)
