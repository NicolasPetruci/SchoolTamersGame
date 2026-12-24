extends RefCounted
## Onde as coisas ficam na ilha-escola (Story 6.3): o hub desenha por aqui e o
## validador do conteúdo confere as células dos NPCs e dos objetos de missão, sem
## precisar carregar a cena do hub. Entra por preload.

## Tamanho da grade do hub (maior que o da região): todos os pontos precisam ficar
## a mais de MIN_POINT_DISTANCE uns dos outros, para o E de perto de um não
## abrir outro. São 12 lugares, 11 NPCs (o Xamã mora na região) e os objetos de
## missão; a 23 é a menor grade em que todos couberam perto do lugar que
## combina com cada um (Story 6.5; antes era 20).
const GRID_SIZE := 23

## Célula (coluna, linha) de cada lugar: os 11 da escola e o cais. Sem sorteio:
## o hub não usa o Dice.world.
const PLACES := {
	&"classrooms": Vector2i(19, 16),
	&"incubators": Vector2i(3, 0),
	&"stable": Vector2i(16, 6),
	&"shop": Vector2i(20, 3),
	&"courtyard": Vector2i(12, 12),
	&"library": Vector2i(6, 16),
	&"canteen": Vector2i(9, 5),
	&"dorm": Vector2i(10, 15),
	&"observatory": Vector2i(0, 16),
	&"arenas": Vector2i(14, 0),
	&"principal": Vector2i(10, 22),
	&"dock": Vector2i(22, 14),
}

## Células guardadas para os NPCs da escola que ainda não têm .tres: a story de
## cada um copia a célula para o `cell` dele e a tira daqui. Ficam perto do lugar
## que combina (ver o comentário de cada linha) e já contam na distância mínima.
const RESERVED_NPC_CELLS := {
	&"shaula": Vector2i(22, 22),  ## salas
	&"dabih": Vector2i(9, 0),  ## arenas
	&"sadal": Vector2i(0, 22),  ## observatório
	&"agatha": Vector2i(4, 10),  ## pátio
	&"guto": Vector2i(6, 7),  ## refeitório
	&"icaro": Vector2i(5, 22),  ## biblioteca
	&"cassio": Vector2i(22, 9),  ## estábulo
}

## Distância mínima (px) entre dois pontos de interação: o dobro do alcance do E
## (IncubatorStation.INTERACT_DISTANCE).
const MIN_POINT_DISTANCE := 160.0
