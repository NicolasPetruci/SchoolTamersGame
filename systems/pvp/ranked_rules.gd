class_name RankedRules
extends RefCounted
## As ligas do PvP (Story 8.2, FR61) e a pontuação (Story 8.6, FR62), sem UI e
## sem estado: ordem, distância entre ligas, o nome, a leitura tolerante do
## ranking salvo, a conta de uma partida e a conferência das rolagens do host.

## Da menor para a maior. Os ids vão para o save e para os dados da sala: não
## renomear.
const LEAGUES: Array[StringName] = [&"ferro", &"prata", &"ouro", &"esmeralda", &"diamante", &"infinito"]
## Tetos só para o save editado não estourar a tela nem as contas.
const MAX_POINTS := 999999
const MAX_STREAK := 9999
## Um número só no leaderboard, para a ordem respeitar a liga. Maior que
## MAX_POINTS, senão os pontos de uma liga alcançariam a de cima.
const SCORE_PER_LEAGUE := 1000000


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


## Lados do dado de quem venceu ou perdeu.
static func roll_sides(won: bool, config: BalanceConfig = BalanceConfig.current()) -> int:
	return maxi(1, config.pvp_win_die if won else config.pvp_loss_die)


## Liga × 1.000.000 + pontos.
static func score(state: RankedState) -> int:
	return maxi(0, index_of(state.league)) * SCORE_PER_LEAGUE + clampi(state.points, 0, MAX_POINTS)


## Aplica uma partida sobre `state` (que não muda) com a rolagem recebida e
## devolve tudo o que a tela mostra: {won, roll, sides, streak_bonus, change
## (a variação de verdade, depois do piso, do teto e antes da promoção), before,
## points (depois da variação), after, promoted}. `before` e `after` são
## RankedState novos. A sequência da conta inclui a vitória atual. Só há uma
## promoção por partida; o excedente dos pontos segue para a próxima liga.
static func apply_result(state: RankedState, won: bool, roll: int, config: BalanceConfig = BalanceConfig.current()) -> Dictionary:
	var before := from_dict(to_dict(state))
	var after := from_dict(to_dict(state))
	## O resultado fecha a partida: a marca sai na mesma gravação dos pontos.
	after.open_match = false
	var bonus := 0
	if won:
		after.streak = mini(before.streak + 1, MAX_STREAK)
		bonus = after.streak
		after.points = mini(before.points + roll + bonus, MAX_POINTS)
	else:
		after.streak = 0
		after.points = maxi(before.points - roll, 0)
	var points := after.points
	var promoted := won and index_of(after.league) < max_distance() \
			and after.points >= config.pvp_promotion_points and after.streak >= config.pvp_promotion_streak
	if promoted:
		after.league = LEAGUES[index_of(after.league) + 1]
		after.points -= config.pvp_promotion_points
	return {"won": won, "roll": roll, "sides": roll_sides(won, config), "streak_bonus": bonus,
			"change": points - before.points, "before": before, "points": points, "after": after, "promoted": promoted}


## A punição de quem saiu no meio de uma partida (Story 8.7, FR63): perde os
## pontos do BalanceConfig (piso 0) e a sequência, a marca sai e o leaderboard
## fica pendente. Devolve {after, lost, penalty} sem mudar `state`; `lost` é o
## que saiu de verdade.
static func apply_desertion(state: RankedState, config: BalanceConfig = BalanceConfig.current()) -> Dictionary:
	var after := from_dict(to_dict(state))
	var penalty := maxi(0, config.pvp_desertion_penalty)
	var before := after.points
	after.points = maxi(before - penalty, 0)
	after.streak = 0
	after.open_match = false
	after.upload_pending = true
	return {"after": after, "lost": before - after.points, "penalty": penalty}


## O que falta para subir: {league, points, wins}. Vazio na liga mais alta.
static func next_league(state: RankedState, config: BalanceConfig = BalanceConfig.current()) -> Dictionary:
	var index := maxi(0, index_of(state.league))
	if index >= max_distance():
		return {}
	return {"league": LEAGUES[index + 1], "points": maxi(0, config.pvp_promotion_points - state.points),
			"wins": maxi(0, config.pvp_promotion_streak - state.streak)}


## As rolagens [host, cliente] do resultado mandado pelo host, ou vazio se não
## valem: o vencedor tem de ser o que este lado viu na luta, e cada dado tem de
## ser um inteiro dentro da faixa de quem venceu ou perdeu.
static func read_rolls(raw: Variant, expected_winner: int, config: BalanceConfig = BalanceConfig.current()) -> Array[int]:
	var rolls: Array[int] = []
	if not raw is Dictionary or expected_winner < 0 or expected_winner > 1:
		return rolls
	var winner: Variant = raw.get("winner")
	var sent: Variant = raw.get("rolls")
	if not winner is int or winner != expected_winner or not sent is Array or sent.size() != 2:
		return rolls
	for side in 2:
		var roll: Variant = sent[side]
		if not roll is int or roll < 1 or roll > roll_sides(side == expected_winner, config):
			rolls.clear()
			return rolls
		rolls.append(roll)
	return rolls


static func to_dict(state: RankedState) -> Dictionary:
	if state == null:
		state = RankedState.new()
	var d := {"league": String(state.league), "points": state.points, "streak": state.streak}
	## Chave opcional: só aparece com envio pendente.
	if state.upload_pending:
		d["pending_upload"] = true
	## Idem: só com partida aberta.
	if state.open_match:
		d["open_match"] = true
	return d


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
	var pending: Variant = raw.get("pending_upload")
	state.upload_pending = pending is bool and pending
	var open: Variant = raw.get("open_match")
	state.open_match = open is bool and open
	return state


static func _number(value: Variant, top: int) -> int:
	if value is int:
		return clampi(value, 0, top)
	if value is float and is_finite(value):
		return int(clampf(value, 0.0, float(top)))
	return 0
