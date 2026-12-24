class_name TrialState
extends Resource
## O que as Provações deixam no save (Story 7.2): os pontos e quais já foram
## vencidas com maestria. Só dado; as regras são do TrialService (maestria) e do
## TrialPoints (gastos).

@export var points: int = 0
## Ids das Provações (TrialData) vencidas com maestria: não são mais oferecidas.
@export var mastered: Array[StringName] = []
