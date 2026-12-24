extends GdUnitTestSuite
## ContentDB (Story 1.11, D7): espécies por id e o validador do conteúdo.

const FIXTURES := "res://tests/fixtures/content/species/"


func test_loads_species_by_id() -> void:
	assert_bool(ContentDB.has_species(&"slime")).is_true()
	var slime: CreatureData = ContentDB.species(&"slime")
	assert_object(slime).is_not_null()
	assert_str(slime.species).is_equal("Slime")


func test_unknown_id_is_null() -> void:
	assert_bool(ContentDB.has_species(&"nao_existe")).is_false()
	assert_object(ContentDB.species(&"nao_existe")).is_null()


func test_species_ids_are_sorted() -> void:
	var ids := ContentDB.species_ids()
	assert_array(ids).contains([&"slime", &"lobo_sombrio", &"fera_vermelha", &"dragao_do_fim_filhote"])
	var sorted := ids.duplicate()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_array(ids).is_equal(sorted)


func test_real_content_is_valid() -> void:
	var config := BalanceConfig.current()
	var errors: PackedStringArray = ContentDB.validate()
	errors.append_array(ContentDB.validate_ids(config.wild_species_pool, "wild_species_pool"))
	errors.append_array(ContentDB.validate_ids([config.debug_player_species, config.debug_enemy_species], "debug"))
	errors.append_array(ContentDB.validate_ids(config.coop_player_species, "coop_player_species"))
	## Tabela de sinergia (Story 2.7): espécies e classes têm de existir.
	errors.append_array(ContentDB.validate_ids(config.species_class_synergy.keys(), "species_class_synergy"))
	for species_id in config.species_class_synergy:
		for class_id in config.species_class_synergy[species_id]:
			if not ContentDB.student_class_ids().has(StringName(class_id)):
				errors.append("classe '%s' nao existe (species_class_synergy.%s)" % [class_id, species_id])
	assert_array(Array(errors)).is_empty()


func test_validator_flags_a_bad_friendship_balance() -> void:
	var config := BalanceConfig.new()
	assert_array(Array(ContentDB.validate_friendship(config))).is_empty()
	config.friendship_points = [Vector3i.ZERO]
	config.friendship_talks_day = 0
	config.friendship_aversion_fade_level = 8
	var text := "\n".join(ContentDB.validate_friendship(config))
	assert_str(text).contains("friendship_points com 1 linhas")
	assert_str(text).contains("limite de conversas")
	assert_str(text).contains("friendship_aversion_fade_level 8")


func test_validator_flags_bad_duplicate_and_wrong_type() -> void:
	var errors := ContentDB.validate(FIXTURES)
	var text := "\n".join(errors)
	assert_int(errors.size()).is_equal(3)
	assert_str(text).contains("id invalido 'Id Ruim'")
	assert_str(text).contains("id duplicado 'bom'")
	assert_str(text).contains("nao_criatura.tres' nao e' uma especie")


## Story 5.4: rival que não existe, a própria espécie, repetido ou sem volta.
func test_validator_checks_rivals() -> void:
	var errors := ContentDB.validate("res://tests/fixtures/content/species_rivals/")
	var text := "\n".join(errors)
	assert_str(text).contains("especie 'rival_de_si' e' rival de si mesma")
	assert_str(text).contains("especie 'rival_fantasma' com rival 'nao_existe' que nao existe")
	assert_str(text).contains("especie 'sem_volta' com rival 'mudo', que nao a tem como rival")
	assert_str(text).contains("especie 'repetido' com rival 'par_c' repetido")
	assert_int(errors.size()).is_equal(4)


func test_validate_ids_flags_missing() -> void:
	var errors := ContentDB.validate_ids([&"slime", &"fantasma"], "teste")
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).contains("'fantasma'")


func test_races_and_classes_are_registered() -> void:
	assert_array(ContentDB.race_ids()).is_equal([&"amaldicoado", &"anao", &"elfo", &"fada", &"goblinoide", &"humano", &"orc", &"semi_criatura"])
	assert_array(ContentDB.student_class_ids()).is_equal([&"curandeiro", &"defensor", &"espadachim", &"mago"])
	assert_object(ContentDB.race(&"nao_existe")).is_null()
	assert_object(ContentDB.student_class(&"nao_existe")).is_null()


func test_validator_checks_races() -> void:
	var errors := ContentDB.validate_kind("res://tests/fixtures/content/races/", "RaceData")
	var text := "\n".join(errors)
	assert_str(text).contains("raca 'chave_ruim' usa atributo invalido 9")
	assert_str(text).contains("raca 'desbalanceada' soma +4/-1")
	assert_str(text).contains("id_trocado.tres' tem id 'outro_nome' diferente do nome do arquivo")
	assert_str(text).contains("nao_raca.tres' nao e' uma raca (RaceData)")
	assert_int(errors.size()).is_equal(4)


func test_validator_checks_classes() -> void:
	var errors := ContentDB.validate_kind("res://tests/fixtures/content/classes/", "StudentClassData")
	var text := "\n".join(errors)
	assert_str(text).contains("classe 'sem_skill' sem skill inicial")
	assert_str(text).contains("classe 'sem_skill' sem recursos base")
	assert_str(text).contains("classe 'sem_skill' com sugestao de atributos vazia ou invalida")
	assert_str(text).contains("nao_classe.tres' nao e' uma classe (StudentClassData)")
	assert_str(text).contains("classe 'sugestao_ruim' com sugestao de atributos vazia ou invalida")
	assert_int(errors.size()).is_equal(5)


# --- Skills do aluno (Story 2.4) ---

func test_student_skills_are_registered_with_gdd_values() -> void:
	assert_array(ContentDB.student_skill_ids()).is_equal([&"apaziguar", &"ataque_rapido", &"atrapalhar", &"cura_rapida", &"defesa_rapida"])
	var cura: StudentSkillData = ContentDB.student_skill(&"cura_rapida")
	assert_int(cura.kind).is_equal(StudentSkillData.Kind.ATIVA)
	assert_int(cura.effect).is_equal(StudentSkillData.Effect.CURA_PERCENTUAL)
	assert_float(cura.heal_percent).is_equal(0.1)
	assert_int(cura.cost_resource).is_equal(StudentSkillData.CostResource.ENERGIA)
	assert_int(cura.cost_amount).is_equal(10)
	var ataque: StudentSkillData = ContentDB.student_skill(&"ataque_rapido")
	assert_int(ataque.kind).is_equal(StudentSkillData.Kind.REACAO)
	assert_str(String(ataque.trigger)).is_equal("attack_missed")
	assert_int(ataque.effect).is_equal(StudentSkillData.Effect.ATAQUE)
	assert_int(ataque.attack_attribute).is_equal(CombatAttributes.AttributeType.COMBATE)
	assert_int(ataque.damage_die).is_equal(6)
	assert_int(ataque.cost_resource).is_equal(StudentSkillData.CostResource.VIGOR)
	## Story 2.5: as reações com efeito em dados.
	var defesa: StudentSkillData = ContentDB.student_skill(&"defesa_rapida")
	assert_str(String(defesa.trigger)).is_equal("technique_used")
	assert_int(defesa.effect).is_equal(StudentSkillData.Effect.DEFESA_OPOSTA)
	assert_int(defesa.attack_attribute).is_equal(CombatAttributes.AttributeType.RESISTENCIA)
	assert_int(defesa.cost_resource).is_equal(StudentSkillData.CostResource.VIGOR)
	assert_int(defesa.cost_amount).is_equal(10)
	var atrapalhar: StudentSkillData = ContentDB.student_skill(&"atrapalhar")
	assert_str(String(atrapalhar.trigger)).is_equal("hit_streak_2")
	assert_int(atrapalhar.effect).is_equal(StudentSkillData.Effect.PENALIDADE_ACERTO)
	assert_int(atrapalhar.penalty_die).is_equal(4)
	assert_int(atrapalhar.cost_resource).is_equal(StudentSkillData.CostResource.ENERGIA)
	assert_int(atrapalhar.cost_amount).is_equal(10)
	assert_bool(ContentDB.has_student_skill(&"nao_existe")).is_false()
	assert_object(ContentDB.student_skill(&"nao_existe")).is_null()


func test_every_class_initial_skill_exists() -> void:
	for class_id in ContentDB.student_class_ids():
		assert_bool(ContentDB.has_student_skill(ContentDB.student_class(class_id).initial_skill)).is_true()


func test_validator_checks_skills() -> void:
	var errors := ContentDB.validate_kind("res://tests/fixtures/content/skills/", "StudentSkillData")
	var text := "\n".join(errors)
	assert_str(text).contains("skill 'reacao_sem_gatilho' de reacao sem gatilho")
	assert_str(text).contains("skill 'dado_ruim' com dado de dano 3")
	assert_str(text).contains("skill 'ativa_sem_efeito' ativa sem efeito")
	assert_str(text).contains("skill 'atributo_ruim' com atributo de ataque invalido 99")
	assert_str(text).contains("skill 'cura_zero' de cura sem heal_percent positivo")
	assert_str(text).contains("skill 'custo_negativo' com custo negativo -5")
	## Story 2.5: reação sem efeito e penalidade com dado que não existe.
	assert_str(text).contains("skill 'reacao_sem_gatilho' de reacao sem efeito")
	assert_str(text).contains("skill 'penalidade_dado_ruim' de penalidade com dado 3")
	## Revisão da 2.5: efeito amarrado ao gatilho e ao tipo.
	assert_str(text).contains("skill 'ataque_reacao_gatilho_ruim' de ataque de reacao exige o gatilho attack_missed")
	assert_str(text).contains("skill 'defesa_ativa' com efeito de reacao numa skill ativa")
	assert_int(errors.size()).is_equal(10)


func test_validator_checks_class_skill_references() -> void:
	var errors := ContentDB.validate_class_skills("res://tests/fixtures/content/class_skill_refs/")
	assert_array(Array(errors)).is_equal(["classe 'skill_inexistente' usa a skill inicial 'nao_existe', que nao existe"])


# --- Ovos iniciais (Story 3.1) ---

const EGG_SPECIES := [&"dragao_do_fim_filhote", &"lobo_negro_do_mar", &"serpente_basilisco", &"tartaruga_de_cristal"]


func test_the_four_starter_eggs_exist_and_hatch_in_5_days() -> void:
	for id in EGG_SPECIES:
		assert_bool(ContentDB.has_species(id)).override_failure_message("falta a especie %s" % id).is_true()
		if not ContentDB.has_species(id):
			continue
		## Ovo precisa chocar (FR28: 1 a 10); 0 é só para espécie sem ovo.
		assert_int(ContentDB.species(id).hatch_days).is_between(1, ContentDB.MAX_HATCH_DAYS)
		assert_int(ContentDB.species(id).hatch_days).is_equal(5)


func test_new_species_have_3_stage_evolution_lines() -> void:
	for id in [&"lobo_negro_do_mar", &"serpente_basilisco", &"tartaruga_de_cristal"]:
		var line: EvolutionLineData = ContentDB.species(id).evolution_line
		assert_object(line).is_not_null()
		var levels: Array = line.stages.map(func(s: EvolutionStageData) -> int: return s.min_level)
		assert_array(levels).is_equal([1, 9, 16])
		## Sub-recurso embutido não pode ser escrito por engano: a linha mora em
		## arquivo próprio (resources/evolution/), como a do Dragão.
		assert_str(line.resource_path).starts_with("res://resources/evolution/")


func test_new_species_profiles() -> void:
	var lobo: CreatureData = ContentDB.species(&"lobo_negro_do_mar")
	assert_array(lobo.types).is_equal([CreatureType.Type.BESTAS, CreatureType.Type.ESPIRITUAIS])
	assert_int(lobo.attacks.size()).is_equal(2)
	var serpente: CreatureData = ContentDB.species(&"serpente_basilisco")
	assert_array(serpente.types).is_equal([CreatureType.Type.BESTAS, CreatureType.Type.MORTOS_VIVOS])
	assert_int(serpente.attacks.size()).is_equal(2)
	## Efeitos da tabela dos Dev Notes (revisão da 3.1: estavam trocados).
	assert_int(serpente.attacks[0].bonus_effect).is_equal(EffectCatalog.Kind.ENVENENADO)
	assert_int(serpente.attacks[1].bonus_effect).is_equal(EffectCatalog.Kind.LENTIDAO)
	var tartaruga: CreatureData = ContentDB.species(&"tartaruga_de_cristal")
	assert_array(tartaruga.types).is_equal([CreatureType.Type.GOLENS, CreatureType.Type.ELEMENTAIS])
	assert_int(tartaruga.attacks.size()).is_equal(2)
	## Estilhaço de Cristal rola com Resistência, o atributo forte dela (revisão da 3.1).
	assert_int(tartaruga.attacks[1].attribute_used).is_equal(CombatAttributes.AttributeType.RESISTENCIA)


func test_validator_refuses_hatch_days_out_of_range() -> void:
	var errors := ContentDB.validate("res://tests/fixtures/content/species_hatch/")
	assert_int(errors.size()).is_equal(1)
	assert_str("\n".join(errors)).contains("chocagem_longa")


## Story 3.2: sem sistema de clima, só -1 (só incubadora) é válido.
func test_validator_refuses_hatch_climate_without_climate_system() -> void:
	var errors := ContentDB.validate("res://tests/fixtures/content/species_climate/")
	assert_int(errors.size()).is_equal(1)
	assert_str("\n".join(errors)).contains("clima_inexistente")


## Story 3.3: os adornos do conteúdo (um por tipo de criatura, FR29).
func test_adornments_are_registered() -> void:
	assert_array(ContentDB.adornment_ids()).is_equal([&"adorno_entalhado_bestas", &"adorno_entalhado_celestiais", &"adorno_entalhado_draconicos", &"adorno_entalhado_elementais", &"adorno_entalhado_espirituais", &"adorno_entalhado_golens", &"adorno_entalhado_mortos_vivos", &"amuleto_draconico", &"entalhe_de_bestas", &"ninho_de_palha_de_golens", &"ninho_trancado_bestas", &"ninho_trancado_celestiais", &"ninho_trancado_draconicos", &"ninho_trancado_elementais", &"ninho_trancado_espirituais", &"ninho_trancado_golens", &"ninho_trancado_mortos_vivos", &"pena_espiritual"])
	var entalhe: AdornmentData = ContentDB.adornment(&"entalhe_de_bestas")
	assert_int(entalhe.kind).is_equal(AdornmentData.Kind.ATRIBUTO)
	assert_int(entalhe.creature_type).is_equal(CreatureType.Type.BESTAS)
	assert_int(entalhe.attribute).is_equal(CombatAttributes.AttributeType.COMBATE)
	assert_int(entalhe.attribute_bonus).is_equal(1)
	var ninho: AdornmentData = ContentDB.adornment(&"ninho_de_palha_de_golens")
	assert_int(ninho.kind).is_equal(AdornmentData.Kind.CHOCAR)
	assert_int(ninho.hatch_days_cut).is_equal(1)
	var amuleto: AdornmentData = ContentDB.adornment(&"amuleto_draconico")
	assert_int(amuleto.kind).is_equal(AdornmentData.Kind.SKILL)
	assert_str(amuleto.ability.ability_name).is_equal("Sopro Quente")
	assert_int(ContentDB.adornment(&"pena_espiritual").creature_type).is_equal(CreatureType.Type.ESPIRITUAIS)
	assert_bool(ContentDB.has_adornment(&"entalhe_de_bestas")).is_true()
	assert_bool(ContentDB.has_adornment(&"nao_existe")).is_false()
	## Adorno é item da bolsa (aba Gerais).
	var as_item: Resource = entalhe
	assert_bool(as_item is ItemData and not as_item is HealingItemData and not as_item is KeyItemData).is_true()


func test_validator_checks_adornments() -> void:
	var errors := ContentDB.validate_kind("res://tests/fixtures/content/adornments_bad/", "AdornmentData")
	var text := "\n".join(errors)
	assert_str(text).contains("tem id 'outro_id' diferente do nome do arquivo")
	assert_str(text).contains("adorno 'tipo_invalido' com tipo de criatura invalido 99")
	assert_str(text).contains("adorno 'atributo_invalido' com atributo invalido 42")
	assert_str(text).contains("adorno 'bonus_zero' de atributo sem bonus positivo")
	assert_str(text).contains("adorno 'skill_sem_habilidade' de skill sem habilidade")
	assert_str(text).contains("adorno 'corte_zero' de chocar sem dias de corte")
	## Revisão da 3.3: id fora do padrão e tipo de efeito que não existe.
	assert_str(text).contains("id invalido 'Id_Ruim'")
	assert_str(text).contains("adorno 'kind_invalido' com tipo de efeito invalido 9")
	assert_int(errors.size()).is_equal(8)


# --- Itens da bolsa (Story 4.1: id para o save) ---

func test_items_are_registered_by_id() -> void:
	assert_array(ContentDB.item_ids()).is_equal([&"agua_de_coco", &"anel_da_mare", &"arpao_de_pesca", &"broquel_de_concha", &"cajado_de_coral", &"cha_de_ervas", &"cha_gelado", &"chave_antiga", &"colar_de_buzios", &"colete_de_couro_de_arraia", &"garras_de_coral", &"guizo_de_concha", &"item_generico", &"mapa_vila_allegria", &"pao_caseiro", &"peitoral_de_escamas", &"peixe_na_brasa", &"pergaminho_tubarao_alfa", &"pocao_de_energia", &"pocao_de_vigor", &"pocao_pequena", &"prato_do_dia", &"sanduiche", &"suco_de_frutas", &"tocha", &"torta_da_mamae"])
	assert_bool(ContentDB.item(&"pocao_pequena") is HealingItemData).is_true()
	assert_bool(ContentDB.item(&"tocha") is KeyItemData).is_true()
	assert_str(String(ContentDB.item(&"tocha").id)).is_equal("tocha")
	assert_bool(ContentDB.has_item(&"nao_existe")).is_false()


func test_adornments_are_items_by_id_too() -> void:
	## O adorno vai na bolsa: o save acha ele pelo mesmo item(id).
	assert_bool(ContentDB.has_item(&"entalhe_de_bestas")).is_true()
	assert_object(ContentDB.item(&"entalhe_de_bestas")).is_same(ContentDB.adornment(&"entalhe_de_bestas"))


func test_validator_checks_items() -> void:
	var errors := ContentDB.validate_kind("res://tests/fixtures/content/items_bad/", "ItemData")
	var text := "\n".join(errors)
	assert_str(text).contains("tem id 'outro' diferente do nome do arquivo")
	assert_str(text).contains("id invalido 'Item_Ruim'")
	assert_int(errors.size()).is_equal(2)


## Revisão da 4.1: item e adorno com o mesmo id se confundem no item(id).
func test_validator_flags_item_id_used_by_an_adornment() -> void:
	var errors := ContentDB.validate_shared_ids("res://tests/fixtures/content/items_clash/", ContentDB.ADORNMENTS_DIR)
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).contains("entalhe_de_bestas")
	assert_array(ContentDB.validate_shared_ids(ContentDB.ITEMS_DIR, ContentDB.ADORNMENTS_DIR)).is_empty()


# --- Beats da história (Story 4.4, T3) ---

const BEATS_BAD := "res://tests/fixtures/content/beats_bad/"


func test_demo_beat_is_registered_by_id() -> void:
	assert_bool(ContentDB.has_story_beat(&"demo_primeiro_aviso")).is_true()
	var beat: StoryBeatData = ContentDB.story_beat(&"demo_primeiro_aviso")
	assert_object(beat).is_not_null()
	assert_int(beat.day).is_equal(2)
	assert_int(beat.period).is_equal(CalendarState.Period.TARDE)
	assert_str(beat.title_key).is_equal("STORY.DEMO_PRIMEIRO_AVISO_TITLE")
	assert_str(beat.text_key).is_equal("STORY.DEMO_PRIMEIRO_AVISO_TEXT")
	assert_bool(beat.cutscene_id.is_empty()).is_true()
	assert_bool(beat.requires_beats.is_empty()).is_true()
	assert_bool(beat.blocks_period).is_false()
	assert_bool(beat.retry_next_day).is_false()
	assert_object(ContentDB.story_beat(&"nao_existe")).is_null()


func test_story_beats_are_listed_sorted() -> void:
	var ids: Array[StringName] = []
	for beat in ContentDB.story_beats():
		ids.append(beat.id)
	assert_array(ids).contains([&"demo_primeiro_aviso"])
	assert_array(ContentDB.story_beat_ids()).is_equal(ids)
	var sorted := ids.duplicate()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_array(ids).is_equal(sorted)


func test_real_story_beats_are_valid() -> void:
	assert_array(Array(ContentDB.validate_kind(ContentDB.STORY_BEATS_DIR, "StoryBeatData"))).is_empty()


func test_validator_checks_story_beats() -> void:
	var errors := ContentDB.validate_kind(BEATS_BAD, "StoryBeatData")
	var text := "\n".join(errors)
	assert_str(text).contains("beat 'dia_zero' com dia 0")
	assert_str(text).contains("beat 'periodo_cinco' com periodo 5")
	## Dia 1 de manhã nunca dispara: o jogo começa ali sem period_changed.
	assert_str(text).contains("beat 'manha_dia_um' e' o Dia 1 de manha")
	assert_str(text).contains("beat 'requisito_sumido' pede o beat 'nao_existe', que nao existe")
	assert_str(text).contains("beat 'titulo_vazio' sem title_key")
	assert_str(text).contains("id_trocado.tres' tem id 'outro' diferente do nome do arquivo")
	assert_int(errors.size()).is_equal(6)


# --- Beats: requisitos impossíveis (revisão da 4.4) ---

const BEATS_BAD_DEPS := "res://tests/fixtures/content/beats_bad_deps/"


func test_validator_flags_impossible_beat_requirements() -> void:
	var errors := ContentDB.validate_kind(BEATS_BAD_DEPS, "StoryBeatData")
	var text := "\n".join(errors)
	assert_str(text).contains("beat 'auto_requisito' pede a si mesmo")
	assert_str(text).contains("beat 'ciclo_a' esta' num ciclo de requisitos")
	assert_str(text).contains("beat 'ciclo_b' esta' num ciclo de requisitos")
	assert_str(text).contains("beat 'cedo_demais' pede o beat 'tarde_demais', agendado depois dele")
	## Arquivo que não é StoryBeatData não vale como requisito.
	assert_str(text).contains("beat 'pede_fantasma' pede o beat 'fantasma', que nao existe")
	assert_str(text).contains("fantasma.tres' nao e' um beat")
	assert_int(errors.size()).is_equal(6)


func test_validator_allows_a_requirement_in_the_same_day_and_period() -> void:
	var errors := ContentDB.validate_kind(BEATS_BAD_DEPS, "StoryBeatData")
	var text := "\n".join(errors)
	assert_str(text).not_contains("mesmo_periodo")
