extends GdUnitTestSuite
## As cartas dos pais no save (Story 4.10): ida e volta, save antigo e dados ruins.


func _round_trip(player: PlayerData) -> PlayerData:
	var text := JSON.stringify(SaveSerializer.player_to_dict(player))
	return SaveSerializer.player_from_dict(JSON.parse_string(text))


func test_round_trip_keeps_letters_and_the_pending_request() -> void:
	var player := PlayerData.new()
	ParentsMail.deliver_farewell(player)
	ParentsMail.mark_read(player.mail.letters[0])
	ParentsMail.on_month_ended(player, 2)
	ParentsMail.answer(player.mail.letters[1], &"cha_de_ervas")
	ParentsMail.on_month_ended(player, 4)
	var loaded := _round_trip(player)
	assert_int(loaded.mail.letters.size()).is_equal(3)
	assert_bool(loaded.mail.letters[0].read).is_true()
	assert_int(loaded.mail.letters[0].gift_amount).is_equal(3)
	assert_str(String(loaded.mail.letters[1].request_id)).is_equal("cha_de_ervas")
	assert_bool(loaded.mail.letters[1].request_answered).is_true()
	assert_bool(loaded.mail.letters[1].read).is_false()
	assert_int(loaded.mail.letters[2].coins).is_equal(50)
	assert_bool(ParentsMail.awaits_answer(loaded.mail.letters[2])).is_true()
	## O pedido feito antes do save chega depois do load, uma vez.
	ParentsMail.on_month_ended(loaded, 3)
	assert_int(loaded.inventory.count_of(ContentDB.item(&"cha_de_ervas"))).is_equal(1)


func test_old_save_has_no_letters_and_gets_no_farewell() -> void:
	var player := PlayerData.new()
	var d := SaveSerializer.player_to_dict(player)
	d.erase("mail")
	var loaded := SaveSerializer.player_from_dict(d)
	assert_array(loaded.mail.letters).is_empty()
	assert_int(loaded.inventory.count_of(ContentDB.item(&"pao_caseiro"))).is_equal(0)


func test_bad_data_does_not_break_the_load() -> void:
	var d := SaveSerializer.player_to_dict(PlayerData.new())
	for bad: Variant in [null, 3, "x", [], {"letters": "x"}, {"letters": [null, 1, "y", {}]}]:
		d["mail"] = bad
		assert_array(SaveSerializer.player_from_dict(d).mail.letters).is_empty()
	d["mail"] = {"letters": [
		{"kind": "monthly", "month": 3, "coins": -5, "gift_id": "sumiu", "gift_amount": 2, "read": "sim"},
		{"kind": "monthly", "month": 3},
		{"kind": "monthly", "month": -1},
		{"kind": "outra", "month": 1},
		{"kind": "monthly", "month": 2, "read": true, "request_answered": 1},
		{"kind": "monthly", "month": 4, "read": true, "request_answered": true, "request_id": "sumiu"},
		{"kind": "farewell", "month": 9},
		{"kind": "farewell"},
	]}
	var letters := SaveSerializer.player_from_dict(d).mail.letters
	assert_array(letters.map(func(l: LetterState) -> int: return l.month)).is_equal([0, 2, 3, 4])
	assert_int(letters[2].coins).is_equal(0)
	assert_str(String(letters[2].gift_id)).is_equal("")
	assert_int(letters[2].gift_amount).is_equal(0)
	assert_bool(letters[2].read).is_false()
	## Mês par lido sem resposta volta a perguntar.
	assert_bool(letters[1].read).is_false()
	assert_str(String(letters[3].request_id)).is_equal("")
	assert_bool(letters[3].read).is_true()
