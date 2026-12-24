extends RefCounted
## Onde as coisas ficam na ilha-escola (Story 6.3): o hub desenha por aqui e o
## validador do conteúdo confere as células dos NPCs e dos objetos de missão, sem
## precisar carregar a cena do hub. Entra por preload.

## Tamanho da grade do hub (maior que o da região): os 12 pontos precisam ficar
## a mais de MIN_POINT_DISTANCE uns dos outros, para o E de perto de um não
## abrir outro. Os NPCs (célula no NpcData) seguem a mesma regra; o 18×18 dos
## lugares não tinha célula livre para nenhum, por isso a grade é 20 (Story 6.1).
const GRID_SIZE := 20

## Célula (coluna, linha) de cada lugar: os 11 da escola e o cais. Sem sorteio:
## o hub não usa o Dice.world.
const PLACES := {
	&"classrooms": Vector2i(1, 4),
	&"incubators": Vector2i(5, 1),
	&"stable": Vector2i(10, 1),
	&"shop": Vector2i(15, 1),
	&"courtyard": Vector2i(10, 8),
	&"library": Vector2i(6, 10),
	&"canteen": Vector2i(1, 10),
	&"dorm": Vector2i(6, 16),
	&"observatory": Vector2i(1, 16),
	&"arenas": Vector2i(16, 8),
	&"principal": Vector2i(13, 16),
	&"dock": Vector2i(16, 13),
}

## Distância mínima (px) entre dois pontos de interação: o dobro do alcance do E
## (IncubatorStation.INTERACT_DISTANCE).
const MIN_POINT_DISTANCE := 160.0
