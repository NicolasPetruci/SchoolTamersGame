class_name Dice
extends RefCounted
## Fonte única de aleatoriedade do jogo (arquitetura: "Dice com RNG por
## combate (seed no host); proibido randi() fora dele").
##
## Um RandomNumberGenerator próprio em vez do RNG global: com o mesmo seed a
## sequência de números é sempre a mesma, então um combate pode ser
## reproduzido a partir do seed que aparece no log.
##
## Nomes como set_seed/roll_float evitam sombrear as funções globais seed()
## e randf() do GDScript.

## RNG do combate: reiniciado com seed em begin_combat.
static var _rng := RandomNumberGenerator.new()
## RNG do overworld (vagar dos monstros, cenário, encontros). Separado porque
## os monstros continuam vagando durante a luta, em tempos que dependem do
## frame: se usassem o RNG do combate, o mesmo seed não reproduziria a luta.
## Nasce com seed aleatório; o overworld não precisa ser reproduzível.
static var world := RandomNumberGenerator.new()
## Seed do último combate iniciado (para o overlay de debug e para repetir um caso).
static var last_combat_seed: int = 0


## Rola um dado de `sides` lados: devolve 1..sides.
static func roll(sides: int) -> int:
	if sides <= 0:
		## Dado inválido (ex.: dano 0 num recurso mal preenchido): não derruba
		## o jogo, mas avisa.
		push_error("Dice.roll: dado de %d lados e' invalido" % sides)
		return 1
	return _rng.randi_range(1, sides)


## Número em [0, 1).
static func roll_float() -> float:
	return _rng.randf()


## Inteiro em [min_value, max_value], incluindo as duas pontas.
static func range_i(min_value: int, max_value: int) -> int:
	return _rng.randi_range(min_value, max_value)


## Decimal em [min_value, max_value].
static func range_f(min_value: float, max_value: float) -> float:
	return _rng.randf_range(min_value, max_value)


## Verdadeiro com probabilidade p (0.0 = nunca, 1.0 = sempre).
static func chance(p: float) -> bool:
	return _rng.randf() < p


## Embaralha o array no lugar (Fisher-Yates). Usar no lugar de Array.shuffle()
## e pick_random(), que usam o RNG global.
static func shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp


## Elemento aleatório do array (null se vazio).
static func pick(options: Array) -> Variant:
	if options.is_empty():
		return null
	return options[_rng.randi_range(0, options.size() - 1)]


## O RNG do combate, para funções puras que recebem o RNG por parâmetro (Story
## 5.3): a rolagem continua presa ao seed da luta.
static func combat_rng() -> RandomNumberGenerator:
	return _rng


static func set_seed(value: int) -> void:
	_rng.seed = value


## Guarda o ponto da sequência da luta, para uma geração com seed própria (a
## arena do PvP, Story 8.3) não mexer nas rolagens.
static func save_state() -> Array:
	return [_rng.seed, _rng.state]


static func restore_state(saved: Array) -> void:
	## Nesta ordem: fixar o seed reinicia o estado.
	_rng.seed = saved[0]
	_rng.state = saved[1]


## Começa um combate: fixa o seed (sorteia um se vier -1) e guarda em
## last_combat_seed. Quem chama registra o seed no log.
static func begin_combat(combat_seed: int = -1) -> int:
	if combat_seed == -1:
		## Sorteado do RNG do overworld: não depende das rolagens da luta
		## anterior nem fica previsível depois de um seed fixo.
		combat_seed = world.randi()
	set_seed(combat_seed)
	last_combat_seed = combat_seed
	return combat_seed
