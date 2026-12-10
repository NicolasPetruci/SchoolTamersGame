extends GdUnitTestSuite
## Hub da escola (Story 4.3, T4): as células dos lugares, o alcance do E entre
## eles, os nomes em pt-BR e onde o aluno aparece em cada chegada. Substitui o
## test_station_cells (a incubadora e o estábulo saíram do main.gd).

const HubScript := preload("res://scenes/school/school_hub.gd")
const PlaceScript := preload("res://scenes/school/school_place.gd")
## A distância de interação vem da estação-base (a mesma dos lugares).
const StationScript := preload("res://scenes/main/incubator_station.gd")

## Os 11 lugares da ilha e o cais, com o nome que o jogador lê.
const EXPECTED_NAMES := {
	&"classrooms": "Salas",
	&"incubators": "Incubadoras",
	&"stable": "Estábulo",
	&"shop": "Loja do Teo",
	&"canteen": "Cantina",
	&"dorm": "Dormitório",
	&"observatory": "Observatório",
	&"library": "Biblioteca",
	&"courtyard": "Pátio",
	&"arenas": "Arenas",
	&"principal": "Direção",
	&"dock": "Cais",
}

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func test_table_has_the_eleven_places_and_the_dock() -> void:
	var ids: Array = HubScript.PLACES.keys()
	assert_int(ids.size()).is_equal(12)
	for id in EXPECTED_NAMES:
		assert_bool(ids.has(id)).is_true()


func test_cells_are_distinct() -> void:
	var seen := {}
	for id in HubScript.PLACES:
		var cell: Vector2i = HubScript.PLACES[id]
		assert_bool(seen.has(cell)).is_false()
		seen[cell] = true


func test_cells_are_inside_the_grid() -> void:
	for id in HubScript.PLACES:
		var cell: Vector2i = HubScript.PLACES[id]
		assert_bool(cell.x >= 0 and cell.x < HubScript.GRID_SIZE and cell.y >= 0 and cell.y < HubScript.GRID_SIZE).is_true()


func test_any_two_places_are_out_of_each_others_reach() -> void:
	## O E de perto de um lugar não pode abrir outro (revisão da 3.4).
	var ids: Array = HubScript.PLACES.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Vector2 = HubScript.cell_to_iso(HubScript.PLACES[ids[i]])
			var b: Vector2 = HubScript.cell_to_iso(HubScript.PLACES[ids[j]])
			assert_float(a.distance_to(b)).is_greater(StationScript.INTERACT_DISTANCE * 2.0)


func test_spawn_cells_are_inside_the_grid_and_free() -> void:
	for id in [&"dorm", &"dock", &"courtyard"]:
		var cell: Vector2i = HubScript.spawn_cell(id)
		assert_bool(cell.x >= 0 and cell.x < HubScript.GRID_SIZE and cell.y >= 0 and cell.y < HubScript.GRID_SIZE).is_true()
		assert_bool(HubScript.PLACES.values().has(cell)).is_false()


func test_place_names_translate_to_pt_br() -> void:
	for id in EXPECTED_NAMES:
		assert_str(TranslationServer.translate(PlaceScript.name_key(id))).is_equal(EXPECTED_NAMES[id])
	assert_str(TranslationServer.translate(PlaceScript.name_key(&"dock_return"))).is_equal("Volta à escola")


func test_hub_texts_translate_to_pt_br() -> void:
	var expected := {
		"SCHOOL.PLACE_CLOSED": "{place}: ainda está fechado. Volto aqui outro dia.",
		"DORM.TITLE": "Dormitório",
		"DORM.REST": "Descansar",
		"DORM.SAVE": "Salvar",
		"DORM.RESTED": "Descansei um pouco. Todos estão bem, e o tempo passou.",
		"DORM.SLEEP": "Dormir até amanhã",
		"DORM.SLEPT": "Dormi bem. Todos estão recuperados.",
		"TRAVEL.LEAVE_PROMPT": "Sair para a região? A exploração gasta este período.",
		"TRAVEL.RETURN_PROMPT": "Voltar para a escola?",
		"TRAVEL.ALREADY_EXPLORED": "Já explorei hoje. Amanhã eu saio de novo.",
		"TRAVEL.DEPARTING": "A ilha plana até a região…",
		"TRAVEL.ARRIVING": "De volta à escola.",
		"TRAVEL.WAKING": "Acordei no dormitório…",
		"TRAVEL.FAINTED": "Desmaiei na exploração e acordei no dormitório. Perdi o resto do dia.",
		"TRAVEL.TEAM_EXHAUSTED": "Meus monstros estão sem forças. Melhor descansar no dormitório antes de sair.",
		"REGION.TEAM_EXHAUSTED": "Meus monstros estão sem forças. Só o dormitório da escola cura.",
		"COMMON.YES": "Sim",
		"COMMON.NO": "Não",
		"COMMON.CANCEL": "Cancelar",
		"COMMON.OK": "OK",
	}
	for key in expected:
		assert_str(TranslationServer.translate(key)).is_equal(expected[key])


func test_closed_notice_format() -> void:
	var text := TranslationServer.translate("SCHOOL.PLACE_CLOSED").format({"place": "Cantina"})
	assert_str(text).is_equal("Cantina: ainda está fechado. Volto aqui outro dia.")


func test_start_place_by_arrival() -> void:
	assert_bool(HubScript.start_place(false, TravelArrival.NONE) == &"courtyard").is_true()
	assert_bool(HubScript.start_place(false, TravelArrival.SCHOOL_DOCK) == &"dock").is_true()
	assert_bool(HubScript.start_place(false, TravelArrival.SCHOOL_DORM) == &"dorm").is_true()
	## O load sempre acorda no dormitório (o save só acontece lá).
	assert_bool(HubScript.start_place(true, TravelArrival.NONE) == &"dorm").is_true()
	## O load vence a chegada: um load nunca é de viagem.
	assert_bool(HubScript.start_place(true, TravelArrival.SCHOOL_DOCK) == &"dorm").is_true()
	assert_bool(HubScript.start_place(true, TravelArrival.SCHOOL_DORM) == &"dorm").is_true()
	assert_bool(HubScript.start_place(true, TravelArrival.REGION) == &"dorm").is_true()
