extends GdUnitTestSuite
## Ovos iniciais (Story 3.1, FR26): os 4 ovos, as estrelas de sinergia (lidas
## do BalanceConfig), o ovo de foco de cada classe, o nome da criatura e a
## criatura que nasce pela CreatureFactory.


func test_four_eggs_in_gdd_order() -> void:
	assert_array(StarterEggs.EGG_SPECIES).is_equal([&"dragao_do_fim_filhote", &"lobo_negro_do_mar", &"serpente_basilisco", &"tartaruga_de_cristal"])


func test_stars_match_the_gdd_table() -> void:
	assert_int(StarterEggs.stars(&"dragao_do_fim_filhote", &"mago")).is_equal(3)
	assert_int(StarterEggs.stars(&"lobo_negro_do_mar", &"defensor")).is_equal(2)
	assert_int(StarterEggs.stars(&"serpente_basilisco", &"espadachim")).is_equal(0)
	assert_int(StarterEggs.stars(&"tartaruga_de_cristal", &"curandeiro")).is_equal(2)


func test_star_text() -> void:
	assert_str(StarterEggs.star_text(3)).is_equal("★★★")
	assert_str(StarterEggs.star_text(1)).is_equal("★☆☆")
	assert_str(StarterEggs.star_text(0)).is_equal("☆☆☆")


func test_focus_egg_of_each_class() -> void:
	assert_str(String(StarterEggs.default_focus(&"mago"))).is_equal("dragao_do_fim_filhote")
	assert_str(String(StarterEggs.default_focus(&"espadachim"))).is_equal("lobo_negro_do_mar")
	assert_str(String(StarterEggs.default_focus(&"curandeiro"))).is_equal("serpente_basilisco")
	assert_str(String(StarterEggs.default_focus(&"defensor"))).is_equal("tartaruga_de_cristal")
	## Classe desconhecida: o primeiro ovo.
	assert_str(String(StarterEggs.default_focus(&""))).is_equal("dragao_do_fim_filhote")


func test_focus_class_of_each_egg() -> void:
	assert_str(String(StarterEggs.focus_class(&"tartaruga_de_cristal"))).is_equal("defensor")


func test_name_rules() -> void:
	assert_str(StarterEggs.name_error("Breu")).is_empty()
	assert_str(StarterEggs.name_error("")).is_equal(StarterEggs.ERR_NAME_EMPTY)
	assert_str(StarterEggs.name_error("   ")).is_equal(StarterEggs.ERR_NAME_EMPTY)
	assert_str(StarterEggs.name_error("a".repeat(16))).is_empty()
	assert_str(StarterEggs.name_error("a".repeat(17))).is_equal(StarterEggs.ERR_NAME_LONG)


func test_hatch_gives_named_creature_with_species_id() -> void:
	var creature := StarterEggs.hatch(&"lobo_negro_do_mar", "  Breu ")
	assert_object(creature).is_not_null()
	assert_str(String(creature.species_id)).is_equal("lobo_negro_do_mar")
	assert_str(creature.creature_name).is_equal("Breu")
	## Cópia, não o modelo do ContentDB.
	assert_object(creature).is_not_same(ContentDB.species(&"lobo_negro_do_mar"))
	assert_str(ContentDB.species(&"lobo_negro_do_mar").creature_name).is_equal("Maré")


func test_hatch_refuses_unknown_egg_and_bad_name() -> void:
	assert_object(StarterEggs.hatch(&"slime", "Gota")).is_null()
	assert_object(StarterEggs.hatch(&"nao_existe", "X")).is_null()
	assert_object(StarterEggs.hatch(&"serpente_basilisco", "")).is_null()


func test_default_name_is_the_species_template_name() -> void:
	assert_str(StarterEggs.default_name(&"dragao_do_fim_filhote")).is_equal("Fagulha")
	assert_str(StarterEggs.default_name(&"tartaruga_de_cristal")).is_equal("Quartzo")


func test_stars_all_16_cells_match_the_balance() -> void:
	var b := BalanceConfig.current()
	for species_id in StarterEggs.EGG_SPECIES:
		for class_id in [&"mago", &"espadachim", &"curandeiro", &"defensor"]:
			assert_int(StarterEggs.stars(species_id, class_id)).is_equal(b.synergy_bonus(species_id, class_id))


func test_star_text_caps_at_synergy_max() -> void:
	assert_int(StarterEggs.star_text(BalanceConfig.SYNERGY_MAX + 2).length()).is_equal(BalanceConfig.SYNERGY_MAX)


func test_hatch_error_explains_every_refusal() -> void:
	assert_str(StarterEggs.hatch_error(&"lobo_negro_do_mar", "Breu")).is_empty()
	assert_str(StarterEggs.hatch_error(&"slime", "Gota")).is_equal(StarterEggs.ERR_NO_EGG)
	assert_str(StarterEggs.hatch_error(&"lobo_negro_do_mar", " ")).is_equal(StarterEggs.ERR_NAME_EMPTY)


func test_every_default_name_can_be_confirmed() -> void:
	for id: StringName in ContentDB.species_ids():
		assert_str(StarterEggs.name_error(StarterEggs.default_name(id))).override_failure_message(String(id)).is_empty()
