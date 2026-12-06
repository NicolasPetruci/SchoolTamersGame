# School Tamers — Modelos de Dados (Resources)

**Data:** 2026-11-28
**Local:** `resources/`

Não há banco de dados. Todo o estado persistente é uma árvore de `Resource` do Godot, salva como `.tres` por `ResourceSaver`. Conteúdo de jogo (criaturas, itens, passivas, linhas evolutivas) também é `.tres`, editável no Inspector.

## 1. Diagrama de composição

```
SaveGameData
├── player_data: PlayerData
│   ├── player_name: String
│   └── inventory: InventoryData
│       ├── tamed_creatures: Array[CreatureData]   (máx. 3)
│       ├── healing_items:  Array[ItemStackData] → HealingItemData (effect: EffectData)
│       ├── general_items:  Array[ItemStackData] → ItemData
│       └── key_items:      Array[ItemStackData] → KeyItemData
├── overworld_position: Vector2
└── saved_at_unix: int

CreatureData
├── attributes: CombatAttributes
├── growth: GrowthData
├── vida, vigor: Stat
├── energia: EnergyPool (mana, ki, usos, runas, bruxarias, feiticarias: Stat)
├── attacks: Array[AttackData]           (máx. 6)
├── special_ability: AbilityData
├── passive_trait: PassiveTraitData
├── evolution_line: EvolutionLineData → stages: Array[EvolutionStageData]
├── defenses: Array[DefenseData]
├── types: Array[CreatureType.Type]      (máx. 2)
└── arcane_affinities: Array[DamageType.Type]  (máx. 2)
```

## 2. Classes `Resource`

### CreatureData — `resources/creature/creature.gd`

| Campo | Tipo | Padrão | Nota |
|---|---|---|---|
| `creature_name`, `species` | String | "" | `species` muda ao evoluir |
| `level` | int 1–30 | 1 | `MAX_LEVEL = 30` |
| `portrait` | Texture2D | — | usado na bolsa; fallback `tiles/eyeball_01.png` |
| `attributes` | CombatAttributes | novo | |
| `growth` | GrowthData | novo | |
| `pending_attribute_points` | int | 0 | +1 nos níveis 5/10/15/20/25/30 |
| `current_xp` | int | 0 | acumulado; nível N exige N×100 total |
| `types` | Array[CreatureType.Type] | [] | só classificação |
| `arcane_affinities` | Array[DamageType.Type] | [] | usado na matriz arcana |
| `defenses` | Array[DefenseData] | [] | |
| `vida`, `vigor` | Stat | 0/0 | |
| `energia` | EnergyPool | novo | |
| `movement` | int | 3 | células por turno |
| `dodge_class` | int | 10 | CD para acertá-la |
| `max_dodges` | int | 1 | esquivas por rodada |
| `attacks` | Array[AttackData] | [] | `MAX_ATTACKS = 6` |
| `special_ability` | AbilityData | null | |
| `passive_trait` | PassiveTraitData | null | |
| `evolution_line` / `evolution_stage_index` | — / int | null / −1 | |

Métodos: `add_xp(amount) → níveis ganhos`, `level_up()`, `apply_attribute_point(attr)`, `add_attack`, `add_type`, `is_alive`. Ao subir de nível aplica `GrowthData`, dá pontos de atributo e checa evolução; estágios alcançados ficam em `last_evolutions` (efêmero, para o log).

### CombatAttributes
8 inteiros com `@export_range(-10, 5)`: **combate, magia, conhecimento, perícia, resistência, carisma, fortuna, sentidos**. `get_value(attr)` / `add_value(attr, n)` (com clamp).

### Stat
`max_value`, `current_value`. `modify(n)` (clamp 0..max), `set_max(n, keep_ratio)`, `increase_max(n)` (sobe max e atual juntos — usado no level-up).

### EnergyPool
Seis `Stat`: mana, ki, usos, runas, bruxarias, feitiçarias. Cada criatura costuma usar uma ou duas.

### GrowthData
Ganho por nível de cada energia (um campo por energia, padrão 0). Vida e Vigor por nível são iguais para toda espécie e ficam no `BalanceConfig` (`creature_vida_per_level` = 2, `creature_vigor_per_level` = 1; Story 3.5).

### AttackData — `resources/attack/attack.gd` (`@tool`)

| Campo | Tipo | Nota |
|---|---|---|
| `kind` | MAGIA / TECNICA | define o submenu |
| `attribute_used` | AttributeType | acerto e dano |
| `cost_type` / `cost_amount` | NENHUM, VIGOR, MANA, KI, USOS, RUNAS, BRUXARIAS, FEITICARIAS | |
| `damage_dice` | int | 1dX |
| `range_squares` | int | Chebyshev |
| `is_area_effect` | bool | acerta todos os inimigos no raio |
| `has_damage_type` / `damage_type` | DamageType.Type | |
| `has_bonus_effect` / `bonus_effect` / `bonus_effect_magnitude` / `bonus_effect_use_level_scaling` | EffectCatalog.Kind | |
| `damage_category_reference`, `bonus_effect_description` | String (só leitura) | texto de ajuda no Inspector |

### AbilityData (`@tool`)
`effect` (EffectData.EffectType), `magnitude`, `range_squares`, `use_level_scaling`, `has_catalog_reference` + `catalog_effect` (quando marcado, executa pelo EffectCatalog em vez do EffectData). Sem custo.

### EffectData
Sistema antigo: `effect_type` (CURA, BUFF/DEBUFF_ATAQUE, BUFF/DEBUFF_DEFESA, ATORDOAR, ENVENENAR), `uses_dice` + `magnitude` (padrão 1d20). Grupos: Guarda / Negativo / Controle.

### DefenseData
`kind`: ESPECIAL (anula até 6 efeitos — campo existe, **ainda não consultado pelo combate**), ESPECIFICA (anula 1–3 tipos de dano), ARCANA, FISICA, MAGICA (cada uma reduz pela metade).

### PassiveTraitData
`kind` (PORTAL_DO_FIM, GARRAS_DO_FIM, REI_DO_FIM), `escape_dc` (10), `energy_refund_percent` (0.25), `rage_increment_percent` (0.10), `rage_cap_percent` (0.50).

### EvolutionLineData / EvolutionStageData
Linha = lista ordenada de estágios. Estágio: `stage_label`, `min_level`, `species_name`, `types` (vazio = mantém), `attribute_bonuses` (+1 em cada), `passive_trait`. `stage_index_for_level` = maior `min_level ≤ nível`.

### Itens
- `ItemData`: `item_name`, `description`, `icon`, `max_stack` (99; não é aplicado em `add_item`).
- `HealingItemData extends ItemData`: `effect: EffectData`.
- `KeyItemData extends ItemData`: `story_flag` (ainda sem uso).
- `ItemStackData`: `item`, `quantity`.

### InventoryData
`MAX_TAMED_CREATURES = 3`. `add_item` roteia por tipo (cura / chave / geral) e empilha pela **referência** do item.

### PlayerData
`player_name` + `inventory`. Atributos próprios do personagem ainda não definidos.

### SaveGameData
`player_data`, `overworld_position`, `saved_at_unix`.

## 3. Tabelas estáticas (`RefCounted`)

| Classe | Conteúdo |
|---|---|
| `DamageType` | 25 tipos → categoria (Físico/Mágico/Arcano), nomes, `ARCANE_MATRIX[defensor][atacante]` montada de `_RAW_RELATIONS` com prioridade Anula > Resiste > Fraqueza > Igualdade |
| `EffectCatalog` | 64 entradas `{name, group, nature, duration, cd, test}`; `describe(kind)` gera o texto de ajuda |
| `CreatureType` | 11 espécies (Bestas, Humanoides, Mortos-Vivos, Demônios, Celestiais, Dracônicos, Fadas, Elementais, Golens, Espirituais, Sintéticos) + matriz 11×11 Vantagem/Resistência/Imune (não usada no dano) |
| `EffectLevelScaling` | 6 faixas de nível → multiplicador, turnos, CD de referência |

## 4. Conteúdo de exemplo (`.tres`)

| Arquivo | Conteúdo |
|---|---|
| `data/species/dragao_do_fim_filhote.tres` | **Fagulha**, Dragão do Fim (Filhote), Nv 1, Dracônicos+Celestiais, 20 vida, 30 mana, CE 11, 2 esquivas, ataques *Garra Dracônica* (Cortante, Roubo de Vida) e *Fogo Dracônico* (área raio 5, Ígneo, Queimadura), passiva Portal do Fim, linha evolutiva Dragão do Fim |
| `data/species/slime.tres` | **Slime Verde**, Nv 3, Elementais, afinidade Hídrico, 24 vida, 12 mana, *Bola de Lodo*, *Explosão Ácida*, habilidade Regeneração (cura 8) |
| `data/species/lobo_sombrio.tres` | **Lobo Sombrio**, Nv 5, Bestas+Espirituais, afinidade Lunar, 34 vida, 6 bruxarias, *Mordida Sombria* (Lunar), *Uivo Amaldiçoado* (alcance 3), habilidade Grito Intimidador (−2 Combate) |
| `data/species/fera_vermelha.tres` | **Fera Vermelha**, Nv 2, Bestas, 18 vida, sem ataques especiais (monstro inicial do mapa) |
| `evolution/exemplo_dragao_do_fim.tres` | Filhote (Nv 1, Portal do Fim) → Desenvolvido (Nv 9, +Combate/Magia/Fortuna, Garras do Fim) → Alpha (Nv 16, idem, Rei do Fim) |
| `passive_trait/*.tres` | Portal do Fim, Garras do Fim, Rei do Fim |
| `healing_item/exemplo_pocao_pequena.tres` | Poção de Cura — 1d20 de vida, pilha 10 |
| `key_item/tocha.tres` | Tocha — habilita a luz do jogador |
| `key_item/exemplo_chave_antiga.tres` | Chave Antiga — `story_flag = "chave_antiga_obtida"` |
| `item/exemplo_item_generico.tres` | Pedra Brilhante |
| `inventory/exemplo_bolsa.tres` | Bolsa de exemplo (não usada pelo fluxo normal) |

**Inventário inicial (Novo Jogo):** Fagulha + 3 Poções de Cura + Tocha (`scenes/player/player.gd`).
**Pool selvagem:** Slime, Lobo Sombrio, Fera Vermelha (`scenes/main/main.gd`).

## 5. Atenção ao editar `.tres`

- Enums são salvos como **inteiros** (ex.: `damage_type = 18` = Lunar). Reordenar ou inserir valores no meio de um enum (`DamageType.Type`, `EffectCatalog.Kind`, `CreatureType.Type`, `AttributeType`, `CostType`) quebra silenciosamente todo `.tres` e save existente. Sempre acrescente no fim.
- Saves contêm cópias completas dos Resources (`duplicate(true)`); mudar um `.tres` de criatura não altera criaturas já salvas.
