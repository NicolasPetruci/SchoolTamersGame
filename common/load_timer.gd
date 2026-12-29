## Story 10.8 (NFR2): quanto o jogador espera até poder agir: ao abrir o jogo,
## ao carregar um save e ao entrar numa região. Um registro INFO por vez, no
## ponto em que a tela já responde. Só static; entra por preload.

static var _boot_logged := false


## Chamado pelo menu principal; só a primeira abertura conta. No primeiro início
## o Lit compila os shaders com o jogo parado atrás de um aviso: o jogador só
## age depois.
static func booted(tree: SceneTree) -> void:
	if _boot_logged:
		return
	_boot_logged = true
	var precompiler: Node = LitManager.precompiler
	if precompiler != null and precompiler.took_over and precompiler.is_processing():
		await precompiler.finished
	await tree.process_frame
	Log.info("ui", message("Jogo pronto", Time.get_ticks_msec()))


## Depois de `change_scene_to_file`: espera a cena nova entrar e desenhar um
## quadro. `began` vem de Time.get_ticks_msec() antes da leitura do save.
static func after_scene_change(tree: SceneTree, category: String, what: String, began: int) -> void:
	await tree.scene_changed
	await tree.process_frame
	since(category, what, began)


## Registra o tempo desde `began`, quando o chamador já sabe que o jogador age.
static func since(category: String, what: String, began: int) -> void:
	Log.info(category, message(what, Time.get_ticks_msec() - began))


static func message(what: String, elapsed_ms: int) -> String:
	return "%s: o jogador pode agir em %d ms" % [what, elapsed_ms]