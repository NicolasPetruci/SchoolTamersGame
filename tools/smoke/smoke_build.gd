extends SceneTree
## Fumaça do pacote exportado (Story 10.10). Roda por FORA do jogo, para a build
## de venda não carregar nenhuma porta de teste:
##   godot --headless --main-pack <SchoolTamers.pck> -s <este arquivo> -- --tres=N --audio=N --png=N
## Os números são o que existe no repositório; tem de existir o mesmo no pacote.
## Com `-- --digest` só imprime o resumo do CONTEÚDO de cada .tres de data/:
## rodado no projeto e no pacote, as duas saídas têm de ser iguais (a exportação
## já perdeu sub-recursos ao converter o texto para binário).
## Rodar de uma pasta sem project.godot e com APPDATA próprio (grava um save).
## Não cita class_name no topo: o script compila antes dos autoloads.

const FORBIDDEN: Array[String] = ["res://tests/", "res://tools/", "res://docs/", "res://_bmad/",
		"res://_bmad-output/", "res://addons/gdUnit4/", "res://.claude/", "res://reports/"]
const FORBIDDEN_FILES: Array[String] = [".md", ".py", ".ps1", ".vdf", "steam_appid.txt"]
const SCENES: Array[String] = ["res://scenes/main_menu/main_menu.tscn",
		"res://scenes/character_creation/character_creation.tscn",
		"res://scenes/school/school_hub.tscn", "res://scenes/main/main.tscn",
		"res://scenes/multiplayer_menu/multiplayer_menu.tscn"]

var _frames := 0
var _failures: Array[String] = []
var _errors := ScriptErrors.new()


class ScriptErrors:
	extends Logger
	var found: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			found.append("erro de script %s:%d %s %s" % [file, line, code, rationale])


func _initialize() -> void:
	OS.add_logger(_errors)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 5:
		return false
	if OS.get_cmdline_user_args().has("--digest"):
		_digest()
		quit()
		return true
	_run()
	_failures.append_array(_errors.found)
	for failure in _failures:
		print("SMOKE BUILD FALHA: " + failure)
	print("SMOKE BUILD: OK" if _failures.is_empty() else "SMOKE BUILD: %d falha(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	## Nunca inicia o Steam de quem está testando.
	root.get_node("NetworkManager").steam.find_api = func() -> Object: return null
	var files := _walk("res://")
	_check_excluded(files)
	_check_counts(files)
	_check_content()
	_check_languages()
	_check_scripts_and_scenes(files)
	_check_game()


func _digest() -> void:
	var paths := {}
	for file in _walk("res://data"):
		var path := _plain(file)
		if path.ends_with(".tres"):
			paths[path] = true
	var ordered := paths.keys()
	ordered.sort()
	for path: String in ordered:
		print("DIGEST %s %s" % [path, _describe(load(path), 0).md5_text()])


## Texto com todos os campos gravados de um valor, entrando nos sub-recursos.
func _describe(value: Variant, depth: int) -> String:
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		return "{%s}" % ",".join(keys.map(func(k: Variant) -> String: return "%s:%s" % [k, _describe(value[k], depth)]))
	if value is Array:
		return "[%s]" % ",".join(value.map(func(v: Variant) -> String: return _describe(v, depth)))
	if not value is Resource:
		return "null" if typeof(value) == TYPE_OBJECT else var_to_str(value)
	## Script, imagem e som são o mesmo arquivo nos dois lados: basta o caminho.
	if value is Script or value is Texture or value is AudioStream or value is Font or depth > 6:
		return value.resource_path
	var fields: Array[String] = []
	for property: Dictionary in value.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE and not property.name in ["resource_path",
				"resource_name", "resource_local_to_scene", "resource_scene_unique_id"] \
				and not str(property.name).begins_with("metadata/"):
			fields.append("%s=%s" % [property.name, _describe(value.get(property.name), depth + 1)])
	return "(%s)" % ";".join(fields)


func _walk(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_walk(dir.path_join(sub)))
	return found


## No pacote o recurso aparece como x.remap ou x.import; o caminho que o jogo usa é x.
static func _plain(path: String) -> String:
	return path.trim_suffix(".remap").trim_suffix(".import")


func _check_excluded(files: PackedStringArray) -> void:
	_check(not files.is_empty(), "o pacote veio vazio")
	for file in files:
		for prefix in FORBIDDEN:
			_check(not _plain(file).begins_with(prefix), "arquivo de desenvolvimento no pacote: " + file)
		for ending in FORBIDDEN_FILES:
			_check(not _plain(file).ends_with(ending), "arquivo de desenvolvimento no pacote: " + file)


func _check_counts(files: PackedStringArray) -> void:
	var expected := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			expected[arg.trim_prefix("--").get_slice("=", 0)] = arg.get_slice("=", 1).to_int()
	var found := {"tres": {}, "audio": {}, "png": {}}
	for file in files:
		var path := _plain(file)
		if path.begins_with("res://data/") and path.ends_with(".tres"):
			found.tres[path] = true
		elif path.begins_with("res://assets/audio/") and path.get_extension() in ["wav", "ogg", "mp3"]:
			found.audio[path] = true
		elif path.begins_with("res://assets/art/") and path.ends_with(".png"):
			found.png[path] = true
	for kind: String in found:
		print("SMOKE BUILD: %d arquivos %s" % [found[kind].size(), kind])
		if expected.has(kind):
			_check(found[kind].size() == expected[kind], "%s: %d no pacote, %d no repositorio" % [kind, found[kind].size(), expected[kind]])
		for path: String in found[kind]:
			_check(ResourceLoader.exists(path) and load(path) != null, "nao carrega: " + path)
	## A listagem de pasta do ContentDB, que no pacote só vê os .remap.
	var listed: PackedStringArray = load("res://common/content_db.gd")._resource_paths("res://data")
	_check(listed.size() == found.tres.size() and not listed.is_empty(),
			"ContentDB lista %d .tres de %d" % [listed.size(), found.tres.size()])


func _check_content() -> void:
	var content := root.get_node("ContentDB")
	for ids: Array in [content.species_ids(), content.item_ids(), content.npc_ids(), content.quests(),
			content.regions(), content.story_beats(), content.cutscene_ids(), content.lore_documents()]:
		_check(not ids.is_empty(), "um tipo de conteudo carregou vazio")
	for error: String in content.validate():
		_failures.append("conteudo: " + error)
	var lit: Variant = load("res://addons/lit/runtime/lit_shader_precompiler.gd").config_work_list()
	_check(lit != null and not (lit as Array).is_empty(), "lit_precompile.cfg nao entrou: a primeira abertura compilaria tudo")
	_check(FileAccess.file_exists(ProjectSettings.get_setting("application/config/windows_native_icon")), "icone .ico nao entrou")
	_check(root.get_node_or_null("LitManager") != null, "LitManager nao subiu")
	_check(root.get_node_or_null("DialogueManager") != null, "DialogueManager nao subiu")


func _check_languages() -> void:
	var texts := {}
	for locale: String in ["pt_BR", "en", "it"]:
		TranslationServer.set_locale(locale)
		texts[tr("COMMON.BACK")] = true
		_check(tr("COMMON.BACK") != "COMMON.BACK", "sem texto em " + locale)
	_check(texts.size() == 3, "os tres idiomas deram o mesmo texto")
	TranslationServer.set_locale("pt_BR")


func _check_scripts_and_scenes(files: PackedStringArray) -> void:
	for file in files:
		var path := _plain(file)
		if path.begins_with("res://addons/") or path.begins_with("res://.godot/"):
			continue
		if path.ends_with(".gdc"):
			path = path.trim_suffix("c")
		if path.get_extension() in ["gd", "tscn", "dialogue"]:
			_check(load(path) != null, "nao carrega: " + path)


## Jogo novo, salvar, carregar e abrir as telas principais.
func _check_game() -> void:
	var state := root.get_node("GameState")
	var saves := root.get_node("SaveManager")
	var player: Resource = load("res://resources/player/player.gd").new()
	var factory: GDScript = load("res://common/creature_factory.gd")
	player.inventory.tamed_creatures.append(factory.from_species(&"lobo_negro_do_mar"))
	state.register_player(player)
	_check(saves.save_game(1, Vector2(100, 100)), "nao salvou")
	var loaded: Resource = saves.load_slot(1)
	_check(loaded != null, "nao carregou o save")
	for path in SCENES:
		var scene: Node = load(path).instantiate()
		if "travel_runner" in scene:
			scene.travel_runner = func(_key: String, _scene: String) -> void: pass
		root.add_child(scene)
		root.remove_child(scene)
		scene.free()