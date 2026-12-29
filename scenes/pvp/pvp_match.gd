extends Node
## Partida 1v1 (Story 8.3): aperto de mão, times, arena por seed, a luta e o
## resultado. O nó se chama "PvpMatch" nos dois processos (o RPC é roteado pelo
const T := preload("res://resources/ui/ui_tokens.gd")
## caminho), e o combate dentro dele, "Combat".
##
## Ordem: cada lado avisa que carregou a cena (NetworkManager.announce_ready);
## o cliente manda a versão do jogo e o time; o host confere e responde com a
## seed da arena, o time do cliente e, do próprio, só a criatura que entra e
## quantas sobram (ou com o motivo da recusa); o cliente confere, monta o
## combate e avisa; só então o host monta o dele e a luta
## começa, para nenhum estado chegar antes da hora.
##
## No fim (Story 8.6) o host rola os dois dados de pontos e manda só as
## rolagens; cada lado confere, faz a própria conta, grava no próprio save e só
## então mostra a tela. O cliente desliga depois disso, e o host espera.
##
## Desconexão (Story 8.7): numa partida que vale pontos, cada lado grava a marca
## de partida aberta no próprio save quando a luta começa. Ela sai junto com o
## resultado, ou quando é o outro que some. Quem fecha o jogo, sai pelo meio ou
## cai sem o Steam fica com ela, e a tela do PvP cobra na próxima abertura.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const NetBridgeScript := preload("res://systems/net/combat_net_bridge.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const SteamServiceScript := preload("res://systems/net/steam_service.gd")
const ResultScreenScript := preload("res://scenes/pvp/pvp_result_screen.gd")
const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const LOBBY_SCENE := "res://scenes/multiplayer_menu/multiplayer_menu.tscn"
## Acima do combate (20) e do popup do dado (23).
const DIALOG_LAYER := 28
## Quanto o host espera o cliente desligar antes de fechar mesmo assim, para o
## estado final não se perder.
const CLOSE_TIMEOUT_SEC := 2.0
## Quanto o cliente espera as rolagens depois do fim da luta.
const RESULT_TIMEOUT_SEC := 10.0

var combat: CanvasLayer
var dialog: ChoiceDialog
## Sair da partida. Vazio = ir para `exit_scene`; a fumaça injeta a sua.
var leave_runner := Callable()
## Para onde se sai: o menu, ou o lobby de quem ficou (Story 8.7).
var exit_scene := MENU_SCENE
## A partida já teve um fim (resultado, recusa ou queda).
var over := false
## Jogos de versões diferentes não se enfrentam. Os testes trocam.
var version := SteamServiceScript.game_version()
## Os alunos dos dois lados (host, cliente), null em save sem aluno. No cliente
## o do host é só o nome (Story 8.5).
var students: Array = []
## Só no cliente: o que o host mandou para montar a luta (a fumaça confere).
var setup_received: Dictionary = {}
## Só a partida pelo Steam vale pontos; fixado quando a luta começa, porque a
## conexão fecha antes de a tela aparecer.
var counts_points := false
## O save cujo ranking a partida muda.
var slot := 0
## Só no cliente: a luta acabou e as rolagens ainda não chegaram.
var awaiting_result := false
## A conta desta partida (RankedRules.apply_result mais "rival_roll", "counted"
## e "saved"); vazia sem resultado.
var ranked_result: Dictionary = {}
var result_screen: ResultScreenScript

var _status: Label
var _joined := false
var _leaving := false
## A janela está fechando: o que desconectar daqui em diante é deste lado.
var _closing := false
## A luta começou de verdade (no cliente, com o primeiro estado do host).
var _fight_started := false
## A marca desta partida está gravada no save (Story 8.7).
var _marked := false
## Só no host: os times entre o pedido do cliente e o "pronto" dele.
var _teams: Array = []
var _arena_seed := 0
var _victory := false
## O ranking do save ao abrir a partida, se a leitura no fim falhar.
var _ranked_at_start: RankedState


func _ready() -> void:
	## O aviso do controle desconectado não pausa a árvore numa partida em rede.
	add_to_group(&"keeps_running")
	slot = GameState.pvp_slot
	_ranked_at_start = SaveManager.ranked_of(slot)
	_build_ui()
	NetworkManager.peer_ready.connect(_on_peer_ready)
	NetworkManager.player_disconnected.connect(_on_player_disconnected)
	if multiplayer.multiplayer_peer == null:
		_on_player_disconnected(-1)
		return
	NetworkManager.announce_ready()
	if NetworkManager.remote_ready:
		_on_peer_ready()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_closing = true


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var background := ColorRect.new()
	background.color = T.NIGHT_900
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(background)
	_status = Label.new()
	_status.text = tr("PVP.PREPARING")
	_status.position = Vector2(40, 40)
	layer.add_child(_status)


## Só o cliente começa: o host espera o time dele chegar.
func _on_peer_ready() -> void:
	if NetworkManager.is_host or _joined or over:
		return
	_joined = true
	rpc_join.rpc_id(1, {"version": version, "team": GameState.pvp_team})


## Variant de propósito: pedido torto é recusado, em vez de virar erro de RPC.
@rpc("any_peer", "call_remote", "reliable")
func rpc_join(raw: Variant) -> void:
	if not NetworkManager.is_host or _joined or over:
		return
	_joined = true
	var sender := multiplayer.get_remote_sender_id()
	var request: Dictionary = raw if raw is Dictionary else {}
	var other := _text_of(request.get("version"))
	if other != version:
		Log.warn("net", "Partida recusada: versao '%s', a daqui e '%s'" % [other, version])
		rpc_refused.rpc_id(sender, {"version": version})
		_finish_with_message(_version_text(other))
		return
	var team: Variant = request.get("team")
	var problem := TeamValidator.check(team)
	var mine := TeamValidator.check(GameState.pvp_team)
	if problem != "" or mine != "":
		Log.warn("net", "Partida recusada: time do host '%s', do cliente '%s'" % [mine, problem])
		## O lado é o dono do time recusado, do ponto de vista de quem recebe.
		rpc_refused.rpc_id(sender, {"reason": problem if problem != "" else mine, "yours": problem != ""})
		_finish_with_message(_refused_text(problem if problem != "" else mine, problem == ""))
		return
	## Times já cheios e limpos: os dois lados montam dos mesmos dicionários.
	_teams = [_clean_team(GameState.pvp_team), _clean_team(team)]
	## Fonte própria, sem ligação com o RNG dos dados: conhecer a seed da arena
	## não diz nada sobre as rolagens.
	_arena_seed = Crypto.new().generate_random_bytes(4).decode_u32(0)
	rpc_setup.rpc_id(sender, setup_for_client(version, _arena_seed, _teams))


## O que o cliente recebe para montar a luta: o time, o aluno e a bolsa dele; do
## host, só o nome do aluno, a criatura que entra em campo e quantas sobram. A
## bolsa, o banco (Story 8.4) e as skills e recursos do aluno do host (Story 8.5)
## não saem daqui.
static func setup_for_client(game_version: String, arena_seed: int, teams: Array) -> Dictionary:
	var creatures: Array = teams[0].creatures
	return {"version": game_version, "arena_seed": arena_seed, "team": teams[1],
			"rival": {"student": {}, "creatures": [creatures[0]]}, "rival_reserves": creatures.size() - 1,
			"rival_student": teams[0].student.get("student_name", "")}


## O cliente também confere o que o host mandou antes de montar a luta.
@rpc("authority", "call_remote", "reliable")
func rpc_setup(raw: Variant) -> void:
	if combat != null or over:
		return
	var data: Dictionary = raw if raw is Dictionary else {}
	var other := _text_of(data.get("version"))
	if other != version:
		rpc_client_refused.rpc_id(1, {"version": version})
		_finish_with_message(_version_text(other))
		return
	setup_received = data
	var rival: Variant = data.get("rival")
	var team: Variant = data.get("team")
	var reserves: Variant = data.get("rival_reserves")
	var problem := TeamValidator.ERR_SHAPE
	if data.get("arena_seed") is int and reserves is int and reserves >= 0 and reserves < InventoryData.MAX_TAMED_CREATURES:
		problem = TeamValidator.check(rival)
		if problem == "" and rival.creatures.size() != 1:
			problem = TeamValidator.ERR_SHAPE
		if problem == "":
			problem = TeamValidator.check(team)
	if problem != "" or not _start_combat("client", data.arena_seed, [rival, team], reserves, _text_of(data.get("rival_student"))):
		problem = problem if problem != "" else TeamValidator.ERR_SHAPE
		rpc_client_refused.rpc_id(1, {"reason": problem})
		_finish_with_message(_refused_text(problem, false))
		return
	rpc_client_ready.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func rpc_client_ready() -> void:
	if not NetworkManager.is_host or _teams.is_empty() or combat != null or over:
		return
	_start_combat("host", _arena_seed, _teams)


## O cliente não aceitou o que o host mandou (o time do host).
@rpc("any_peer", "call_remote", "reliable")
func rpc_client_refused(raw: Variant) -> void:
	if not NetworkManager.is_host or combat != null or over:
		return
	var data: Dictionary = raw if raw is Dictionary else {}
	if data.has("version"):
		_finish_with_message(_version_text(_text_of(data.version)))
		return
	_finish_with_message(_refused_text(_text_of(data.get("reason")), true))


## Padrão nulo: um host de antes da 8.2 recusa sem mandar motivo.
@rpc("authority", "call_remote", "reliable")
func rpc_refused(raw: Variant = null) -> void:
	var data: Dictionary = raw if raw is Dictionary else {}
	if data.has("version"):
		_finish_with_message(_version_text(_text_of(data.version)))
		return
	var yours: Variant = data.get("yours", true)
	_finish_with_message(_refused_text(_text_of(data.get("reason")), yours is bool and yours))


## Texto curto e limpo do que veio do outro lado.
func _text_of(value: Variant) -> String:
	return SteamServiceScript.clean_name(value) if value is String else ""


func _version_text(other: String) -> String:
	return tr("PVP.BAD_VERSION").format({"mine": version, "other": other if other != "" else "?"})


## Só chave conhecida vira texto: o motivo pode vir de fora.
func _refused_text(reason: String, yours: bool) -> String:
	var key := reason if reason in TeamValidator.ERRORS else TeamValidator.ERR_SHAPE
	return tr("PVP.REFUSED_YOURS" if yours else "PVP.REFUSED_OTHER").format({"reason": tr(key)})


## O time como será jogado, sem o que veio a mais no dicionário.
func _clean_team(team: Dictionary) -> Dictionary:
	var student := TeamValidator.read_student(team)
	if student != null:
		student.student_name = SteamServiceScript.clean_name(student.student_name)
	return {
		"student": {} if student == null else SaveSerializer.student_to_dict(student),
		"creatures": NetBridgeScript.pack_team(NetBridgeScript.read_team(team.creatures)),
		"items": NetBridgeScript.pack_items(NetBridgeScript.read_items(team.get("items", []))),
	}


## O aluno de um time já limpo, em cópia nova e com os recursos cheios, como as
## criaturas; nada volta para o save.
static func _ready_student(team: Dictionary) -> StudentData:
	var student := TeamValidator.read_student(team)
	if student == null:
		return null
	student.student_name = SteamServiceScript.clean_name(student.student_name)
	for stat: Stat in [student.vida, student.vigor, student.energia]:
		stat.current_value = stat.max_value
	return student


## `teams` = [host, cliente]. No cliente o do host é só a criatura em campo,
## `rival_reserves` diz quantas ele tem fora e `rival_student` o nome do aluno.
func _start_combat(mode: String, arena_seed: int, teams: Array, rival_reserves: int = -1, rival_student: String = "") -> bool:
	var host_team := NetBridgeScript.read_team(teams[0].creatures)
	var client_team := NetBridgeScript.read_team(teams[1].creatures)
	if host_team.is_empty() or client_team.is_empty():
		return false
	var peers := multiplayer.get_peers()
	if peers.is_empty():
		return false
	combat = CombatScene.instantiate()
	combat.name = "Combat"
	combat.network_mode = mode
	combat.local_side = NetBridgeScript.HOST_SIDE if mode == "host" else NetBridgeScript.CLIENT_SIDE
	combat.remote_peer_id = peers[0] if mode == "host" else 1
	combat.arena_seed = arena_seed
	counts_points = NetworkManager.via_steam
	combat.grants_creature_xp = false
	combat.team_items = [NetBridgeScript.read_items(teams[0].get("items", [])), NetBridgeScript.read_items(teams[1].get("items", []))]
	combat.rival_reserves = rival_reserves
	if mode == "host":
		## A seed dos dados fica só aqui.
		combat.forced_seed = Crypto.new().generate_random_bytes(8).decode_s64(0) & 0x7FFFFFFFFFFFFFFF
	students = [_ready_student(teams[0]), _ready_student(teams[1])]
	if mode == "client" and rival_student != "":
		students[0] = StudentData.new()
		students[0].student_name = rival_student
	combat.team_students = students
	combat.finished.connect(_on_combat_finished)
	## O cliente só está na luta quando o primeiro estado do host chega: se o
	## host sumir antes, a partida não começou e não há o que cobrar.
	if mode == "client":
		combat.net_state_synced.connect(func(_snapshot: Dictionary) -> void: _on_fight_started(), CONNECT_ONE_SHOT)
	add_child(combat)
	_status.text = ""
	combat.start_combat(host_team, client_team)
	if mode == "host":
		_on_fight_started()
	return true


## A luta começou: a partida que vale pontos fica marcada no save. Sem conseguir
## gravar, segue sem a marca.
func _on_fight_started() -> void:
	if _fight_started or over:
		return
	_fight_started = true
	if counts_points:
		_marked = _write_mark(true)


func _write_mark(open: bool) -> bool:
	var ranked := SaveManager.ranked_of(slot)
	if ranked != null:
		ranked.open_match = open
		if SaveManager.save_ranked(slot, ranked):
			return true
	Log.warn("net", "Marca de partida aberta nao %s no slot %d" % ["gravada" if open else "tirada", slot])
	return false


## A partida acabou sem culpa deste lado.
func _clear_mark() -> void:
	if _marked and _write_mark(false):
		_marked = false


func _on_combat_finished(victory: bool) -> void:
	if over:
		return
	over = true
	_victory = victory
	combat.stop_net_input()
	if not NetworkManager.is_host:
		awaiting_result = true
		get_tree().create_timer(RESULT_TIMEOUT_SEC).timeout.connect(_on_result_timeout)
		return
	## O estado final já saiu (o combate manda antes de avisar o fim), e as
	## rolagens seguem pelo mesmo canal confiável, atrás dele. Os dados saem
	## depois da luta, sem mexer nas rolagens dela.
	var winner := NetBridgeScript.HOST_SIDE if victory else NetBridgeScript.CLIENT_SIDE
	var rolls: Array[int] = []
	for side in 2:
		rolls.append(Dice.range_i(1, RankedRules.roll_sides(side == winner)))
	if combat.remote_peer_id in multiplayer.get_peers():
		rpc_result.rpc_id(combat.remote_peer_id, {"winner": winner, "rolls": [rolls[0], rolls[1]]})
	_apply_result(rolls, NetBridgeScript.HOST_SIDE)


## Só no cliente, e uma vez: repetido, atrasado ou antes do fim da luta não
## vale. Vencedor diferente do que o último estado da luta mostra, ou dado fora
## da faixa, é recusado sem mexer em pontos.
@rpc("authority", "call_remote", "reliable")
func rpc_result(raw: Variant) -> void:
	if NetworkManager.is_host or not awaiting_result:
		return
	var side := NetBridgeScript.CLIENT_SIDE
	var expected := side if _victory else NetBridgeScript.HOST_SIDE
	if combat != null and combat.state.winner_side() != expected:
		expected = -1
	var rolls := RankedRules.read_rolls(raw, expected)
	if rolls.is_empty():
		Log.warn("net", "Resultado do host recusado")
		_drop_result("RANK.BAD_RESULT")
		return
	awaiting_result = false
	_apply_result(rolls, side)
	## Adiado porque estamos dentro do RPC.
	NetworkManager.disconnect_game.call_deferred()


func _on_result_timeout() -> void:
	if awaiting_result:
		_drop_result("RANK.NO_RESULT")


## Fim sem pontos: o resultado não chegou ou não vale.
func _drop_result(key: String) -> void:
	awaiting_result = false
	_clear_mark()
	_open_message(tr(key))
	NetworkManager.disconnect_game.call_deferred()


## A conta e a gravação acontecem antes de a tela existir: fechar o jogo no meio
## da animação não perde nem repete os pontos.
func _apply_result(rolls: Array[int], side: int) -> void:
	if not ranked_result.is_empty():
		return
	var current := SaveManager.ranked_of(slot)
	var base := current if current != null else _ranked_at_start
	ranked_result = RankedRules.apply_result(base if base != null else RankedState.new(), _victory, rolls[side])
	ranked_result["rival_roll"] = rolls[1 - side]
	ranked_result["rival_sides"] = RankedRules.roll_sides(not _victory)
	ranked_result["counted"] = counts_points
	ranked_result["saved"] = false
	if counts_points and current != null:
		var after: RankedState = ranked_result.after
		after.upload_pending = true
		## `after` já vem sem a marca: pontos e marca saem numa gravação só.
		ranked_result.saved = SaveManager.save_ranked(slot, after)
		if ranked_result.saved:
			_marked = false
			NetworkManager.ranked_sync.send(slot)
		else:
			## A partida terminou: não pode virar punição depois.
			_clear_mark()
	var student: StudentData = students[side] if side < students.size() else null
	result_screen = ResultScreenScript.new()
	result_screen.leave_requested.connect(leave)
	add_child(result_screen)
	result_screen.show_result(ranked_result, "" if student == null else student.student_name)
	_hold_result_screen()


## A conta já está gravada e a tela montada; ela só aparece (e aceita comando)
## depois de a última ação ser lida, sem segurar nada do outro lado (Story 9.12).
func _hold_result_screen() -> void:
	if combat == null or not combat.has_method(&"is_presenting") or not combat.is_presenting():
		return
	var screen := result_screen
	screen.hide()
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	await combat.presentation_ended
	if not is_instance_valid(screen):
		return
	screen.process_mode = Node.PROCESS_MODE_INHERIT
	screen.show()
	var back: Control = screen._first_focus()
	if back != null:
		back.grab_focus()


## O outro lado sumiu. Numa queda cada lado vê o outro sumir: quem está sem o
## Steam foi quem saiu (e fica com a marca); quem está conectado é quem ficou.
func _on_player_disconnected(_peer_id: int) -> void:
	## Sair de propósito também derruba o par deste lado: a marca não muda.
	if _leaving or _closing:
		return
	if awaiting_result:
		_drop_result("RANK.NO_RESULT")
		return
	if over:
		return
	if not _fight_started:
		_finish_with_message(tr("PVP.DISCONNECTED"))
	elif counts_points and not NetworkManager.has_steam_connection():
		over = true
		if combat != null:
			combat.stop_net_input()
		_open_message(tr("PVP.LOST_CONNECTION") if _marked else tr("PVP.DISCONNECTED"))
	else:
		exit_scene = LOBBY_SCENE
		_finish_with_message(tr("PVP.OPPONENT_LEFT" if counts_points else "PVP.OPPONENT_LEFT_LOCAL"), "PVP.BACK_LOBBY")
	NetworkManager.disconnect_game.call_deferred()


## Fim sem resultado e sem culpa deste lado.
func _finish_with_message(text: String, button_key: String = "PVP.BACK") -> void:
	if over:
		return
	over = true
	if combat != null:
		combat.stop_net_input()
	_clear_mark()
	_open_message(text, button_key)


func _open_message(text: String, button_key: String = "PVP.BACK") -> void:
	dialog = OverworldUiScript.open_choice(self, text, [tr(button_key)], _on_dialog_chosen)
	dialog.layer = DIALOG_LAYER


func _on_dialog_chosen(_index: int) -> void:
	leave()


## Encerra a conexão e sai. O host espera o cliente desligar primeiro. Sair com
## a luta em andamento é abandonar: a marca fica.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	var mid_fight := not over
	if mid_fight:
		over = true
		if combat != null:
			combat.stop_net_input()
	if not mid_fight and NetworkManager.is_host and multiplayer.multiplayer_peer != null:
		var deadline := Time.get_ticks_msec() + int(CLOSE_TIMEOUT_SEC * 1000.0)
		while multiplayer.multiplayer_peer != null and not multiplayer.get_peers().is_empty() and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
	NetworkManager.disconnect_game()
	if leave_runner.is_valid():
		leave_runner.call()
	else:
		get_tree().change_scene_to_file(exit_scene)
