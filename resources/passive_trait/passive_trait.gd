class_name PassiveTraitData
extends Resource

## Habilidades passivas ganhas ao evoluir. Diferente de AbilityData (que e uma
## acao escolhida no turno), estas disparam automaticamente durante o combate.
enum Kind {
	PORTAL_DO_FIM,
	GARRAS_DO_FIM,
	REI_DO_FIM,
}

@export var trait_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.PORTAL_DO_FIM

## PORTAL_DO_FIM: precisa tirar mais que este valor no 1d20 pra escapar da morte.
@export var escape_dc: int = 10

## GARRAS_DO_FIM: % (do maximo) de cada energia recuperada ao abater um alvo
## com ataque basico.
@export var energy_refund_percent: float = 0.25

## REI_DO_FIM: quanto o dano aumenta a cada vez que apanha de um tipo que virou
## imunidade, e o teto desse acumulo.
@export var rage_increment_percent: float = 0.10
@export var rage_cap_percent: float = 0.50
