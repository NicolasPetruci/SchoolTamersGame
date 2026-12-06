---
baseline_commit: 5d98623a25c64b875a673d0f875bdb8ae9ba84dd
note: a 3.1 e a retro do Epic 2 estão no mesmo working tree, sem commit
---

# Story 3.2: Chocagem por dias, clima e incubadora

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want chocar ovos na incubadora certa,
so that eu ganhe criaturas novas.

## Acceptance Criteria

1. **Dia mínimo e `GameEvents` (retro do Epic 2).**
   - Existe o autoload `GameEvents` (`common/game_events.gd`) com os sinais `day_advanced(day: int)` e `egg_hatched(egg: EggState, creature: CreatureData)`.
   - O dia mora num `CalendarState` mínimo, só com `day: int = 1`, salvo no `PlayerData`. A Story 4.2 estende esse `CalendarState` (períodos, semanas) e passa a emitir o mesmo `day_advanced`, sem mudar o `Hatchery`.
   - Nesta story, o dia só avança pelo comando de debug `debug_day_next` (tecla N, só em build de debug, fora do multiplayer). O comando emite `day_advanced` uma vez por dia.
2. **Ovo como estado salvo.**
   - `EggState` (`resources/egg/egg_state.gd`) guarda `species_id`, `days_left` e `incubator_type` (−1 = fora da incubadora).
   - O ovo é criado por `EggFactory.from_species(id)` a partir do `hatch_days` da espécie (Story 3.1), nunca à mão.
   - Uma espécie com `hatch_days = 0` não tem ovo, e a fábrica devolve null.
   - Os ovos do jogador ficam num `HatcheryState` dentro do `PlayerData`, com `eggs` e `rented_incubators`.
3. **Clima ou incubadora (FR28).**
   - Um ovo só conta dias se estiver num lugar válido para a espécie:
     - na incubadora do tipo da espécie (o 1º de `types`, entre os 11 do `CreatureType.Type`);
     - ou no clima certo.
   - A `CreatureData` ganha `@export var hatch_climate: int = -1` (−1 = a espécie não choca por clima).
   - Ainda não existe sistema de clima. O `Hatchery` recebe o clima atual como parâmetro, que vale −1 até o sistema de clima existir; na prática, nesta story só a incubadora choca (decisão 1).
   - Pôr o ovo numa incubadora de outro tipo é recusado, com o motivo.
4. **Acesso à incubadora por aluguel.**
   - A incubadora de um tipo só pode ser usada depois de alugada (`rented_incubators`). Cada incubadora choca 1 ovo por vez.
   - O custo do aluguel fica no `BalanceConfig` (`incubator_rent_cost`). Não existe `Economy` (Story 4.9), então o aluguel não cobra nesta story (decisão 2). A Story 4.9 passa a cobrar.
   - O acesso por amizade é do Epic 6.
5. **Contagem.**
   - A cada `day_advanced`, o `Hatchery` tira 1 dia de cada ovo incubado em lugar válido.
   - Ovo fora da incubadora não conta, e `days_left` nunca fica negativo.
   - Quando `days_left` chega a 0, o ovo fica **pronto**. Ele choca quando o jogador abre a incubadora, porque o nascimento pede o nome (AC 6).
6. **Nascimento (UX-DR23).**
   - Ao abrir a incubadora com um ovo pronto, a casca racha em 3 tempos, aparece o banner "OVO CHOCOU!" (CanvasLayer 28) e o jogador dá o nome, com a mesma regra da 3.1 (`StarterEggs.name_error`, de 1 a 16 caracteres).
   - A criatura nasce pela `CreatureFactory.from_species`, com o nome, e entra no time.
   - O ovo sai do `HatcheryState`, a incubadora fica livre e `GameEvents.egg_hatched` é emitido.
   - Com o time cheio (3), o ovo fica pronto esperando, com o aviso "Time cheio". O estábulo é da Story 3.4 (decisão 4).
7. **Onde a incubadora está.**
   - Até o hub da escola (Story 4.3), a incubadora é uma estação fixa no overworld, no padrão do `HealerNpc`.
   - Ela abre a tela da incubadora com o clique de perto (como o curandeiro) ou com a ação nova `interact` perto dela (tecla E e botão do controle). Assim a tela é jogável só com o controle.
8. **Tela da incubadora (UX "Incubadora").**
   - Fluxo: escolher ovo → incubadora (ou clima) → contagem de dias. Os adornos são da 3.3, e o espaço deles fica reservado.
   - Lista os ovos com espécie e dias restantes, e as incubadoras alugadas e livres. Tem a ação Alugar e mostra o motivo de cada recusa.
   - Segue o guia "Foco e entrada em tela/menu novo" do `project-context.md`:
     - camada 12;
     - entra no grupo `blocks_player_movement`;
     - foco inicial, anel, mouse e `ui_cancel`;
     - devolve o foco.
9. **Fonte de ovos nesta story.** Ninhos e drops são do Epic 5. Para testar o fluxo, o comando de debug `debug_give_egg` (tecla G, só em build de debug) dá 1 ovo de uma das espécies com ovo, em ciclo.
10. **Ovo inicial (decisão 3).** O ovo inicial continua nascendo na hora (Story 3.1), porque nesta story o dia só passa pelo debug. A Story 4.2 decide se o ovo inicial passa a ir para a incubadora quando o calendário fizer o tempo passar.
11. **Save antigo, multiplayer e fumaças.**
    - Um save sem `calendar` ou `hatchery` carrega com dia 1 e sem ovos. Essa regra entra na lista de save antigo do `deferred-work.md`.
    - No multiplayer, nada de dia nem de chocagem: o debug não avança o dia e a estação não aparece.
    - As fumaças não mudam, e o hash `6dbc93124bba5bb80fe9ffd2192308f3` também não.

## Tasks / Subtasks

- [x] **T1. Dia e eventos** (AC: 1, 11)
  - [x] Criar `common/game_events.gd` e registrá-lo como autoload `GameEvents` **depois** do `GameState` no `project.godot`. Sinais: `day_advanced(day: int)` e `egg_hatched(egg: EggState, creature: CreatureData)`.
  - [x] Criar `resources/calendar/calendar_state.gd` (`class_name CalendarState`, com `@export var day: int = 1`).
  - [x] Criar `systems/calendar/day_clock.gd` (`class_name DayClock`, puro), com `static func advance(calendar: CalendarState) -> int`: soma 1 e devolve o dia novo. Quem chama emite o sinal (o teste não depende do autoload).
  - [x] Em `PlayerData`, criar `@export var calendar: CalendarState` e `@export var hatchery: HatcheryState`, os dois nulos em save antigo. Criar `static func ensure_time_state(data: PlayerData) -> bool` (em `systems/eggs/hatchery.gd` ou num helper), chamada no load do `player.gd`, ao lado do `ensure_resources`, e no jogo novo.
  - [x] Testes: o dia começa em 1 e o `advance` soma 1; save sem os campos ganha os dois; ida e volta pelo `ResourceSaver` mantém dia, ovos e aluguéis.
- [x] **T2. Ovo e fábrica** (AC: 2, 3)
  - [x] `resources/egg/egg_state.gd` (`EggState`) e `resources/egg/hatchery_state.gd` (`HatcheryState`, com `eggs: Array[EggState]` e `rented_incubators: Array[int]`).
  - [x] `CreatureData.hatch_climate` (−1 por padrão). O validador do `ContentDB` recusa valor fora de −1..(climas existentes); hoje não há clima, então só −1 é válido.
  - [x] `systems/eggs/egg_factory.gd` (`EggFactory.from_species(id) -> EggState`), com `days_left = hatch_days`, `incubator_type = -1`, ou null para espécie sem ovo ou desconhecida.
  - [x] `static func incubator_type_for(species_id) -> int`: o 1º de `types`, ou −1 sem tipo.
  - [x] Testes da fábrica com as 4 espécies de ovo (5 dias, tipos Dracônicos, Bestas, Bestas e Golens), com a selvagem sem ovo (null) e com id desconhecido.
- [x] **T3. `Hatchery` (lógica pura)** (AC: 3, 4, 5, 6)
  - [x] `systems/eggs/hatchery.gd` (`class_name Hatchery`), com funções estáticas sobre `HatcheryState`. Cada uma devolve "" ou a chave do motivo:
    - `rent(state, type) -> String`: recusa tipo inválido ou já alugado;
    - `place(state, egg, type) -> String`: recusa incubadora não alugada, ocupada, de outro tipo ou ovo já pronto;
    - `remove(state, egg)`;
    - `on_day_advanced(state, climate := -1) -> Array[EggState]`: devolve os ovos que ficaram prontos;
    - `is_ready(egg)`;
    - `hatch(state, egg, name, inventory) -> CreatureData`: null se não estiver pronto, se o nome for inválido ou se o time estiver cheio; tira o ovo e põe a criatura no time.
  - [x] Clima: `on_day_advanced` também conta o ovo fora da incubadora quando `climate >= 0` e `climate == hatch_climate` da espécie. Fica testado com uma espécie de fixture, mesmo sem clima no jogo.
  - [x] Ligar `GameEvents.day_advanced` → `Hatchery.on_day_advanced(GameState.player.hatchery)`. Quem liga é o `main.gd` (só solo), não o `Hatchery`, porque `systems/` não conhece autoload de cena.
  - [x] Testes: os 5 dias até ficar pronto, o ovo fora sem contar, os motivos de cada recusa, nunca negativo, time cheio, o `hatch` com nome e `species_id`, e o ovo e a incubadora liberados.
- [x] **T4. Debug** (AC: 1, 9, 11)
  - [x] Ações `debug_day_next` (N) e `debug_give_egg` (G) no `project.godot`, tratadas no `_unhandled_input` do `main.gd` como o `debug_combat`. Só valem com `OS.is_debug_build()` e sem multiplayer.
  - [x] `debug_day_next`: `DayClock.advance` e emite `GameEvents.day_advanced`. `debug_give_egg`: `EggFactory` em ciclo pelas espécies com ovo. As duas escrevem um `Log.info` curto.
- [x] **T5. Estação e tela da incubadora** (AC: 6, 7, 8)
  - [x] `scenes/main/incubator_station.gd`, no molde do `healer_npc.gd`: desenho em `_draw`, posição fixa, sem RPC, e só no solo. Abre com o clique de perto ou com a ação `interact` (E e botão do controle) dentro da `INTERACT_DISTANCE`.
  - [x] `scenes/incubator/incubator_ui.gd` + `.tscn`, um CanvasLayer na camada 12 com a UI em `_build_ui()` e textos por `tr()`. Passos:
    - LISTA: ovos com espécie e dias, ou "Pronto!";
    - INCUBADORA: as 11, com alugada ou livre, ocupada e "Alugar";
    - NOME: no nascimento.
  - [x] Nascimento: 3 tempos de rachadura (um `Tween` simples em formas desenhadas, sem arte), depois o banner "OVO CHOCOU!" (CanvasLayer 28, ~1,2 s) e então o passo NOME, que reusa a regra do `StarterEggs`.
  - [x] Guia de foco, item por item: abrir, anel, mouse, `ui_cancel`, foco devolvido, `blocks_player_movement`, fechar sozinha ao entrar em combate e largura recalculada.
  - [x] Textos `INCUBATOR.*` no `ui.csv` e reimport.
  - [x] Testes da tela, como o `test_egg_choice`: foco inicial, anel, `ui_cancel` real (`push_input`) nos passos, alugar, pôr o ovo, recusa de outro tipo com o motivo, ovo pronto → nome → criatura no time, time cheio com aviso, e as camadas.
- [x] **T6. Save antigo e validação final** (AC: 11)
  - [x] Linha nova na tabela "Regras de save antigo" do `deferred-work.md`: na 3.2, `calendar` e `hatchery` nulos viram dia 1, sem ovos e sem aluguéis.
  - [x] Reimportar, rodar a suíte inteira e as fumaças. O hash não muda.
  - [x] Teste vermelho antes de cada código, com a falha anotada no Debug Log (retro do Epic 2, item 1).

### Review Findings

- [x] [Review][Decision] Espaço reservado para adornos (AC 8) — a tela não tem lugar visível para o adorno (só o comentário). Resolvido — Project Lead: declarado como desvio (a 3.3 cria o passo do adorno).
- [x] [Review][Patch] Tween da rachadura sobrevive ao close(): o banner "OVO CHOCOU!" aparece por cima do combate; reabrir e chocar de novo deixa 2 tweens e pula para o nome [scenes/incubator/incubator_ui.gd _start_hatching/close/_show_banner]
- [x] [Review][Patch] Ovo pronto com time cheio trava a incubadora para sempre (remove() ignora ovo pronto; Lobo e Serpente dividem Bestas): deixar tirar o ovo pronto, que espera na mão [systems/eggs/hatchery.gd remove]
- [x] [Review][Patch] A estação abre por cima da bolsa, do diálogo do curandeiro e dos avisos (E ou clique); o clique não marca o evento como tratado; aviso de "sem forças" abre por cima da incubadora [scenes/main/main.gd, scenes/main/incubator_station.gd]
- [x] [Review][Patch] Teclas N e G valem com a incubadora (ou outro menu) aberta e deixam a tela velha; G com ovo nulo quebra no log [scenes/main/main.gd _unhandled_input]
- [x] [Review][Patch] Ovo de espécie que saiu do conteúdo: hatch_error não recusa e o Confirmar falha calado; confirm_name sem mensagem quando hatch devolve null [systems/eggs/hatchery.gd hatch_error, scenes/incubator/incubator_ui.gd confirm_name]
- [x] [Review][Patch] "Alugar" aluga uma incubadora de outro tipo sem avisar (vai cobrar na 4.9): recusar com ERR_WRONG_TYPE antes de alugar [scenes/incubator/incubator_ui.gd choose_incubator]
- [x] [Review][Patch] Cenário e monstro selvagem podem nascer na célula da estação [scenes/main/main.gd _spawn_scenery/_find_wild_spawn_position]
- [x] [Review][Patch] Ovo que fica pronto não dá retorno nenhum: logar os ovos prontos no _on_day_advanced [scenes/main/main.gd _on_day_advanced]
- [x] [Review][Patch] Testes: caminho animado (rachadura em 3 tempos, banner na camada 28, HATCHING → NOME, ui_cancel ignorado na rachadura, close no meio); custo 50 lido do balance.tres; test_apply_day_without_state sem asserção; save antigo de verdade (.tres sem os campos) [tests/scenes/test_incubator_ui.gd, tests/systems/eggs/test_hatchery.gd, tests/scenes/test_day_driver.gd, tests/systems/calendar/test_day_clock.gd]
- [x] [Review][Patch] Documentação: comentário "Nulo em save antigo" errado (o save antigo pega o padrão do script); desvios não declarados (ensure_state no lugar de ensure_time_state; o nascimento começa ao escolher o ovo; motivo do DayDriver em scenes/; o teste de clima muda a espécie real em vez de fixture; CalendarState em resources/calendar/ e não resources/state/ da arquitetura; Alugar só com um ovo escolhido); camada 12 também da incubadora na tabela do project-context [resources/player/player.gd, story, _bmad-output/project-context.md]
- [x] [Review][Defer] GameEvents sem o histórico dos últimos 100 eventos em build de debug (arquitetura, Event System) [common/game_events.gd] — deferred: entra com as ferramentas de debug (overlay F3/console F1)
- [x] [Review][Defer] A contagem dos ovos só acontece com o main.tscn carregado (o main é o único ouvinte do day_advanced) [scenes/main/main.gd _on_day_advanced] — deferred: a Story 4.2 move o apply_day para um ouvinte fora da cena (Calendar)
- [x] [Review][Defer] Ovo órfão (espécie removida do conteúdo) fica no save ocupando a incubadora [systems/eggs/hatchery.gd] — deferred: a migração da 4.1 decide descartar com log
- [x] [Review][Defer] A ligação do main.gd (day_advanced → apply_day, guardas de multiplayer e debug, estação só no solo) não tem teste: não há harness de main.tscn além das fumaças [scenes/main/main.gd] — deferred: harness de cena do overworld
- [x] [Review][Defer] Diálogo do curandeiro e avisos (camada 15) não entram no grupo blocks_player_movement: o avatar anda com eles abertos [scenes/main/main.gd _show_heal_confirmation/_show_notice] — deferred, pre-existing

## Dev Notes

### Decisões do Project Lead (2026-12-05, todas aprovadas como recomendado)

1. **Clima (pergunta aberta do epics.md):** sem sistema de clima, o parâmetro vale −1 e só a incubadora choca. A regra de clima fica pronta e testada com fixture, para quando o clima entrar.
2. **Aluguel sem moeda:** a `Economy` é da Story 4.9. O aluguel não cobra agora, e o custo já fica no `BalanceConfig`.
3. **Ovo inicial:** continua nascendo na hora (decisão da 3.1). Pôr o ovo inicial na incubadora agora deixaria o jogador sem criatura até avançar o dia pelo debug.
4. **Time cheio:** o ovo pronto espera até a 3.4 (estábulo).

### Estado atual do código (ler antes de mexer)

- **`GameState`:** `player`, `pending_student` e `pending_starter` (3.1). Não existe `GameEvents`, `Calendar` nem `Economy`. Autoloads: Log, ContentDB, GameState, SaveManager, NetworkManager e LitManager.
- **`PlayerData`:** `player_name`, `inventory` e `student` (nulo em save antigo). O save é um `.tres` gravado pelo `ResourceSaver` depois de `duplicate(true)`. Campo novo nulo em save antigo é corrigido no load do `player.gd`, como já fazem `ensure_resources` e `backfill_species_id`.
- **`InventoryData.MAX_TAMED_CREATURES = 3`:** `add_creature` devolve false com o time cheio.
- **`main.gd`:** o `_unhandled_input` trata `toggle_bag` e `debug_combat` (este sem multiplayer). `_spawn_healer_npc()` é o molde da estação, e o `_show_heal_confirmation` usa CanvasLayer 15.
- **`HealerNpc`:** só clique de mouse de perto (80 px). Não há ação `interact`; ela é criada aqui, sem conflito com o Espaço, que é `toggle_bag` e `ui_accept`.
- **`CreatureData.hatch_days`** (3.1): 0 = sem ovo; os 4 ovos têm 5. Os tipos estão em `types: Array[CreatureType.Type]` e são 11 no enum.
- **`StarterEggs`:** traz `name_error`, `MAX_NAME_LENGTH` e `star_text`. Reusar o `name_error` no nascimento.
- **`CreatureFactory.from_species(id)`:** devolve uma cópia profunda com `species_id`.

### Arquitetura

- **Eventos entre sistemas:** pelo `GameEvents`, com nomes no passado e parâmetros tipados.
- **Pastas:** `systems/` não importa `scenes/`.
  - `systems/eggs/`: `Hatchery` e `EggFactory`;
  - `resources/egg/`: `EggState` e `HatcheryState`;
  - `systems/calendar/`: `DayClock`;
  - `resources/calendar/`: `CalendarState`.

  [Source: game-architecture.md#Event System, #Project Structure]
- **Estados com máquina explícita** (enum + `match`): os passos da tela e a fase do nascimento.
- **Debug só em build de debug.** O console F1 da arquitetura ainda não existe, então os comandos `day next` e `give egg` viram teclas, como o C do combate.

### Desvios previstos

- O nome do ovo é dado no nascimento, não ao pegar o ovo, como no UX "O nascimento". O ovo inicial é exceção pela decisão 3.
- `CalendarState` só com `day`, para a 4.2 não precisar migrar.

### Teste manual

1. Novo Jogo. Apertar G duas vezes para ganhar 2 ovos.
2. Ir à estação e abrir com E ou com o botão do controle. Alugar a incubadora de Bestas e pôr o Lobo: "5 dias". Tentar pôr a Tartaruga na de Bestas: a recusa mostra o motivo.
3. Apertar N 5 vezes, abrir a estação, ver a rachadura em 3 tempos e o banner, e dar o nome. A criatura aparece no time.
4. Com o time cheio, um ovo pronto espera com o aviso.
5. Salvar, carregar e conferir o dia, os ovos e os aluguéis. Um save antigo abre no dia 1.

### Project Context Rules

- Typed GDScript, comentários `##` em pt-BR, UI em código e textos por `tr()`, testes gdUnit4 com literais pt-BR.
- Camadas: Caderno/telas 12, diálogo 15, combate 20, banners 28, debug 40.
- Guia "Foco e entrada em tela/menu novo".
- Só dados reais (sem 1d3).
- Sem commit sem pedido.
- Mover arquivo só pelo editor.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 3.2] (ACs e pergunta do clima)
- [Source: gdd.md#M2 — Ovos e criaturas] (chocagem de 1 a 10 dias, clima ou incubadora, 11 tipos, aluguel ou amizade)
- [Source: ux-designs/.../EXPERIENCE.md] ("Incubadora", "Nascimento de ovo" e o fluxo da Lia)
- [Source: game-architecture.md#Event System, #Debug Tools, #Project Structure]
- [Source: implementation-artifacts/epic-2-retro-2026-12-05.md] (dia mínimo na 3.2 e teste vermelho)
- [Source: implementation-artifacts/3-1-escolher-o-ovo-inicial.md] (`hatch_days`, `StarterEggs` e os adiados de `hatch_days` no save)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

Testes vermelhos, cada um rodado antes do código (retro do Epic 2, item 1):
- T1+T2 (`test_day_clock`, `test_egg_factory`): Parse Errors porque `CalendarState`, `DayClock`, `GameEvents`, `Hatchery` e `EggFactory` não existiam. Verde: 26 testes, com `test_content_db`. O teste do fixture de clima (`species_climate/`) foi escrito junto com a validação, sem rodada vermelha própria.
- T3 (`test_hatchery`): Parse Error, "Cannot find member ERR_ALREADY_RENTED…". Verde: 29 testes, com o `BalanceConfig`.
- T4 (`test_day_driver`): Parse Error, "Identifier DayDriver not declared". Verde: 5 testes.
- T5 (`test_incubator_ui`): Parse Error, "Preload file incubator_ui.tscn does not exist". Verde: 14 testes.
- T5 (`test_incubator_station`): Parse Error, "Preload file incubator_station.gd does not exist". Verde: 4 testes; com a tela, 18.
- T6: suíte inteira com 665 testes, 0 falhas e 0 órfãos (eram 622). Fumaças OK, hash `6dbc93124bba5bb80fe9ffd2192308f3` nas duas rodadas.

### Completion Notes List

- Análise de contexto concluída: guia do desenvolvedor criado.
- **Dia:**
  - O autoload `GameEvents` (depois do `GameState`) tem os sinais `day_advanced(day)` e `egg_hatched(egg, creature)`.
  - O `CalendarState` só tem `day`, e o `DayClock.advance` é puro.
  - O `DayDriver` (`scenes/main/`) une as peças: `next_day` avança o dia e emite o sinal; `apply_day` conta os ovos; `give_egg` dá o ovo de debug.
  - O `main.gd`, só no solo, liga o `day_advanced` a `apply_day`. As teclas N (`debug_day_next`) e G (`debug_give_egg`) só valem em build de debug, fora do combate e fora do multiplayer.
- **Ovo:**
  - `EggState` guarda espécie, dias e incubadora; `HatcheryState` guarda os ovos e os aluguéis. Os dois ficam no `PlayerData` com padrão e são garantidos por `Hatchery.ensure_state` no load e no jogo novo.
  - `EggFactory.from_species` usa o `hatch_days` da espécie (0 = sem ovo, null). A incubadora certa é o 1º tipo da espécie.
  - `CreatureData.hatch_climate` vale −1, e o validador recusa outro valor enquanto não houver clima (decisão 1).
- **Hatchery:** é puro e devolve a chave do motivo em cada recusa.
  - `rent`: tipo inválido ou já alugado. Grátis (decisão 2); o custo fica em `BalanceConfig.incubator_rent_cost = 50` ([ASSUMPTION]).
  - `place`: ovo de fora, pronto, não alugada, tipo errado, ocupada. O mesmo ovo pode mudar de incubadora.
  - `remove`.
  - `on_day_advanced`: conta na incubadora certa ou no clima certo, nunca negativo, e devolve só os que ficaram prontos agora.
  - `hatch_error` e `hatch`: não pronto, time cheio (decisão 4), nome (regra do `StarterEggs`). A criatura vem da `CreatureFactory`, com nome, vai para o time e o ovo sai.
- **Tela da incubadora:** CanvasLayer 12, com banner na camada 28.
  - Passos: LIST (ovos e dias, "Pronto!", "(time cheio)") → INCUBATOR (as 11, Alugar / Livre / Ocupada: espécie, Tirar da incubadora) → HATCHING (3 rachaduras desenhadas com `Tween` e o banner "OVO CHOCOU!" por 1,2 s) → NAME.
  - Ao confirmar o nome, emite `GameEvents.egg_hatched`.
  - Segue o guia de foco: foco guardado e devolvido, anel por passo, mouse sem roubar o campo do nome, `ui_cancel` (também no `LineEdit`, pelo `gui_input`), `blocks_player_movement`, largura relida a cada abertura. Fecha ao entrar em combate (`_close_bag_for_combat`).
  - Com a tela aberta, o Espaço não abre a bolsa.
- **Estação:** fica em `(grid_size − 3, 6)`, só no solo. Abre pelo clique de perto ou pela ação `interact` nova (E e botão X/□ do controle), a até 80 px, e não abre com outro menu aberto.
- **Ovo inicial:** continua nascendo na hora (decisão 3), sem mudança na 3.1.
- **Save antigo:** a tabela do `deferred-work.md` ganhou as linhas da 3.2 (`calendar`/`hatchery` e os campos de espécie copiados para a criatura).
- **Desvios:**
  1. Os comandos de debug são teclas (N, G), porque o console F1 não existe.
  2. O `DayDriver` mora em `scenes/main/`, não em `systems/`: ele emite o sinal do autoload e lê o `GameState`.
  3. Os nomes dos tipos na tela vêm de `INCUBATOR.TYPE_n` (com acento), não do `CreatureType.NAMES`, que não tem acento.
  4. O botão do controle do `interact` é o X/□ (índice 2), porque o Y/△ (3) já é do Intervir.
  5. (revisão) O AC 8 pede espaço para adornos: a tela não reserva lugar visível; a Story 3.3 cria o passo. Decisão do Project Lead.
  6. (revisão) `Hatchery.ensure_state` no lugar do `ensure_time_state` da arquitetura (cria calendário e incubadora juntos).
  7. (revisão) O nascimento começa ao escolher o ovo pronto na lista, sem um botão "Chocar" à parte.
  8. (revisão) O `DayDriver` só emite o sinal e conta os ovos; mora em `scenes/main/` por ler o `GameState` e emitir o autoload.
  9. (revisão) O teste de clima muda a espécie real (`lobo_negro_do_mar.hatch_climate`) e a devolve, em vez de uma fixture.
  10. (revisão) `CalendarState` em `resources/calendar/`, não em `resources/state/` da arquitetura (segue a pasta por domínio dos outros resources).
  11. (revisão) "Alugar" só aparece com um ovo escolhido, e só aluga o tipo desse ovo.
- **Revisão de código (2026-12-05):** 1 decisão, 10 correções, 5 adiados (no `deferred-work.md`). Corrigido:
  - a rachadura e o banner morrem ao fechar ou reabrir a tela (`_stop_hatching`), e o banner só aparece com a tela aberta;
  - o ovo pronto sai da incubadora e espera na mão; com o time cheio a tela abre o passo da incubadora para tirá-lo;
  - a estação só abre sem bolsa, curandeiro, aviso ou combate (`can_open`, tecla e clique), e o clique é marcado como tratado; o aviso fecha a incubadora;
  - N e G não valem com menu aberto, e G checa ovo nulo;
  - ovo de espécie que saiu do conteúdo: `HATCHERY.ERR_NO_SPECIES` com mensagem; falha do nascimento mostra `INCUBATOR.HATCH_FAILED`;
  - "Alugar" recusa um tipo que não serve para o ovo antes de alugar;
  - a célula da estação fica livre de cenário e de selvagem;
  - os ovos prontos no dia vão para o log;
  - testes novos (caminho animado, fechar no meio, custo 50 do `balance.tres`, save antigo de verdade em `tests/fixtures/saves/`) e o comentário do `player.gd` corrigido.
  674 testes, hash das fumaças inalterado.

### File List

- `project.godot` (M): autoload `GameEvents`; ações `debug_day_next`, `debug_give_egg` e `interact`
- `common/game_events.gd` (A)
- `common/content_db.gd` (M): validação de `hatch_climate`
- `resources/calendar/calendar_state.gd` (A)
- `resources/egg/egg_state.gd` (A)
- `resources/egg/hatchery_state.gd` (A)
- `resources/player/player.gd` (M): `calendar` e `hatchery`
- `resources/creature/creature.gd` (M): `hatch_climate`
- `resources/balance/balance_config.gd` (M): `incubator_rent_cost`
- `data/balance/balance.tres` (M): `incubator_rent_cost`
- `data/localization/ui.csv` (M): chaves `INCUBATOR.*` e `HATCHERY.*` (e o `ui.pt_BR.translation` regenerado)
- `systems/calendar/day_clock.gd` (A)
- `systems/eggs/egg_factory.gd` (A)
- `systems/eggs/hatchery.gd` (A)
- `scenes/main/day_driver.gd` (A)
- `scenes/main/incubator_station.gd` (A)
- `scenes/main/main.gd` (M): dia, debug, estação, fechar no combate, Espaço
- `scenes/player/player.gd` (M): `Hatchery.ensure_state` no load e no jogo novo
- `scenes/incubator/incubator_ui.gd` (A)
- `scenes/incubator/incubator_ui.tscn` (A)
- `tests/fixtures/content/species_climate/clima_inexistente.tres` (A)
- `tests/common/test_content_db.gd` (M)
- `tests/systems/calendar/test_day_clock.gd` (A)
- `tests/systems/eggs/test_egg_factory.gd` (A)
- `tests/systems/eggs/test_hatchery.gd` (A)
- `tests/scenes/test_day_driver.gd` (A)
- `tests/scenes/test_incubator_ui.gd` (A)
- `tests/scenes/test_incubator_station.gd` (A)
- `_bmad-output/implementation-artifacts/deferred-work.md` (M): regras de save antigo da 3.2
- `tests/fixtures/saves/player_antes_da_3_2.tres` (A): save antigo de verdade (revisão)
- `_bmad-output/project-context.md` (M): a incubadora na camada 12 (revisão)
- Arquivos `.uid` gerados pelo reimport para os scripts novos.

### Change Log

- 2026-12-05: Story 3.2 implementada: dia mínimo e `GameEvents`, ovos, `Hatchery` com aluguel, incubadora, contagem e clima (regra pronta, sem clima no jogo), tela da incubadora com nascimento e nome, estação no overworld e as teclas de debug N/G. 665 testes, hash das fumaças inalterado. Status: review.
- 2026-12-05: Revisão de código: 10 correções aplicadas e o espaço dos adornos declarado como desvio. 674 testes, hash das fumaças inalterado. Status: done.
