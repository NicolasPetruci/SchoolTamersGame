extends GdUnitTestSuite
## Story 8.2: o aperto de mão da partida no host (versão e time) e o texto de cada
## recusa. Os dois lados de verdade ficam na fumaça de dois processos.

const MatchScene := preload("res://scenes/pvp/pvp_match.tscn")

var pvp: Node


func before_test() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	NetworkManager.is_host = true
	var player := PlayerData.new()
	player.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	GameState.pvp_team = TeamValidator.pack(player)
	pvp = auto_free(MatchScene.instantiate())
	add_child(pvp)


func after_test() -> void:
	NetworkManager.disconnect_game()
	GameState.pvp_team = {}


func test_other_version_is_refused() -> void:
	pvp.rpc_join({"version": "0.1.0", "team": GameState.pvp_team})
	assert_str(pvp.dialog.text()).is_equal("Versões diferentes do jogo (a sua: %s; a do outro jogador: 0.1.0). Atualizem o jogo e tentem de novo." % ProjectSettings.get_setting("application/config/version"))


func test_request_from_before_this_story_is_a_version_refusal() -> void:
	pvp.rpc_join(GameState.pvp_team.creatures)
	assert_str(pvp.dialog.text()).starts_with("Versões diferentes do jogo")


func test_impossible_team_of_the_client_is_refused_with_the_reason() -> void:
	var team: Dictionary = GameState.pvp_team.duplicate(true)
	team.creatures[0].vida.max = 9999
	pvp.rpc_join({"version": pvp.version, "team": team})
	assert_str(pvp.dialog.text()).is_equal("A partida não começou: o time do outro jogador não foi aceito. Há Vida, Vigor ou energia acima do permitido.")
	assert_object(pvp.combat).is_null()


func test_client_texts() -> void:
	pvp.rpc_refused({"reason": TeamValidator.ERR_SPECIES, "yours": true})
	assert_str(pvp.dialog.text()).is_equal("A partida não começou: seu time não foi aceito. Há uma criatura de espécie que não vale.")


func test_unknown_reason_from_outside_is_not_shown() -> void:
	pvp.rpc_refused({"reason": "MULTI.CANCEL", "yours": "sim"})
	assert_str(pvp.dialog.text()).ends_with("Os dados do time não abriram.")


func test_accepted_team_is_stored_clean_with_the_students() -> void:
	var team: Dictionary = GameState.pvp_team.duplicate(true)
	team.creatures[0]["extra"] = "lixo"
	pvp.rpc_join({"version": pvp.version, "team": team})
	assert_bool(pvp.over).is_false()
	assert_dict(pvp._teams[1].creatures[0]).not_contains_keys(["extra"])
