class_name StudentData
extends Resource
## O aluno do jogador (Story 2.1, FR24). Criado na criação do aluno pela
## StudentFactory e guardado em PlayerData.student. Vida/Vigor/Energia e a
## rolagem 1d4 vêm na Story 2.2.

## Valor novo sempre no fim (enum salvo).
enum Ambition { MAIOR_DOMADOR, MILITAR, ESTUDANTE_COMUM }

## Presets provisórios de aparência até a arte do Epic 9 (decisão 2026-11-30).
const APPEARANCE_COUNT := 4
## Skills que o aluno leva para a luta (GDD M1: conhece até 10, leva 4).
const ACTIVE_SKILL_SLOTS := 4
## Repertório (Story 2.6, FR20): quantas skills o aluno conhece no máximo. A
## 11ª é recusada; escolher qual esquecer é das aulas (Epic 4).
const MAX_KNOWN_SKILLS := 10

## Motivos de recusa do set_active_skills (chaves de tradução).
## Repertório cheio (a 5ª marcada na tela).
const REASON_FULL := "REPERTOIRE.REASON_FULL"
const REASON_TOO_MANY := "REPERTOIRE.REASON_TOO_MANY"
const REASON_DUPLICATE := "REPERTOIRE.REASON_DUPLICATE"
const REASON_UNKNOWN_SKILL := "REPERTOIRE.REASON_UNKNOWN_SKILL"
const REASON_NONE := "REPERTOIRE.REASON_NONE"
const REASON_IN_COMBAT := "REPERTOIRE.REASON_IN_COMBAT"

@export var student_name: String = ""
## Preset de aparência (provisório até a arte do Epic 9).
@export var appearance_index: int = 0
@export var race_id: StringName = &""
## Classe fixa: só por set_student_class, uma vez.
@export var student_class_id: StringName = &""
@export var ambition: Ambition = Ambition.ESTUDANTE_COMUM
## Atributos com os bônus de raça aplicados (base 0).
@export var attributes: CombatAttributes = CombatAttributes.new()
## Peças vestidas (Story 5.6): espaço (StringName) -> id do item. Espaço sem
## peça não tem chave. Quem mexe é o EquipmentService.
@export var equipment: Dictionary = {}
## Skills conhecidas (ids); a da classe entra na criação. Até
## MAX_KNOWN_SKILLS; entra por learn_skill.
@export var known_skills: Array[StringName] = []
## Skills ativas escolhidas no repertório (Story 2.6): subconjunto das
## conhecidas, na ordem delas, até ACTIVE_SKILL_SLOTS. Vazio = save de antes
## da 2.6 (ver active_skill_ids); a escolha do jogador sempre tem 1 ou mais.
@export var active_skills: Array[StringName] = []
## Repertório travado: o combate liga ao começar e desliga ao sair (combat.gd).
## Só de execução, sem @export: um save nunca volta travado.
var active_skills_locked := false
## Quem travou (lock_repertoire): só ele destrava. Uma luta que termina no fim
## do quadro não destrava a luta seguinte (revisão da 2.6).
var _lock_owner: Object
@export var level: int = 1
## XP total acumulado do aluno (Story 4.5): vem das aulas; a curva está em StudentProgression.xp_for_level.
@export var current_xp: int = 0

## Recursos próprios do aluno (Story 2.2, FR16), separados das criaturas.
@export var vida: Stat = Stat.new()
@export var vigor: Stat = Stat.new()
## Energia da classe (Mana ou Ki); o tipo em energy_resource_key.
@export var energia: Stat = Stat.new()
@export var energy_resource_key: String = ""
## Pontos de atributo rolados na subida de nível e ainda não distribuídos.
@export var pending_attribute_points: int = 0


## Define a classe uma vez só (classe fixa). Recusa (false) se já houver
## classe ou se o id for vazio.
func set_student_class(class_id: StringName) -> bool:
	if student_class_id != &"" or class_id == &"":
		return false
	student_class_id = class_id
	return true


## Aprende `id`: entra nas conhecidas e, com vaga, nas ativas. Recusa (false,
## nada muda) id vazio, repetido ou a 11ª skill. Com o repertório travado (na
## luta) só entra nas conhecidas: as ativas da luta não mudam (AC 5).
func learn_skill(id: StringName) -> bool:
	if id == &"" or known_skills.has(id) or known_skills.size() >= MAX_KNOWN_SKILLS:
		return false
	## Fixa as ativas de agora antes de crescer as conhecidas: num save antigo
	## (padrão "4 primeiras") a skill nova não pode empurrar outra para fora.
	var actives := active_skill_ids()
	known_skills.append(id)
	if not active_skills_locked and actives.size() < ACTIVE_SKILL_SLOTS:
		actives.append(id)
	active_skills.assign(actives)
	return true


## Trava o repertório para `owner` (a cena de combate).
func lock_repertoire(owner: Object) -> void:
	_lock_owner = owner
	active_skills_locked = true


## Destrava só se `owner` for quem travou por último.
func unlock_repertoire(owner: Object) -> void:
	if _lock_owner != owner:
		return
	_lock_owner = null
	active_skills_locked = false


## Troca as ativas de uma vez (Story 2.6). "" = trocou; senão a chave do motivo
## (REASON_*) e nada muda. Guarda na ordem das conhecidas (menu estável).
func set_active_skills(ids: Array[StringName]) -> String:
	if active_skills_locked:
		return REASON_IN_COMBAT
	if ids.size() > ACTIVE_SKILL_SLOTS:
		return REASON_TOO_MANY
	for i in ids.size():
		if ids.find(ids[i]) != i:
			return REASON_DUPLICATE
		if not known_skills.has(ids[i]):
			return REASON_UNKNOWN_SKILL
	if ids.is_empty() and not known_skills.is_empty():
		return REASON_NONE
	var ordered: Array[StringName] = []
	for id in known_skills:
		if ids.has(id):
			ordered.append(id)
	active_skills = ordered
	return ""


## Skills ativas na luta: as escolhidas que ainda são conhecidas, na ordem.
## Save de antes da 2.6 (nenhuma escolhida), ou nenhuma escolhida ainda
## conhecida (save editado; esquecer skill no Epic 4): as 4 primeiras
## conhecidas, para nunca lutar sem skill tendo skills.
func active_skill_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id in active_skills:
		if known_skills.has(id) and not ids.has(id) and ids.size() < ACTIVE_SKILL_SLOTS:
			ids.append(id)
	if ids.is_empty():
		return known_skills.slice(0, ACTIVE_SKILL_SLOTS)
	return ids
