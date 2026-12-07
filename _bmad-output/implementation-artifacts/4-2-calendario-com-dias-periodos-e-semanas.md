---
baseline_commit: 58391a5f0c4485afd0a7fde669df8d5e849410c2
---

# Story 4.2: Calendário com dias, períodos e semanas

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want que o tempo passe por manhã, tarde e noite,
so that a rotina tenha ritmo.

## Acceptance Criteria

1. **Período avança (FR32).** Dado o autoload `Calendar` com o estado em `CalendarState`, quando uma atividade termina (nesta story: a chamada `Calendar.advance_period(data)`), o período avança manhã → tarde → noite → manhã do dia seguinte, e `GameEvents.period_changed(day, period)` é emitido uma vez por passo.
2. **O dia continua a chocar os ovos.** Ao virar o dia, `GameEvents.day_advanced(day)` é emitido (o mesmo sinal da Story 3.2) e os ovos da chocadeira contam **uma** vez, sem depender do `main.tscn` (item adiado da revisão da 3.2).
3. **Semana e mês.** O Dia 1 é uma Segunda. A semana tem 7 dias e o mês tem 28 (4 semanas exatas). Ao entrar nos dias 8, 15, 22, 29… `GameEvents.week_started(week)` é emitido. O jogo novo (Dia 1) e o load **não** emitem.
4. **Faixa do calendário (UX-DR5).** No overworld (solo), a faixa no canto superior direito mostra a data grande ("Dia 3"), o mês e o dia da semana ("Mês 1 · Qua"), o ícone do período (sol nascente, sol, lua) e, logo abaixo, as moedas. O campo da cota semanal fica reservado: 4 bolinhas vazias, preenchidas pela história das aulas (4.5/4.6). As moedas mostram 0 até a 4.9 (campo reservado). A faixa se atualiza a cada `period_changed` e some durante o combate.
5. **Banner "NOVA SEMANA" (UX-DR14).** No `week_started`, aparece um banner com corte diagonal (estilo Persona), "NOVA SEMANA" + "Semana N", que some sozinho em ~1,2 s, sem pegar input nem foco.
6. **Save.** O período vai no save JSON (`calendar.period`). Save sem o campo (4.1) abre na manhã; valor inválido cai na manhã. Sem subir o `save_version`.
7. **Debug.** Em build de debug, no solo, sem combate e sem menu aberto (mesmas guardas de hoje): **P** avança 1 período; **N** vai até a manhã do dia seguinte passando por todos os períodos (cada um emite `period_changed`).
8. Testes gdUnit4 das regras puras, do serviço (ordem dos sinais, ovos contados uma vez, N passando pelos períodos), do save e dos textos da faixa; suíte inteira verde e fumaças com o mesmo hash.

## Tasks / Subtasks

- [x] **T1. Regras puras do calendário** (AC: 1, 3)
  - [x] Teste vermelho primeiro: `tests/systems/calendar/test_calendar_rules.gd`.
  - [x] `CalendarState`: `enum Period { MANHA, TARDE, NOITE }` e `@export var period: int = Period.MANHA` (valor novo sempre no fim do enum). Atualizar o comentário do topo.
  - [x] `systems/calendar/calendar_rules.gd` (`class_name CalendarRules`, `RefCounted`, só `static`): constantes `DAYS_PER_WEEK := 7`, `DAYS_PER_MONTH := 28`, `PERIOD_COUNT := 3`; `week_of(day)` (dia 1–7 = 1), `weekday_of(day)` (0 = Seg … 6 = Dom), `month_of(day)`, `day_of_month(day)` (1..28), `is_week_start(day)` (true no 8, 15… e **false no 1**), `advance_period(calendar) -> Dictionary` que muta o estado e devolve `{"day_changed": bool, "week_started": bool}`.
  - [x] `DayClock.advance` passa a também voltar o período para a manhã (comentário atualizado). Os testes atuais do `test_day_clock.gd` continuam verdes.
- [x] **T2. Sinais e autoload `Calendar`** (AC: 1, 2, 3)
  - [x] Teste vermelho: `tests/systems/calendar/test_calendar_service.gd`.
  - [x] `GameEvents`: `signal period_changed(day: int, period: int)` e `signal week_started(week: int)`; comentário do topo atualizado.
  - [x] `systems/calendar/calendar.gd` (**sem** `class_name`, porque o nome do autoload é `Calendar`), registrado no `project.godot` logo depois do `GameEvents`. Serviço **sem estado próprio**: tudo opera no `CalendarState` do `PlayerData` recebido (padrão `GameState.player` quando `data == null`; sem jogador = não faz nada e devolve sem erro).
  - [x] `advance_period(data: PlayerData = null) -> void`: `Hatchery.ensure_state(data)`; `CalendarRules.advance_period`; se o dia virou: conta os ovos com `Hatchery.on_day_advanced(data.hatchery)` (loga cada ovo pronto em `"eggs"`, como o `main.gd` faz hoje) e emite `day_advanced(day)`; se a semana começou, emite `week_started(week)`; por fim emite `period_changed(day, period)`. **Ordem fixa:** `day_advanced` → `week_started` → `period_changed` (documentar no `##`).
  - [x] `advance_to_next_day(data: PlayerData = null) -> int`: chama `advance_period` até o dia mudar (da manhã são 3 passos, da noite 1) e devolve o dia novo. Cada passo emite o seu `period_changed` (a 4.4 não pode perder beat de período pulado).
  - [x] Leitores para a UI e o log: `day()`, `period()`, `week()`, `weekday()`, `month()`, `day_of_month()`, `period_name()` (texto via `tr`), todos com `data` opcional.
  - [x] Log `"calendar"` em INFO a cada período ("Dia %d, %s").
- [x] **T3. Tirar a contagem dos ovos da cena** (AC: 2)
  - [x] `DayDriver.next_day(data)` delega para `Calendar.advance_to_next_day(data)` e devolve o dia (o teste `test_next_day_advances_and_emits_once` continua: `[2]` em `day_advanced`).
  - [x] `main.gd`: **remover** o `GameEvents.day_advanced.connect(_on_day_advanced)` e o `_on_day_advanced` (senão os ovos contam duas vezes). O `DayDriver.apply_day` fica para os testes atuais ou é removido junto com o teste dele (escolher um, sem deixar código morto sem uso e sem teste).
  - [x] Teste: um ovo incubado conta 1 dia por virada, e `advance_to_next_day` a partir da manhã conta só 1 dia.
- [x] **T4. Save** (AC: 6)
  - [x] Teste vermelho em `tests/systems/save/test_save_serializer.gd`: ida e volta com `day = 9`, `period = NOITE`; dicionário sem `period` → MANHA; `period` = 7, `-1`, `"x"`, `null` → MANHA.
  - [x] `SaveSerializer.player_to_dict`: `"calendar": {"day": …, "period": …}`; `player_from_dict`: `period` pelo `_int` com faixa 0..2 (fora → 0). Sem migração nem `CURRENT_VERSION` novo: chave nova opcional com padrão (comentar o porquê).
- [x] **T5. Faixa do calendário** (AC: 4)
  - [x] Teste vermelho: `tests/scenes/test_calendar_strip.gd` (textos via função estática, com literais pt-BR).
  - [x] `scenes/hud/calendar_strip.gd` (`class_name CalendarStrip`, `extends CanvasLayer`, `layer = 5`, montada em código em `_build_ui()`): painel `night-900` `#141a2e` ancorado no canto superior direito com margem de 16 px, corte diagonal à esquerda (polígono no `_draw` de um `Control`), data grande, linha "Mês 1 · Qua", ícone do período desenhado no `_draw` em `star-gold` `#f2c14e` (sol nascente = meio círculo + raios; sol = círculo + raios; lua = crescente), cota com 4 bolinhas vazias desenhadas (sem glifo de fonte) e, abaixo, "Moedas: 0".
  - [x] `static func texts(calendar: CalendarState, coins: int) -> Dictionary` com `date`, `subtitle`, `period`, `coins`, para o teste. `refresh(data)` público; conecta `GameEvents.period_changed` (desconecta no `_exit_tree`).
  - [x] Tudo com `MOUSE_FILTER_IGNORE` (a faixa não pega clique nem foco). `queue_redraw()` depois de mudar o ícone.
  - [x] Moedas: `const RESERVED_COINS := 0` com `##` dizendo que a 4.9 (`EconomyState`) liga o valor.
  - [x] `main.gd`: cria a faixa só no solo (junto da incubadora/estábulo); `visible = false` onde `in_combat = true` (l. ~547) e `true` onde volta a `false` (l. ~593).
- [x] **T6. Banner "NOVA SEMANA"** (AC: 5)
  - [x] `scenes/hud/week_banner.gd` (`class_name WeekBanner`, `extends CanvasLayer`, `layer = 28`, a camada dos banners): faixa diagonal atravessando a tela (polígono), "NOVA SEMANA" grande em `star-gold` e "Semana {week}"; entra deslizando, fica e sai com `Tween`, `DURATION := 1.2` s no total, e se libera (`queue_free`) no fim, emitindo `finished`.
  - [x] **Sem** fundo STOP e sem leitura de tecla: é transitório e não modal (a regra de "tela por cima" é para telas que pedem confirmação). Todos os `Control` com `MOUSE_FILTER_IGNORE`; não muda o foco.
  - [x] `main.gd` (solo): conecta `GameEvents.week_started` e instancia o banner se não houver outro na tela (não empilha). Desconecta ao sair da cena.
  - [x] Teste: o banner se libera sozinho depois da duração (aguardar com `await get_tree().create_timer(...)` ou o `finished`), e o texto do subtítulo é "Semana 2".
- [x] **T7. Debug e textos** (AC: 7, 4, 5)
  - [x] Ação nova `debug_period_next` no Input Map (tecla **P**, `physical_keycode` 80, padrão do `debug_day_next`). Teste no `test_day_driver.gd` (`test_debug_actions_exist`).
  - [x] `main.gd`: P chama `Calendar.advance_period(GameState.player)` dentro do mesmo bloco de guardas do N/G/H; o N continua via `DayDriver.next_day`. Logs na categoria `"calendar"`.
  - [x] Chaves novas no `data/localization/ui.csv` (pt_BR preenchido, en/it vazios, LF), e reimportar o `ui.pt_BR.translation`: `CALENDAR.DATE` "Dia {day}", `CALENDAR.SUBTITLE` "Mês {month} · {weekday}", `CALENDAR.WEEKDAY_0`..`_6` "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom", `CALENDAR.PERIOD_0`..`_2` "Manhã", "Tarde", "Noite", `CALENDAR.QUOTA` "Cota", `CALENDAR.COINS` "Moedas: {coins}", `CALENDAR.NEW_WEEK` "NOVA SEMANA", `CALENDAR.WEEK_N` "Semana {week}".
- [x] **T8. Fechamento** (AC: 8)
  - [x] Suíte inteira verde, 0 órfãos; fumaças (`tools/smoke/run_smokes.ps1`) com o mesmo hash da 4.1 (`6dbc93124bba5bb80fe9ffd2192308f3`): nenhuma luta muda.
  - [x] Debug Log com os vermelhos de cada tarefa; File List; tabela de save antigo do `deferred-work.md` ganha a linha da 4.2 (`calendar.period` ausente → manhã); marcar como resolvido o adiado da 3.2 ("A contagem dos ovos só acontece com o `main.tscn` carregado").
  - [x] Atualizar o teste manual do Epic 4 (seção abaixo) se algo mudar.

### Review Findings

Code review de 2026-12-07 (Blind Hunter, Edge Case Hunter, Acceptance Auditor).

- [x] [Review][Patch] Banner "NOVA SEMANA" fica por cima do combate se a luta começar nos 1,2 s dele: o `_enter_combat` esconde só a faixa (liberar o `_week_banner` lá) [scenes/main/main.gd:129]
- [x] [Review][Patch] "Moedas: 0" fica fora do painel (y = 108, painel até 104), sem fundo, ilegível em chão claro: dar um fundo `night-900` às moedas, logo abaixo da faixa [scenes/hud/calendar_strip.gd:128]
- [x] [Review][Patch] Faixa ignora o `day`/`period` do `period_changed` e relê `GameState.player`: montar o texto a partir dos argumentos do sinal [scenes/hud/calendar_strip.gd:86]
- [x] [Review][Patch] Faixa conecta o sinal no `_ready` e desconecta no `_exit_tree`: conectar no `_enter_tree` (sai e volta da árvore sem perder a atualização) [scenes/hud/calendar_strip.gd:62]
- [x] [Review][Patch] Cores de texto da faixa fora dos tokens do DESIGN.md (`text-light #f2ecdd`, `muted #9aa3bf`) [scenes/hud/calendar_strip.gd:17]
- [x] [Review][Patch] `var _period := CalendarState.Period.MANHA` infere enum e recebe int (aviso INT_AS_ENUM): declarar `int`; mover `_last_*` para o topo [scenes/hud/calendar_strip.gd:24]
- [x] [Review][Patch] Banner monta a UI no `setup()`, não num `_build_ui()`, e cai em largura fixa -1280 fora da árvore: separar `_build_ui()` e exigir a árvore (assert) [scenes/hud/week_banner.gd:21]
- [x] [Review][Patch] `TranslationServer.translate` em métodos de instância: usar `tr()` (fica só no `texts()` estático) [scenes/hud/calendar_strip.gd:121, scenes/hud/week_banner.gd:31]
- [x] [Review][Patch] Callbacks de `draw` fora do padrão `_on_<emissor>_<evento>` (`_draw_panel`, `_draw_period_icon`, `_draw_quota_dots`, `_draw_band`) [scenes/hud/calendar_strip.gd, scenes/hud/week_banner.gd]
- [x] [Review][Patch] Duas regras de virar o dia (`DayClock.advance` e `CalendarRules.advance_period`): o `CalendarRules` reusa o `DayClock`; comentário do `DayClock` desatualizado ("quem chama emite day_advanced") [systems/calendar/day_clock.gd:3, systems/calendar/calendar_rules.gd:50]
- [x] [Review][Patch] `CalendarRules.PERIOD_COUNT` sem uso: usar na validação do período do save [systems/save/save_serializer.gd:48]
- [x] [Review][Patch] Variável local `day` sombreia o método `day()` do autoload (SHADOWED_VARIABLE) [systems/calendar/calendar.gd:17]
- [x] [Review][Patch] Comentário do `Hatchery` ainda diz que a cena (main.gd) escuta o `day_advanced` [systems/eggs/hatchery.gd:4]
- [x] [Review][Patch] Teste da faixa: o primeiro `period_changed` não prova o handler (o `_ready` já fez o refresh com o mesmo estado) [tests/scenes/test_calendar_strip.gd]
- [x] [Review][Patch] Teste do serviço restaura `GameState.player` no corpo, não no `after_test` [tests/systems/calendar/test_calendar_service.gd:115]
- [x] [Review][Patch] Teste do banner: conectar `finished` antes do `setup` e garantir liberação (auto_free) se o tween não terminar [tests/scenes/test_week_banner.gd:31]
- [x] [Review][Patch] Arquivos `.gd` novos com CRLF no working tree (regra: LF) [systems/calendar/*.gd, scenes/hud/*.gd, tests novos]
- [x] [Review][Defer] `week_started` emitido durante o combate se perde (sem fila) [scenes/main/main.gd:130] — deferred: hoje P/N são bloqueados em combate; a 4.4 decide
- [x] [Review][Defer] Faixa e banner não reagem à troca de idioma em runtime [scenes/hud/calendar_strip.gd:121] — deferred: não há troca de idioma em runtime (Opções/Settings)
- [x] [Review][Defer] P/N funcionam com a bolsa aberta (a bolsa não entra em `blocks_player_movement`) e o banner cobre a bolsa [scenes/main/main.gd:146] — deferred, pre-existing (lacuna da 3.2)

## Dev Notes

### Decisões do Project Lead (confirmadas em 2026-12-07)

1. **Mês de 28 dias.** O Dia 1 é Segunda; o mês tem 4 semanas exatas. A faixa mostra "Dia N" (dia do mês) e "Mês M · Qua". A virada do mês (dia 29, 57…) é o gatilho da mesada (4.9) e da carta dos pais (4.10); esta story só oferece `CalendarRules.month_of`/`day_of_month`, sem sinal de mês (quem precisar cria o `month_started` na story dele).
2. **Avanço só por debug nesta story.** P = próximo período; N = manhã do dia seguinte. A saída/volta da região (4.3) e as aulas (4.5) chamam `Calendar.advance_period()` nas stories delas.
3. **Moedas: campo reservado mostrando 0.** A 4.9 cria o `EconomyState` e liga o valor na faixa.

### Estado atual do código (ler antes de mexer)

- **`resources/calendar/calendar_state.gd`:** só `@export var day: int = 1`. O comentário já prevê a 4.2 estender o mesmo estado sem migrar.
- **`systems/calendar/day_clock.gd`:** `DayClock.advance(calendar)` soma 1 ao dia. Testado em `tests/systems/calendar/test_day_clock.gd` (manter verde).
- **`scenes/main/day_driver.gd`:** `next_day` (ensure_state + `DayClock.advance` + emite `day_advanced`), `apply_day` (`Hatchery.on_day_advanced`), `give_egg`, `give_adornment`. Testado em `tests/scenes/test_day_driver.gd` (espera `[2]` em `day_advanced` no `next_day`).
- **`scenes/main/main.gd`:**
  - l. ~101–106: só no solo, conecta `GameEvents.day_advanced` → `_on_day_advanced` (l. ~172, conta os ovos via `DayDriver.apply_day` e loga "Ovo pronto"), cria a incubadora e o estábulo.
  - l. ~112–137 (`_unhandled_input`): bloco de debug com guardas `OS.is_debug_build()`, sem multiplayer, sem combate, com jogador, sem nó no grupo `blocks_player_movement` e sem `_overworld_dialog_open()`. N/G/H vivem aí. **P entra no mesmo bloco.**
  - `in_combat = true` (l. ~547) e `in_combat = false` (l. ~593): lugares para esconder/mostrar a faixa.
- **`common/game_events.gd`:** só `day_advanced(day)` e `egg_hatched(egg, creature)`.
- **`systems/eggs/hatchery.gd`:** `ensure_state(data)` cria `calendar`/`hatchery` se faltarem (l. ~12); `on_day_advanced(state, climate = -1) -> Array[EggState]` devolve os ovos que ficaram prontos.
- **`systems/save/save_serializer.gd` l. 24 e 40–42:** grava/lê só `calendar.day` (mínimo 1). Usar o mesmo `_int`/`_dict` para o período.
- **`project.godot`:** autoloads `Log, ContentDB, GameState, GameEvents, SaveManager, NetworkManager, LitManager`. O `Calendar` entra depois do `GameEvents` (depende dele e do `Log`). Ações de debug `debug_day_next` (N, 78), `debug_give_egg`, `debug_give_adornment`.
- **`common/log.gd`:** a categoria `"calendar"` já existe na lista fixa.
- **Modelo de banner:** `scenes/combat/level_up_banner.gd` (camada 28, montado em código, textos por `tr`). O da semana é diferente: **não** espera input e some sozinho.
- **Não há** HUD no overworld hoje, nem fonte/tema do projeto: evitar glifos especiais (●○☀☾) e desenhar os ícones e as bolinhas no `_draw` (ver adiado da 3.1 sobre fallback de fonte).

### Arquitetura e padrões

- D3: serviços em autoload **sem estado próprio**; o estado salvo fica no `CalendarState` dentro do `PlayerData`. [Source: game-architecture.md#State Management (D3)]
- Event System: `signal period_changed(day: int, period: int)` é o exemplo literal da arquitetura; nomes no passado; processamento síncrono. [Source: game-architecture.md#Event System]
- P2 (Beats agendados, 4.4) vai escutar `period_changed`: por isso o N não pode pular períodos sem emitir. `fired_beats` **não** entra nesta story (4.4).
- `systems/` nunca importa `scenes/`: o `Calendar` chama `Hatchery` (systems) direto, e não o `DayDriver` (scenes). Isso acopla o calendário aos ovos de propósito: a contagem precisa da `PlayerData` certa e tem que ser testável sem a cena (o sinal só leva o dia).
- Camadas: HUD da faixa em 5 (abaixo da bolsa 10 e das estações 12); banner em 28 (tabela da arquitetura e do project-context).
- O período é enum salvo como int: valor novo sempre no fim.
- Multiplayer: no coop não passa tempo (decisão da 3.2). Nem a faixa nem o banner são criados com rede ativa; o `Calendar` só avança quando alguém chama.

### Desvios previstos

- O "campo da cota" e as moedas são só visuais (reservados) até a 4.5/4.6 e a 4.9.
- O ícone de beat pendente na faixa (UX-DR5/UX-DR21) é da 4.4.
- O console F1 (`period next`, `day set N`) e o overlay F3 continuam fora; as teclas P e N fazem o papel deles.
- A faixa ainda não some em cutscene (não há cutscenes; 4.4 / E6).
- A trilha por período (MusicDirector) fica para o épico de áudio.

### Teste manual (lista do fim do Epic 4)

1. Jogo novo: a faixa mostra "Dia 1", "Mês 1 · Seg", ícone de sol nascente, 4 bolinhas vazias e "Moedas: 0"; nenhum banner.
2. P três vezes: tarde (sol), noite (lua), e "Dia 2 · Ter" de manhã. Um ovo incubado conta 1 dia.
3. N até o Dia 8: o banner "NOVA SEMANA / Semana 2" aparece ~1,2 s e não bloqueia andar nem abrir a bolsa.
4. Entrar em combate: a faixa some; ao sair, volta.
5. Salvar à noite, carregar: continua à noite, no mesmo dia.
6. Com a bolsa, a incubadora ou o estábulo abertos, P e N não fazem nada.

### Project Structure Notes

- Novos: `systems/calendar/calendar_rules.gd`, `systems/calendar/calendar.gd`, `scenes/hud/calendar_strip.gd`, `scenes/hud/week_banner.gd` (pasta `scenes/hud/` nova), testes `tests/systems/calendar/test_calendar_rules.gd`, `tests/systems/calendar/test_calendar_service.gd`, `tests/scenes/test_calendar_strip.gd`, `tests/scenes/test_week_banner.gd`. Versionar os `.gd.uid` de cada `.gd` novo.
- Alterados: `resources/calendar/calendar_state.gd`, `systems/calendar/day_clock.gd`, `common/game_events.gd`, `scenes/main/day_driver.gd`, `scenes/main/main.gd`, `systems/save/save_serializer.gd`, `project.godot` (autoload + ação P), `data/localization/ui.csv` + `ui.pt_BR.translation`, testes de `day_clock`, `day_driver`, `save_serializer`, `deferred-work.md`.
- Classes novas usadas pela cena entram por `preload` quando o cache do `class_name` atrasar (regra do Lit/project-context).

### Project Context Rules

- GDScript tipado em tudo (`:=`, retornos, `Array[T]`), Tab, UTF-8, LF; comentários `##` em pt-BR com o porquê.
- UI montada em código (`_build_ui()`); sem `Theme`/hierarquia no editor.
- Textos para o jogador só por `tr("DOMINIO.CHAVE")` com chaves no `ui.csv`; nenhuma string literal em UI nova. Testes comparam com literais pt-BR.
- Nada de `randi()`/`randf()` (não há sorteio nesta story).
- Números de balanceamento ficam no `BalanceConfig`; 7/28/3 são estrutura do calendário (constantes do `CalendarRules`), e 1,2 s é constante de UX do banner.
- `Log.info("calendar", ...)`; nada de log em `_process`.
- Teste vermelho antes do código, com a falha no Debug Log (vale também para correções da revisão).
- Toda luta sem aluno continua idêntica: o hash das fumaças é o oráculo.
- Sem commit sem pedido; um PR novo por story (branch `feat/4-2-calendario`).
- Ao entregar sem testar em execução, dizer isso.
- Comando dos testes: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests`.

### Previous Story Intelligence (4.1)

- O serializador usa `_int`/`_dict`/`_str` tolerantes: valor de tipo errado cai no padrão; números do JSON voltam `float` (converter com `int()`). Seguir o mesmo para `period`.
- Chaves novas do save: a 4.1 combinou que cada story põe a sua chave no dicionário e só sobe a versão se o formato mudar de forma incompatível. Chave opcional com padrão não precisa de migração.
- Reimportar o `.translation` depois de editar o `ui.csv` (a 4.1 e a 3.5 tiveram de fazer isso).
- No teste de tela, checar flags/saída da árvore em vez de `assert_signal` depois de a tela ser liberada (lição da revisão da 4.1).

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 4.2] (AC), FR32, UX-DR5, UX-DR14
- [Source: game-architecture.md#State Management (D3)], #Event System, #P2 Beats Agendados, #Debug Tools
- [Source: gdds/gdd-school-tamers-2026-11-28/gdd.md#Calendário] (períodos e atividades), semana de 7 dias com 4 aulas
- [Source: ux-designs/ux-school-tamers-2026-11-29/DESIGN.md#Components] (faixa do calendário), #Layout & Spacing, #Shapes (cortes diagonais); EXPERIENCE.md#Game Feel (banners ~1,2 s)
- [Source: implementation-artifacts/deferred-work.md] adiado da 3.2 (contagem dos ovos fora da cena)
- [Source: implementation-artifacts/epic-3-retro-2026-12-06.md] (4.2 passa a emitir o `day_advanced`)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (planejamento e revisão); `dev-simples` (Haiku) em T1+T4; `dev-medio` (Sonnet) em T2+T3+T7 e T5+T6.

### Debug Log References

- T1/T4 vermelho: `test_calendar_rules.gd` e `test_save_serializer.gd` não compilaram (`CalendarRules` não declarado; sem `CalendarState.Period`). Depois: `tests/systems/calendar` 20/20, `tests/systems/save` 46/46, suíte 863 verdes.
- T2/T3/T7 vermelho: `test_calendar_service.gd` não compilou (`Calendar` não declarado); a asserção de `debug_period_next` entrou antes da ação e caiu no mesmo vermelho. Depois: suíte 872 verdes, 0 órfãos.
- T5/T6 vermelho: `test_calendar_strip.gd` não compilou (`CalendarStrip` não declarado). O `test_week_banner.gd` foi escrito antes do código, mas não rodou em vermelho separado.
- T8 (revisão do Opus): suíte inteira com 880 casos, 0 erros, 0 falhas, 0 órfãos. Fumaças "OK", hash `6dbc93124bba5bb80fe9ffd2192308f3` nas duas rodadas (igual à 4.1).
- Revisão (2026-12-07), vermelhos antes das correções (retro do Epic 3, item 3): `test_calendar_strip.gd` com 1 erro e 6 falhas. `period_changed(9, NOITE)` não mudou a faixa (continuava em "Dia 2"/"Tarde"); depois de sair e voltar à árvore, a faixa não atualizava ("Dia 1"); o fundo das moedas não existia (acesso em Nil). Os itens de texto, nome, cor, LF e comentário não têm vermelho (sem comportamento novo). O item 1 (banner liberado ao entrar em combate) não tem teste automatizado: falta harness do overworld.
- Revisão, verde: suíte com 882 casos, 0 falhas, 0 órfãos (conferida pelo Opus). Fumaças "OK", hash `6dbc93124bba5bb80fe9ffd2192308f3`.
- O `ERROR: Failed loading resource: user://test_saves/slot_3.import.tres` no log é do teste do `.tres` quebrado da 4.1 (esperado, não falha).

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- **Regras:** `CalendarRules` (static, puro). O Dia 1 é segunda, a semana tem 7 dias e o mês 28. O `is_week_start` é falso no Dia 1, então o jogo novo e o load não mostram banner. O `DayClock.advance` também volta para a manhã.
- **Serviço:** o autoload `Calendar` (`systems/calendar/calendar.gd`) não tem estado próprio e opera no `PlayerData` recebido (padrão: `GameState.player`). A ordem dos sinais é fixa: `day_advanced` → `week_started` → `period_changed`. O `advance_to_next_day` passa por todos os períodos e emite cada um, para a 4.4 não perder beat.
- **Ovos:** a contagem saiu do `main.gd` e foi para o `Calendar` (adiado da 3.2 resolvido). O `DayDriver.apply_day` foi removido com os testes dele; o `DayDriver.next_day` delega para o `Calendar`.
- **Save:** o `calendar.period` entrou no JSON como chave opcional com padrão (manhã), sem subir o `save_version`.
- **UI:** a `CalendarStrip` (camada 5) mostra "Dia N", "Mês M · Seg", o ícone do período desenhado, a cota com 4 bolinhas vazias e "Moedas: 0" (`RESERVED_COINS`, que a 4.9 liga). Ela some no combate. O `WeekBanner` (camada 28) dura 1,2 s, não pega input nem foco, só aparece um por vez e nunca em combate.
- **Debug:** P avança um período e N vai à manhã do dia seguinte, com as mesmas guardas de antes. Os logs usam a categoria `calendar`.
- **Não testado em execução:** o layout da faixa e do banner (posição, tamanho dos textos, ícone e faixa diagonal) não foi conferido no jogo. Fica para o teste manual do fim do Epic 4.
- Revisão: 17 correções aplicadas (banner liberado ao entrar em combate, moedas com fundo próprio, faixa monta o texto pelos argumentos do sinal e conecta no `_enter_tree`, cores do DESIGN.md, `_build_ui()` no banner, `tr()`, nomes `_on_*_draw`, `CalendarRules` reusa o `DayClock`, `PERIOD_COUNT` na validação do save, testes mais firmes, LF). 3 itens adiados no `deferred-work.md`.

### File List

- `resources/calendar/calendar_state.gd` (M)
- `systems/calendar/calendar_rules.gd` (+ `.uid`) (A)
- `systems/calendar/calendar.gd` (+ `.uid`) (A)
- `systems/calendar/day_clock.gd` (M)
- `systems/save/save_serializer.gd` (M)
- `systems/eggs/hatchery.gd` (M, comentário — revisão)
- `common/game_events.gd` (M)
- `scenes/main/day_driver.gd` (M)
- `scenes/main/main.gd` (M)
- `scenes/hud/calendar_strip.gd` (+ `.uid`) (A)
- `scenes/hud/week_banner.gd` (+ `.uid`) (A)
- `project.godot` (M: autoload `Calendar`, ação `debug_period_next`)
- `data/localization/ui.csv` (M), `data/localization/ui.pt_BR.translation` (M, reimportado)
- `tests/systems/calendar/test_calendar_rules.gd` (+ `.uid`) (A)
- `tests/systems/calendar/test_calendar_service.gd` (+ `.uid`) (A)
- `tests/scenes/test_calendar_strip.gd` (+ `.uid`) (A)
- `tests/scenes/test_week_banner.gd` (+ `.uid`) (A)
- `tests/scenes/test_day_driver.gd` (M)
- `tests/systems/save/test_save_serializer.gd` (M)
- `_bmad-output/implementation-artifacts/deferred-work.md` (M)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (M)

### Change Log

- 2026-12-07: Story 4.2 implementada (calendário com períodos e semanas, autoload `Calendar`, faixa e banner "NOVA SEMANA", período no save). Status → review.
- 2026-12-07: Code review: 17 correções aplicadas, 3 adiadas, 9 descartadas. Status → done.
