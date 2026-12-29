class_name StarterEggs
extends RefCounted
## Regra pura da escolha do ovo inicial (Story 3.1, FR26). Os 4 ovos do GDD, as
## estrelas de sinergia com a classe do aluno (lidas do BalanceConfig, nunca
## fixas aqui), o ovo de foco de cada classe e a criatura que nasce do ovo.

const MAX_NAME_LENGTH := 16
const ERR_NAME_EMPTY := "EGG.ERR_NAME_EMPTY"
const ERR_NAME_LONG := "EGG.ERR_NAME_LONG"
const ERR_NO_EGG := "EGG.ERR_NO_EGG"

## Ordem do GDD (a mesma da tabela de sinergia).
const EGG_SPECIES: Array[StringName] = [&"dragao_do_fim_filhote", &"lobo_negro_do_mar", &"serpente_basilisco", &"tartaruga_de_cristal"]

## A classe-foco de cada ovo (a sinergia 3 do GDD).
const FOCUS_CLASS := {
	&"dragao_do_fim_filhote": &"mago",
	&"lobo_negro_do_mar": &"espadachim",
	&"serpente_basilisco": &"curandeiro",
	&"tartaruga_de_cristal": &"defensor",
}


## Estrelas do ovo para a classe: o bônus de sinergia (0 a 3).
static func stars(species_id: StringName, class_id: StringName) -> int:
	return BalanceConfig.current().synergy_bonus(species_id, class_id)


## "★★☆" para 2 de 3 (o máximo é o da sinergia).
static func star_text(count: int) -> String:
	var top := BalanceConfig.SYNERGY_MAX
	var filled := clampi(count, 0, top)
	return "★".repeat(filled) + "☆".repeat(top - filled)


static func focus_class(species_id: StringName) -> StringName:
	return FOCUS_CLASS.get(species_id, &"")


## O ovo que a tela foca primeiro: o de foco da classe; sem classe, o primeiro.
static func default_focus(class_id: StringName) -> StringName:
	for id in EGG_SPECIES:
		if FOCUS_CLASS[id] == class_id:
			return id
	return EGG_SPECIES[0]


## O nome do modelo da espécie ("Fagulha"), sugestão inicial do campo de nome.
## Sem o complemento entre parênteses e no limite: a sugestão tem de poder ser
## confirmada como está.
static func default_name(species_id: StringName) -> String:
	var template: CreatureData = ContentDB.species(species_id)
	return template.creature_name.get_slice(" (", 0).left(MAX_NAME_LENGTH).strip_edges() if template != null else ""


## "" se o nome serve; senão, a chave de tradução do motivo.
static func name_error(creature_name: String) -> String:
	var trimmed := creature_name.strip_edges()
	if trimmed.is_empty():
		return ERR_NAME_EMPTY
	if trimmed.length() > MAX_NAME_LENGTH:
		return ERR_NAME_LONG
	return ""


## "" se o ovo pode chocar com esse nome; senão, a chave do motivo (ovo fora
## dos 4 ou espécie ausente do conteúdo, ou o nome).
static func hatch_error(species_id: StringName, creature_name: String) -> String:
	if not EGG_SPECIES.has(species_id) or ContentDB.species(species_id) == null:
		return ERR_NO_EGG
	return name_error(creature_name)


## A criatura que nasce do ovo, já com o nome dado. null se hatch_error recusa.
static func hatch(species_id: StringName, creature_name: String) -> CreatureData:
	if hatch_error(species_id, creature_name) != "":
		return null
	var creature := CreatureFactory.from_species(species_id)
	if creature == null:
		return null
	creature.creature_name = creature_name.strip_edges()
	return creature
