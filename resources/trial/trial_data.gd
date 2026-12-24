class_name TrialData
extends Resource
## Uma Provação (Story 7.1): o xamã de uma região, a criatura alfa dele e quem
## luta ao lado dela, o beat que a anuncia (Story 7.3) e as falas. Só dado; a
## regra é do TrialService.

## Igual ao nome do arquivo em data/trials/.
@export var id: StringName = &""
@export var region_id: StringName = &""
## O NPC xamã (mora na região).
@export var shaman_id: StringName = &""
## Espécie marcada com CreatureData.is_alpha.
@export var alpha_species: StringName = &""
@export var alpha_level: int = 1
## Quem luta ao lado da alfa: {"species": StringName, "level": int}.
@export var companions: Array[Dictionary] = []
## O StoryBeatData que anuncia a Provação (Story 7.3): antes dele o xamã só
## conversa; visto, a primeira tentativa é obrigatória.
@export var opens_beat: StringName = &""
## Nome curto do lugar (chave do ui.csv), para os avisos e o Calendário.
@export var place_key: String = ""
## Falas do xamã (chaves do ui.csv): na oferta, ao perder e ao ganhar dele.
@export var offer_key: String = ""
@export var won_key: String = ""
@export var lost_key: String = ""
## Na primeira tentativa obrigatória, na oferta de nova tentativa, na espera
## pela próxima semana e quando a região fecha antes dela.
@export var first_key: String = ""
@export var retry_key: String = ""
@export var wait_key: String = ""
@export var last_key: String = ""
