class_name SchoolPlace
extends "res://scenes/main/incubator_station.gd"
## Lugar da escola no hub (Story 4.3): porta com placa, parada, na célula da
## tabela PLACES do hub. Herda da estação da incubadora o que importa (abre com
## o clique de perto ou com a ação `interact` de perto, respeita o `can_open` e
## os menus que bloqueiam o movimento, INTERACT_DISTANCE); só o desenho e o nome
## mudam. Quem monta o lugar (hub ou região) decide o que o `open_requested` faz.

## Cor da porta de cada lugar (sem arte ainda); o que não está aqui usa DEFAULT_COLOR.
const DOOR_COLORS := {
	&"classrooms": Color("#8b6a48"),
	&"shop": Color("#c46a3d"),
	&"canteen": Color("#d98e3d"),
	&"dorm": Color("#4a5a8a"),
	&"observatory": Color("#3a3f66"),
	&"library": Color("#6b4f3a"),
	&"courtyard": Color("#7e9a6a"),
	&"arenas": Color("#a8473d"),
	&"principal": Color("#5a3a6b"),
	&"dock": Color("#3d6b8a"),
	&"dock_return": Color("#3d6b8a"),
}
const DEFAULT_COLOR := Color("#7a7a7a")
const COLOR_PLAQUE := Color("#f2ecdd")
const COLOR_INK := Color("#141a2e")
const NAME_FONT_SIZE := 13

## Id do lugar (chave da tabela PLACES do hub): define o nome e a cor.
var place_id: StringName = &""

var _name_text := ""


## Chave de tradução do nome: &"dock_return" vira "SCHOOL.PLACE.DOCK_RETURN".
static func name_key(id: StringName) -> String:
	return "SCHOOL.PLACE.%s" % String(id).to_upper()


func _ready() -> void:
	super._ready()
	_name_text = tr(_name_key())
	queue_redraw()


## A chave do nome na placa; os moradores da região a trocam (Story 5.1).
func _name_key() -> String:
	return name_key(place_id)


func place_name() -> String:
	return _name_text


func _draw() -> void:
	var color: Color = DOOR_COLORS.get(place_id, DEFAULT_COLOR)
	## Soleira, porta e a placa com o nome em cima (sem arte ainda).
	draw_rect(Rect2(-20, -4, 40, 6), Color("#6b6358"))
	draw_rect(Rect2(-14, -38, 28, 36), color)
	draw_rect(Rect2(-14, -38, 28, 36), COLOR_INK, false, 2.0)
	draw_circle(Vector2(8, -20), 2.0, COLOR_PLAQUE)
	_draw_plaque(-62.0)


## A placa com o nome, com o topo em `top` (acima da figura).
func _draw_plaque(top: float) -> void:
	if _name_text.is_empty():
		return
	var font := ThemeDB.fallback_font
	var size := font.get_string_size(_name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT_SIZE)
	var plaque := Rect2(-size.x / 2.0 - 4.0, top, size.x + 8.0, size.y + 2.0)
	draw_rect(plaque, COLOR_PLAQUE)
	draw_rect(plaque, COLOR_INK, false, 1.0)
	draw_string(font, Vector2(-size.x / 2.0, plaque.position.y + size.y - 3.0), _name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT_SIZE, COLOR_INK)
