extends GdUnitTestSuite
## SaveMigrator (Story 4.1, AC 6): migrate_vN_to_vN+1 em ordem até a atual.


## Cadeia de mentira v0 → v1 → v2: cada passo anota o seu nome, para provar a
## ordem e que nenhum roda duas vezes.
func _fake_chain() -> Array[Callable]:
	return [
		func(d: Dictionary) -> Dictionary:
			d["passos"] = d.get("passos", []) + ["v0_v1"]
			return d,
		func(d: Dictionary) -> Dictionary:
			d["passos"] = d.get("passos", []) + ["v1_v2"]
			return d,
	]


func test_current_version_is_one() -> void:
	assert_int(SaveMigrator.CURRENT_VERSION).is_equal(1)


func test_without_version_is_v0_and_runs_every_step_in_order() -> void:
	var result := SaveMigrator.migrate({"player": {}}, _fake_chain())
	assert_bool(result.ok).is_true()
	assert_array(result.value["passos"]).is_equal(["v0_v1", "v1_v2"])
	assert_int(result.value["save_version"]).is_equal(2)


func test_starts_from_the_saved_version() -> void:
	var result := SaveMigrator.migrate({"save_version": 1.0, "player": {}}, _fake_chain())
	assert_bool(result.ok).is_true()
	assert_array(result.value["passos"]).is_equal(["v1_v2"])
	assert_int(result.value["save_version"]).is_equal(2)


func test_current_version_runs_nothing() -> void:
	var result := SaveMigrator.migrate({"save_version": 2, "player": {}}, _fake_chain())
	assert_bool(result.ok).is_true()
	assert_bool(result.value.has("passos")).is_false()


func test_future_version_is_refused() -> void:
	var result := SaveMigrator.migrate({"save_version": 3, "player": {}}, _fake_chain())
	assert_bool(result.ok).is_false()
	assert_str(result.error).is_equal(SaveMigrator.ERR_FUTURE_VERSION)


func test_bad_version_is_refused() -> void:
	var result := SaveMigrator.migrate({"save_version": "abc", "player": {}})
	assert_bool(result.ok).is_false()
	assert_str(result.error).is_equal(SaveMigrator.ERR_BAD_VERSION)


func test_real_chain_takes_v0_to_current() -> void:
	var result := SaveMigrator.migrate({"player": {"player_name": "Lia"}})
	assert_bool(result.ok).is_true()
	assert_int(result.value["save_version"]).is_equal(SaveMigrator.CURRENT_VERSION)
	assert_str(result.value["player"]["player_name"]).is_equal("Lia")
