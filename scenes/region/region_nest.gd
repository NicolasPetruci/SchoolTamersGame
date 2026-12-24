extends "res://scenes/school/school_place.gd"
## Ninho da região (Story 5.3): parado, sem placa. Abre como os lugares da escola
## (clique de perto ou `interact`, respeitando o `can_open`); quem colhe é a
## região. Cheio e vazio têm silhuetas diferentes. Desenho provisório.

const TWIG := Color("#b9834a")
const TWIG_DARK := Color("#4a2d16")
const SHELL := Color("#fbf3dc")
const SPOT := Color("#d2703a")

var full := true


func set_full(value: bool) -> void:
	full = value
	queue_redraw()


## Sem nome na placa.
func _name_key() -> String:
	return ""


func _draw() -> void:
	_ellipse(Vector2(0, 3), Vector2(22, 9), Color(0, 0, 0, 0.35))
	_ellipse(Vector2(0, -2), Vector2(20, 9), TWIG_DARK)
	_ellipse(Vector2(0, -4), Vector2(18, 7), TWIG)
	_ellipse(Vector2(0, -5), Vector2(12, 4), TWIG_DARK)
	if full:
		## Ovo grande, em pé, bem acima da borda.
		_ellipse(Vector2(0, -17), Vector2(9, 13), TWIG_DARK)
		_ellipse(Vector2(0, -17), Vector2(8, 12), SHELL)
		draw_circle(Vector2(-3, -20), 2.2, SPOT)
		draw_circle(Vector2(3, -14), 2.6, SPOT)
		draw_circle(Vector2(2, -24), 1.4, SPOT)
	else:
		## Só restos de casca no fundo escuro.
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -4), Vector2(-7, -13), Vector2(-2, -4)]), SHELL)
		draw_colored_polygon(PackedVector2Array([Vector2(2, -4), Vector2(8, -11), Vector2(12, -4)]), SHELL)
	## Gravetos cruzados na borda da frente.
	for x: float in [-16.0, -6.0, 5.0]:
		draw_line(Vector2(x, -4), Vector2(x + 11, 3), TWIG, 2.0)
		draw_line(Vector2(x + 9, -3), Vector2(x, 2), TWIG_DARK, 1.5)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := (TAU / 24) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
