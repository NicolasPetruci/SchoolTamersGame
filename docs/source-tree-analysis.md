# School Tamers — Árvore de Código Anotada

**Data:** 2026-11-28

## Visão geral

Projeto Godot único na raiz do repositório. Código próprio: **42 scripts `.gd` (~6.550 linhas)**, dos quais `scenes/combat/combat.gd` sozinho tem 3.384. O addon `addons/lit/` (224 arquivos, terceiro) não é código do projeto.

Cada script `.gd` tem um `.gd.uid` ao lado (UIDs do Godot 4.4+) — devem ser versionados junto.

## Estrutura

```
SchoolTamersGame/
├── project.godot                 # Config do engine: cena inicial, autoloads, inputs, shader globals do Lit
├── icon.svg                      # Ícone do projeto
├── MIT License.txt
├── .editorconfig / .gitattributes / .gitignore   # UTF-8, EOL LF, ignora .godot/ e /android/
│
├── common/                       # Singletons (autoload) e utilitários compartilhados
│   ├── game_state.gd             # AUTOLOAD GameState — guarda o PlayerData ativo
│   ├── save_manager.gd           # AUTOLOAD SaveManager — 3 slots em user://saves
│   ├── network_manager.gd        # AUTOLOAD NetworkManager — host/join ENet em LAN
│   ├── iso_grid.gd               # IsoGrid — conversão grid↔pixel do overworld + clamp de limites
│   ├── lit_receiver.gd           # Material compartilhado do Lit para polígonos de cor sólida (sem class_name, via preload)
│   └── dice.gd                   # Dice.roll(lados) → 1..lados
│
├── resources/                    # Camada de DADOS: classes Resource + exemplos .tres
│   ├── creature/                 # CreatureData (+ 4 criaturas de exemplo: starter, slime, lobo, fera)
│   ├── combat_attributes/        # CombatAttributes — 8 atributos -10..+5
│   ├── stat/                     # Stat — par max/current
│   ├── energy_pool/              # EnergyPool — mana, ki, usos, runas, bruxarias, feiticarias
│   ├── growth/                   # GrowthData (ganho por nível) + EffectLevelScaling (faixas de nível)
│   ├── attack/                   # AttackData — técnica/magia, custo, dado, alcance, área, tipo, efeito bônus
│   ├── ability/                  # AbilityData — habilidade especial (efeito)
│   ├── effect/                   # EffectData — sistema antigo de 7 efeitos (ainda usado por itens/habilidades)
│   ├── effect_catalog/           # EffectCatalog — 64 efeitos "Son of History" (tabela estática)
│   ├── damage_type/              # DamageType — 25 tipos, 3 categorias, matriz arcana
│   ├── creature_type/            # CreatureType — 11 espécies + matriz 11×11 (hoje só classificação)
│   ├── defense/                  # DefenseData — 5 tipos de Defesa
│   ├── passive_trait/            # PassiveTraitData + 3 passivas (Portal/Garras/Rei do Fim)
│   ├── evolution/                # EvolutionLineData / EvolutionStageData + linha "Dragão do Fim"
│   ├── item/                     # ItemData (base) + item genérico de exemplo
│   ├── healing_item/             # HealingItemData + Poção de Cura
│   ├── key_item/                 # KeyItemData + Tocha + Chave Antiga
│   ├── item_stack/               # ItemStackData — item + quantidade
│   ├── inventory/                # InventoryData — 3 criaturas + 3 listas de itens
│   ├── player/                   # PlayerData — nome + inventário
│   └── save/                     # SaveGameData — PlayerData + posição + timestamp
│
├── scenes/                       # Camada de CENAS / lógica de jogo
│   ├── main_menu/                # ► ENTRY POINT: main_menu.tscn (run/main_scene) + options_menu
│   ├── main/                     # Overworld: main.gd (mapa, spawns, encontros, RPCs), healer_npc.gd, scenery_prop.gd
│   ├── player/                   # Avatar do jogador (CharacterBody2D + Camera2D), tocha, sync de posição
│   ├── wild_monster/             # Monstro selvagem que vagueia e dispara o combate ao esbarrar
│   ├── combat/                   # combat.gd (todo o combate), combat_unit.gd (estado por unidade), iso_cell_button.gd
│   ├── bag_ui/                   # Bolsa (overworld e modo combate)
│   ├── save_slots/               # Overlay de 3 slots (carregar/salvar)
│   └── multiplayer_menu/         # Tela de hospedar/entrar por IP
│
├── tiles/                        # 64 ícones PNG de itens (pack RPG) — usados na bolsa
├── tilemap/                      # RPG_Fantasy_Starter_Pack.png (spritesheet, não referenciado no código)
├── addons/lit/                   # Addon de iluminação 2D (terceiro, v1.1.2)
├── docs/                         # Esta documentação
├── _bmad/ / _bmad-output/        # Ferramental BMAD (workflows de IA) e artefatos gerados
└── .claude/                      # Skills/config do Claude Code
```

## Diretórios críticos

| Diretório | Papel | Arquivos-chave |
|---|---|---|
| `scenes/combat/` | Todo o combate tático (regras, UI, câmera, IA, rede) | `combat.gd` (3.384 linhas) |
| `scenes/main/` | Overworld, ciclo de encontros, orquestração solo/multiplayer | `main.gd` |
| `resources/` | Modelo de dados e tabelas de regras | `creature.gd`, `damage_type.gd`, `effect_catalog.gd` |
| `common/` | Estado global, save, rede, matemática iso | autoloads |

## Pontos de entrada

1. **`scenes/main_menu/main_menu.tscn`** — cena inicial (`run/main_scene`).
2. **Autoloads** (carregados antes de qualquer cena): `GameState`, `SaveManager`, `NetworkManager`, `LitManager`.
3. **`scenes/main/main.tscn`** — overworld, aberto por "Novo Jogo", "Continuar" (slot) ou ao conectar no multiplayer.
4. **`combat.tscn`** — nunca é cena principal; é instanciado por `main.gd` como filho (`CanvasLayer` layer 20) e chamado via `start_combat(player_team, enemy_team)`.

## Padrões de organização

- **Uma pasta por conceito**, com o script e seus `.tres` de exemplo juntos (`resources/creature/creature.gd` + `exemplo_*.tres`).
- **Nomes de classe** em inglês com sufixo `Data` (`CreatureData`, `AttackData`), enums e textos de jogo em português sem acento (`COMBATE`, `"Vitoria!"`).
- **Comentários `##`** densos em português explicando o *porquê* de cada decisão — são a principal fonte de documentação de design dentro do código.
- **Referências a classes do Lit e a `LitReceiver`** são feitas por `preload()` em vez de `class_name` global, de propósito (cache de `class_name` do Godot pode demorar a pegar scripts novos).
