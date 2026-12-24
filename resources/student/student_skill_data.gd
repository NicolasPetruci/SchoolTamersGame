class_name StudentSkillData
extends Resource
## Skill do aluno (Story 2.4; GDD M1): conteúdo em data/skills/<id>.tres,
## lido pelo ContentDB. O aluno leva 4 ativas para a luta (StudentData.
## active_skill_ids); as Ativas saem pelo Intervir, as de Reação disparam
## pelo gatilho na janela de reação (ReactionSystem, Story 2.5). O efeito é descrito em
## dados para o controlador resolver sem código por skill.

## Valores novos sempre no fim (enum salvo no .tres como int).
enum Kind { ATIVA, REACAO }
## De onde sai o custo: o Vigor do aluno ou a Energia da classe (Mana/Ki).
enum CostResource { NENHUM, VIGOR, ENERGIA }
## O que a skill faz quando resolvida.
## CURA_PERCENTUAL: cura heal_percent da Vida máxima da criatura aliada em campo.
## ATAQUE: d20 + attack_attribute do aluno contra a CE; dano 1d(damage_die) +
## atributo (damage_die 0 = dano do ataque básico, o atributo).
## NENHUM: sem efeito (só para conteúdo em construção; o validador acusa).
## DEFESA_OPOSTA (Story 2.5, reação): teste oposto 1d20 + attack_attribute do
## aluno contra o acerto total do inimigo; vencendo, o dano na aliada é anulado.
## PENALIDADE_ACERTO (Story 2.5, reação): rola 1d(penalty_die) e o próximo
## golpe da criatura inimiga leva −valor no acerto.
## AUXILIO (Story 5.4, FR23): 1d20 + attack_attribute do aluno contra a CD do
## alvo (BalanceConfig.charm_dc); no sucesso a selvagem passa a lutar ao lado
## do jogador (só em luta selvagem, com 2 ou mais inimigos em pé).
enum Effect { NENHUM, CURA_PERCENTUAL, ATAQUE, DEFESA_OPOSTA, PENALIDADE_ACERTO, AUXILIO }

@export var id: StringName = &""
@export var name_key: String = ""
@export var effect_key: String = ""
@export var kind: Kind = Kind.ATIVA
## Evento que dispara a reação (ex.: &"attack_missed"); vazio nas Ativas.
@export var trigger: StringName = &""
@export var cost_resource: CostResource = CostResource.NENHUM
@export var cost_amount: int = 0
@export var effect: Effect = Effect.NENHUM
## Fração da Vida máxima curada (0.10 = 10%).
@export var heal_percent: float = 0.0
## Atributo do aluno no acerto e no dano (CombatAttributes.AttributeType); na
## DEFESA_OPOSTA, o atributo do teste oposto (Resistência na Defesa Rápida).
@export var attack_attribute: int = 0
## Dado de dano (só dados reais: 2, 4, 6, 8, 10, 12, 20); 0 = sem dado.
@export var damage_die: int = 0
## Dado da penalidade de acerto (PENALIDADE_ACERTO; só dados reais); 0 = sem.
@export var penalty_die: int = 0
