class_name IsoGrid
extends RefCounted

## Constantes e conversoes do grid isometrico do overworld (ver main.gd:
## _grid_to_iso). Compartilhado entre o mapa e qualquer coisa que se mova nele
## (player, monstros selvagens) pra todo mundo respeitar os mesmos limites.
## Precisam bater com os @export de main.gd (grid_size/tile_width/tile_height).
const GRID_SIZE := 12
const TILE_WIDTH := 64.0
const TILE_HEIGHT := 32.0

static func to_world(col: float, row: float) -> Vector2:
	return Vector2((col - row) * (TILE_WIDTH / 2.0), (col + row) * (TILE_HEIGHT / 2.0))

## Inversa de to_world — converte uma posicao em pixels de volta pra
## coordenadas (fracionarias) de grid.
static func to_grid(world_pos: Vector2) -> Vector2:
	var a := world_pos.x / (TILE_WIDTH / 2.0)
	var b := world_pos.y / (TILE_HEIGHT / 2.0)
	return Vector2((a + b) / 2.0, (b - a) / 2.0)

## Trava uma posicao em pixels pra dentro da area valida do chao desenhado
## (colunas/linhas 0..GRID_SIZE-1): converte pra grid, clampa cada eixo,
## converte de volta.
static func clamp_to_bounds(world_pos: Vector2) -> Vector2:
	var grid_pos := to_grid(world_pos)
	grid_pos.x = clampf(grid_pos.x, 0.0, GRID_SIZE - 1.0)
	grid_pos.y = clampf(grid_pos.y, 0.0, GRID_SIZE - 1.0)
	return to_world(grid_pos.x, grid_pos.y)
