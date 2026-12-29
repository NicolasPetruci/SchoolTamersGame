class_name CutsceneData
extends Resource
## Roteiro de uma cena (Story 10.1, FR64): o cenário e os passos, tudo dado. O
## executor (scenes/cutscene/) só interpreta: nenhuma cena precisa de código.
## Fica em data/story/cutscenes/<id>.tres. Os passos estão descritos no
## cutscene_rules.gd, que também reprova o que estiver errado. A cena não entrega
## nada ao jogo: quem a abre aplica os efeitos quando ela termina ou é pulada.

@export var id: StringName
## Chão do cenário próprio (PNG de assets/art/tiles/). O mapa de verdade não é
## tocado: a cena monta o seu palco e o desfaz ao sair.
@export var ground: String = "escola_pedra"
## Lado do palco, em células.
@export var ground_size: int = 10
## Trechos com outro chão: {"tile": String, "from": Vector2i, "to": Vector2i}.
@export var patches: Array[Dictionary] = []
## Objetos do cenário: {"prop": String, "cell": Vector2i}.
@export var props: Array[Dictionary] = []
## Céu e nuvens em volta (a ilha voa); sem ele o palco fica sobre a noite.
@export var sky: bool = true
## Luz do palco (CalendarState.Period).
@export var period: int = CalendarState.Period.MANHA
## Cor que tinge o palco por cima da luz do período (o confronto é vermelho).
@export var light_tint: Color = Color.WHITE
## Célula que a câmera mostra na abertura e a ampliação (1 ou 2).
@export var camera_cell: Vector2i = Vector2i(5, 5)
@export var camera_zoom: int = 2
## Contexto de música segurado enquanto a cena dura; vazio = a do período.
@export var music: StringName = &""
## Quem pode aparecer: "aluno", id de NPC ou de data/story/characters/.
@export var cast: Array[StringName] = []
## Os passos, em ordem. Ver cutscene_rules.gd.
@export var steps: Array[Dictionary] = []
