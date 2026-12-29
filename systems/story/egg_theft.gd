class_name EggTheft
extends RefCounted
## O ovo que some no arrombamento da incubadora (Story 10.4). A regra inteira
## mora aqui: o que some, quando conta como sumido e como volta (Story 10.5).
## Só o ovo segundo (`StoryRules.SECOND_EGG`) que ainda não chocou é do jogador;
## nos outros três casos some um ovo que a Agatha deixou com o aluno, e nada do
## jogador muda. O ovo roubado sai de `hatchery.eggs` (e com isso de todas as
## listas, da incubadora e da contagem de dias) e fica inteiro em `hatchery.stolen`,
## com o adorno. A incubadora alugada continua alugada e fica livre.

const Loc := preload("res://common/loc.gd")
## O beat que arromba a incubadora: o StoryDirector aplica o roubo ao enfileirá-lo,
## para não haver um instante em que o ovo ainda possa ser chocado.
const BEAT := &"arrombamento"
const OWN := &"proprio"
const AGATHA := &"agatha"
const KINDS: Array[StringName] = [OWN, AGATHA]


## O arrombamento já aconteceu neste jogo (mesmo que o ovo já tenha voltado).
static func happened(data: PlayerData) -> bool:
	return data != null and data.hatchery != null and data.hatchery.theft != &""


## Aconteceu e o ovo ainda não voltou.
static func is_missing(data: PlayerData) -> bool:
	return happened(data) and not data.hatchery.theft_returned


## Aplica o roubo, uma vez só, e devolve o que sumiu (OWN ou AGATHA; "" sem jogador).
static func apply(data: PlayerData) -> StringName:
	if data == null or data.hatchery == null:
		return &""
	var state := data.hatchery
	if state.theft != &"":
		return state.theft
	var found := StoryRules.second_egg(data)
	if found["state"] == StoryRules.EGG_UNHATCHED:
		var egg: EggState = found["egg"]
		## `erase` compara a referência: um ovo igual (mesma espécie e dias) fica.
		state.eggs.erase(egg)
		Hatchery.remove(state, egg)
		state.stolen = egg
		state.theft = OWN
		state.theft_species = egg.species_id
	else:
		state.theft = AGATHA
		state.theft_species = ContentDB.quest(StoryRules.SECOND_EGG_QUEST).reward_egg
	return state.theft


## A Story 10.5 chama na vitória: o ovo volta com os mesmos dias, adorno e marca,
## fora da incubadora. Uma vez só; true se algo voltou (inclusive o da Agatha,
## que não entra nos ovos do jogador).
static func give_back(data: PlayerData) -> bool:
	if not is_missing(data):
		return false
	var state := data.hatchery
	Hatchery.add_egg(state, state.stolen)
	state.stolen = null
	state.theft_returned = true
	return true


## O nome da espécie do ovo que sumiu, traduzido ("" sem roubo).
static func species_name(data: PlayerData) -> String:
	if not happened(data):
		return ""
	var id := data.hatchery.theft_species
	var key := "EGG.SPECIES_" + String(id).to_upper()
	var text := String(TranslationServer.translate(key))
	if text != key:
		return text
	if not ContentDB.has_species(id):
		return String(id)
	var template: CreatureData = ContentDB.species(id)
	return Loc.t(template.species) if template.species != "" else String(id)


## A chave da explicação no Caderno e na incubadora ("" sem ovo faltando).
static func note(data: PlayerData) -> String:
	if not is_missing(data):
		return ""
	var key := "STORY.MISSING_OWN" if data.hatchery.theft == OWN else "STORY.MISSING_AGATHA"
	return String(TranslationServer.translate(key)).format({"especie": species_name(data)})
