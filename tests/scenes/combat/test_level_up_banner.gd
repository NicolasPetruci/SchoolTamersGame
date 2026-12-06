extends GdUnitTestSuite
## Linhas do banner de subida e evolução (Story 3.5, decisão 2): função pura,
## testável sem a cena de combate.


func test_no_events_no_lines() -> void:
	assert_array(LevelUpBanner.lines([])).is_empty()


func test_level_up_line() -> void:
	var lines := LevelUpBanner.lines([{"name": "Breu", "level": 4, "evolutions": []}])
	assert_int(lines.size()).is_equal(1)
	assert_str(lines[0]).contains("Breu")
	assert_str(lines[0]).contains("4")
	assert_str(lines[0]).starts_with("SUBIU DE NÍVEL!")


func test_evolution_adds_one_line_per_stage() -> void:
	var lines := LevelUpBanner.lines([{"name": "Breu", "level": 16, "evolutions": [
		{"species": "Lobo Negro do Mar (Desenvolvido)", "stage": "Desenvolvido"},
		{"species": "Lobo Negro do Mar (Alfa)", "stage": "Alfa"},
	]}])
	assert_int(lines.size()).is_equal(3)
	assert_str(lines[1]).contains("Lobo Negro do Mar (Desenvolvido)")
	assert_str(lines[2]).contains("Alfa")
