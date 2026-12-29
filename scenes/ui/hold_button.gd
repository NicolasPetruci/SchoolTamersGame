extends Button
## Botão de ação destrutiva (Story 9.8, UX-DR18): só vale segurando. A barra
## enche enquanto o botão, a tecla ou o mouse ficam apertados; soltar ou sair
## cancela. Cheia, emite o `pressed` de sempre, então quem usa não muda nada.
## Com "alternar" ligado (Story 9.9) um toque começa a contagem e outro cancela,
## para quem não consegue manter apertado.
## Com `hold_required` falso é um Button comum. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const State := preload("res://common/access_state.gd")
## Quanto segurar.
const HOLD_SECONDS := 0.8
## Alternando, sobra tempo para o segundo toque que desiste.
const TOGGLE_SECONDS := 2.0
## O enchimento atravessa o botão inteiro, por cima, sem esconder o texto: uma
## linha no pé se confundiria com o anel do foco.
const FILL := Color(T.STAR_GOLD, 0.4)

var hold_required := true:
	set(value):
		hold_required = value
		cancel_hold()
var _holding := false
var _time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(_holding)
	focus_exited.connect(cancel_hold)
	mouse_exited.connect(_on_mouse_exited)
	visibility_changed.connect(cancel_hold)


## Fração já cheia, de 0 a 1.
func progress() -> float:
	return clampf(_time / seconds(), 0.0, 1.0)


## Quanto a contagem leva no modo de agora.
static func seconds() -> float:
	return TOGGLE_SECONDS if State.hold_toggle else HOLD_SECONDS


func is_holding() -> bool:
	return _holding


func cancel_hold() -> void:
	_holding = false
	_time = 0.0
	set_process(false)
	queue_redraw()


## Lido antes do Button: o que é aceito aqui não o aperta.
func _gui_input(event: InputEvent) -> void:
	if not hold_required or disabled:
		return
	var click := event as InputEventMouseButton
	var is_click := click != null and click.button_index == MOUSE_BUTTON_LEFT
	if not is_click and not event.is_action(&"ui_accept"):
		return
	accept_event()
	if is_click and click.pressed or not is_click and event.is_action_pressed(&"ui_accept") and not event.is_echo():
		if is_click:
			grab_focus()
		hold(true)
	elif not event.is_echo() and not event.is_pressed():
		hold(false)


## Apertar e soltar, também para quem segura por uma tecla que não é o ui_accept
## (pular a cena, Story 10.1). Alternando, apertar de novo desiste e soltar não faz nada.
func hold(down: bool) -> void:
	if disabled:
		return
	if not down:
		if not State.hold_toggle:
			cancel_hold()
		return
	if State.hold_toggle and _holding:
		cancel_hold()
		return
	_holding = true
	_time = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if not _holding:
		return
	_time += delta
	queue_redraw()
	if _time >= seconds():
		cancel_hold()
		pressed.emit()


func _draw() -> void:
	if _holding:
		draw_rect(Rect2(0, 0, size.x * progress(), size.y), FILL)


func _on_mouse_exited() -> void:
	## Só o mouse: quem segura no teclado ou controle não depende do ponteiro.
	if not State.hold_toggle and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		cancel_hold()
