class_name TravelArrival
extends RefCounted
## Chegada de viagem (Story 4.3, T5): como o avatar entra numa cena de mapa.
## Cada troca entre hub e região recria o avatar (player.gd), e sem esta
## decisão ele rodaria o "jogo novo" de novo e perderia o time. Função pura,
## sem cena: o player.gd só pergunta, e o mapa de destino usa o mesmo valor
## para escolher onde o aluno aparece.

## Valores de GameState.travel_arrival. Vazio = nenhuma viagem em andamento.
const NONE := &""
const REGION := &"region"
const SCHOOL_DOCK := &"school_dock"
const SCHOOL_DORM := &"school_dorm"

enum Entry { NEW_GAME, LOAD, TRAVEL }


## Chegada conhecida (as de viagem). Texto solto ou vazio não conta.
static func is_valid(arrival: StringName) -> bool:
	return arrival == REGION or arrival == SCHOOL_DOCK or arrival == SCHOOL_DORM


## Como o player.gd monta o jogador: o load pendente manda; depois a viagem
## (só com um jogador já registrado para reaproveitar); senão é jogo novo
## (também o caso das fumaças, do multiplayer e do main.tscn aberto direto).
static func entry_for(has_pending_load: bool, arrival: StringName, has_player: bool) -> Entry:
	if has_pending_load:
		return Entry.LOAD
	if has_player and is_valid(arrival):
		return Entry.TRAVEL
	return Entry.NEW_GAME
