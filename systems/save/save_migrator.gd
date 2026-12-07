class_name SaveMigrator
extends RefCounted
## Leva o dicionário do save até a versão atual (Story 4.1, AC 6; D5).
## Cada mudança de formato ganha um migrate_vN_to_vN+1 no fim da cadeia e o
## CURRENT_VERSION sobe junto. Sem `save_version` = v0. Versão do futuro
## (jogo mais velho que o save) é recusada: não dá para adivinhar o formato.

const CURRENT_VERSION := 1

const ERR_FUTURE_VERSION := "save.future_version"
const ERR_BAD_VERSION := "save.bad_version"


## A cadeia real, em ordem: o índice i leva da versão i para i + 1.
static func migrations() -> Array[Callable]:
	return [migrate_v0_to_v1]


## {ok, error, value}: value é o dicionário na versão do fim da cadeia.
## `chain` vazio usa a real (os testes passam uma de mentira).
static func migrate(d: Dictionary, chain: Array[Callable] = []) -> Dictionary:
	if chain.is_empty():
		chain = migrations()
	var target := chain.size()
	var raw: Variant = d.get("save_version", 0)
	if not (raw is int or raw is float) or int(raw) != raw or int(raw) < 0:
		Log.warn("save", "save_version inválida: %s" % str(raw))
		return {"ok": false, "error": ERR_BAD_VERSION, "value": null}
	var version := int(raw)
	if version > target:
		Log.warn("save", "Save da versão %d, o jogo só lê até a %d" % [version, target])
		return {"ok": false, "error": ERR_FUTURE_VERSION, "value": null}
	var data := d
	while version < target:
		data = chain[version].call(data)
		version += 1
		data["save_version"] = version
	data["save_version"] = version
	return {"ok": true, "error": "", "value": data}


## v0 → v1: o formato da v1 é o primeiro em JSON; a importação do .tres já
## gera a v1. Só a versão muda (quem põe é o migrate).
static func migrate_v0_to_v1(d: Dictionary) -> Dictionary:
	return d
