class_name Stable
## Time de 3 e estábulo (Story 3.4, FR30): o time é o `tamed_creatures` (até
## `InventoryData.MAX_TAMED_CREATURES`), e as outras ficam no
## `stable_creatures`. Regra pura, sem UI: as funções devolvem "" ou a chave
## do motivo, no padrão do Hatchery.

const ERR_NOT_IN_TEAM := "STABLE.ERR_NOT_IN_TEAM"
const ERR_NOT_IN_STABLE := "STABLE.ERR_NOT_IN_STABLE"
const ERR_LAST_IN_TEAM := "STABLE.ERR_LAST_IN_TEAM"
const ERR_TEAM_FULL := "STABLE.ERR_TEAM_FULL"

## As energias curadas junto com Vida e Vigor (os campos do EnergyPool).
const ENERGY_POOLS: Array[String] = ["mana", "ki", "usos", "runas", "bruxarias", "feiticarias"]


## Guarda a criatura do time no fim do estábulo. O time nunca fica vazio:
## sem ninguém, não há quem entre em campo.
static func store(inventory: InventoryData, creature: CreatureData) -> String:
	if creature == null or not inventory.tamed_creatures.has(creature):
		return ERR_NOT_IN_TEAM
	if inventory.tamed_creatures.size() <= 1:
		return ERR_LAST_IN_TEAM
	inventory.tamed_creatures.erase(creature)
	inventory.stable_creatures.append(creature)
	return ""


## Leva a criatura do estábulo para o fim do time, se houver lugar.
static func take(inventory: InventoryData, creature: CreatureData) -> String:
	if creature == null or not inventory.stable_creatures.has(creature):
		return ERR_NOT_IN_STABLE
	if inventory.tamed_creatures.size() >= InventoryData.MAX_TAMED_CREATURES:
		return ERR_TEAM_FULL
	inventory.stable_creatures.erase(creature)
	inventory.tamed_creatures.append(creature)
	return ""


## Troca uma do time por uma do estábulo, cada uma no lugar da outra: a ordem
## do time (quem entra em campo primeiro) não muda com a troca.
static func swap(inventory: InventoryData, team_creature: CreatureData, stable_creature: CreatureData) -> String:
	var team_index := inventory.tamed_creatures.find(team_creature) if team_creature != null else -1
	if team_index < 0:
		return ERR_NOT_IN_TEAM
	var stable_index := inventory.stable_creatures.find(stable_creature) if stable_creature != null else -1
	if stable_index < 0:
		return ERR_NOT_IN_STABLE
	inventory.tamed_creatures[team_index] = stable_creature
	inventory.stable_creatures[stable_index] = team_creature
	return ""


## Põe a criatura em 1º no time: o combate solo põe em campo a 1ª viva.
static func move_to_front(inventory: InventoryData, creature: CreatureData) -> String:
	if creature == null or not inventory.tamed_creatures.has(creature):
		return ERR_NOT_IN_TEAM
	inventory.tamed_creatures.erase(creature)
	inventory.tamed_creatures.insert(0, creature)
	return ""


## Criatura nova (nascimento): vai para o time se houver lugar; senão, para o
## estábulo. true se foi para o time.
static func receive(inventory: InventoryData, creature: CreatureData) -> bool:
	if inventory.add_creature(creature):
		return true
	inventory.stable_creatures.append(creature)
	return false


## Cura time e estábulo (curandeiro e desmaio): "todos os monstros domados",
## até o Dormitório da 4.x assumir a cura.
static func heal_all(inventory: InventoryData) -> void:
	for list in [inventory.tamed_creatures, inventory.stable_creatures]:
		for creature: CreatureData in list:
			_heal(creature)


static func _heal(creature: CreatureData) -> void:
	creature.vida.current_value = creature.vida.max_value
	creature.vigor.current_value = creature.vigor.max_value
	for pool_name in ENERGY_POOLS:
		var stat: Stat = creature.energia.get(pool_name)
		if stat != null:
			stat.current_value = stat.max_value
