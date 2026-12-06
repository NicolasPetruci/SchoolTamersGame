---
baseline_commit: 87962299aad0053c2b2b889d4da881663c90cc58
---

# Story 3.4: Time de 3 e estábulo

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want levar 3 criaturas e guardar as outras,
so that eu monte o meu time.

## Acceptance Criteria

1. **Estábulo no estado salvo (FR30).**
   - `InventoryData` ganha `@export var stable_creatures: Array[CreatureData] = []`, as criaturas guardadas, na ordem em que entraram.
   - `tamed_creatures` continua sendo o **time**, com no máximo `InventoryData.MAX_TAMED_CREATURES` (3).
   - O estábulo não tem limite nesta story ([ASSUMPTION]: o GDD não dá um número; um teto, se vier, entra no `BalanceConfig`).
   - Save antigo (sem o campo): carrega com o estábulo vazio. A regra entra na tabela de save antigo do `deferred-work.md`.
   - No load, as criaturas do estábulo também passam pelo `CreatureFactory.backfill_species_id` (o mesmo laço do time em `player.gd`).
2. **Regras do estábulo em `systems/eggs/stable.gd` (`class_name Stable`, static, sem UI).** As funções devolvem `""` ou a chave do motivo (padrão do `Hatchery`):
   - `store(inventory, creature)`: tira do time e põe no fim do estábulo. Recusa uma criatura fora do time (`STABLE.ERR_NOT_IN_TEAM`) e a última do time (`STABLE.ERR_LAST_IN_TEAM`): o time nunca fica vazio.
   - `take(inventory, creature)`: tira do estábulo e põe no fim do time. Recusa uma criatura fora do estábulo (`STABLE.ERR_NOT_IN_STABLE`) e o time cheio (`STABLE.ERR_TEAM_FULL`).
   - `swap(inventory, team_creature, stable_creature)`: troca as duas de lugar. A que chega ocupa a **mesma posição** no time, e a que sai fica na posição da outra no estábulo. Recusa se alguma não estiver onde deveria.
   - `move_to_front(inventory, creature)`: põe a criatura do time em 1º lugar (é ela que entra em campo primeiro, se estiver viva). Recusa criatura fora do time.
   - `receive(inventory, creature) -> bool`: criatura nova vai para o time se houver lugar; senão, para o estábulo. Devolve `true` se foi para o time.
   - Uma criatura caída pode ir e voltar do estábulo. Um time só com caídas e uma viva no estábulo se resolve com `swap`.
3. **Ovo pronto com o time cheio (fecha a decisão 4 da 3.2).**
   - `Hatchery.hatch` usa `Stable.receive` em vez de `inventory.add_creature`. Com o time cheio, a criatura nasce e vai para o estábulo.
   - `hatch_error` não recusa mais por time cheio. A chave `HATCHERY.ERR_TEAM_FULL` e o texto `INCUBATOR.EGG_READY_FULL` saem.
   - Na `incubator_ui`, o ovo pronto com o time cheio choca normalmente. Depois do nome, a mensagem diz "{name} nasceu e foi para o estábulo." (`INCUBATOR.HATCHED_TO_STABLE`) em vez de "{name} nasceu!".
   - O caminho "pronto + time cheio → passo da incubadora para tirar o ovo" (`select_egg`) sai. Tirar um ovo pronto da incubadora continua possível pelo botão de sempre.
4. **Tela do estábulo (`scenes/stable/stable_ui.gd` + `.tscn`, CanvasLayer 12, no molde da `incubator_ui`).**
   - **Passo LIST:**
     - título "Estábulo";
     - seção "Time (n/3)": as criaturas do time em ordem, com o número da posição, nome, espécie, nível e Vida (ex.: "1. Breu — Lobo Negro do Mar · Nv 1 · Vida 12/12"), e "caída" quando sem vida;
     - seção "Guardadas (n)": as do estábulo, no mesmo formato sem número. Com o estábulo vazio, uma linha desabilitada "Nenhuma criatura guardada.";
     - um rótulo de mensagem para os motivos de recusa e para a confirmação da última ação;
     - o botão "Fechar".
   - **Passo CREATURE** (ao escolher uma criatura):
     - do time: "Pôr na frente" (só se não for a 1ª), "Guardar no estábulo" (desabilitado se for a única do time, com o motivo na mensagem) e "Voltar";
     - do estábulo, com lugar no time: "Levar para o time" e "Voltar";
     - do estábulo, com o time cheio: uma linha "Trocar por {nome}" para cada criatura do time e "Voltar".
   - Toda ação chama a função do `Stable`, mostra a mensagem do resultado (sucesso ou motivo) e volta ao LIST, com o foco na linha da criatura que mudou de lugar.
   - `ui_cancel`: CREATURE → LIST (foco na criatura escolhida); LIST → fecha.
   - Segue o guia "Foco e entrada em tela/menu novo" do `project-context.md`, item por item:
     - foco anterior guardado e devolvido com as checagens;
     - foco no primeiro item habilitado;
     - anel de foco só entre os controles da tela;
     - `mouse_entered` → `grab_focus`, `FOCUS_ALL`;
     - redesenho no mesmo índice;
     - grupo `blocks_player_movement` enquanto aberta;
     - largura relida a cada abertura;
     - fecha quando a luta começa e quando um aviso abre.
   - Textos todos por `tr()` com chaves `STABLE.*` no `ui.csv` (pt-BR com acento); reimportar depois.
5. **Estação do estábulo no overworld (até o hub da 4.3).**
   - `scenes/main/stable_station.gd` estende o script da `IncubatorStation` (`extends "res://scenes/main/incubator_station.gd"`). Só o `_draw` muda (um cercado simples). Reaproveita `open_requested`, `can_open`, `interact` (E / controle) e o clique de perto.
   - `main.gd`:
     - cria a estação e a `stable_ui` só no solo, ao lado da incubadora, numa célula fixa (`_stable_cell()`);
     - a célula fica sem pedra/árvore e fora do spawn de selvagem, como a da incubadora;
     - as guardas de abrir valem para as duas telas: sem combate, sem bolsa, sem aviso, e sem a outra tela aberta;
     - a `toggle_bag` não abre a bolsa com o estábulo aberto (como já é com a incubadora);
     - `_close_bag_for_combat` e `_show_notice` fecham o estábulo.
6. **Combate: 1 em campo, 2 na reserva.**
   - O solo continua passando `tamed_creatures` (o time) ao `start_combat`. A 1ª criatura viva entra em campo e as outras do time vão para a `player_bench`. O estábulo nunca entra na luta.
   - Um teste prova isso pela cena de combate de verdade: com 3 no time e 1 no estábulo, há 1 unidade do jogador, 2 na reserva, e a do estábulo em nenhum dos dois.
   - Um teste prova que a ordem do time (`move_to_front`) decide quem entra.
   - O coop não muda (as criaturas fixas do `BalanceConfig`).
7. **Cura.**
   - O curandeiro e o desmaio (`_heal_team`) curam o time **e** o estábulo: "todos os monstros domados" ([ASSUMPTION]: até o Dormitório da 4.x).
   - A lógica sai do `main.gd` para uma função pura testável (`Stable.heal_all(inventory)`), e o `_heal_team` só a chama.
8. **Sem regressão.**
   - Multiplayer: nem estação nem tela.
   - A bolsa continua mostrando só o time (cabeçalho e troca em combate como hoje).
   - Os testes antigos que enchiam o time para testar o "time cheio" do `Hatchery`/`incubator_ui` mudam para o comportamento novo (vai para o estábulo).
   - As fumaças passam com o hash `6dbc93124bba5bb80fe9ffd2192308f3`. Se a célula nova do cenário mudar as rolagens do mundo e o hash mudar, parar e avisar antes de aceitar um hash novo.

## Tasks / Subtasks

- [x] **T1. Estado e regras** (AC: 1, 2, 7)
  - [x] Testes primeiro em `tests/systems/eggs/test_stable.gd`:
    - `store`, `take`, `swap` (posição mantida dos dois lados), `move_to_front` e `receive` (time com lugar / cheio);
    - cada recusa com a sua chave;
    - o time nunca fica vazio;
    - caída indo e voltando;
    - `heal_all` cura time e estábulo (vida, vigor e energias).
  - [x] `InventoryData.stable_creatures` e `systems/eggs/stable.gd`.
- [x] **T2. Chocagem com time cheio** (AC: 3)
  - [x] Atualizar os testes de time cheio em `test_hatchery.gd` e `test_incubator_ui.gd`: o ovo choca e a criatura vai para o estábulo, com a mensagem nova.
  - [x] `Hatchery.hatch` com `Stable.receive`, `hatch_error` sem `ERR_TEAM_FULL`. Na `incubator_ui`: tirar o `_team_full`, o `EGG_READY_FULL` e o caminho do `select_egg`; mensagem `HATCHED_TO_STABLE`.
  - [x] Tirar `HATCHERY.ERR_TEAM_FULL` e `INCUBATOR.EGG_READY_FULL` do `ui.csv`. Conferir com `grep` que nada mais as usa.
- [x] **T3. Tela do estábulo** (AC: 4)
  - [x] Testes em `tests/scenes/test_stable_ui.gd`, no molde do `test_incubator_ui`:
    - foco inicial, anel (o primeiro e o último dão a volta), `ui_cancel` real (`push_input`) nos dois passos e devolução do foco;
    - guardar, levar, trocar, pôr na frente e as recusas com o texto em pt-BR;
    - estábulo vazio;
    - redesenho no mesmo índice;
    - camada 12;
    - grupo `blocks_player_movement`.
  - [x] `scenes/stable/stable_ui.gd` + `stable_ui.tscn` (só o nó raiz), API de teste (`is_open`, `step`, `select_creature`, `rows`…), chaves `STABLE.*` no `ui.csv` e reimportar.
- [x] **T4. Estação e `main.gd`** (AC: 5, 7)
  - [x] Testes em `tests/scenes/test_stable_station.gd`, no molde do `test_incubator_station`: interact perto abre, longe não, `can_open` falso não abre.
  - [x] `stable_station.gd`, `_stable_cell()`, guardas compartilhadas, fechar na luta e no aviso, `_heal_team` → `Stable.heal_all`, laço de `backfill_species_id` no `player.gd`.
- [x] **T5. Combate, save e validação final** (AC: 1, 6, 8)
  - [x] Teste de cena de combate (molde do `test_combat_student_scene.gd`): 3 no time + 1 no estábulo → 1 em campo, 2 na reserva; `move_to_front` muda quem entra.
  - [x] Save: ida e volta pelo `ResourceSaver` com criaturas no estábulo; o fixture pré-3.4 (`tests/fixtures/saves/player_ovo_antes_da_3_3.tres`) carrega com o estábulo vazio. Linha da 3.4 na tabela de save antigo do `deferred-work.md`.
  - [x] Suíte inteira, fumaças (hash), sem teste vermelho esquecido; registrar no Debug Log os testes que passaram de primeira.

### Review Findings

- [x] [Review][Decision] Ovo pronto não sai mais da incubadora pela tela — o `select_egg` leva todo ovo pronto ao nascimento; o caminho para o passo INCUBATOR (e o botão "Tirar") com ovo pronto só existia no ramo de time cheio, que saiu. A AC 3 diz "continua possível pelo botão de sempre", e o comentário do `Hatchery.remove` ainda fala disso. Com a espécie removida do `ContentDB` (`ERR_NO_SPECIES`, de antes), o ovo trava o tipo da incubadora para sempre (Lobo e Serpente dividem Bestas). Resolvido — Project Lead: ovo pronto sempre choca (comentário do `Hatchery.remove` corrigido; o ovo órfão foi adiado).
- [x] [Review][Decision] O time pode ficar só com caídas — `Stable.store`/`swap` só impedem o time vazio; com [A viva, B caída], guardar A deixa o time sem ninguém de pé, e o esbarrão mostra "Seus monstros estao sem forcas. Procure o curandeiro." (o curandeiro cura também o estábulo, então não trava). Resolvido — Project Lead: recusar com motivo (`STABLE.ERR_LAST_ALIVE`, "O time precisa de pelo menos uma criatura de pé."; `Stable.store_error`/`swap_error`; trocar uma caída continua livre).
- [x] [Review][Patch] Ação recusada fica no passo CREATURE, sem voltar ao LIST (AC 4: "toda ação … volta ao LIST"); com a criatura fora das duas listas, "Levar para o time" vira um botão morto [scenes/stable/stable_ui.gd `_finish`, `_build_actions`]
- [x] [Review][Patch] As ações da tela e o `Stable.receive` não protegem contra nulo (`_data` nulo antes do `open`; `receive(inv, null)` põe nulo na lista e quebra `heal_all` e as linhas) [scenes/stable/stable_ui.gd ações; systems/eggs/stable.gd `receive`]
- [x] [Review][Patch] Botão desabilitado ("Guardar no estábulo" com 1 criatura) entra no anel de foco: as setas param num botão que não faz nada [scenes/stable/stable_ui.gd `_link_focus`]
- [x] [Review][Patch] Parâmetro `inventory` do `Hatchery.hatch_error` ficou sem uso (aviso UNUSED_PARAMETER) [systems/eggs/hatchery.gd `hatch_error`]
- [x] [Review][Patch] As duas estações ficam a menos de 2×80 px: perto da incubadora, o E abre o estábulo (entra depois na árvore e recebe o input primeiro) [scenes/main/main.gd `_stable_cell`]
- [x] [Review][Patch] Testes: os textos pt-BR das recusas `ERR_TEAM_FULL`/`ERR_NOT_IN_TEAM`/`ERR_NOT_IN_STABLE` pela tela; o anel do passo CREATURE; o teste da incubadora não confere o estábulo; o teste da caída na frente não confere a reserva [tests/scenes/test_stable_ui.gd, tests/scenes/test_incubator_ui.gd, tests/scenes/combat/test_combat_team_scene.gd]
- [x] [Review][Defer] Nome de criatura com `{…}` é trocado pelo `String.format` (ex.: um nome `{other}` no "entrou no time no lugar de") [scenes/stable/stable_ui.gd; vale também para `INCUBATOR.HATCHED`] — deferred, pre-existing (padrão de `tr().format` do projeto; resolver junto com a validação de nome)
- [x] [Review][Defer] Esbarrão de selvagem com o estábulo aberto: o aviso fecha a tela, ou o combate começa com o time no meio da edição [scenes/main/main.gd `_show_notice`] — deferred, pre-existing (mesmo comportamento da incubadora; o mundo não pausa com menu do mapa aberto)
- [x] [Review][Defer] Pontos de atributo pendentes de uma criatura guardada não aparecem em lugar nenhum (a bolsa só mostra o time) [scenes/stable/stable_ui.gd, scenes/bag_ui/bag_ui.gd] — deferred, aba "Criaturas" do Caderno (Epic 4) / Story 3.5
- [x] [Review][Defer] Nada impede a mesma criatura nas duas listas (só por save editado ou corrompido); `store`/`heal_all` passam a tratá-la em dobro [systems/eggs/stable.gd; scenes/player/player.gd] — deferred, validação de save da 4.1
- [x] [Review][Defer] A ligação no `main.gd` (passar o time e não o estábulo ao combate, fechar o estábulo na luta e no aviso, backfill das guardadas no load) não tem teste: o teste de combate recebe o time direto e não falha se o main mandar a lista errada [scenes/main/main.gd, scenes/player/player.gd] — deferred, falta harness do overworld (mesmo adiado da 3.2)
- [x] [Review][Defer] Ovo pronto de espécie que saiu do `ContentDB` (`ERR_NO_SPECIES`) não choca nem sai da incubadora pela tela e trava o tipo dela [scenes/incubator/incubator_ui.gd `select_egg`] — deferred, pre-existing (decisão "ovo pronto sempre choca"; conteúdo removido é caso de save da 4.1)
- [x] [Review][Defer] "Trocar por {nome}" não distingue criaturas do time com o mesmo nome [scenes/stable/stable_ui.gd `_build_actions`] — deferred, baixo; mostrar a posição se virar problema

## Dev Notes

### Decisões do Project Lead (2026-12-06, todas aprovadas como recomendado)

1. **Onde fica o estábulo:** uma estação no overworld, ao lado da incubadora, até o hub da 4.3. A aba "Criaturas" do Caderno (UX) é do Epic 4.
2. **Ovo pronto com o time cheio:** choca e a criatura vai para o estábulo (fecha o adiado da 3.2).
3. **Estábulo sem limite** e cura de "todos os monstros domados" (time + estábulo).
4. **Ordem do time importa:** "Pôr na frente" escolhe quem entra em campo primeiro.

### Estado atual do código (ler antes de mexer)

- **`InventoryData`** (`resources/inventory/inventory.gd`):
  - `MAX_TAMED_CREATURES := 3`;
  - `tamed_creatures` é o time;
  - `add_creature` devolve `false` com o time cheio, e `remove_creature` existe;
  - `remove_item` e `count_of` vêm da 3.3 (não mexer).
- **Quem lê o time:**
  - `main.gd:252` (`_heal_team`), `:410` (`_has_living_tamed_creature`), `:461` (time do solo no `start_combat`);
  - `player.gd:66` (backfill no load), `:76-77` (inicial no jogo novo);
  - `save_manager.gd:50` (resumo do slot: líder = `[0]`);
  - `bag_ui.gd:269-303` (aba de criaturas e a troca em combate pela `bench_creatures`);
  - `hatchery.gd:133,149`;
  - `incubator_ui.gd:227,503,567`.
- **Combate** (`scenes/combat/combat.gd:304-418`):
  - no modo `local`, a 1ª viva (`_first_living_creature`) entra em campo, e o resto do array vai para `player_bench`;
  - a troca pela bolsa e a troca obrigatória (`_awaiting_forced_swap`) já existem.
  - **A AC 6 já é verdade com o time de 3.** A story só prova isso com teste e garante que o estábulo fica fora.
- **`IncubatorStation`** (`scenes/main/incubator_station.gd`):
  - `StaticBody2D` com `open_requested`, `can_open: Callable`, `INTERACT_DISTANCE`, `interact` e clique;
  - `_allowed()` olha o grupo `blocks_player_movement`;
  - o desenho fica no `_draw`.
- **`main.gd`:**
  - `_spawn_incubator_station` (`:134`), `_incubator_cell` (`:155`) e `_can_open_incubator` (`:161`);
  - a guarda da `toggle_bag` está em `:109`;
  - o debug N/G/H é guardado pelo grupo `blocks_player_movement` (então a tela nova já bloqueia o debug ao entrar no grupo);
  - `_show_notice` e `_close_bag_for_combat` fecham a incubadora;
  - `_spawn_scenery` marca as células ocupadas, e `_find_wild_spawn_position` pula a da incubadora.
- **`incubator_ui.gd`:** modelo de tela, com `_go(step, focus_index)`, `_link_focus`, `_button` (hover dá foco), `_focus_step`, `open/close/is_open`, `LAYER` 12 e `MOVEMENT_BLOCKER_GROUP`.
- **`Hatchery.hatch`** chama `_apply_birth_effect` antes de `inventory.add_creature`. Manter essa ordem com o `Stable.receive`.

### Arquitetura e padrões

- A arquitetura junta "ovos, chocagem, incubadoras, adornos, estábulo, time de 3" no mesmo sistema M2. Por isso o `Stable` fica em `systems/eggs/`, static e puro, sem `scenes/`.
- A tela fica em `scenes/stable/` (a `scenes/school/` é da 4.3, que move as estações pelo editor).
- Classe nova e Lit entram por `preload` (o `main.gd` já faz assim com a incubadora). `Stable` pode ter `class_name`, como o `Hatchery`; se o cache atrasar, rodar o reimport.
- Enum salvo: valor novo no fim. O `Step` da tela nova não é salvo.

### Desvios previstos

- O estábulo mora no `InventoryData`, junto do time, e não num `StableState` próprio. É menos mudança no save `.tres` e nas assinaturas do `Hatchery`; a 4.1 (JSON) pode separar.
- A cura do estábulo é provisória até o Dormitório.

### Teste manual (vai para a lista do fim do Epic 3, antes da 4.1)

1. Novo Jogo. G e N até chocar 3 ovos (incubadoras de tipos diferentes ou em sequência): o 3º nascimento com o time cheio mostra "… foi para o estábulo".
2. Abrir o estábulo (E perto do cercado): time 3/3 e 1 guardada.
3. Escolher a guardada → "Trocar por …": ela entra na mesma posição.
4. "Pôr na frente" numa criatura e entrar em combate (C ou um selvagem): ela entra em campo, e a bolsa em combate mostra as outras 2 como reserva.
5. "Guardar no estábulo" até sobrar 1: a última não sai.
6. Curandeiro: as guardadas também saram.
7. Salvar e carregar: time, ordem e estábulo iguais.
8. Só com o controle: abrir, navegar, trocar e fechar.

### Project Context Rules

- Typed GDScript, comentários `##` em pt-BR explicando o porquê, UI em código, textos por `tr()`.
- Testes gdUnit4 comparam com literais pt-BR, nunca `tr(chave)` contra `tr(chave)`.
- Guia "Foco e entrada em tela/menu novo" item por item (a revisão confere).
- Camadas: telas do mapa 12, diálogo 15, combate 20.
- Lógica nova em função pura (`Stable`), nunca presa a nó de UI.
- Dados só pelo `Dice` (esta story não rola nada).
- Teste vermelho antes do código, com a falha no Debug Log.
- Sem commit sem pedido. Mover arquivo só pelo editor. Reimportar depois de mexer no `ui.csv`.
- Ao entregar sem testar em execução, dizer isso. O teste manual fica para o fim do Epic 3.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 3.4] e FR30 ("as demais ficam no estábulo da escola")
- [Source: gdds/gdd-school-tamers-2026-11-28/gdd.md#Time] ("3 criaturas no time, 1 em campo por vez")
- [Source: gdds/.../decision-log.md, 2026-11-28 "time"]
- [Source: ux-designs/.../EXPERIENCE.md#Information Architecture] (Estábulo no hub; aba "Criaturas: time de 3 + estábulo" no Caderno, Epic 4)
- [Source: game-architecture.md#Project Structure] (`systems/eggs/`, `scenes/school/` futuro)
- [Source: implementation-artifacts/3-2-chocagem-por-dias-clima-e-incubadora.md] (decisão 4: time cheio espera o estábulo)
- [Source: implementation-artifacts/3-3-adornos-de-ovo.md] (padrões da `incubator_ui`, revisão)
- [Source: _bmad-output/project-context.md] (foco, camadas, save, testes)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- T1 vermelho: `Parse Error: Identifier "Stable" not declared in the current scope` (12 testes do `test_stable`).
- T2 vermelho: 8 falhas no `test_hatchery` e no `test_incubator_ui` (`hatch_error` devolvia `HATCHERY.ERR_TEAM_FULL`; linha "Pronto! (time cheio)"; o ovo não chocava; a mensagem era "Time cheio: o ovo espera até ter lugar.").
- T3 vermelho: `Preload file "res://scenes/stable/stable_ui.tscn" does not exist`.
- T4 vermelho: `Preload file "res://scenes/main/stable_station.gd" does not exist`.
- T5: os testes de combate (`test_combat_team_scene`: 1 em campo, 2 na reserva, ordem, caída na frente) e os 2 de save passaram **de primeira**. O combate já fazia isso desde a 1.x, e o campo novo do `InventoryData` já tinha entrado na T1. Ficam como guarda de regressão.
- Os 5 testes da estação passaram depois de criar o script. Não houve vermelho de comportamento, porque ela herda a estação da incubadora.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- **Estado:** `InventoryData.stable_creatures` (sem limite). O `tamed_creatures` continua sendo o time, com até 3.
- **Regras (`systems/eggs/stable.gd`, `Stable`, static):**
  - `store`, `take`, `swap` (cada uma no lugar da outra), `move_to_front` e `receive` (time se houver lugar, senão estábulo);
  - `heal_all` cura time e estábulo;
  - recusas por chave (`STABLE.ERR_*`), e o time nunca fica vazio.
- **Chocagem:**
  - `Hatchery.hatch` usa `Stable.receive`, e com o time cheio a criatura vai para o estábulo;
  - saíram `HATCHERY.ERR_TEAM_FULL`, `INCUBATOR.EGG_READY_FULL`, o `_team_full` e o desvio do `select_egg`;
  - mensagem nova "{name} nasceu e foi para o estábulo.";
  - o `Hatchery.remove` de ovo pronto continua, só com o comentário atualizado.
- **Tela (`scenes/stable/stable_ui`, camada 12):**
  - passos LIST (Time n/3 com posição; Guardadas n; "Nenhuma criatura guardada.") e CREATURE (Pôr na frente / Guardar no estábulo / Levar para o time / Trocar por …);
  - mensagem de sucesso ou motivo, e o foco vai para a criatura que mudou de lugar;
  - "Guardar" fica desabilitado na última do time, com o motivo na mensagem e o foco no Voltar;
  - guia de foco: foco guardado e devolvido, anel, mouse, `ui_cancel` em dois níveis, `blocks_player_movement` e largura por abertura.
  - Desvio: a linha "Nenhuma criatura guardada." é um `Label`, não um botão desabilitado, para não entrar no anel de foco.
- **Estação:** `stable_station.gd` estende o script da `IncubatorStation`, e só o `_draw` muda (um cercado).
- **`main.gd`:**
  - a estação fica na célula `(grid_size - 3, 9)`, sem cenário e sem selvagem nela;
  - `_can_open_incubator` virou `_can_open_station` e serve as duas estações, com `_station_ui_open()`;
  - a `toggle_bag`, o aviso e o início do combate fecham ou bloqueiam o estábulo;
  - `_heal_team` chama `Stable.heal_all`.
- **`player.gd`:** o `backfill_species_id` também roda nas guardadas.
- **Save antigo:** linha da 3.4 na tabela do `deferred-work.md`.
- **Resultado:** 742 testes passando (eram 705). O hash das fumaças não mudou (`6dbc93124bba5bb80fe9ffd2192308f3`): a célula nova do cenário não alterou as rolagens das fumaças.
- **Revisão de código (2026-12-06):** 2 decisões, 6 correções, 7 adiados (no `deferred-work.md`), 13 descartados.
  - Decisões: ovo pronto sempre choca (comentário do `Hatchery.remove` corrigido); guardar ou trocar não deixa o time só com caídas (`Stable.store_error`/`swap_error`, `STABLE.ERR_LAST_ALIVE`), com o botão desabilitado e o motivo na mensagem.
  - Correções: recusa volta à lista com o motivo; guardas de nulo nas ações da tela e no `Stable.receive` (que também ignora criatura já do jogador); botão desabilitado fora do anel de foco; `_inventory` no `hatch_error`; estábulo na célula `(grid_size - 6, grid_size - 2)`, a mais de 2 × 80 px da incubadora e do curandeiro (teste novo `test_station_cells`); testes dos textos das recusas, do anel do passo CREATURE, do estábulo no teste da incubadora e da reserva com a caída na frente.
  - Os testes da revisão foram escritos depois das correções (sem fase vermelha registrada); passaram de primeira. 756 testes; hash das fumaças inalterado.
- **Sem teste automatizado:** a ligação no `main.gd` (estação no mapa, guardas e cura pelo curandeiro), por falta de harness do overworld, o mesmo adiado da 3.2. Fica no teste manual do fim do Epic 3.

### File List

- `systems/eggs/stable.gd` (A), `systems/eggs/stable.gd.uid` (A)
- `scenes/stable/stable_ui.gd` (A), `scenes/stable/stable_ui.gd.uid` (A), `scenes/stable/stable_ui.tscn` (A)
- `scenes/main/stable_station.gd` (A), `scenes/main/stable_station.gd.uid` (A)
- `resources/inventory/inventory.gd` (M)
- `systems/eggs/hatchery.gd` (M)
- `scenes/incubator/incubator_ui.gd` (M)
- `scenes/main/main.gd` (M)
- `scenes/player/player.gd` (M)
- `data/localization/ui.csv` (M), `data/localization/ui.pt_BR.translation` (M)
- `tests/systems/eggs/test_stable.gd` (A), `.uid` (A)
- `tests/scenes/test_stable_ui.gd` (A), `.uid` (A)
- `tests/scenes/test_stable_station.gd` (A), `.uid` (A)
- `tests/scenes/combat/test_combat_team_scene.gd` (A), `.uid` (A)
- `tests/scenes/test_station_cells.gd` (A), `.uid` (A) (revisão)
- `tests/systems/eggs/test_hatchery.gd` (M)
- `tests/scenes/test_incubator_ui.gd` (M)
- `_bmad-output/implementation-artifacts/deferred-work.md` (M)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (M)
- `_bmad-output/implementation-artifacts/3-4-time-de-3-e-estabulo.md` (A)

## Change Log

- 2026-12-06: Story 3.4 implementada (estábulo, time de 3 com ordem, ovo pronto com time cheio vai para o estábulo, tela e estação no mapa, cura do estábulo). 742 testes; hash das fumaças inalterado. Status: review.
- 2026-12-06: Code review: 2 decisões resolvidas, 6 correções aplicadas, 7 adiados. 756 testes; hash inalterado. Status: done.
