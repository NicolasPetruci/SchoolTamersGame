class_name SchoolPlace
extends "res://scenes/main/incubator_station.gd"
## Lugar da escola no hub (Story 4.3): fachada com placa, parada, na célula da
## tabela PLACES do hub. Herda da estação da incubadora o que importa (abre com
## o clique de perto ou com a ação `interact` de perto, respeita o `can_open` e
## os menus que bloqueiam o movimento, INTERACT_DISTANCE); só o desenho e o nome
## mudam. Quem monta o lugar (hub ou região) decide o que o `open_requested` faz.

const T := preload("res://resources/ui/ui_tokens.gd")
const WorldLabel := preload("res://scenes/common/world_label.gd")
const MapOverlay := preload("res://scenes/common/map_overlay.gd")

## A fachada de cada lugar (Story 9.3); o que não está aqui usa DEFAULT_ART.
const PLACE_ART := {
	&"classrooms": &"escola_salas",
	&"shop": &"escola_loja",
	&"canteen": &"escola_cantina",
	&"dorm": &"escola_dormitorio",
	&"observatory": &"escola_observatorio",
	&"library": &"escola_biblioteca",
	&"courtyard": &"escola_patio",
	&"arenas": &"escola_arenas",
	&"principal": &"escola_direcao",
	&"dock": &"escola_cais",
	&"dock_return": &"litoral_barco",
}
const DEFAULT_ART := &"escola_salas"
const COLOR_PLAQUE := T.TEXT_LIGHT
const COLOR_INK := T.NIGHT_900
## Folga entre o topo do desenho e a placa.
const PLAQUE_GAP := 16.0

## Id do lugar (chave da tabela PLACES do hub): define o nome e a fachada.
var place_id: StringName = &""

var _name_text := ""
## Placa e marcas, fora da luz do mapa (Story 9.10).
var _overlay: Node2D


## Chave de tradução do nome: &"dock_return" vira "SCHOOL.PLACE.DOCK_RETURN".
static func name_key(id: StringName) -> String:
	return "SCHOOL.PLACE.%s" % String(id).to_upper()


func _ready() -> void:
	super._ready()
	_name_text = tr(_name_key())
	_overlay = MapOverlay.attach(self, _draw_overlay)
	queue_redraw()


## A chave do nome na placa; os moradores da região a trocam (Story 5.1).
func _name_key() -> String:
	return name_key(place_id)


func place_name() -> String:
	return _name_text


func art_name() -> StringName:
	return PLACE_ART.get(place_id, DEFAULT_ART)


func _draw() -> void:
	ArtLibrary.draw_prop(self, ArtLibrary.prop(art_name()), FOOT)


## Topo da placa: acima da fachada.
func _plaque_top() -> float:
	var texture := ArtLibrary.prop(art_name())
	var height := 0.0 if texture == null else texture.get_height() * ArtLibrary.SCALE
	return FOOT.y - height - PLAQUE_GAP


## O que não escurece de noite; quem tem balão ou marca desenha por aqui.
func _draw_overlay(canvas: CanvasItem) -> void:
	_draw_plaque(canvas, _plaque_top())


## A placa com o nome, com o topo em `top` (acima da figura).
func _draw_plaque(canvas: CanvasItem, top: float) -> void:
	if not _name_text.is_empty():
		WorldLabel.draw(canvas, _name_text, top)
