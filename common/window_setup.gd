extends Node
## Janela do jogo. Mínimo na resolução base (Story 9.1): abaixo dela a escala
## inteira não tem para onde encolher e a UI seria cortada. Se a janela 2× com a
## moldura não cabe na área útil do monitor (ex.: 1360×768, que dá 1360×720), o
## jogo abre em tela cheia sem borda em vez de nascer cortado. F11 e Alt+Enter
## alternam em qualquer tela (ação `toggle_fullscreen`). Embutido no editor, a
## janela é do editor: nada muda.
## Em janela que não é múltipla da base, a base cresce para a escala inteira
## preencher as sobras com o mapa.
## A escolha do jogador fica gravada em settings.cfg e vale na abertura seguinte;
## sem escolha gravada, decide o tamanho do monitor.

const T := preload("res://resources/ui/ui_tokens.gd")
const SECTION := "window"
const KEY := "fullscreen"

## Sobra da janela além da área do jogo (barra de título e bordas). Medida na
## abertura, porque em tela cheia não há moldura para medir.
var _decoration := Vector2i.ZERO


## A janela `window` mais a moldura passa da área útil? Área útil vazia (sem
## monitor, como no headless) não decide nada.
static func starts_fullscreen(usable: Vector2i, window: Vector2i, decoration: Vector2i) -> bool:
	if usable.x <= 0 or usable.y <= 0:
		return false
	var outer := window + decoration
	return outer.x > usable.x or outer.y > usable.y


## Tamanho ao sair da tela cheia: 2× a base se couber; senão 1×, para não voltar
## à janela cortada que motivou a tela cheia.
static func windowed_size(usable: Vector2i, decoration: Vector2i) -> Vector2i:
	var double := T.BASE_SIZE * 2
	return T.BASE_SIZE if starts_fullscreen(usable, double, decoration) else double


## Base do stretch para a janela: a maior escala inteira que cabe 640×360, com o
## resto virando área visível. Só o aspect expand não basta: ele calcula a área
## pela escala quebrada e a escala inteira deixa faixas pretas (1360×768 dava
## 1280×722 desenhados).
static func content_size(window: Vector2i) -> Vector2i:
	var scale := maxi(1, mini(window.x / T.BASE_SIZE.x, window.y / T.BASE_SIZE.y))
	return (window / scale).max(T.BASE_SIZE)


## F11 ou Alt+Enter. Exato nos modificadores: um Enter sozinho não é Alt+Enter.
static func is_toggle_event(event: InputEvent) -> bool:
	return event is InputEventKey and event.is_action_pressed(&"toggle_fullscreen", false, true)


## A escolha gravada; sem ela (ou estragada), `fallback`.
static func saved_fullscreen(fallback: bool) -> bool:
	var raw: Variant = Settings.get_value(SECTION, KEY, fallback)
	return raw if raw is bool else fallback


static func is_fullscreen_mode(mode: Window.Mode) -> bool:
	return mode == Window.MODE_FULLSCREEN or mode == Window.MODE_EXCLUSIVE_FULLSCREEN


func _ready() -> void:
	## Alternar também com o jogo pausado.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var window := get_window()
	window.min_size = T.BASE_SIZE
	if not can_manage_window():
		return
	window.size_changed.connect(_fill_window)
	## O _input chega do último filho da raiz para o primeiro: indo para o fim, o
	## Alt+Enter é lido aqui antes de a tela o entender como "confirmar".
	get_tree().root.child_entered_tree.connect(_on_root_child_entered)
	_stay_last.call_deferred()
	_decoration = DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var wanted := saved_fullscreen(starts_fullscreen(_usable_size(), window.size, _decoration))
	if window.mode == Window.MODE_WINDOWED and wanted:
		window.mode = Window.MODE_FULLSCREEN
	_fill_window()


func _input(event: InputEvent) -> void:
	if can_manage_window() and is_toggle_event(event):
		get_viewport().set_input_as_handled()
		set_fullscreen(not is_fullscreen())


## Falso embutido no editor e sem monitor (testes headless).
func can_manage_window() -> bool:
	return not Engine.is_embedded_in_editor() and DisplayServer.get_name() != "headless"


func is_fullscreen() -> bool:
	return is_fullscreen_mode(get_window().mode)


func set_fullscreen(enabled: bool) -> void:
	if not can_manage_window() or enabled == is_fullscreen():
		return
	Settings.set_value(SECTION, KEY, enabled)
	var window := get_window()
	if enabled:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
	var size := windowed_size(screen.size, _decoration)
	window.size = size
	## Centrada contando a moldura, para a barra de título não sair pelo topo.
	var outer := size + _decoration
	window.position = screen.position + Vector2i((screen.size - outer).max(Vector2i.ZERO) / 2) + Vector2i(_decoration.x / 2, _decoration.y - _decoration.x / 2)


func _fill_window() -> void:
	var window := get_window()
	var size := content_size(window.size)
	if window.content_scale_size != size:
		window.content_scale_size = size


func _usable_size() -> Vector2i:
	return DisplayServer.screen_get_usable_rect(get_window().current_screen).size


func _on_root_child_entered(node: Node) -> void:
	if node != self:
		_stay_last.call_deferred()


func _stay_last() -> void:
	if is_inside_tree():
		get_parent().move_child(self, -1)
