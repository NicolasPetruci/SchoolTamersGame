---
baseline_commit: a99de86
---

# Story 4.3: Hub da escola, saída e volta

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want andar pela ilha e sair para a região,
so that a escola seja o meu lar.

## Acceptance Criteria

1. **Hub da escola.** Uma cena nova `scenes/school/school_hub.tscn` é o mapa da ilha-escola (sem criaturas selvagens). Nela o jogador acessa os 11 lugares: salas, incubadoras, estábulo, loja, cantina, dormitório, observatório, biblioteca, pátio, arenas e direção. Incubadoras, estábulo e dormitório funcionam; o cais leva à região. Os lugares sem conteúdo ainda (salas, loja, cantina, observatório, biblioteca, pátio, arenas, direção) mostram um aviso curto na voz do caderno de que ainda estão fechados.
2. **Jogo novo e load começam no hub.** A escolha do ovo e o carregar da tela de slots abrem o hub (não mais o `main.tscn`). No load o aluno aparece no dormitório (o save só acontece lá).
3. **O `main.tscn` vira a região provisória** (até o litoral do Epic 5): sem incubadora, sem estábulo e sem curandeiro, com um ponto de volta para a escola. O multiplayer continua indo direto para ele, sem mudança.
4. **Saída (FR33).** Usar o cais pede confirmação e leva à região. A saída não muda o relógio: a exploração acontece no período atual. Só 1 exploração por dia: tentar sair de novo no mesmo dia mostra o aviso e não sai.
5. **Volta (FR33).** Usar o ponto de volta na região leva ao hub (no cais) e avança 1 período pela exploração e, em dia sem aula, mais 1 pela viagem de volta. Até a 4.5 todo dia conta como sem aula (um gancho só, `TravelRules.has_class_today`). Exemplo: sai de manhã → volta à noite.
6. **Dormitório (FR39).** É o único lugar que cura tudo (time e estábulo) e salva (3 slots). O curandeiro da região e o "Salvar Jogo" da bolsa saem do jogo.
7. **Skills ativas só na escola.** O botão do repertório na bolsa só aparece no hub.
8. **Derrota na exploração (FR40).** Perder uma luta na região (solo) leva o aluno ao dormitório na manhã do dia seguinte, com o time curado, e um aviso diz que ele perdeu o resto do dia.
9. **Transição diegética (UX-DR15).** Ir e voltar da região (e a volta pela derrota) passa por uma transição diegética curta (página do caderno virando / "a ilha plana"), nunca spinner, que sobrevive à troca de cena.
10. Testes gdUnit4 das regras puras (viagem, tempo, uma exploração por dia, derrota), do save do novo campo, do diálogo de escolha (foco e tela por cima) e das células do hub; suíte inteira verde e fumaças com o mesmo hash.

## Tasks / Subtasks

- [x] **T1. Regras puras da viagem** (AC: 4, 5, 8)
  - [x] Teste vermelho primeiro: `tests/systems/exploration/test_travel_rules.gd`.
  - [x] `CalendarState`: `@export var last_exploration_day: int = 0` (0 = nunca explorou). Comentário do topo atualizado.
  - [x] `systems/exploration/travel_rules.gd` (`class_name TravelRules`, `RefCounted`, só `static`, `##` em pt-BR):
    - `has_class_today(calendar) -> bool`: `false` até a 4.5 (comentário: o `ScheduleGenerator` da 4.5 liga aqui).
    - `can_leave(calendar) -> Dictionary` `{ok, error}`: erro `"travel.already_explored"` quando `last_exploration_day == calendar.day`.
    - `mark_left(calendar)`: grava `last_exploration_day = calendar.day`.
    - `return_steps(calendar) -> int`: 1 + (0 se `has_class_today`, senão 1).
  - [x] Serviço sem nó para aplicar a volta e a derrota, no autoload `Calendar` ou numa classe `systems/exploration/exploration.gd` (`class_name Exploration`, static): `leave(data) -> Dictionary` (usa `can_leave` + `mark_left`), `come_back(data)` (chama `Calendar.advance_period(data)` `return_steps` vezes), `faint(data)` (`Calendar.advance_to_next_day(data)` + `Stable.heal_all(data.inventory)`). Testar: sai de manhã → volta à noite do mesmo dia; sai à noite → volta à tarde do dia seguinte (o dia vira e os ovos contam uma vez); segunda saída no mesmo dia falha; no dia seguinte pode; `faint` à tarde do dia 3 → manhã do dia 4 com o time e o estábulo curados.
- [x] **T2. Save do novo campo** (AC: 4)
  - [x] Teste vermelho em `tests/systems/save/test_save_serializer.gd`: ida e volta com `last_exploration_day = 5`; sem a chave → 0; valor negativo/texto/nulo → 0.
  - [x] `SaveSerializer`: `"calendar": {"day", "period", "last_exploration_day"}`; chave opcional com padrão, sem subir o `save_version` (mesmo padrão do `period` na 4.2).
- [x] **T3. Diálogo de escolha (base para dormitório, cais e volta)** (AC: 1, 4, 6)
  - [x] Teste vermelho: `tests/scenes/test_choice_dialog.gd`.
  - [x] `scenes/common/choice_dialog.gd` (`class_name ChoiceDialog`, `extends CanvasLayer`, camada 15, a do diálogo): `open(text: String, options: Array[String])`, sinal `chosen(index: int)` (-1 = cancelado). Montado em código. Segue **as duas listas** do project-context: guia de foco (foco no primeiro botão, anel de foco, mouse = foco, `ui_cancel` fecha com -1, devolve o foco) e "tela por cima de outra" (fundo `Control` com `MOUSE_FILTER_STOP`, tecla lida no `_input` com `set_input_as_handled()`, `gui_release_focus()` ao abrir). Entra no grupo `blocks_player_movement` e no `OVERWORLD_DIALOG_GROUP` enquanto aberto.
  - [x] Também serve para um aviso de um botão só (`options = ["OK"]`).
  - [x] Testes: foco inicial, anel (primeiro e último dão a volta), `ui_cancel` pelo `get_viewport().push_input` emite -1 e fecha, fundo STOP, grupos ao abrir e fechar.
- [x] **T4. Lugares da escola e o hub** (AC: 1, 2, 6, 7)
  - [x] `scenes/school/school_place.gd` (`class_name SchoolPlace`, `StaticBody2D`, no molde do `IncubatorStation`: clique de perto ou `interact` de perto, `can_open: Callable`, `INTERACT_DISTANCE`), com `place_id: StringName` e o nome desenhado/rotulado por `tr("SCHOOL.PLACE.<ID>")`. Arte simples desenhada (porta/placa), `LitReceiver.shared_material()`.
  - [x] `scenes/school/school_hub.tscn` (só o nó raiz) + `school_hub.gd`: chão iso próprio (cor de pedra/pátio, sem pedras/árvores sorteadas), avatar (`player.tscn`), bolsa, faixa do calendário e banner da semana, teclas de debug N/P/G/H (mesmas guardas de hoje), iluminação Lit. As 11 células dos lugares numa tabela `const PLACES` (id → célula). Reaproveitar o código do `main.gd` onde der (chão iso, `_grid_to_iso`, faixa/banner, bolsa, guardas de tela aberta), extraindo um helper comum se ficar duplicado (ex.: `scenes/common/iso_map.gd`), sem mudar o comportamento da região.
  - [x] Incubadora e estábulo: as estações (`IncubatorStation`, `StableStation`) e as telas saem do `main.gd` e vão para o hub, com as mesmas guardas (`_can_open_station`, `_station_ui_open`).
  - [x] Dormitório: `ChoiceDialog` com "Descansar" (cura tudo: `Stable.heal_all`, aviso "Descansei. Todas as criaturas estão bem."), "Salvar" (abre a `SaveSlotsUI` em modo SAVE com a posição do dormitório) e "Cancelar". Descansar não gasta período.
  - [x] Lugares fechados: `ChoiceDialog` de um botão com "{lugar}: ainda está fechado. Volto aqui outro dia." (`SCHOOL.PLACE_CLOSED`).
  - [x] Spawn: jogo novo no pátio/centro; load no dormitório (ignorar a `overworld_position` do save para o lugar, que pode ser do mapa antigo; manter o campo no arquivo); volta da região no cais.
  - [x] Testes (`tests/scenes/test_school_hub.gd`): as 11 células são distintas e dentro da grade; dois lugares quaisquer ficam a mais de `2 × INTERACT_DISTANCE` (o E de perto de um não abre outro, como no `test_station_cells`); as 11 chaves `SCHOOL.PLACE.*` traduzem para o literal pt-BR.
- [x] **T5. Viagem entre as cenas e transição** (AC: 2, 4, 5, 8, 9)
  - [x] `GameState`: guardar o jogador entre as cenas. O `player.gd` hoje cria um `PlayerData` novo quando não há load: acrescentar o caso "chegando de viagem" (ex.: `GameState.travel_arrival: StringName` com `&"region"`, `&"school_dock"`, `&"school_dorm"`), que reaproveita o `GameState.player` sem rodar o jogo novo. Jogo novo e load continuam iguais. Teste da função de decisão do `player.gd` (ou do `GameState`), sem cena.
  - [x] `GameState.at_school() -> bool` (em memória, não vai para o save: só se salva na escola). O hub marca escola; a região marca fora.
  - [x] `scenes/common/travel_transition.gd` (`class_name TravelTransition`, `CanvasLayer`, camada 28): cobre a tela com o papel do caderno e um texto curto (ex.: "A ilha plana até a região…", "De volta à escola.", "Acordei no dormitório…"), troca a cena no meio e sai depois. Adicionado à **raiz** (`get_tree().root`) para sobreviver ao `change_scene_to_file`; sem spinner; `MOUSE_FILTER_STOP` enquanto cobre (nada clica por baixo durante a troca); libera-se sozinho. Duração total curta (~1 s, constante).
  - [x] Cais (hub): `ChoiceDialog` "Sair para a região? A exploração gasta este período." Sim → `Exploration.leave`; se falhar, aviso "Já explorei hoje. Amanhã eu saio de novo." (`TRAVEL.ALREADY_EXPLORED`); se ok, transição → `main.tscn` com chegada `&"region"`.
  - [x] Ponto de volta (região): um `SchoolPlace` `&"dock_return"` na célula do antigo curandeiro (`grid_size - 3, 3`). `ChoiceDialog` "Voltar para a escola?" Sim → `Exploration.come_back` → transição → hub com chegada `&"school_dock"`.
  - [x] Derrota (região, solo): o `_faint` do `main.gd` passa a chamar `Exploration.faint(GameState.player)` e a transição → hub com chegada `&"school_dorm"` e o aviso `TRAVEL.FAINTED` no hub ("Desmaiei na exploração e acordei no dormitório. Perdi o resto do dia.").
  - [x] `egg_choice.gd` (l. ~164) e `save_slots.gd` (l. ~145) passam a abrir o `school_hub.tscn`.
- [x] **T6. A região sem escola** (AC: 3, 6, 7)
  - [x] `main.gd`: remover o curandeiro (`_spawn_healer_npc`, `_show_heal_confirmation`, `_on_heal_confirmed`, e o `healer_npc.gd` se ficar sem uso, com o `.uid`), a incubadora, o estábulo e as telas deles; o `_heal_team` vira o `Stable.heal_all` dentro do `Exploration.faint`.
  - [x] **Não mudar o sorteio do cenário e dos selvagens:** as células reservadas em `_spawn_scenery` e excluídas em `_find_wild_spawn_position` (centro, `(2, grid_size - 2)`, `(grid_size - 3, 3)`, `(grid_size - 4, 3)`, `_incubator_cell()`, `_stable_cell()`) **continuam as mesmas** (vire constantes de células reservadas com um `##` explicando que mudam o `Dice.world` e o hash das fumaças). O ponto de volta usa a célula `(grid_size - 3, 3)`.
  - [x] Faixa do calendário e banner continuam na região (solo); as teclas de debug de tempo e de ovo (N/P/G/H) ficam **só no hub** (o tempo não passa explorando).
  - [x] `test_station_cells.gd`: mover/adaptar para o hub (`test_school_hub.gd`) e para a célula do ponto de volta.
  - [x] Multiplayer e o `main.tscn` aberto direto (fumaças) seguem funcionando: sem `GameState` de viagem, a região se monta como hoje.
- [x] **T7. Bolsa: sem save, repertório só na escola** (AC: 6, 7)
  - [x] Teste vermelho (cena da bolsa): sem botão "Salvar Jogo"; o botão do repertório some com `GameState.at_school() == false` e aparece com `true`.
  - [x] `bag_ui.gd`: remover o "Salvar Jogo" e o `_open_save_slots` (o `save_slots_scene` sai se ficar sem uso); `_can_open_repertoire` também exige `GameState.at_school()`.
- [x] **T8. Textos e fechamento** (AC: 1, 4, 5, 6, 8, 9, 10)
  - [x] Chaves novas no `ui.csv` (pt_BR, en/it vazios, LF) e reimportar o `.translation`:
    - `SCHOOL.PLACE.CLASSROOMS` "Salas", `.INCUBATORS` "Incubadoras", `.STABLE` "Estábulo", `.SHOP` "Loja do Teo", `.CANTEEN` "Cantina", `.DORM` "Dormitório", `.OBSERVATORY` "Observatório", `.LIBRARY` "Biblioteca", `.COURTYARD` "Pátio", `.ARENAS` "Arenas", `.PRINCIPAL` "Direção", `.DOCK` "Cais", `.DOCK_RETURN` "Volta à escola";
    - `SCHOOL.PLACE_CLOSED` "{place}: ainda está fechado. Volto aqui outro dia.";
    - `DORM.TITLE` "Dormitório", `DORM.REST` "Descansar", `DORM.SAVE` "Salvar", `DORM.RESTED` "Descansei. Todas as criaturas estão bem.";
    - `TRAVEL.LEAVE_PROMPT` "Sair para a região? A exploração gasta este período.", `TRAVEL.RETURN_PROMPT` "Voltar para a escola?", `TRAVEL.ALREADY_EXPLORED` "Já explorei hoje. Amanhã eu saio de novo.", `TRAVEL.DEPARTING` "A ilha plana até a região…", `TRAVEL.ARRIVING` "De volta à escola.", `TRAVEL.FAINTED` "Desmaiei na exploração e acordei no dormitório. Perdi o resto do dia.";
    - `COMMON.YES` "Sim", `COMMON.NO` "Não", `COMMON.CANCEL` "Cancelar", `COMMON.OK` "OK" (se ainda não existirem chaves equivalentes: procurar antes no `ui.csv` e reusar).
  - [x] Suíte inteira verde, 0 órfãos; fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3` (nenhuma luta muda). Se o hash mudar, parar e explicar por quê antes de seguir.
  - [x] Debug Log com os vermelhos; File List; linha da 4.3 na tabela de save antigo do `deferred-work.md` (`calendar.last_exploration_day` ausente → 0; posição do save ignorada no load: o aluno aparece no dormitório).

### Review Findings

Code review de 2026-12-07 (Blind Hunter, Edge Case Hunter, Acceptance Auditor).

- [x] [Review][Patch] (Decisão do Project Lead: contar o dia da volta) Ao voltar, `last_exploration_day` passa a ser o dia da chegada: quem sai à noite do dia N e volta na tarde de N+1 só sai de novo em N+2 [systems/exploration/exploration.gd]
- [x] [Review][Patch] (Decisão do Project Lead: bloquear) Sair com o time todo caído é recusado com aviso na voz do caderno, sem gastar a saída do dia [systems/exploration/travel_rules.gd, scenes/school/school_hub.gd]
- [x] [Review][Patch] Luta começa com o `ChoiceDialog` aberto (esbarrão de selvagem e tecla C não olham diálogo/viagem); o diálogo segue vivo e come `ui_accept`/`ui_cancel` do combate [scenes/main/main.gd:315]
- [x] [Review][Patch] `_on_return_dialog_chosen` não confere `in_combat`: um Enter na luta vira "Sim", avança 2 períodos e troca de cena no meio do combate [scenes/main/main.gd:171]
- [x] [Review][Patch] Banner "NOVA SEMANA" se perde quando a volta ou a derrota vira a semana (nasce na região e morre na troca de cena): mostrar no hub depois da chegada [scenes/common/overworld_ui.gd:72, scenes/main/main.gd:175]
- [x] [Review][Patch] Tela de slots aberta pelo dormitório não bloqueia o avatar nem as teclas de debug N/P/G/H [scenes/school/school_hub.gd:121, scenes/save_slots/save_slots.gd]
- [x] [Review][Patch] Bolsa sem guarda de diálogo/viagem na região, e no hub abre por baixo da transição de chegada [scenes/main/main.gd:128, scenes/school/school_hub.gd:186]
- [x] [Review][Patch] `GameState.at_school` não volta a falso ao sair do hub; a região só marca falso no solo [common/game_state.gd:11, scenes/school/school_hub.gd:111]
- [x] [Review][Patch] `start_place` dá prioridade à chegada sobre o load (o `entry_for` faz o contrário); jogo novo e load não limpam `travel_arrival` [scenes/school/school_hub.gd:83]
- [x] [Review][Patch] Comentário do `has_class_today` invertido (dia de aula gasta 1 período a MENOS na volta) [systems/exploration/travel_rules.gd:10]
- [x] [Review][Patch] Faltam testes dos handlers: dormitório (Descansar cura, Salvar abre os slots), cais (recusa e transição), ponto de volta (`come_back` + chegada), derrota (chegada no dormitório + aviso) e `ui_accept` do `ChoiceDialog` pelo `push_input` [tests/scenes]
- [x] [Review][Patch] Testes com literal pt-BR não fixam o locale (`set_locale("pt_BR")` e restaurar) [tests/scenes/test_school_hub.gd, tests/scenes/test_travel_transition.gd]
- [x] [Review][Patch] `test_bag_has_no_save_button` só procura o literal "Salvar Jogo" [tests/scenes/test_bag_ui_school.gd]
- [x] [Review][Patch] `_open_choice` e a montagem do chão duplicados entre hub e região: extrair helper comum (T4) [scenes/school/school_hub.gd:250, scenes/main/main.gd:183]
- [x] [Review][Patch] Constantes reservadas da região dependem do `grid_size` do `main.tscn` (12) sem teste da cena [tests/scenes/test_region_cells.gd]
- [x] [Review][Patch] Texto longo no `ChoiceDialog` sem `autowrap` alarga o painel (`TRAVEL.FAINTED`) [scenes/common/choice_dialog.gd:202]
- [x] [Review][Patch] Handler `_show_fainted_notice` fora do padrão `_on_<emissor>_<evento>`; comentário do `OverworldUi` cita o aviso antigo removido [scenes/school/school_hub.gd:276, scenes/common/overworld_ui.gd]

## Dev Notes

### Decisões do Project Lead (confirmadas em 2026-12-07)

1. **Hub novo + `main.tscn` vira a região.** Cena nova `scenes/school/school_hub` com os 11 lugares e sem selvagens. O `main.tscn` é a região provisória até o litoral do Epic 5. Incubadora e estábulo mudam para o hub. Jogo novo e load começam no hub. O multiplayer continua indo direto para a região.
2. **Curandeiro e "Salvar Jogo" da bolsa saem.** Cura completa e save só no dormitório; na região, só itens.
3. **Tempo:** a exploração é o período da saída (sair não mexe no relógio; os encontros por período do Epic 5 usam o período atual). Na volta: +1 (a exploração) e, em dia sem aula, +1 (a viagem). Sai de manhã → volta à noite. 1 exploração por dia.
4. **Derrota:** acorda no dormitório na manhã do dia seguinte, com o time curado (dormiu na escola). Substitui o desmaio perto do curandeiro.

### Estado atual do código (ler antes de mexer)

- **`scenes/main/main.gd` (813 linhas)** — o único mapa hoje:
  - `_ready` (l. ~92): luz, chão, avatar (`_place_player` no centro, ou `_setup_multiplayer_players`), bolsa, curandeiro, e no solo incubadora, estábulo, faixa e `week_started`; no solo ou host, selvagens, cenário e timer.
  - `_unhandled_input` (l. ~138): bolsa (Espaço, exceto com estação aberta), combate de debug (C), e o bloco de debug N/P/G/H com as guardas (`OS.is_debug_build()`, sem rede, sem combate, com jogador, sem `blocks_player_movement`, sem `_overworld_dialog_open()`).
  - Estações: `_spawn_incubator_station`/`_spawn_stable_station` (l. ~169–199), `_incubator_cell` `(grid_size - 3, 6)`, `_stable_cell` `(grid_size - 6, grid_size - 2)`, `_station_ui_open`, `_can_open_station`, `_overworld_dialog_open`.
  - Curandeiro: `_spawn_healer_npc` (l. ~245, célula `(grid_size - 3, 3)`), `_show_heal_confirmation`, `_on_heal_confirmed`, `_heal_team` (→ `Stable.heal_all`), `_show_notice` (aviso modal com literal "OK" — modelo antigo, sem foco).
  - `_faint` (l. ~362): cura e põe o avatar ao lado do curandeiro com aviso literal. Chamado no fim do combate solo com `Outcome.DERROTA` (l. ~640).
  - `_spawn_scenery` (l. ~709) reserva células e sorteia com `Dice.world`; `_find_wild_spawn_position` (l. ~693) também pula as células das estações. **Mexer nessas listas muda o hash das fumaças.**
  - `_build_ground` (l. ~774), `_grid_to_iso` (l. ~804), `_place_player` (l. ~809).
- **`scenes/player/player.gd` (l. ~50–90):** avatar remoto sai cedo; com `SaveManager.pending_load_data` usa o save e a posição; senão é jogo novo (aluno pendente, ovo inicial, poções, tocha, `Hatchery.ensure_state`); por fim `GameState.register_player(data)`. **Falta o caso "chegando de viagem"**, senão cada troca de cena cria um jogo novo.
- **`common/game_state.gd`:** `player`, `pending_student`, `pending_starter`, `register_player`.
- **`scenes/bag_ui/bag_ui.gd`:** "Salvar Jogo" (l. ~155, literal) → `_open_save_slots` (l. ~216) → `SaveSlotsUI.open_for_save(_get_player_position)`; repertório com `_can_open_repertoire` (l. ~191: sem combate, sem troca forçada, com aluno, sem `active_skills_locked`).
- **`scenes/save_slots/save_slots.gd` l. ~145:** o LOAD troca para `main.tscn`. **`scenes/egg_choice/egg_choice.gd` l. ~164:** o jogo novo troca para `main.tscn`.
- **`scenes/main/incubator_station.gd` / `stable_station.gd`:** estações paradas, `INTERACT_DISTANCE := 80.0`, `can_open: Callable`, abrem com clique de perto ou `interact`. Modelo para o `SchoolPlace`.
- **`tests/scenes/test_station_cells.gd`:** usa células do `main.gd` (estábulo, incubadora, curandeiro). Muda com esta story.
- **Fumaças (`tools/smoke/*.gd`):** instanciam o `main.tscn` direto, sem `GameState` de viagem, e precisam do mesmo hash.
- **Calendário (4.2):** `Calendar.advance_period(data)`, `Calendar.advance_to_next_day(data)` (conta os ovos, emite os sinais), `CalendarRules`, `CalendarStrip` (camada 5), `WeekBanner` (camada 28).
- **`Stable.heal_all(inventory)`** cura time e estábulo.

### Arquitetura e padrões

- Estrutura: `scenes/school/` (hub da ilha), `systems/exploration/` (regras sem UI). [Source: game-architecture.md#Project Structure, E4 → `scenes/school/`]
- `systems/` não importa `scenes/`: `TravelRules`/`Exploration` não conhecem cenas; quem troca de cena é a camada de cena (hub, região, transição).
- Estado salvo no `CalendarState` (D3); "estar na escola" é estado de execução (o save só acontece na escola, então o load sempre começa nela).
- Camadas: diálogo 15 (`ChoiceDialog`), banners/transição 28, faixa 5, bolsa 10, estações 12.
- UI montada em código; textos por `tr()`; tudo jogável só com o controle (`interact`, `ui_accept`, `ui_cancel`).
- Base comum de tela modal (retro do Epic 3, item 2, "antes da 4.7"): o `ChoiceDialog` é a primeira peça; escrevê-lo de forma reaproveitável (sem herdar ainda das telas antigas).

### Desvios previstos

- Os 8 lugares sem conteúdo só avisam que estão fechados: aulas (4.5), loja (4.9), cantina, observatório, biblioteca (4.8/4.10), pátio, arenas (Epic 8/9) e direção entram nas stories deles.
- A região é provisória (o mapa 12×12 de hoje); o litoral, os ninhos e os encontros por período são do Epic 5.
- O beat pendente durante a exploração é da 4.4 (o `GameState.at_school()` já fica pronto para ela).
- Sem aulas até a 4.5: `has_class_today` sempre falso, então a volta sempre gasta o período seguinte.
- O aviso modal antigo do `main.gd` (`_show_notice`) pode continuar para os avisos da região que não mudam nesta story; o aviso da derrota vai para o hub com o `ChoiceDialog`.

### Teste manual (lista do fim do Epic 4)

1. Jogo novo: depois do ovo, o aluno aparece no pátio do hub; a faixa mostra Dia 1, manhã.
2. Andar até cada um dos 11 lugares: incubadoras e estábulo abrem as telas; os 8 fechados mostram o aviso; o E perto de um não abre outro.
3. Dormitório: "Descansar" cura; "Salvar" grava um slot. A bolsa não tem mais "Salvar Jogo".
4. Cais de manhã: confirma, transição de página, chega na região; a faixa continua "manhã"; o repertório não aparece na bolsa.
5. Ponto de volta: transição, chega no cais do hub à noite do mesmo dia; tentar sair de novo: "Já explorei hoje…".
6. Perder uma luta na região: transição, acorda no dormitório na manhã seguinte, time curado, aviso de que perdeu o resto do dia.
7. Carregar o save do passo 3: aparece no dormitório.
8. Multiplayer (host + cliente): continua indo para a região e lutando como antes.

### Project Structure Notes

- Novos: `systems/exploration/travel_rules.gd`, `systems/exploration/exploration.gd` (se não ficar no `Calendar`), `scenes/common/choice_dialog.gd`, `scenes/common/travel_transition.gd`, `scenes/school/school_place.gd`, `scenes/school/school_hub.gd` + `.tscn`, talvez `scenes/common/iso_map.gd`; testes `tests/systems/exploration/test_travel_rules.gd` (+ `test_exploration.gd`), `tests/scenes/test_choice_dialog.gd`, `tests/scenes/test_school_hub.gd`, teste da bolsa. Versionar os `.gd.uid`.
- Alterados: `resources/calendar/calendar_state.gd`, `systems/save/save_serializer.gd`, `common/game_state.gd`, `scenes/player/player.gd`, `scenes/main/main.gd`, `scenes/bag_ui/bag_ui.gd`, `scenes/save_slots/save_slots.gd`, `scenes/egg_choice/egg_choice.gd`, `data/localization/ui.csv` + `.translation`, `tests/scenes/test_station_cells.gd` (movido/adaptado), `tests/systems/save/test_save_serializer.gd`, `deferred-work.md`.
- Removidos (se ficarem sem uso): `scenes/main/healer_npc.gd` (+ `.uid`).
- Mover arquivos só pelo editor do Godot (preserva os `.uid`); se for preciso mover as estações para `scenes/school/`, preferir deixá-las onde estão nesta story.

### Project Context Rules

- GDScript tipado, Tab, UTF-8, **LF**; `##` em pt-BR com o porquê; handlers `_on_<emissor>_<evento>`.
- UI em código (`_build_ui()`), textos por `tr("DOMINIO.CHAVE")`, nenhuma string literal em UI nova; testes com literais pt-BR.
- Tela nova: guia de foco + regra de "tela por cima de outra" (fundo STOP, tecla no `_input`, `gui_release_focus`, só abre sem outra tela, testes pelo `push_input`).
- Todo controle novo tem binding de teclado e de controle (reusar `interact`, `ui_accept`, `ui_cancel`).
- `Dice.world` para qualquer sorteio do overworld; nada de `randi()`.
- Classes novas usadas por cena entram por `preload`.
- Teste vermelho antes do código (também nas correções da revisão), com a falha no Debug Log.
- Toda luta sem aluno continua idêntica: hash das fumaças.
- Sem commit sem pedido; um PR novo por story (branch `feat/4-3-hub-escola`). Ao entregar sem testar em execução, dizer isso.
- Comandos: testes `addons\gdUnit4\runtest.cmd --godot_binary "D:\Softwares\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --ignoreHeadlessMode -c -a res://tests`; import `... --headless --path . --import`; fumaças `tools/smoke/run_smokes.ps1 -Godot <mesmo binário>`.

### Previous Story Intelligence (4.2)

- O `Calendar` não tem estado; recebe o `PlayerData`. Use `Calendar.advance_period(data)` repetido para a volta (cada passo emite o seu `period_changed`; os ovos contam na virada).
- A faixa do calendário monta o texto pelos argumentos do sinal e conecta no `_enter_tree`; o banner da semana é liberado ao entrar em combate. Nas duas cenas (hub e região) a faixa e o banner precisam do mesmo comportamento: extrair o código do `main.gd` em vez de copiar.
- Revisão da 4.2 achou: comentários desatualizados, CRLF nos arquivos novos, testes que não provam o handler, `GameState.player` restaurado no corpo do teste. Evitar desde o começo.
- Adiado da 4.2: P/N funcionam com a bolsa aberta (a bolsa não entra em `blocks_player_movement`). Não é desta story, mas o `ChoiceDialog` entra no grupo.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 4.3] (AC), FR33, FR39, FR40, UX-DR15
- [Source: gdds/.../gdd.md#Calendário] (uma exploração por dia; dia sem aula: a volta consome o período seguinte)
- [Source: ux-designs/.../EXPERIENCE.md] Hub da escola (11 lugares; save e cura só no dormitório; sair pelo cais), voz do caderno nos erros
- [Source: game-architecture.md#Project Structure] (`scenes/school/`, `systems/exploration/`), #State Management (D3)
- [Source: _bmad-output/project-context.md] guia de foco e "tela por cima de outra"
- [Source: implementation-artifacts/4-2-calendario-com-dias-periodos-e-semanas.md] (Calendar, faixa, banner)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (planejamento e revisão); `dev-simples` (Haiku) em T1+T2; `dev-medio` (Sonnet) em T3+T7 e em T4+T5+T6+T8.

### Debug Log References

- T1/T2 vermelho: `tests/systems/exploration` não compilou (`Exploration` e `TravelRules` não declarados); `test_save_serializer.gd` com 4 erros ("Invalid access to property 'last_exploration_day'"). Depois: 910 verdes (com T3/T7).
- T3/T7 vermelho: descoberta falhou (`choice_dialog.gd` não existe, tipo `ChoiceDialog` não achado). O vermelho comportamental do `test_bag_ui_school.gd` não rodou separado. Depois: `tests/scenes` 276/276.
- T4–T6 vermelho: os 4 testes novos (`test_travel_arrival`, `test_travel_transition`, `test_school_hub`, `test_region_cells`) não compilaram (`TravelArrival` não declarado; constantes `RESERVED_*`, `SchoolHub`, `SchoolPlace`, `TravelTransition` ausentes).
- Fechamento (conferido pelo Opus): suíte com 931 casos, 0 falhas, 0 órfãos. Fumaças "OK", hash `6dbc93124bba5bb80fe9ffd2192308f3` nas duas rodadas. Execução headless de `school_hub.tscn` e `main.tscn` (`--quit-after 300`) sem SCRIPT ERROR.
- Verificação extra com scripts descartáveis (fora do projeto): jogo novo no pátio, 12 lugares, dormitório com 3 botões, lugar fechado, cais marca o dia e troca para a região; na região, chegada em (8,3) com o mesmo `PlayerData`, ponto de volta avança 2 períodos e chega no cais do hub com `at_school` verdadeiro; chegada `school_dorm` abre o aviso da derrota.
- Revisão (17 patches, `dev-medio`): vermelho de compilação (`TravelRules.ERR_TEAM_EXHAUSTED`, `mark_returned()`, `has_living_team()`, `ChoiceDialog.MAX_TEXT_WIDTH`, `OverworldUi.open_choice()`/`cancel_dialogs()`/`bag_toggle_allowed()` e `scenes/common/iso_map.gd` ausentes). Os testes de fluxo da região precisaram de `multiplayer_peer = null` (o `OfflineMultiplayerPeer` padrão era lido como multiplayer). Depois (conferido pelo Opus): 986 casos, 0 falhas, 0 órfãos; fumaças OK com hash `6dbc93124bba5bb80fe9ffd2192308f3` nas duas rodadas; arquivos em LF.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- **Regras:** `TravelRules` (`has_class_today` falso até a 4.5, `can_leave`, `mark_left`, `return_steps`) e `Exploration` (`leave`, `come_back`, `faint`) sem nó. `CalendarState.last_exploration_day` no save como chave opcional.
- **Viagem:** `TravelArrival.entry_for` decide jogo novo, load ou viagem no `player.gd` (reaproveita o `GameState.player`). `TravelTransition` (camada 28, na raiz, ~1 s, fundo STOP) troca a cena por baixo do papel do caderno.
- **Hub:** `scenes/school/school_hub` (grade 18×18, sem sorteio), 11 lugares + cais. Incubadoras e estábulo com as estações de antes; dormitório [Descansar, Salvar, Cancelar]; 8 lugares fechados com aviso. Load no dormitório, jogo novo no pátio, volta no cais. Debug N/P/G/H só no hub.
- **Região (`main.tscn`):** sem curandeiro, estações e debug de tempo; ponto de volta na célula do antigo curandeiro; derrota → `Exploration.faint` + transição ao dormitório. As células reservadas viraram constantes e o sorteio do `Dice.world` não mudou (hash igual).
- **UI comum:** `ChoiceDialog` (camada 15, guia de foco + tela por cima) e `OverworldUi` (faixa, banner e combate) usados pelas duas cenas.
- **Bolsa:** sem "Salvar Jogo"; repertório só com `GameState.at_school()`.
- **`IsoGrid.bounds_size`:** estado estático de execução para o avatar ficar preso na grade certa (18 no hub, 12 na região); o hub restaura no `_exit_tree` e a região põe 12 no `_ready`.
- Chaves extras além da lista da T8: `TRAVEL.WAKING` (texto da transição da derrota) e `REGION.TEAM_EXHAUSTED` (aviso do time sem forças, que citava o curandeiro).
- **Não testado em execução com janela:** visual, câmera, legibilidade das placas, transição, foco/controle e clique reais, Lit; load real pela tela de slots, salvar pelo dormitório, derrota de ponta a ponta e multiplayer com 2 instâncias. Ficam para o teste manual do fim do Epic 4.
- Banner da semana na volta/derrota: resolvido na revisão (`GameState.pending_week_banner` + `OverworldUi.defer_banners`; o hub mostra depois da transição).
- Sem teste automatizado (fica para o teste manual do Epic 4): troca de cena real do LOAD em `save_slots`, `set_at_school(false)` no caminho multiplayer da região, ordem real `_exit_tree`/`_ready` na troca de cena.

### File List

- `resources/calendar/calendar_state.gd` (M)
- `systems/save/save_serializer.gd` (M)
- `systems/exploration/travel_rules.gd`, `exploration.gd`, `travel_arrival.gd` (+ `.uid`) (A)
- `common/game_state.gd` (M), `common/iso_grid.gd` (M)
- `scenes/common/choice_dialog.gd`, `overworld_ui.gd`, `travel_transition.gd` (+ `.uid`) (A)
- `scenes/school/school_hub.gd`, `school_hub.tscn`, `school_place.gd` (+ `.uid`) (A)
- `scenes/main/main.gd` (M), `scenes/main/incubator_station.gd` (M), `scenes/main/stable_station.gd` (M)
- `scenes/main/healer_npc.gd` (+ `.uid`) (D)
- `scenes/player/player.gd` (M), `scenes/bag_ui/bag_ui.gd` (M), `scenes/egg_choice/egg_choice.gd` (M), `scenes/save_slots/save_slots.gd` (M)
- `data/localization/ui.csv` (M), `data/localization/ui.pt_BR.translation` (M, reimportado)
- Testes novos: `tests/systems/exploration/test_travel_rules.gd`, `test_exploration.gd`, `test_travel_arrival.gd`; `tests/scenes/test_choice_dialog.gd`, `test_bag_ui_school.gd`, `test_school_hub.gd`, `test_region_cells.gd`, `test_travel_transition.gd` (+ `.uid`) (A)
- Testes alterados: `tests/systems/save/test_save_serializer.gd`, `tests/scenes/test_repertoire_ui.gd` (M)
- `tests/scenes/test_station_cells.gd` (+ `.uid`) (D, substituído por `test_school_hub.gd` e `test_region_cells.gd`)
- Revisão: `scenes/common/iso_map.gd` (+ `.uid`) (A); `tests/scenes/test_overworld_ui.gd`, `test_iso_map.gd`, `test_school_hub_flow.gd`, `test_region_flow.gd` (+ `.uid`) (A); `tests/scenes/test_save_slots.gd`, `test_egg_choice.gd` (M)
- `_bmad-output/implementation-artifacts/deferred-work.md` (M), `sprint-status.yaml` (M)

### Change Log

- 2026-12-07: Story 4.3 implementada (hub da escola, saída e volta com transição, dormitório como único lugar de cura e save, derrota acorda no dormitório). Status → review.
- 2026-12-07: Code review: 17 patches aplicados (dia da volta conta, saída bloqueada com time caído, guardas de diálogo/combate/viagem, banner pendente, helpers comuns). Status → done.
