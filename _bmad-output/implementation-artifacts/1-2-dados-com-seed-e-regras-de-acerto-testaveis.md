---
baseline_commit: 218409f02556d357769a5aa5f2e92aab31f42df8
---

# Story 1.2: Dados com seed e regras de acerto testáveis

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want acerto, esquiva, defesa, iniciativa e críticos seguindo o SoH,
so that eu possa confiar no dado.

## Acceptance Criteria

1. **Dados com seed.** Dado o `Dice` com um RNG próprio, quando o mesmo seed é usado duas vezes, então as sequências de rolagens são idênticas. Nenhum código de jogo fora do `Dice` chama `randi()`, `randf()`, `randi_range()` ou `randf_range()` globais.
2. **Seed por combate.** Cada combate começa chamando `Dice.begin_combat(seed)`. Sem seed explícito, o `Dice` sorteia um; o seed fica guardado em `Dice.last_combat_seed` e aparece numa linha `Log.info("combat", ...)` no início da luta, para reproduzir um caso.
3. **Acerto (FR3).** O `CombatRules` puro calcula: d20 + atributo + altura (±5) + bônus (Abençoar) contra a CE do alvo (padrão 10). Cada tentativa de esquiva consome 1 esquiva; sem esquivas, o golpe acerta. Um alvo defendendo faz teste oposto contra 1d20 + Resistência (com 1 e 20 naturais do defensor tratados como hoje).
4. **Críticos (FR4).** 20 natural: dano ×2 e o custo **não** é gasto. 1 natural: o alvo ganha um contra-ataque e o custo **é** gasto. As funções `is_critical(natural)` e `is_fumble(natural)` ficam no `CombatRules`.
5. **Iniciativa (FR2).** Iniciativa = 1d20 + Sentidos, em ordem decrescente; as esquivas (padrão 1) se renovam a cada rodada.
6. **Sem regressão.** O resultado de qualquer ação, com o mesmo seed, é o mesmo de antes da história (mesma ordem e mesmo número de chamadas ao dado). O combate de debug e um encontro jogam igual no modo solo.
7. **Testes.** Testes gdUnit4 com seed fixo cobrem cada caso dos ACs 1, 3, 4 e 5.

## Tasks / Subtasks

- [x] **T1. `Dice` com RNG próprio** (AC: 1, 2)
  - [x] Reescrever `common/dice.gd` (continua `class_name Dice`, `extends RefCounted`, só métodos estáticos) com uma `static var _rng := RandomNumberGenerator.new()`.
  - [x] API: `roll(sides) -> int` (mantém a assinatura atual: `1..sides`), `randf() -> float`, `range_i(min, max) -> int`, `chance(p: float) -> bool`, `pick(array)`, `seed(value: int)`, `begin_combat(seed: int = -1) -> int` e `static var last_combat_seed: int`.
  - [x] `roll(sides)` com `sides <= 0`: `push_error` e devolve 1 (hoje `randi() % 0` quebraria).
  - [x] `begin_combat(-1)`: gera um seed novo a partir do próprio `_rng` (ou `Time.get_ticks_usec()` se for a primeira vez), chama `seed()` e guarda em `last_combat_seed`.
- [x] **T2. Trocar todo `randi`/`randf` de jogo pelo `Dice`** (AC: 1)
  - [x] `scenes/combat/combat.gd`: `randi_range` (arena, linhas ~241-247 e ~909, ~923), `randi() % grid_size.*` (~914), `randf() < 0.5` (~918).
  - [x] `scenes/main/main.gd`: `randf() < litter_chance` (~323), `options[randi() % size]` (~517), `randi() % grid_size` (~525, ~553), `randi_range` (~547), `randf() < 0.5` (~558), `noise.seed = randi()` (~608).
  - [x] `scenes/wild_monster/wild_monster.gd`: `randf() * TAU` (~106).
  - [x] Conferir com uma busca no projeto (`randi\(|randf\(|randi_range|randf_range`) que só `common/dice.gd` usa as funções globais. Ignorar `addons/`.
  - [x] **Manter a mesma quantidade e ordem de rolagens** em cada função (regra do AC6): só trocar a fonte do número.
- [x] **T3. `CombatRules` puro** (AC: 3, 4, 5)
  - [x] Criar `systems/combat/combat_rules.gd` (`class_name CombatRules`, `extends RefCounted`, só `static func`, sem nós, sem log).
  - [x] `static func height_to_hit_modifier(attacker_height: int, target_height: int, adjacent: bool) -> int` → ±5 ou 0 (mesma regra de `_height_to_hit_modifier_for_positions`).
  - [x] `static func is_critical(natural: int) -> bool` e `static func is_fumble(natural: int) -> bool`.
  - [x] `static func initiative(natural: int, sentidos: int) -> int`.
  - [x] `static func resolve_hit(natural: int, attack_bonus: int, dodges_remaining: int, dodge_class: int, defending: bool, defense_natural: int, resistencia: int) -> Dictionary` devolvendo `{hit: bool, dodge_used: bool, reason: StringName}`, com `reason` em `&"no_dodges"`, `&"defense_fumble"`, `&"perfect_block"`, `&"opposed"` ou `&"dodge_class"`.
    - `attack_bonus` = atributo + altura + Abençoar (o chamador soma).
    - O `defense_natural` só é usado quando `defending` é verdadeiro. O **chamador** rola o dado de defesa **somente** quando o alvo tem esquiva e está defendendo, exatamente como hoje (para não mudar a sequência de rolagens).
- [x] **T4. `combat.gd` usa o `CombatRules`** (AC: 3, 4, 5, 6)
  - [x] `_resolve_attack_hit` (~2145): manter o atalho de Cegueira/Ilusório/Flutuar e os `_log`; trocar a lógica de esquiva, defesa e CE pela chamada ao `CombatRules.resolve_hit`, aplicando `dodges_remaining -= 1` quando `dodge_used`.
  - [x] `_height_to_hit_modifier_for_positions` (~951) delega para `CombatRules.height_to_hit_modifier`.
  - [x] `_roll_initiative` (~889) usa `CombatRules.initiative(Dice.roll(20), sentidos)`.
  - [x] Onde hoje se compara `natural == 1` / `natural == 20` (ataque básico ~2255, `_use_attack` ~2458, área ~2614, fuga ~3229, defesa), usar `CombatRules.is_fumble` / `is_critical`.
  - [x] `start_combat` chama `Dice.begin_combat()` **antes** de qualquer rolagem (antes da arena e da iniciativa) e registra o seed com `Log.info("combat", "Combate iniciado (seed %d)" % seed)`.
  - [x] **Não** mover dano, efeitos, IA nem ações: isso é das Stories 1.3 a 1.9.
- [x] **T5. Testes** (AC: 7)
  - [x] `tests/common/test_dice.gd`: mesmo seed → mesma sequência (50 rolagens); `roll` sempre em `1..sides`; `roll(0)` não quebra; `begin_combat(123)` guarda o seed; `begin_combat()` gera seeds diferentes em chamadas seguidas; `chance(0.0)` sempre falso e `chance(1.0)` sempre verdadeiro.
  - [x] `tests/systems/combat/test_combat_rules.gd`: cada `reason` do `resolve_hit` (sem esquiva acerta; 1 natural do defensor acerta; 20 natural do defensor bloqueia; teste oposto com empate acertando, `>=` como hoje; CE com empate acertando); altura ±5/0 e não-adjacente 0; `is_critical`/`is_fumble`; iniciativa.
  - [x] Rodar a suíte inteira e confirmar saída 0.
- [x] **T6. Regressão** (AC: 6)
  - [x] Teste de fumaça por script: combate de debug e encontro por esbarrão no solo, como na Story 1.1.
  - [x] Pedir ao usuário um teste manual curto (tecla C e um combate), como na Story 1.1.

### Review Findings

- [x] [Review][Decision] Repetir uma luta pelo seed do log — resolvido: gancho `forced_seed` no combate agora (opção a). `start_combat` sempre chama `Dice.begin_combat()` sem argumento; não há como passar o seed do log para repetir a luta sem editar código. Opções: (a) agora, um `forced_seed` no combate (padrão -1) usado pelo debug; (b) deixar para o console de debug (`seed <n>`) da arquitetura.
- [x] [Review][Patch] `candidates.shuffle()` em `_carve_arena_holes` usa o RNG global: os buracos da arena mudam com o mesmo seed e desalinham toda a luta [scenes/combat/combat.gd:268]
- [x] [Review][Patch] Teste de integração: gerar arena + terreno + iniciativa duas vezes com o mesmo seed e comparar (teria pegado o shuffle) [tests/systems/combat/]
- [x] [Review][Patch] Cliente sorteia e registra um seed próprio que não reproduz nada; não chamar `begin_combat` no cliente e dizer no log que quem rola é o host [scenes/combat/combat.gd:348]
- [x] [Review][Patch] Seed automático derivado do RNG do combate (encadeado na luta anterior e previsível depois de um seed fixo); sortear do `Dice.world` [common/dice.gd:73]
- [x] [Review][Patch] Comentários de `is_fumble`/`is_critical` afirmam contra-ataque/custo para todos os chamadores (área com 1 só falha; básico não tem custo) [systems/combat/combat_rules.gd:18]
- [x] [Review][Patch] Testes que rolam dado sem `set_seed` e estado estático do Dice vazando entre testes [tests/common/test_dice.gd]
- [x] [Review][Patch] project-context e arquitetura ainda citam `Dice.seed(n)`; trocar por `Dice.set_seed(n)`/`begin_combat` e citar `Dice.world` e `shuffle` na regra [_bmad-output/project-context.md, game-architecture.md]
- [x] [Review][Defer] Renovação de esquivas por rodada (AC5) sem teste automatizado; vive no `combat.gd` [scenes/combat/combat.gd:440,1388] — deferred, vai com o estado/controlador (Story 1.4)
- [x] [Review][Defer] Consequências do 1/20 (dano ×2, custo, contra-ataque) sem teste; seguem inline nas ações [scenes/combat/combat.gd] — deferred, dano é da Story 1.3
- [x] [Review][Defer] Empate de iniciativa sem regra estável (`sort_custom` não é estável), igual a antes [systems/combat/combat_rules.gd] — deferred, pre-existing
- [x] [Review][Defer] Pool vazio / grade de tamanho 0 agora falham em silêncio (`range_i(0, -1)`) em vez de erro de módulo por zero [scenes/main/main.gd:517, scenes/combat/combat.gd:917] — deferred, validação de config (Story 1.11)
- [x] [Review][Defer] `Dice.world` é um RNG público cru (pode ser reatribuído ou usado em combate por engano) [common/dice.gd:24] — deferred, avaliar wrapper quando o overworld virar sistema

## Dev Notes

### O que esta história é (e o que não é)

- É a primeira extração do `combat.gd` para o `CombatRules`, só da parte de **acerto, esquiva, defesa, críticos e iniciativa**, mais o `Dice` com seed.
- **As regras atuais já batem com o GDD** (FR2, FR3, FR4): a história **não muda nenhuma regra**. O valor está em deixá-las testáveis e reproduzíveis.
- **Não** mexer em dano (Story 1.3), comandos e controlador (1.4/1.5), arena e terreno como módulo (1.7), efeitos (1.8), IA (1.9), fim de luta (1.10) nem encontros pelo `ContentDB` (1.11).

### Estado atual (lido no código)

- `common/dice.gd`: `static func roll(sides) -> int: return randi() % sides + 1`. Usado 25 vezes em `combat.gd` e 2 em `main.gd`.
- **Acerto** — `combat.gd:_resolve_attack_hit` (~2145):
  1. Alvo com Cegueira, Ilusório ou Flutuar → acerta direto, com log.
  2. `atk_roll = natural + atributo + altura + Abençoar`.
  3. `dodges_remaining <= 0` → acerta (log "ja esgotou as esquivas").
  4. Consome 1 esquiva.
  5. Defendendo: rola 1d20 de defesa. 1 → acerta; 20 → bloqueia; senão `atk_roll >= def_natural + Resistência`.
  6. Sem defender: `atk_roll >= dodge_class`.
- **Críticos do atacante** são tratados **antes** de `_resolve_attack_hit`, em cada ação:
  - Ataque básico (~2255): 1 → `_guaranteed_counter_attack`; 20 → dano ×2 garantido.
  - `_use_attack` (~2458): 1 → gasta custo e contra-ataque; 20 → crítico **sem** gastar custo (o `_spend_resource` só é chamado depois do bloco do 20).
  - Área (~2614): 1 gasta e falha em todos; 20 acerta todos em dobro sem gastar.
  - Fuga (~3229): 1 → ataque garantido do inimigo; 20 → foge; senão `> flee_threshold`.
- **Altura** (~951): adjacente e alvo mais alto → −5; alvo mais baixo → +5; não-adjacente → 0. O dano ×2 por altura (`_apply_height_bonus`) é regra de dano e fica para a Story 1.3.
- **Iniciativa** (~889): `Dice.roll(20) + Sentidos`, `sort_custom` decrescente, com log da ordem.
- **Esquivas** se renovam no início da rodada (~1392) e no início do combate (~436) com `effective_max_dodges()`.

### Regra de ouro: mesma sequência de rolagens

Para o AC6, cada função precisa chamar o dado **o mesmo número de vezes e na mesma ordem** que hoje. Exemplo crítico: em `_resolve_attack_hit`, o d20 de defesa só é rolado quando o alvo **tem esquiva e está defendendo**. Se o dev rolar sempre e passar ao `CombatRules`, a sequência muda e o mesmo seed dá outro combate.

### Rede

- No modo `client`, o cliente nunca rola dado: ele envia ações e o host executa (regra do project-context). O `Dice.begin_combat()` roda no `start_combat` do host e do solo; no cliente o seed não importa porque o cliente não rola.
- Não sincronizar o seed pela rede nesta história (o PvP determinístico não é o modelo escolhido; ver D1 na arquitetura).

### Overworld

- O `main.gd` e o `wild_monster.gd` passam a usar o mesmo `Dice`. Fora do combate o RNG continua com o último seed: isso é aceitável (o overworld não precisa ser reproduzível). Não chamar `Dice.seed()` no overworld.
- `noise.seed = randi()` vira `noise.seed = Dice.range_i(0, 2147483647)` (ou equivalente), mantendo uma chamada.

### Arquivos

- **UPDATE:** `common/dice.gd`, `scenes/combat/combat.gd`, `scenes/main/main.gd`, `scenes/wild_monster/wild_monster.gd`.
- **NEW:** `systems/combat/combat_rules.gd` (pasta `systems/` é nova, prevista na arquitetura), `tests/common/test_dice.gd`, `tests/systems/combat/test_combat_rules.gd`.

### Testing standards

- gdUnit4, `extends GdUnitTestSuite`, espelhando o caminho do código.
- `Dice.seed(n)` no começo de cada teste que rola dado.
- Comando (do project-context): `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests`. Apagar a pasta `reports/` depois.
- Depois de criar `class_name` novo, rodar `--headless --editor --quit` uma vez para atualizar o cache de classes antes dos testes (aprendizado da Story 1.1).

### Previous Story Intelligence (Story 1.1)

- Godot: `D:\Softwares\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`.
- **PowerShell 5.1 lê scripts `.ps1` sem BOM como ANSI** e quebra acentos e travessões: para editar arquivos com texto em português, usar Python (`uv run python -I`) ou as ferramentas de edição, não um `.ps1` com strings longas.
- Testes de fumaça por script ficam **fora do repo** (scratchpad) e rodam com `--headless --path . -s <script>`. Para testar o solo, o script precisa zerar `get_multiplayer().multiplayer_peer` antes de instanciar o `main.tscn`.
- O aviso `LitCanvasModulate: multiple instances found` ao abrir o combate é **anterior** ao projeto atual e não deve ser "corrigido" aqui.
- O `Log` é o primeiro autoload e grava em `user://logs/game/`.
- O `BalanceConfig.current()` já tem `flee_threshold`, usado na fuga.

### Git intelligence

- Últimos commits: `90c4d79` (ajustes da revisão 1.1), `655ee29` (Story 1.1), `b4043c3` (criação da 1.1). O `combat.gd` foi alterado só nas constantes de regra; os trechos de acerto e iniciativa estão como no protótipo.

### Project Context Rules

- GDScript tipado; `class_name` em inglês; comentários `##` em português com o porquê.
- [ALVO] Dados só via `Dice`; proibido `randi()`/`randf()` fora dele.
- Lógica nova de regra vai em função pura em `systems/`, testável, sem nó.
- Naturais: 1 = falha crítica (alvo ganha ataque garantido, custo gasto); 20 = crítico ×2 sem gastar o custo.
- Ao mudar combate, considerar os modos solo, host e cliente.
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.2]
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2), #Consistency Rules, #Testing Patterns]
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#Positioning and Tactics, #Action Economy]
- [Source: _bmad-output/implementation-artifacts/1-1-projeto-na-4-7-2-com-testes-e-ferramentas-base.md#Dev Agent Record]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Fumaça com seed fixo (`Dice.set_seed(777)` antes de `_start_debug_combat`, defendendo sempre): na primeira versão o mesmo seed deu lutas diferentes (20 e 22 turnos). Causa: os monstros do overworld continuam vagando durante o combate e puxavam números do mesmo RNG em tempos que dependem do frame. Corrigido com o RNG separado `Dice.world`; depois da correção, duas execuções deram o mesmo hash do log (`a399b38c…`, 20 turnos).
- Uma escrita em `scenes/main/main.gd` falhou com `OSError 22` (arquivo momentaneamente bloqueado, provavelmente pelo editor aberto). O arquivo ficou intacto e a segunda tentativa passou.

### Completion Notes List

- **Dice** (`common/dice.gd`): RNG de combate próprio, reiniciado com seed em `begin_combat(seed = -1)`; o seed fica em `Dice.last_combat_seed` e o `start_combat` registra `Log.info("combat", "Combate iniciado (seed N, modo M)")` antes de qualquer rolagem. API: `roll`, `roll_float`, `range_i`, `range_f`, `chance`, `pick`, `set_seed`, `begin_combat`. `roll(sides <= 0)` faz `push_error` e devolve 1.
- **Desvio de nome:** `seed()` virou `set_seed()` e `randf()` virou `roll_float()`, para não sombrear as funções globais `seed()`/`randf()` do GDScript.
- **Desvio de projeto (achado na fumaça):** as Dev Notes diziam que o overworld usaria o mesmo RNG. Isso quebrava o AC1/AC2 na prática, então o overworld (`main.gd`, `wild_monster.gd`) usa `Dice.world`, um `RandomNumberGenerator` separado, ainda dentro do `Dice`. Nenhum código fora de `common/dice.gd` chama `randi`/`randf`/`randi_range`/`randf_range` globais (busca feita, `addons/` ignorado). Também troquei o `randf_range` do `wild_monster.gd` (linha 108), que não estava na lista da história.
- **CombatRules** (`systems/combat/combat_rules.gd`): `is_critical`, `is_fumble`, `height_to_hit_modifier`, `initiative`, `sort_by_initiative` e `resolve_hit` → `{hit, dodge_used, reason}`. Puro, sem nó, sem log, sem dado.
- **combat.gd:** `_resolve_attack_hit` delega ao `CombatRules.resolve_hit` mantendo o atalho de Cegueira/Ilusório/Flutuar, os mesmos logs e o d20 de defesa rolado só quando o alvo tem esquiva e defende (mesma sequência de antes). `_height_to_hit_modifier_for_positions` e `_roll_initiative` delegam. As comparações `== 1`/`== 20` do ataque básico, `_use_attack`, ataque em área e fuga usam `is_fumble`/`is_critical`. Nenhuma regra mudou; dano, efeitos e IA ficaram intocados.
- **Testes:** 11 em `tests/common/test_dice.gd` (inclui um que prova que `Dice.world` não mexe na sequência do combate) e 19 em `tests/systems/combat/test_combat_rules.gd`. Suíte inteira: 44 casos, 0 falhas, saída 0.
- **Fumaça (headless, solo):** combate de debug com seed fixo duas vezes, mesmo hash; encontro por esbarrão jogou até o fim, com a linha do seed no log.
- **Pendente do usuário:** teste manual curto (tecla C e um combate), como na Story 1.1.

### File List

- `common/dice.gd` (modificado)
- `systems/combat/combat_rules.gd` (novo)
- `scenes/combat/combat.gd` (modificado)
- `scenes/main/main.gd` (modificado)
- `scenes/wild_monster/wild_monster.gd` (modificado)
- `tests/common/test_dice.gd` (novo)
- `tests/systems/combat/test_combat_rules.gd` (novo)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (modificado)
- `tests/scenes/combat/test_combat_seed.gd` (novo, revisão)
- `_bmad-output/implementation-artifacts/deferred-work.md` (modificado, revisão)
- `_bmad-output/project-context.md` (modificado, revisão)
- `_bmad-output/planning-artifacts/game-architecture.md` (modificado, revisão)

## Change Log

- 2026-11-29: Implementação da Story 1.2. Dice com seed por combate e RNG separado para o overworld; CombatRules puro para acerto, esquiva, defesa, críticos e iniciativa, usado pelo combat.gd sem mudar regras; 30 testes novos.
- 2026-11-29: Ajustes da revisão de código. Arena embaralhada pelo `Dice.shuffle` (o `Array.shuffle` usava o RNG global); `forced_seed` no combate para repetir uma luta; cliente não sorteia seed; seed automático vem do `Dice.world`; comentários de 1/20 corrigidos; testes com seed fixo e teste de integração da arena com o mesmo seed (falha com o `shuffle` antigo); docs com `Dice.set_seed`. 49 testes passam. 5 itens adiados em deferred-work.
