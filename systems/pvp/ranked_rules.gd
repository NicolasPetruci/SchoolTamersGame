class_name RankedRules
extends RefCounted
## As ligas do PvP (Story 8.2, FR61), sem UI e sem estado: ordem, distância entre
## elas, o nome e a leitura tolerante do ranking salvo. A pontuação é da 8.6.

## Da menor para a maior. Os ids vão para o save e para os dados da sala: não
## renomear.
const LEAGUES: Array[StringName] = [&"ferro", &"prata", &"ouro", &"esmeralda", &"diamante", &"infinito"]
## Tetos só para o save editado não estourar a tela nem as contas.
const MAX_POINTS := 999999
const MAX_STREAK := 9999


## Posição da liga na ordem; -1 se o id não é de liga.
static func index_of(league: StringName) -> int:
	return LEAGUES.find(league)


static func max_distance() -> int:
	return LEAGUES.size() - 1


## Quantas ligas separam as duas; -1 se alguma não existe.
static func distance(a: StringName, b: StringName) -> int:
	var first := index_of(a)
	var second := index_of(b)
	return -1 if first < 0 or second < 0 else absi(first - second)


static func name_key(league: StringName) -> String:
	return "LEAGUE." + String(league if index_of(league) >= 0 else LEAGUES[0]).to_upper()


static func to_dict(state: RankedState) -> Dictionary:
	if state == null:
		state = RankedState.new()
	return {"league": String(state.league), "points": state.points, "streak": state.streak}


## Valor inválido vira o padrão; número fora da faixa, o limite mais próximo.
static func from_dict(raw: Variant) -> RankedState:
	var state := RankedState.new()
	if not raw is Dictionary:
		return state
	var league: Variant = raw.get("league")
	if league is String and index_of(StringName(league)) >= 0:
		state.league = StringName(league)
	state.points = _number(raw.get("points"), MAX_POINTS)
	state.streak = _number(raw.get("streak"), MAX_STREAK)
	return state


static func _number(value: Variant, top: int) -> int:
	if value is int:
		return clampi(value, 0, top)
	if value is float and is_finite(value):
		return int(clampf(value, 0.0, float(top)))
	return 0
