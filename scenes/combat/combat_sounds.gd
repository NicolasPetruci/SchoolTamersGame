extends RefCounted
## Os sons que vêm do estado da luta (Story 9.7): cura, Vida baixa, criatura
## caída, vitória e derrota. Compara a Vida de agora com a da última olhada, e
## por isso vale igual no solo, no host e no cliente, que só recebe o estado
## pronto. As rolagens têm o som no DicePopup.

## O combate (sem preload do tipo: ele já carrega este arquivo).
var _combat: CanvasLayer
var _state: CombatState
## CombatUnit -> [criatura, Vida na última olhada].
var _seen := {}


func watch(combat: CanvasLayer) -> void:
	_combat = combat
	_state = combat.state
	combat.events.state_changed.connect(check)
	combat.events.command_resolved.connect(check.unbind(1))
	combat.events.turn_started.connect(check.unbind(1))
	combat.net_state_synced.connect(check.unbind(1))
	combat.resolved.connect(_on_resolved)


## Toca o que mudou desde a última olhada. Unidade nova (começo, troca) só é
## anotada.
func check() -> void:
	for unit in _state.units:
		var now := unit.creature.vida.current_value
		var maximum := unit.creature.vida.max_value
		var before: Array = _seen.get(unit, [])
		_seen[unit] = [unit.creature, now]
		if before.is_empty() or before[0] != unit.creature:
			continue
		var old: int = before[1]
		if now > old:
			Sfx.play(&"cura")
		elif now < old:
			if now <= 0 and old > 0:
				Sfx.play(&"criatura_caida")
			## Só ao cruzar os 25% (a mesma conta da barra), nunca em laço.
			elif now * 4 < maximum and old * 4 >= maximum:
				Sfx.play(&"vida_baixa")


func _on_resolved(outcome: int) -> void:
	check()
	if outcome == _combat.Outcome.VITORIA:
		Sfx.play(&"vitoria", 0.3)
	elif outcome == _combat.Outcome.DERROTA:
		Sfx.play(&"derrota", 0.3)
