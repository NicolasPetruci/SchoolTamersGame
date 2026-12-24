class_name ScrollLearning
extends RefCounted
## Aprender um ataque com o Pergaminho de Conhecimento (Story 7.4), sem UI e sem
## estado próprio. A criatura guarda o que aprendeu e o que esqueceu
## (CreatureData.learned_attacks e forgotten_attacks); o save leva só isso e o
## `restore` refaz a lista por cima dos ataques da espécie. O ataque não tem id:
## é achado pelo nome, que não muda com a ordem da lista e que o validador obriga
## a ser exclusivo nas alfas. As funções `*_error` devolvem "" ou a chave do
## motivo, no padrão do Stable.

const ScrollScript := preload("res://resources/knowledge_scroll/knowledge_scroll_data.gd")

const ERR_GONE := "SCROLL.ERR_GONE"
const ERR_KNOWN := "SCROLL.ERR_KNOWN"
const ERR_RESOURCE := "SCROLL.ERR_RESOURCE"
const ERR_NOTHING_NEW := "SCROLL.ERR_ALL_KNOWN"
const ERR_CANNOT_PAY := "SCROLL.ERR_CANNOT_PAY"
const ERR_FORGET := "SCROLL.ERR_FORGET"


## Os ataques que o Pergaminho ensina: os da espécie alfa dele (não alterar; cada
## criatura recebe a própria cópia). Vazio se o item não é um Pergaminho.
static func attacks_of(item: ItemData) -> Array[AttackData]:
	var scroll := item as ScrollScript
	if scroll == null or not ContentDB.has_species(scroll.alpha_species):
		return [] as Array[AttackData]
	return ContentDB.species(scroll.alpha_species).attacks


## O máximo que a criatura tem do recurso do custo (0 para o que não usa).
static func max_resource(creature: CreatureData, cost_type: AttackData.CostType) -> int:
	match cost_type:
		AttackData.CostType.VIGOR: return creature.vigor.max_value
		AttackData.CostType.MANA: return creature.energia.mana.max_value
		AttackData.CostType.KI: return creature.energia.ki.max_value
		AttackData.CostType.USOS: return creature.energia.usos.max_value
		AttackData.CostType.RUNAS: return creature.energia.runas.max_value
		AttackData.CostType.BRUXARIAS: return creature.energia.bruxarias.max_value
		AttackData.CostType.FEITICARIAS: return creature.energia.feiticarias.max_value
	return 0


static func knows(creature: CreatureData, attack_name: String) -> bool:
	return _index_of(creature.attacks, attack_name) >= 0


## Compatível = não conhece o ataque e o recurso máximo paga o custo.
static func attack_error(creature: CreatureData, attack: AttackData) -> String:
	if creature == null or attack == null:
		return ERR_GONE
	if knows(creature, attack.attack_name):
		return ERR_KNOWN
	if attack.cost_type != AttackData.CostType.NENHUM and max_resource(creature, attack.cost_type) < attack.cost_amount:
		return ERR_RESOURCE
	return ""


## "" se a criatura pode aprender ao menos um ataque do Pergaminho.
static func creature_error(item: ItemData, creature: CreatureData) -> String:
	var attacks := attacks_of(item)
	if creature == null or attacks.is_empty():
		return ERR_GONE
	var all_known := true
	for attack in attacks:
		var problem := attack_error(creature, attack)
		if problem == "":
			return ""
		all_known = all_known and problem == ERR_KNOWN
	return ERR_NOTHING_NEW if all_known else ERR_CANNOT_PAY


## Com a lista cheia, só entra um ataque no lugar de outro.
static func needs_forget(creature: CreatureData) -> bool:
	return creature != null and creature.attacks.size() >= CreatureData.MAX_ATTACKS


## Ensina o ataque `attack_index` do Pergaminho à criatura do time, no lugar do
## `forget_index` quando a lista está cheia (-1 senão). Atômico: o item só sai se
## o ataque entra, e a recusa não muda nada.
static func learn(data: PlayerData, item: ItemData, creature: CreatureData, attack_index: int,
		forget_index: int = -1) -> String:
	if data == null or data.inventory == null or not data.inventory.tamed_creatures.has(creature) \
			or data.inventory.count_of(item) < 1:
		return ERR_GONE
	var attacks := attacks_of(item)
	if attack_index < 0 or attack_index >= attacks.size():
		return ERR_GONE
	var problem := attack_error(creature, attacks[attack_index])
	if problem != "":
		return problem
	if needs_forget(creature):
		if forget_index < 0 or forget_index >= creature.attacks.size():
			return ERR_FORGET
	elif forget_index != -1:
		return ERR_FORGET
	if not data.inventory.remove_item(item, 1):
		return ERR_GONE
	_put(creature, (item as ScrollScript).alpha_species, attacks[attack_index], forget_index)
	GameEvents.inventory_changed.emit()
	return ""


## Refaz, sobre os ataques naturais da criatura recém-criada, o que o save
## guardou: `forgotten` são nomes; `learned`, {"species", "attack"}. O que saiu do
## conteúdo é ignorado com aviso, e a criatura nunca fica sem ataque.
static func restore(creature: CreatureData, learned: Array, forgotten: Array) -> void:
	var naturals := creature.attacks.duplicate()
	for value: Variant in forgotten:
		if not value is String:
			continue
		var index := _index_of(creature.attacks, value)
		if index >= 0:
			creature.forgotten_attacks.append(creature.attacks[index].attack_name)
			creature.attacks.remove_at(index)
	for entry: Variant in learned:
		if not entry is Dictionary:
			continue
		var species_id := StringName(str(entry.get("species", "")))
		var attack_name := str(entry.get("attack", ""))
		var attack: AttackData = null
		if ContentDB.has_species(species_id) and ContentDB.species(species_id).is_alpha:
			var source := ContentDB.species(species_id).attacks
			var index := _index_of(source, attack_name)
			if index >= 0:
				attack = source[index]
		if attack == null:
			Log.warn("save", "Ataque '%s' de '%s' não existe mais: '%s' fica sem ele" % [attack_name, species_id, creature.creature_name])
		elif not knows(creature, attack.attack_name) and not needs_forget(creature):
			_put(creature, species_id, attack, -1)
	if creature.attacks.is_empty() and not naturals.is_empty():
		Log.warn("save", "'%s' ficaria sem ataque: voltam os da espécie" % creature.creature_name)
		creature.attacks.assign(naturals)
		creature.forgotten_attacks.clear()


static func _put(creature: CreatureData, species_id: StringName, attack: AttackData, forget_index: int) -> void:
	if forget_index >= 0:
		var old := creature.attacks[forget_index].attack_name
		## Esquecer um aprendido é só tirá-lo da lista; o natural fica anotado.
		if not creature.learned_attacks.erase(old):
			creature.forgotten_attacks.append(old)
		creature.attacks.remove_at(forget_index)
	## No fim da lista: é onde o `restore` o põe de volta ao carregar.
	creature.attacks.append(attack.duplicate(true))
	creature.learned_attacks[attack.attack_name] = species_id


static func _index_of(attacks: Array, attack_name: String) -> int:
	for i in attacks.size():
		if (attacks[i] as AttackData).attack_name == attack_name:
			return i
	return -1
