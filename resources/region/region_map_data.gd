class_name RegionMapData
extends Resource
## Mapa fixo de uma região (Story 5.1): o desenho em letras (uma por célula,
## quadrado), os lugares interativos e as células de chegada e de volta. Só dados
## e consultas puras; quem desenha, colide e decide é a cena. O mapa não usa
## sorteio: é sempre o mesmo.

const RegionShopScript := preload("res://resources/region/region_shop_data.gd")

## Legenda das letras de `rows`.
const SEA := "~"
const SAND := "."
const BUSH := "m"
const GRASS := "g"
const PATH := "="
const PLAZA := "p"
const PIER := "c"
const BRIDGE := "B"
const CANYON := "V"
const HOUSE := "H"
const ROCK := "r"
const TREE := "t"

const LEGEND: Array[String] = [SEA, SAND, BUSH, GRASS, PATH, PLAZA, PIER, BRIDGE, CANYON, HOUSE, ROCK, TREE]
## Onde o aluno anda. A ponte é interditada; casa, pedra e árvore têm colisão própria.
const WALKABLE: Array[String] = [SAND, BUSH, GRASS, PATH, PLAZA, PIER]

@export var id: StringName = &""
## Chave de tradução do nome da região.
@export var name_key: String = ""
## Último dia em que a região recebe visita (Story 5.7); na virada seguinte ela
## fecha. Sem padrão válido de propósito: o validador cobra o dado de cada região.
@export var last_open_day: int = 0
## Uma linha por `row`, uma letra por `col`.
@export var rows: PackedStringArray = PackedStringArray()
## Id do lugar (NPC, ponte, cais) -> célula (col, row).
@export var places: Dictionary = {}
## Id do ninho -> célula (Story 5.3). O id vai para o save: não renomear.
@export var nests: Dictionary = {}
## Onde o aluno aparece chegando da escola.
@export var arrival_cell: Vector2i = Vector2i.ZERO
## O ponto de volta (cais).
@export var return_cell: Vector2i = Vector2i.ZERO
## Área que o item de mapa revela (KeyItemData.reveals_area).
@export var reveal_area: StringName = &""
## Quem aparece escondido no mato daqui (Story 5.2).
@export var ecosystem: EcosystemData
## O que a barraca daqui vende (Story 5.5).
@export var shop: RegionShopScript


## Lado do mapa (células).
func size() -> int:
	return rows.size()


## A letra da célula; "" fora do mapa.
func tile_at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return ""
	return rows[cell.y][cell.x]


func is_walkable(cell: Vector2i) -> bool:
	return WALKABLE.has(tile_at(cell))


## As células do tipo `kind`, linha por linha.
func cells_of(kind: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row in rows.size():
		for col in rows[row].length():
			if rows[row][col] == kind:
				cells.append(Vector2i(col, row))
	return cells
