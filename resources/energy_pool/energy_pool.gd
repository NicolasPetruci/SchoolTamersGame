class_name EnergyPool
extends Resource

## Subdivisoes de energia usadas para conjurar magia.
## Uma criatura costuma usar so uma ou duas destas; as demais ficam 0/0.
@export var mana: Stat = Stat.new()
@export var ki: Stat = Stat.new()
@export var usos: Stat = Stat.new()
@export var runas: Stat = Stat.new()
@export var bruxarias: Stat = Stat.new()
@export var feiticarias: Stat = Stat.new()
