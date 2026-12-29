class_name EggState
extends Resource
## Um ovo do jogador (Story 3.2), estado salvo. Nasce pela EggFactory a partir
## do hatch_days da espécie; o Hatchery conta os dias e choca.

## Fora de qualquer incubadora.
const NO_INCUBATOR := -1

@export var species_id: StringName = &""
## Dias que faltam; 0 = pronto para chocar. Nunca negativo.
@export var days_left: int = 0
## CreatureType.Type da incubadora onde está, ou NO_INCUBATOR.
@export var incubator_type: int = NO_INCUBATOR
## Adorno aplicado (Story 3.3), por id do ContentDB; vazio = sem adorno.
@export var adornment_id: StringName = &""
## Ovo que a história acompanha (Story 10.2, ex.: StoryRules.SECOND_EGG).
@export var story_id: StringName = &""
