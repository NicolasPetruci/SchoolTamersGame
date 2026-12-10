class_name SaveSerializer
extends RefCounted
## PlayerData ↔ Dictionary para o save em JSON (Story 4.1, AC 2/3/5).
## Só ids e números da instância: o conteúdo (espécie, item, skill) volta do
## ContentDB no load. Nada de res:// nem de Resource no texto.
## O dicionário de ida só tem String/int/Array/Dictionary, para o JSON voltar
## igual (números do JSON voltam float: o load converte com int()).
## Id que saiu do conteúdo: aviso no Log "save" e o item/criatura/skill fica
## de fora; o load nunca falha por isso. Valor de tipo errado (null, texto,
## objeto) cai no padrão, e as regras da bolsa e da chocadeira valem de novo
## (revisão da 4.1: save editado à mão ou de outra versão).

const ATTRIBUTE_KEYS: Array[String] = ["combate", "magia", "conhecimento", "pericia", "resistencia", "carisma", "fortuna", "sentidos"]
const ENERGY_KEYS: Array[String] = ["mana", "ki", "usos", "runas", "bruxarias", "feiticarias"]
const ITEM_LISTS: Array[String] = ["healing_items", "general_items", "key_items"]


# --- Jogador ---

static func player_to_dict(player: PlayerData) -> Dictionary:
	var d := {
		"player_name": player.player_name,
		"inventory": inventory_to_dict(player.inventory),
		"calendar": {
			"day": player.calendar.day if player.calendar != null else 1,
			"period": player.calendar.period if player.calendar != null else CalendarState.Period.MANHA,
			"last_exploration_day": player.calendar.last_exploration_day if player.calendar != null else 0,
			"fired_beats": _ids_to_strings(player.calendar.fired_beats) if player.calendar != null else [],
			"pending_beats": _ids_to_strings(player.calendar.pending_beats) if player.calendar != null else [],
			"beat_retry_days": _retry_days_to_dict(player.calendar.beat_retry_days) if player.calendar != null else {},
		},
		"hatchery": hatchery_to_dict(player.hatchery),
	}
	if player.student != null:
		d["student"] = student_to_dict(player.student)
	return d


## Monta o PlayerData com as regras de save antigo da Story 2.x/3.x
## (ensure_resources, estábulo vazio, ensure_state, XP no piso do nível).
static func player_from_dict(d: Dictionary) -> PlayerData:
	var player := PlayerData.new()
	player.player_name = _str(d.get("player_name"))
	player.inventory = inventory_from_dict(_dict(d.get("inventory")))
	if d.get("student") is Dictionary:
		player.student = student_from_dict(d["student"])
	var calendar := CalendarState.new()
	calendar.day = maxi(1, _int(_dict(d.get("calendar")).get("day"), 1))
	## Chave opcional com padrão (Story 4.2): save sem `period` ou com valor
	## fora do enum abre na manhã. Por isso não sobe a versão do save.
	var period := _int(_dict(d.get("calendar")).get("period"), CalendarState.Period.MANHA)
	calendar.period = period if period >= 0 and period < CalendarRules.PERIOD_COUNT else CalendarState.Period.MANHA
	## Chave opcional com padrão (Story 4.3): save sem `last_exploration_day`
	## ou negativo lê 0 (nunca explorou). Também não sobe a versão do save.
	calendar.last_exploration_day = maxi(0, _int(_dict(d.get("calendar")).get("last_exploration_day"), 0))
	## Chaves opcionais com padrão vazio (Story 4.4): save sem elas abre sem
	## beat visto nem pendente. Também não sobe a versão do save. Beat em
	## `fired_beats` e em `pending_beats` (save de outra versão ou editado) fica só
	## como visto: senão tocaria de novo.
	calendar.fired_beats = _beat_ids(_dict(d.get("calendar")).get("fired_beats"))
	calendar.pending_beats = _beat_ids(_dict(d.get("calendar")).get("pending_beats"))
	for fired in calendar.fired_beats:
		calendar.pending_beats.erase(fired)
	calendar.beat_retry_days = _retry_days_from(_dict(d.get("calendar")).get("beat_retry_days"))
	player.calendar = calendar
	player.hatchery = hatchery_from_dict(_dict(d.get("hatchery")))
	Hatchery.ensure_state(player)
	return player


# --- Criatura ---

static func creature_to_dict(c: CreatureData) -> Dictionary:
	var d := {
		"species_id": String(c.species_id),
		"creature_name": c.creature_name,
		"level": c.level,
		"current_xp": c.current_xp,
		"pending_attribute_points": c.pending_attribute_points,
		"attributes": _attributes_to_dict(c.attributes),
		"vida": _stat_to_dict(c.vida),
		"vigor": _stat_to_dict(c.vigor),
		"energia": {},
		"birth_adornment_id": String(c.birth_adornment_id),
	}
	for key in ENERGY_KEYS:
		d["energia"][key] = _stat_to_dict(c.energia.get(key))
	return d


## A espécie no nível salvo (crescimento e evolução da fábrica) e, por cima,
## os números da instância. Espécie desconhecida → null (com aviso).
static func creature_from_dict(d: Dictionary) -> CreatureData:
	var species_id := _id(d.get("species_id"))
	if not ContentDB.has_species(species_id):
		Log.warn("save", "Espécie '%s' não existe mais: '%s' fica de fora" % [species_id, _str(d.get("creature_name"))])
		return null
	## 0 = nível do modelo; acima do teto, o teto.
	var level := clampi(_int(d.get("level"), 0), 0, CreatureData.MAX_LEVEL)
	var c := CreatureFactory.from_species(species_id, level)
	c.creature_name = _str(d.get("creature_name"))
	c.current_xp = maxi(0, _int(d.get("current_xp"), c.current_xp))
	c.pending_attribute_points = maxi(0, _int(d.get("pending_attribute_points"), c.pending_attribute_points))
	if d.get("attributes") is Dictionary:
		_attributes_from_dict(c.attributes, d["attributes"])
	_stat_from_dict(c.vida, d.get("vida"))
	_stat_from_dict(c.vigor, d.get("vigor"))
	var energia := _dict(d.get("energia"))
	for key in ENERGY_KEYS:
		_stat_from_dict(c.energia.get(key), energia.get(key))
	c.birth_adornment_id = _id(d.get("birth_adornment_id"))
	_reapply_birth_skill(c)
	XpCurve.settle(c)
	return c


## O adorno de skill dá a habilidade especial no nascimento; ela não vai no
## save (é conteúdo), então volta daqui. O de atributo já está nos atributos.
static func _reapply_birth_skill(c: CreatureData) -> void:
	if c.birth_adornment_id == &"":
		return
	if not ContentDB.has_adornment(c.birth_adornment_id):
		Log.warn("save", "Adorno '%s' de '%s' não existe mais: fica sem o efeito" % [c.birth_adornment_id, c.creature_name])
		return
	var adornment := ContentDB.adornment(c.birth_adornment_id)
	if adornment.kind == AdornmentData.Kind.SKILL and adornment.ability != null:
		c.special_ability = adornment.ability.duplicate(true)


# --- Aluno ---

static func student_to_dict(s: StudentData) -> Dictionary:
	var d := {
		"student_name": s.student_name,
		"appearance_index": s.appearance_index,
		"race_id": String(s.race_id),
		"student_class_id": String(s.student_class_id),
		"ambition": int(s.ambition),
		"attributes": _attributes_to_dict(s.attributes),
		"known_skills": _ids_to_strings(s.known_skills),
		"active_skills": _ids_to_strings(s.active_skills),
		"level": s.level,
		"energy_resource_key": s.energy_resource_key,
		"pending_attribute_points": s.pending_attribute_points,
	}
	for key in ["vida", "vigor", "energia"]:
		var stat: Stat = s.get(key)
		if stat != null:
			d[key] = _stat_to_dict(stat)
	return d


## Raça/classe desconhecida fica com aviso (o aluno não some); skill
## desconhecida sai do repertório. Sem recursos: os da classe (2.3).
static func student_from_dict(d: Dictionary) -> StudentData:
	var s := StudentData.new()
	s.student_name = _str(d.get("student_name"))
	s.appearance_index = clampi(_int(d.get("appearance_index"), 0), 0, StudentData.APPEARANCE_COUNT - 1)
	s.race_id = _id(d.get("race_id"))
	if s.race_id != &"" and not ContentDB.race_ids().has(s.race_id):
		Log.warn("save", "Raça '%s' do aluno não existe mais" % s.race_id)
	s.student_class_id = _id(d.get("student_class_id"))
	if s.student_class_id != &"" and not ContentDB.student_class_ids().has(s.student_class_id):
		Log.warn("save", "Classe '%s' do aluno não existe mais" % s.student_class_id)
	var ambition := _int(d.get("ambition"), StudentData.Ambition.ESTUDANTE_COMUM)
	s.ambition = ambition if StudentData.Ambition.values().has(ambition) else StudentData.Ambition.ESTUDANTE_COMUM
	if d.get("attributes") is Dictionary:
		_attributes_from_dict(s.attributes, d["attributes"])
	s.known_skills = _known_skills(d.get("known_skills"))
	if s.known_skills.size() > StudentData.MAX_KNOWN_SKILLS:
		Log.warn("save", "Aluno com %d skills: ficam as %d primeiras" % [s.known_skills.size(), StudentData.MAX_KNOWN_SKILLS])
		s.known_skills = s.known_skills.slice(0, StudentData.MAX_KNOWN_SKILLS)
	var actives: Array[StringName] = []
	for id in _known_skills(d.get("active_skills"), false):
		if s.known_skills.has(id) and actives.size() < StudentData.ACTIVE_SKILL_SLOTS:
			actives.append(id)
	s.active_skills = actives
	s.level = maxi(1, _int(d.get("level"), 1))
	s.energy_resource_key = _str(d.get("energy_resource_key"))
	s.pending_attribute_points = maxi(0, _int(d.get("pending_attribute_points"), 0))
	for key in ["vida", "vigor", "energia"]:
		if d.get(key) is Dictionary:
			var stat := Stat.new()
			_stat_from_dict(stat, d[key])
			s.set(key, stat)
	StudentProgression.ensure_resources(s)
	return s


static func _known_skills(raw: Variant, warn := true) -> Array[StringName]:
	var ids: Array[StringName] = []
	if not raw is Array:
		return ids
	for value in raw:
		var id := _id(value)
		if not ContentDB.has_student_skill(id):
			if warn:
				Log.warn("save", "Skill '%s' não existe mais: sai do repertório" % id)
			continue
		if not ids.has(id):
			ids.append(id)
	return ids


# --- Bolsa ---

static func inventory_to_dict(inv: InventoryData) -> Dictionary:
	var d := {
		"tamed_creatures": inv.tamed_creatures.map(creature_to_dict),
		"stable_creatures": inv.stable_creatures.map(creature_to_dict),
	}
	for list_name in ITEM_LISTS:
		var stacks: Array = []
		for stack: ItemStackData in inv.get(list_name):
			if stack.item == null or stack.item.id == &"":
				Log.warn("save", "Item sem id na bolsa: não vai para o save")
				continue
			stacks.append({"id": String(stack.item.id), "quantity": stack.quantity})
		d[list_name] = stacks
	return d


## As listas voltam na ordem. Time acima do limite: as de sobra vão para o
## fim do estábulo. O item volta pelo ContentDB e entra pelo add_item, que
## escolhe a aba pelo tipo e junta pilhas repetidas; quantidade < 1 sai.
static func inventory_from_dict(d: Dictionary) -> InventoryData:
	var inv := InventoryData.new()
	var overflow: Array[CreatureData] = []
	for raw in _array(d.get("tamed_creatures")):
		var c := creature_from_dict(raw) if raw is Dictionary else null
		if c == null:
			continue
		if not inv.add_creature(c):
			overflow.append(c)
	for raw in _array(d.get("stable_creatures")):
		var c := creature_from_dict(raw) if raw is Dictionary else null
		if c != null:
			inv.stable_creatures.append(c)
	if not overflow.is_empty():
		Log.warn("save", "Time com mais de %d: %d criatura(s) foram para o estábulo" % [InventoryData.MAX_TAMED_CREATURES, overflow.size()])
		inv.stable_creatures.append_array(overflow)
	for list_name in ITEM_LISTS:
		for raw in _array(d.get(list_name)):
			if not raw is Dictionary:
				continue
			var id := _id(raw.get("id"))
			if not ContentDB.has_item(id):
				Log.warn("save", "Item '%s' não existe mais: sai da bolsa" % id)
				continue
			var quantity := _int(raw.get("quantity"), 1)
			if quantity < 1:
				Log.warn("save", "Pilha de '%s' com quantidade %d: sai da bolsa" % [id, quantity])
				continue
			inv.add_item(ContentDB.item(id), quantity)
	return inv


# --- Chocadeira ---

static func hatchery_to_dict(h: HatcheryState) -> Dictionary:
	if h == null:
		return {"eggs": [], "rented_incubators": []}
	var eggs: Array = []
	for egg in h.eggs:
		eggs.append({
			"species_id": String(egg.species_id),
			"days_left": egg.days_left,
			"incubator_type": egg.incubator_type,
			"adornment_id": String(egg.adornment_id),
		})
	return {"eggs": eggs, "rented_incubators": Array(h.rented_incubators)}


## Ovo de espécie que saiu do conteúdo fica, com aviso: o Hatchery já recusa
## chocar com motivo (ERR_NO_SPECIES), e o jogador vê o ovo em vez de ele
## sumir. Adorno sumido também fica (nasce sem o efeito, com aviso). Dias
## negativos viram 0; incubadora de tipo inválido, fora da incubadora.
static func hatchery_from_dict(d: Dictionary) -> HatcheryState:
	var h := HatcheryState.new()
	for raw in _array(d.get("eggs")):
		if not raw is Dictionary:
			continue
		var egg := EggState.new()
		egg.species_id = _id(raw.get("species_id"))
		if not ContentDB.has_species(egg.species_id):
			Log.warn("save", "Ovo de espécie '%s', que não existe mais: fica sem chocar" % egg.species_id)
		egg.days_left = maxi(0, _int(raw.get("days_left"), 0))
		egg.incubator_type = _int(raw.get("incubator_type"), EggState.NO_INCUBATOR)
		if egg.incubator_type != EggState.NO_INCUBATOR and not Hatchery.is_valid_type(egg.incubator_type):
			Log.warn("save", "Ovo em incubadora de tipo %d, que não existe: sai da incubadora" % egg.incubator_type)
			egg.incubator_type = EggState.NO_INCUBATOR
		egg.adornment_id = _id(raw.get("adornment_id"))
		if egg.adornment_id != &"" and not ContentDB.has_adornment(egg.adornment_id):
			Log.warn("save", "Adorno '%s' do ovo não existe mais: nasce sem o efeito" % egg.adornment_id)
		h.eggs.append(egg)
	for value in _array(d.get("rented_incubators")):
		var type := _int(value, -1)
		if Hatchery.is_valid_type(type) and not h.rented_incubators.has(type):
			h.rented_incubators.append(type)
	return h


# --- Partes ---

static func _attributes_to_dict(a: CombatAttributes) -> Dictionary:
	var d := {}
	for key in ATTRIBUTE_KEYS:
		d[key] = a.get(key)
	return d


static func _attributes_from_dict(a: CombatAttributes, d: Dictionary) -> void:
	for key in ATTRIBUTE_KEYS:
		if d.has(key):
			a.set(key, clampi(_int(d[key], a.get(key)), CombatAttributes.MIN_VALUE, CombatAttributes.MAX_VALUE))


static func _stat_to_dict(stat: Stat) -> Dictionary:
	return {"max": stat.max_value, "current": stat.current_value}


static func _stat_from_dict(stat: Stat, raw: Variant) -> void:
	if stat == null or not raw is Dictionary:
		return
	stat.max_value = maxi(0, _int(raw.get("max"), stat.max_value))
	stat.current_value = clampi(_int(raw.get("current"), stat.current_value), 0, stat.max_value)


static func _ids_to_strings(ids: Array[StringName]) -> Array:
	var out: Array = []
	for id in ids:
		out.append(String(id))
	return out


## Leitura de uma lista de beats: id vazio ou que não é texto sai (lixo do save). Sem
## duplicar, para a lista não crescer a cada load. Id desconhecido fica.
static func _beat_ids(raw: Variant) -> Array[StringName]:
	var ids: Array[StringName] = []
	for value in _array(raw):
		if not value is String or value == "":
			continue
		var id := StringName(value)
		if not ids.has(id):
			ids.append(id)
	return ids


## Escrita de beat_retry_days: id (StringName) vira texto, para o JSON aceitar a
## chave; o dia é inteiro.
static func _retry_days_to_dict(days: Dictionary) -> Dictionary:
	var out := {}
	for id in days:
		out[String(id)] = int(days[id])
	return out


## Leitura de beat_retry_days (id → dia): entrada cuja chave não é texto ou cujo
## valor não é número sai; o dia vem pelo _int (JSON devolve float). Dia menor que
## 1 não existe no calendário e também sai.
static func _retry_days_from(raw: Variant) -> Dictionary:
	var days := {}
	var source := _dict(raw)
	for key in source:
		var value: Variant = source[key]
		if not key is String or key == "":
			continue
		if not (value is int or (value is float and is_finite(value))):
			continue
		var day := _int(value, 0)
		if day < 1:
			continue
		days[StringName(key)] = day
	return days


static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _array(value: Variant) -> Array:
	return value if value is Array else []


## Número do JSON (volta float) ou o padrão: null, texto, lista ou objeto
## nunca chegam ao int(), que quebraria o load.
static func _int(value: Variant, default: int) -> int:
	if value is int:
		return value
	if value is float and is_finite(value):
		return int(value)
	return default


## Texto do JSON ou "" (str(null) daria "<null>").
static func _str(value: Variant) -> String:
	return value if value is String else ""


static func _id(value: Variant) -> StringName:
	return StringName(_str(value))
