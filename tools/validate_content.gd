@tool
extends EditorScript
## Validador do conteúdo (Story 1.11, D7). No editor: abra este arquivo e use
## Arquivo → Executar (Ctrl+Shift+X). Lista ids inválidos ou duplicados,
## arquivos do tipo errado (espécies, raças, classes, skills), raças que não somam
## +3/−1, classes sem skill inicial (ou com skill que não existe), skills
## mal formadas, ecossistemas com espécie desconhecida, repetida ou em número
## errado, NPCs e conversas mal formados (Story 6.1) e ids do BalanceConfig que não
## existem.
## (O mesmo vale como teste: tests/common/test_content_db.gd.)

const ContentDBScript := preload("res://common/content_db.gd")


func _run() -> void:
	var db: Node = ContentDBScript.new()
	db.load_all()
	var config := BalanceConfig.current()
	var errors: PackedStringArray = db.validate()
	errors.append_array(db.validate_ids(config.wild_species_pool, "wild_species_pool"))
	errors.append_array(db.validate_ids([config.debug_player_species, config.debug_enemy_species], "debug"))
	errors.append_array(db.validate_ids(config.coop_player_species, "coop_player_species"))
	if errors.is_empty():
		print("Conteudo OK: %d especies." % db.species_ids().size())
	else:
		for e in errors:
			push_error("Conteudo: " + e)
		print("Conteudo com %d erro(s)." % errors.size())
	db.free()
