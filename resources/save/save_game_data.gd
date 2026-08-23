class_name SaveGameData
extends Resource

## Um "arquivo de save": tudo que precisa pra retomar o jogo de onde parou.
## E' o proprio PlayerData (que ja carrega o inventario e as criaturas
## domadas, cada uma com atributos/ataques/evolucao etc) + onde o personagem
## estava no overworld. Como tudo isso ja e' Resource, ResourceSaver/
## ResourceLoader serializam a arvore inteira sozinhos — ver SaveManager.
@export var player_data: PlayerData
@export var overworld_position: Vector2 = Vector2.ZERO
@export var saved_at_unix: int = 0
