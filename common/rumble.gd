extends RefCounted
## Vibração do combate (Story 9.8, UX-DR19), a partir das rolagens: leve ao
## acertar, média ao receber um crítico e forte no 20 natural. Sai da mesma
## rolagem no solo, no host e no cliente, então em rede cada lado sente só o
## seu. Entra por preload.

enum Level { NONE, LIGHT, MEDIUM, STRONG }

## [motor fraco, motor forte, segundos].
const PULSES := {
	Level.LIGHT: [0.35, 0.0, 0.12],
	Level.MEDIUM: [0.5, 0.45, 0.2],
	Level.STRONG: [0.6, 1.0, 0.3],
}
const HITS: Array[StringName] = [&"hit", &"critical", &"auto_hit", &"no_dodges", &"defense_fumble"]

## O último nível pedido (para os testes) e quando ele acaba.
var last := Level.NONE
var _until := 0


## O que o lado `side` sente nesta rolagem. O golpe do aluno não traz unidade:
## é dele quando o alvo é do outro lado.
static func level_for(roll: Dictionary, side: int) -> Level:
	var actor := roll.get("actor") as CombatUnit
	var target := roll.get("target") as CombatUnit
	var mine := actor.team == side if actor != null else target != null and target.team != side
	var outcome := StringName(roll.get("outcome", &""))
	if mine:
		if int(roll.get("natural", 0)) == 20 and roll.get("kind") != &"initiative":
			return Level.STRONG
		return Level.LIGHT if HITS.has(outcome) and target != null else Level.NONE
	if outcome == &"critical" and target != null and target.team == side:
		return Level.MEDIUM
	return Level.NONE


## Só no controle em uso, e só com a opção ligada.
func on_roll(roll: Dictionary, side: int) -> void:
	var level := level_for(roll, side)
	if level == Level.NONE or not Controls.is_pad() or not Controls.vibration_enabled():
		return
	## Um golpe em área rola várias vezes: o pulso mais forte ganha.
	var now := Time.get_ticks_msec()
	if now < _until and level <= last:
		return
	var pulse: Array = PULSES[level]
	last = level
	_until = now + int(pulse[2] * 1000.0)
	Input.start_joy_vibration(Controls.pad_device, pulse[0], pulse[1], pulse[2])
