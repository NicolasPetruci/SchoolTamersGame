class_name CombatAttributes
extends Resource

enum AttributeType {
	COMBATE,
	MAGIA,
	CONHECIMENTO,
	PERICIA,
	RESISTENCIA,
	CARISMA,
	FORTUNA,
	SENTIDOS,
}

## Atributos de combate. Vao de -10 a +5.
## Limites usados por add_value (o export_range abaixo precisa dos literais).
const MIN_VALUE := -10
const MAX_VALUE := 5
@export_range(-10, 5, 1) var combate: int = 0
@export_range(-10, 5, 1) var magia: int = 0
@export_range(-10, 5, 1) var conhecimento: int = 0
@export_range(-10, 5, 1) var pericia: int = 0
@export_range(-10, 5, 1) var resistencia: int = 0
@export_range(-10, 5, 1) var carisma: int = 0
@export_range(-10, 5, 1) var fortuna: int = 0
@export_range(-10, 5, 1) var sentidos: int = 0

func get_value(attr: AttributeType) -> int:
	match attr:
		AttributeType.COMBATE: return combate
		AttributeType.MAGIA: return magia
		AttributeType.CONHECIMENTO: return conhecimento
		AttributeType.PERICIA: return pericia
		AttributeType.RESISTENCIA: return resistencia
		AttributeType.CARISMA: return carisma
		AttributeType.FORTUNA: return fortuna
		AttributeType.SENTIDOS: return sentidos
		_: return 0

## Soma amount ao atributo, sempre respeitando o teto de -10 a +5.
func add_value(attr: AttributeType, amount: int) -> void:
	match attr:
		AttributeType.COMBATE: combate = clampi(combate + amount, MIN_VALUE, MAX_VALUE)
		AttributeType.MAGIA: magia = clampi(magia + amount, MIN_VALUE, MAX_VALUE)
		AttributeType.CONHECIMENTO: conhecimento = clampi(conhecimento + amount, MIN_VALUE, MAX_VALUE)
		AttributeType.PERICIA: pericia = clampi(pericia + amount, MIN_VALUE, MAX_VALUE)
		AttributeType.RESISTENCIA: resistencia = clampi(resistencia + amount, MIN_VALUE, MAX_VALUE)
		AttributeType.CARISMA: carisma = clampi(carisma + amount, MIN_VALUE, MAX_VALUE)
		AttributeType.FORTUNA: fortuna = clampi(fortuna + amount, MIN_VALUE, MAX_VALUE)
		AttributeType.SENTIDOS: sentidos = clampi(sentidos + amount, MIN_VALUE, MAX_VALUE)
