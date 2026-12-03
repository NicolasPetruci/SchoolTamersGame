---
baseline_commit: 652c84e2cb427a3c94be04280f49b6bae046ad47
---

# Story 1.11: Encontros selvagens pelo ContentDB

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want encontros com até 4 inimigos, ninhadas e grupos mistos,
so that as lutas variem.

## Acceptance Criteria

1. **`ContentDB` por id (D7).** Um autoload `ContentDB` (`common/content_db.gd`) carrega no boot as espécies de `res://data/species/` (busca recursiva) e as entrega por id (`StringName`, o nome do arquivo sem `.tres`, `snake_case` ASCII): `ContentDB.species(id) -> CreatureData` (modelo somente leitura), `ContentDB.has_species(id)`, `ContentDB.species_ids()` (ordenado, determinístico). Id desconhecido → `null` com `Log.error`, sem quebrar.
2. **`CreatureFactory` (cópia + nível).** `CreatureFactory.from_species(id, level := 0) -> CreatureData`: `duplicate(true)` do modelo do `ContentDB`; com `level` maior que o do modelo, sobe nível a nível pelo `level_up()` (crescimento de vida/vigor/energias, pontos de atributo, evolução); `level` 0 ou menor/igual ao do modelo mantém o do modelo. Guarda o id na cópia (`CreatureData.species_id`). O modelo nunca muda. **Nenhum `load()`/`preload()` de criatura** fica em `main.gd`.
3. **Encontro (FR15).** `EncounterBuilder` (`systems/exploration/encounter_builder.gd`, puro, recebe o RNG) monta o time inimigo a partir da espécie do monstro esbarrado: **no máximo 4** inimigos (`BalanceConfig.max_wild_enemies = 4`); ninhada com `BalanceConfig.litter_chance` (30%) de **1d6 cópias, limitada a 4**, com a vida de cada uma dividida pelo tamanho do grupo (regra de hoje); **grupo misto** com `BalanceConfig.mixed_group_chance` de juntar 1d2 (`BalanceConfig.mixed_group_extra_die = 2`; só dados reais: d2, d4, d6, d8, d10, d12, d20) criaturas de **outras** espécies do pool (`BalanceConfig.wild_species_pool`), também dentro do teto de 4. Valores do misto são provisórios (GDD: "a composição dos grupos mistos fica para o balanceamento").
4. **Sem listas paralelas.** `wild_creature_pool`, `WILD_CREATURE_PATHS`, `demo_creature_slime`/`demo_creature_lobo` e os `preload` de criatura saem do `main.gd`. O pool vira `BalanceConfig.wild_species_pool: Array[StringName]`; o spawn, o "prefere espécie nova", o combate de debug (tecla C) e o coop usam ids + `CreatureFactory`. O RPC de spawn manda o **id** (não o caminho do arquivo).
5. **Validador.** `ContentDB.validate() -> PackedStringArray` acusa: id fora de `snake_case` ASCII, id duplicado (mesmo nome em subpastas), arquivo que não é `CreatureData`, e id do `wild_species_pool` (e dos ids de debug) que não existe. Roda no editor por um `EditorScript` (`tools/validate_content.gd`, Arquivo → Executar) e num teste do gdUnit4 que falha se houver erro.
6. **Mesmo jogo onde não mudou.** A luta de debug (tecla C) usa as mesmas criaturas: o hash da fumaça (`6dbc93124bba5bb80fe9ffd2192308f3`) continua igual. As fumaças `smoke_attack` (normal e `bump`), `smoke_bump`, `smoke_rolls`, `smoke_popup_end` terminam.
7. **Testes.** gdUnit4: `ContentDB` (carrega as espécies, id → modelo, id desconhecido → null, `species_ids` ordenado); validador (pasta de fixtures com id inválido, duplicado e arquivo errado → erros; conteúdo real → sem erro); `CreatureFactory` (cópia profunda, modelo intacto, nível aplicado com crescimento, nível menor mantém o do modelo, `species_id`); `EncounterBuilder` com seed (sem ninhada → 1; ninhada → entre 1 e 4, vida dividida; 1d6 = 5 ou 6 → 4; misto → 1 ou 2 de outras espécies, nunca mais de 4; pool de 1 espécie → sem misto).

## Tasks / Subtasks

- [x] **T1. Conteúdo em `data/species/`** (AC: 1, 4)
  - [x] Mover (`git mv`) `resources/creature/exemplo_slime.tres` → `data/species/slime.tres`, `exemplo_lobo_sombrio.tres` → `lobo_sombrio.tres`, `exemplo_fera_vermelha.tres` → `fera_vermelha.tres`, `exemplo_starter.tres` → `dragao_do_fim_filhote.tres`. Atualizar quem aponta para os caminhos antigos: `scenes/player/player.gd:12` (`starter_creature`), `scenes/wild_monster/wild_monster.gd:9` (padrão do `creature`) e `resources/inventory/exemplo_bolsa.tres` (também aponta para um `exemplo_*` de criatura; conferir com grep em `.tscn`/`.tres`/`.gd`). Rodar `--headless --editor --quit` para reimportar.
  - [x] `CreatureData.species_id: StringName` (export; vazio nas criaturas antigas do save — não quebra o `.tres`).
- [x] **T2. `ContentDB` + validador** (AC: 1, 5)
  - [x] `common/content_db.gd` (sem `class_name`, autoload `ContentDB` no `project.godot`, depois do `Log`): `_ready` → `load_species("res://data/species/")`; `species`, `has_species`, `species_ids`; `validate(dir := SPECIES_DIR) -> PackedStringArray` (pode ser chamado com uma pasta de fixtures) e `validate_ids(ids)` para conferir listas de ids.
  - [x] Varredura com `DirAccess` (recursiva); aceitar `.tres` e `.tres.remap` (export), ignorar `.uid`/`.import`.
  - [x] `tools/validate_content.gd` (`@tool extends EditorScript`): roda `validate()` + `validate_ids(BalanceConfig.current().wild_species_pool)` e imprime os erros (ou "Conteúdo OK").
- [x] **T3. `CreatureFactory`** (AC: 2)
  - [x] `common/creature_factory.gd`, `class_name CreatureFactory extends RefCounted`, estático: `from_species(id, level := 0)`.
- [x] **T4. `EncounterBuilder` + `BalanceConfig`** (AC: 3)
  - [x] `BalanceConfig`: `max_wild_enemies := 4`, `mixed_group_chance := 0.2` e `mixed_group_extra_die := 2` (provisórios), `wild_species_pool: Array[StringName] = [&"slime", &"lobo_sombrio", &"fera_vermelha"]`, `debug_player_species := &"slime"`, `debug_enemy_species := &"lobo_sombrio"`, `coop_player_species: Array[StringName] = [&"slime", &"lobo_sombrio"]`; preencher em `data/balance/balance.tres`.
  - [x] `systems/exploration/encounter_builder.gd`, `class_name EncounterBuilder`, estático: `build(species_id, rng: RandomNumberGenerator, config := BalanceConfig.current()) -> Array[CreatureData]`. Ordem das rolagens: (1) `randf() < litter_chance` → (2) `randi_range(1, 6)` (as duas como hoje); `count = mini(roll, max_wild_enemies)`; vida dividida por `count` como hoje; (3) só se ainda couber alguém e o pool tiver outra espécie: `randf() < mixed_group_chance` → (4) `randi_range(1, mixed_group_extra_die)` extras (1d2), cada um com (5) `randi_range` sobre as outras espécies do pool (ordem de `wild_species_pool`, sem `pick_random`/`shuffle`), via `CreatureFactory`; total ≤ `max_wild_enemies`.
- [x] **T5. `main.gd` sem listas** (AC: 4, 6)
  - [x] Tirar `demo_creature_*`, `wild_creature_pool`, `WILD_CREATURE_PATHS`, `_build_wild_encounter`.
  - [x] `_spawn_wild_monster(species_id, position)`: `CreatureFactory.from_species(species_id)`; guardar `monster.species_id`; o RPC manda o id; `rpc_spawn_wild_monster(id, species_id, pos)` usa a fábrica.
  - [x] Spawn inicial (hoje `wild_creature_pool[2]`) e o periódico (`_pick_wild_creature_index_preferring_new_type` → `_pick_wild_species_preferring_new` por id, mesma regra e mesma rolagem `Dice.world.randi_range`).
  - [x] Debug (tecla C) e coop: `CreatureFactory.from_species(BalanceConfig...)` — mesmas criaturas de hoje.
  - [x] Encontro solo: `EncounterBuilder.build(monster.species_id, Dice.world)`.
- [x] **T6. Testes** (AC: 7)
  - [x] `tests/common/test_content_db.gd` (+ fixtures em `tests/fixtures/content/species/`: `bom.tres`, `Id Ruim.tres`, `sub/bom.tres` duplicado, `nao_criatura.tres` com outro tipo de `Resource`), `tests/common/test_creature_factory.gd`, `tests/systems/exploration/test_encounter_builder.gd` (RNG próprio com `seed` fixo e `config` montado no teste).
  - [x] Teste "conteúdo real válido": `ContentDB.validate()` + `validate_ids(pool)` sem erros.
  - [x] Suíte inteira verde.
- [x] **T7. Regressão** (AC: 6)
  - [x] Fumaças (hash `6dbc9312…` igual; os scripts `smoke/` que usam `wild_monsters[0]`/`_on_wild_monster_bumped` seguem funcionando). Atualizar o project-context ("[ATUAL] O pool selvagem vive em duas listas paralelas…" sai) — **só a linha do pool**, sem reescrever o resto.
  - [x] Pedir ao usuário: rodar `tools/validate_content.gd` no editor; no jogo, esbarrar em monstros algumas vezes e ver lutas com 1–4 inimigos (ninhada e misto).

### Review Findings

- [x] [Review][Decision] Teto da ninhada distorce a distribuição — **Decidido: rolar 1d4** (`BalanceConfig.litter_die = 4`). com 1d6 limitado a 4, os resultados 4, 5 e 6 viram 4: metade das ninhadas vem com 4 criaturas (a ¼ da vida). Opções: manter (GDD literal: "1d6 cópias, limitada a 4"), rolar 1d4, ou rolar de novo acima de 4.
- [x] [Review][Decision] Vida no grupo misto — **Decidido: manter** (a divisão é regra da ninhada; extras com vida cheia, documentado no `EncounterBuilder`). a vida é dividida só entre as cópias da ninhada; os extras de outra espécie entram com vida cheia (ninhada 2 + 2 extras = dois com ½ e dois inteiros). Opções: manter, ou dividir a vida de todos pelo tamanho do grupo inteiro.
- [x] [Review][Patch] Id de espécie inválido no `BalanceConfig` deixa criatura nula: o spawn cria monstro com `creature = null` (o esbarrão quebra) e debug/coop põem null no time; o `ContentDB` não valida no boot [scenes/main/main.gd, common/content_db.gd]
- [x] [Review][Patch] Encontro com monstro sem `species_id` (ex.: o padrão do `wild_monster.gd`, um `preload` do modelo) sai com 0 inimigos → vitória instantânea; o padrão do `wild_monster.gd` também expõe o modelo compartilhado [systems/exploration/encounter_builder.gd, scenes/wild_monster/wild_monster.gd:9, scenes/main/main.gd]
- [x] [Review][Patch] Spawn inicial com índice fixo `wild_species_pool[2]` (pool menor que 3 quebra o boot) e pool vazio quebra o sorteio [scenes/main/main.gd]
- [x] [Review][Patch] Dado da ninhada (6) fixo no código; o provisório do coop no cliente lê `debug_player_species` [systems/exploration/encounter_builder.gd, scenes/main/main.gd]
- [x] [Review][Patch] Id duplicado em subpastas: em jogo vence o último sem aviso [common/content_db.gd:load_species]
- [x] [Review][Patch] Testes fracos: nível da fábrica confere o modelo com valor derivado dele mesmo; determinismo só pelos ids; nada prova que o `randf` do misto não é consumido com o time cheio ou pool de uma espécie [tests/common/test_creature_factory.gd, tests/systems/exploration/test_encounter_builder.gd]
- [x] [Review][Patch] Dev Agent Record sem os `.uid` novos, `sprint-status.yaml` e o próprio arquivo; `docs/data-models.md` ainda cita `creature/exemplo_*.tres` [_bmad-output/implementation-artifacts/1-11-encontros-selvagens-pelo-contentdb.md, docs/data-models.md]
- [x] [Review][Defer] O modelo da espécie é a mesma instância que o `preload` do `player.gd` e a `exemplo_bolsa.tres` usam: "somente leitura" só por convenção (hoje o starter é duplicado e a bolsa de exemplo não é carregada) [common/content_db.gd:species] — deferred, pre-existing
- [x] [Review][Defer] `duplicate(true)` não copia sub-recurso que mora em outro `.tres` (externo); hoje os das espécies são embutidos [common/creature_factory.gd] — deferred, pre-existing

## Dev Notes

### Escopo

- Primeiro pedaço do D7: só **espécies** no `ContentDB` (itens, skills, NPCs vêm nos épicos deles). `SpeciesData` (ecossistema, período, chocagem) é do Epic 3/5: por enquanto o "modelo de espécie" é o próprio `CreatureData` em `data/species/`.
- **Fora:** tabela de encontro por região/período (Epic 5, `EncounterTable`), ninhos, "ser auxiliado"/rivalidade (usa os grupos mistos depois), save por id (Story 4/5 com o JSON), trocar os `preload` de item e o `starter_creature` exportado do `player.gd` por ids (o caminho só muda de pasta).

### Estado atual (lido no código)

- `scenes/main/main.gd`:
  - `demo_creature_slime`/`demo_creature_lobo` (~20): `preload` das criaturas do combate de debug (`_start_debug_combat` ~247: slime contra lobo) e do coop (`_on_wild_monster_bumped` ~370: slime + lobo contra o monstro).
  - `wild_creature_pool` + `WILD_CREATURE_PATHS` (~27–36): listas paralelas (mesmo índice); spawn inicial `wild_creature_pool[2]` (~106); `_on_wild_spawn_timer_timeout` (~494) sorteia o índice em `_pick_wild_creature_index_preferring_new_type` (~505: prefere espécie que não está no mapa, compara `creature.species`, `Dice.world.randi_range`).
  - `_spawn_wild_monster(creature_data, pos, creature_path)` (~287) + `rpc_spawn_wild_monster(id, creature_path, pos)` (~306, `load(creature_path).duplicate(true)` no cliente).
  - `_build_wild_encounter(base)` (~321): `Dice.world.randf() < litter_chance` → `randi_range(1, 6)` cópias, vida dividida por `count` — **sem o teto de 4** (FR15).
- `BalanceConfig` (`resources/balance/balance_config.gd`, `data/balance/balance.tres`): `litter_chance = 0.3`; `flee_threshold`, etc. Acesso por `BalanceConfig.current()`.
- `CreatureData.level_up()` aplica crescimento, pontos de atributo (níveis 5/10/…) e evolução. `species` é o nome exibido (muda na evolução) — **não** serve de id.
- Autoloads (`project.godot`): `Log`, `GameState`, `SaveManager`, `NetworkManager`, `LitManager`. `Dice` não é autoload (classe com `Dice.world`).
- Referências aos `.tres` de criatura: `main.gd` (sai), `player.gd:12`, `wild_monster.gd:9`; procurar também em `.tscn`/`.tres` (ex.: inventário inicial).

### Regra de ouro

- O combate de debug usa as mesmas duas criaturas (slime nível 3 contra lobo nível 5) → hash `6dbc9312…`. O encontro de esbarrão muda de propósito (teto 4 e misto); a fumaça de esbarrão não tem seed fixo.
- Rolagens de mundo só pelo `Dice.world` (ou o RNG passado); nada de `randi()`, `pick_random`, `shuffle`.

### Arquivos

- **NEW:** `common/content_db.gd`, `common/creature_factory.gd`, `systems/exploration/encounter_builder.gd`, `tools/validate_content.gd`, `data/species/*.tres` (movidos), `tests/common/test_content_db.gd`, `tests/common/test_creature_factory.gd`, `tests/systems/exploration/test_encounter_builder.gd`, `tests/fixtures/content/species/*`.
- **UPDATE:** `project.godot` (autoload), `resources/creature/creature.gd` (`species_id`), `resources/balance/balance_config.gd`, `data/balance/balance.tres`, `scenes/main/main.gd`, `scenes/player/player.gd`, `scenes/wild_monster/wild_monster.gd`, `_bmad-output/project-context.md` (linha do pool).

### Testing standards

- gdUnit4; o autoload `ContentDB` existe no runner (autoloads do projeto sobem). Para o validador, chamar `validate(fixture_dir)` numa pasta de fixtures (não mexer no conteúdo real).
- `EncounterBuilder` com `RandomNumberGenerator.new()` + `seed` fixo e um `BalanceConfig` montado no teste (chances 0/1 para forçar caminhos).
- `--headless --editor --quit` depois de `class_name` novo, autoload novo e arquivos movidos.

### Previous Story Intelligence (Stories 1.2–1.10)

- `Dice.world` é o RNG do overworld, separado do combate (1.2); `Dice.shuffle` existe; `Array.shuffle`/`pick_random` proibidos.
- Fumaças: `smoke_seed.gd` (tecla C → `_start_debug_combat`), `smoke_bump.gd`/`smoke_attack.gd -- bump` (usam `_main.wild_monsters[0]` e `_on_wild_monster_bumped`) — conferir depois da troca de assinatura.
- Scripts de edição em arquivo; `PYTHONIOENCODING=utf-8`; o editor do usuário pode estar aberto e travar arquivo (repetir).

### Git intelligence

- `e8cf90f` revisão 1.10, `7ab398d` Story 1.10, `615d5a0` criação da 1.10.

### Project Context Rules

- `data/` = instâncias de conteúdo `<id>.tres`, id `snake_case` ASCII; `resources/` = tipos (classes) (project-context/arquitetura).
- [ALVO] Nunca `load("res://...tres")` espalhado: `ContentDB.<tipo>(id)`; criatura de `.tres` usada como inimigo/spawn sempre duplicada (pela `CreatureFactory`).
- Números de balanceamento no `BalanceConfig`; nada de número mágico.
- Autoload sem `class_name` igual ao nome do autoload. GDScript tipado, `class_name` em inglês, comentários `##` em português. Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.11] (FR15)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md] (selvagens: até 4, ninhada, grupos mistos [ASSUMPTION])
- [Source: _bmad-output/planning-artifacts/game-architecture.md] (D7, Entity Patterns/`CreatureFactory`, Data Patterns, estrutura `data/`)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Um script de edição parou no meio (achou `demo_creature` também no `rpc_start_coop_combat` do cliente) depois de já gravar `creature.gd`, `balance_config.gd`, `balance.tres` e `project.godot`; a parte do `main.gd` rodou de novo sozinha, com o cliente coop incluído.
- `smoke_bump.gd` (fora do repositório) chamava `_main._build_wild_encounter`; passou a usar o `EncounterBuilder` carregado em tempo de execução (no modo `-s`, citar o `class_name` no topo falha porque o autoload `ContentDB` ainda não existe na compilação).

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: as 4 espécies foram para `data/species/` (`slime`, `lobo_sombrio`, `fera_vermelha`, `dragao_do_fim_filhote`) com `git mv`; `player.gd`, `wild_monster.gd` e `resources/inventory/exemplo_bolsa.tres` apontam para os caminhos novos. `CreatureData.species_id` (StringName).
- T2: autoload `ContentDB` (`common/content_db.gd`, sem `class_name`, logo depois do `Log`): `load_species`, `species`, `has_species`, `species_ids` (ordenado), `validate(dir)` (id fora de snake_case, duplicado em subpastas, arquivo que não é `CreatureData`) e `validate_ids`. `tools/validate_content.gd` (EditorScript) roda o mesmo com o `BalanceConfig`.
- T3: `CreatureFactory.from_species(id, level := 0)`: `duplicate(true)`, `species_id`, sobe pelo `level_up()`.
- T4: `BalanceConfig` ganhou `max_wild_enemies = 4`, `mixed_group_chance = 0.2`, `mixed_group_extra_die = 2` (1d2: o usuário pediu só dados reais, nada de 1d3), `wild_species_pool`, `debug_player_species`, `debug_enemy_species`, `coop_player_species`. `EncounterBuilder.build(id, rng, config)`: ninhada (randf, randi 1..6, mesma ordem de antes) limitada a 4 com vida dividida; misto (randf, 1d2 extras, um sorteio por extra entre as outras espécies do pool, em ordem).
- T5: `main.gd` sem `demo_creature_*`, `wild_creature_pool`, `WILD_CREATURE_PATHS` e `_build_wild_encounter`; spawn por id (RPC manda o id), `_pick_wild_species_preferring_new` (compara `species_id`, mesma rolagem), debug e coop (host e cliente) pela fábrica, encontro solo pelo `EncounterBuilder` com `Dice.world`.
- T6: `test_content_db.gd` (6), `test_creature_factory.gd` (4), `test_encounter_builder.gd` (5), fixtures em `tests/fixtures/content/species/`. 274 testes passam.
- T7: hash `6dbc93124bba5bb80fe9ffd2192308f3` (6 turnos, arena 20×10) duas vezes; `smoke_attack` (normal e `bump`), `smoke_bump` (200 encontros: tamanhos 1–4, 27 mistos), `smoke_rolls`, `smoke_popup_end` terminam. Linha do pool no project-context atualizada. Teste manual pedido ao usuário.

### File List

- common/content_db.gd (NEW)
- common/creature_factory.gd (NEW)
- systems/exploration/encounter_builder.gd (NEW)
- tools/validate_content.gd (NEW)
- data/species/slime.tres, data/species/lobo_sombrio.tres, data/species/fera_vermelha.tres, data/species/dragao_do_fim_filhote.tres (MOVED de resources/creature/exemplo_*.tres)
- tests/common/test_content_db.gd (NEW)
- tests/common/test_creature_factory.gd (NEW)
- tests/systems/exploration/test_encounter_builder.gd (NEW)
- tests/fixtures/content/species/bom.tres, Id Ruim.tres, nao_criatura.tres, sub/bom.tres (NEW)
- common/content_db.gd.uid, common/creature_factory.gd.uid, systems/exploration/encounter_builder.gd.uid, tools/validate_content.gd.uid, tests/common/test_content_db.gd.uid, tests/common/test_creature_factory.gd.uid, tests/systems/exploration/test_encounter_builder.gd.uid (NEW, gerados pelo editor)
- docs/data-models.md (UPDATE, revisão)
- _bmad-output/implementation-artifacts/sprint-status.yaml (UPDATE)
- _bmad-output/implementation-artifacts/1-11-encontros-selvagens-pelo-contentdb.md (UPDATE)
- project.godot (UPDATE)
- resources/creature/creature.gd (UPDATE)
- resources/balance/balance_config.gd (UPDATE)
- data/balance/balance.tres (UPDATE)
- resources/inventory/exemplo_bolsa.tres (UPDATE)
- scenes/main/main.gd (UPDATE)
- scenes/player/player.gd (UPDATE)
- scenes/wild_monster/wild_monster.gd (UPDATE)
- _bmad-output/project-context.md (UPDATE)

## Change Log

- 2026-11-30: Implementação da Story 1.11. `ContentDB` (espécies por id) e validador, `CreatureFactory`, `EncounterBuilder` (até 4, ninhada 1d6 limitada a 4, misto 1d2 de outras espécies); `main.gd` sem listas paralelas nem `preload` de criatura. 15 testes novos; 274 passam; hash da fumaça igual.
- 2026-11-30: Ajustes da revisão de código. Ninhada em 1d4 (`litter_die`; decisão do usuário) e extras do misto com vida cheia (mantido). Id inválido não quebra: spawn pula, debug não abre, coop ignora, encontro sem espécie usa o próprio monstro; `ContentDB` valida no boot e avisa id duplicado; `initial_wild_species` e `coop_client_enemy_placeholder` no `BalanceConfig`; `wild_monster.gd` sem o modelo como padrão; testes mais fortes (+5); `docs/data-models.md` com os caminhos novos. 279 testes passam; hash da fumaça igual. 2 itens adiados.
