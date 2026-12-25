extends GdUnitTestSuite
## Story 8.6: o envio ao leaderboard, com o Steam falso.

const Uploader := preload("res://systems/pvp/ranked_uploader.gd")
const Service := preload("res://systems/net/steam_service.gd")
const FakeSteam := preload("res://tests/systems/net/fake_steam.gd")
const DIR := "user://test_saves_uploader"
const BOARD := 77

var saves: SaveService
var fake: FakeSteam
var steam: Service
var uploader: Uploader
var replies: Array = []


func before_test() -> void:
	_clear_dir()
	saves = SaveService.new(DIR)
	_save(1, &"prata", 7, true)
	fake = FakeSteam.new()
	steam = auto_free(fake.service())
	add_child(steam)
	uploader = Uploader.new(steam, func() -> SaveService: return saves)
	replies = []
	steam.score_uploaded.connect(func(score: int, success: bool) -> void: replies.append([score, success]))


func after_test() -> void:
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file])


func _save(slot: int, league: StringName, points: int, pending: bool) -> void:
	var player := PlayerData.new()
	player.ranked.league = league
	player.ranked.points = points
	player.ranked.upload_pending = pending
	saves.write(slot, player, Vector2.ZERO)


func test_without_steam_the_score_stays_pending() -> void:
	assert_bool(uploader.send(1)).is_false()
	assert_array(fake.boards).is_empty()
	assert_bool(saves.read_ranked(1).upload_pending).is_true()


func test_finds_the_board_and_forces_the_score() -> void:
	steam.ensure_started()
	assert_bool(uploader.send(1)).is_true()
	assert_array(fake.boards).is_equal([["school_tamers_ranked", 2, 1]])
	assert_array(fake.uploads).is_empty()
	fake.leaderboard_find_result.emit(BOARD, 1)
	## keep_best falso = ForceUpdate.
	assert_array(fake.uploads).is_equal([[1000007, false, BOARD]])
	fake.leaderboard_score_uploaded.emit(true, BOARD, {})
	assert_array(replies).is_equal([[1000007, true]])
	assert_bool(saves.read_ranked(1).upload_pending).is_false()
	## O handle é reaproveitado.
	_save(1, &"prata", 2, true)
	uploader.send(1)
	assert_int(fake.boards.size()).is_equal(1)
	assert_array(fake.uploads[1]).is_equal([1000002, false, BOARD])


func test_failures_keep_the_pending_mark_and_retry_later() -> void:
	steam.ensure_started()
	uploader.send(1)
	fake.leaderboard_find_result.emit(0, 0)
	assert_array(replies).is_equal([[1000007, false]])
	assert_bool(saves.read_ranked(1).upload_pending).is_true()
	assert_bool(uploader.retry(1)).is_true()
	fake.leaderboard_find_result.emit(BOARD, 1)
	fake.leaderboard_score_uploaded.emit(false, BOARD, {})
	assert_bool(saves.read_ranked(1).upload_pending).is_true()
	assert_bool(uploader.retry(1)).is_true()
	fake.leaderboard_score_uploaded.emit(true, BOARD, {})
	assert_bool(saves.read_ranked(1).upload_pending).is_false()
	assert_bool(uploader.retry(1)).is_false()


func test_retry_sends_one_save_the_chosen_one_first() -> void:
	_save(2, &"ouro", 3, true)
	steam.ensure_started()
	uploader.retry(2)
	fake.leaderboard_find_result.emit(BOARD, 1)
	assert_array(fake.uploads).is_equal([[2000003, false, BOARD]])
	_save(2, &"ouro", 3, false)
	uploader.retry(2)
	assert_array(fake.uploads[1]).is_equal([1000007, false, BOARD])


func test_late_answer_does_not_clear_a_newer_score() -> void:
	steam.ensure_started()
	uploader.send(1)
	fake.leaderboard_find_result.emit(BOARD, 1)
	_save(1, &"prata", 30, true)
	fake.leaderboard_score_uploaded.emit(true, BOARD, {})
	assert_bool(saves.read_ranked(1).upload_pending).is_true()
