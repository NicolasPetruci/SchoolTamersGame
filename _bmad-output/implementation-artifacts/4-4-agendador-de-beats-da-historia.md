---
baseline_commit: 888dcad
---

# Story 4.4: Agendador de beats da história

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want que a história aconteça em dias certos,
so that a semana tenha eventos marcantes.

## Acceptance Criteria

1. **Beat como dado.** `StoryBeatData` (`resources/story/story_beat_data.gd`) tem `id`, `day`, `period`, `cutscene_id`, `title_key`, `text_key`, `requires_beats`, `blocks_period` e `retry_next_day`. Os beats ficam em `data/story/beats/<id>.tres`, carregados e validados pelo `ContentDB` (id snake_case, dia ≥ 1, período válido, `requires_beats` só com ids que existem).
2. **Disparo na escola.** O autoload `StoryDirector` escuta `GameEvents.period_changed`. Quando o (dia, período) novo corresponde a um beat que ainda não disparou e cujos `requires_beats` já dispararam, e o aluno está na escola (`GameState.at_school()`), a cena do beat toca na hora. O id vai para `fired_beats`, o `Log` registra `story` "Beat <id> disparado (dia N, período)" e `GameEvents.beat_triggered(beat_id)` é emitido.
3. **Beat pendente na exploração (UX-DR21).** Se o aluno está fora da escola, o beat vai para `pending_beats` (sem disparar). A faixa do calendário mostra o ícone de carta com "Algo aconteceu na escola". Ao chegar no hub, depois da transição e do aviso de derrota (se houver), os pendentes tocam um por vez, na ordem em que ficaram pendentes, e o ícone some.
4. **Reagendamento (`retry_next_day`).** `StoryDirector.resolve_beat(data, beat_id, won)`: com `won == false` e `retry_next_day`, o beat sai de `fired_beats` e volta a valer no dia seguinte, no mesmo período (`beat_retry_days[id] = dia + 1`). Sem `retry_next_day`, ou com `won == true`, nada muda.
5. **Save.** `fired_beats`, `pending_beats` e `beat_retry_days` vão no save como chaves opcionais do `calendar`, sem subir o `save_version`. Um save sem elas abre com tudo vazio.
6. **Cena provisória.** Até existir o executor de cutscenes (Epic 10), "tocar a cena" é um `ChoiceDialog` do overworld com o título e o texto do beat (`tr(title_key)` + `tr(text_key)`) e um botão "Continuar". O `cutscene_id` fica guardado no dado para o Epic 10.
7. **Beat de demonstração.** Um beat de exemplo (`data/story/beats/`) permite ver o fluxo no jogo no teste manual do fim do Epic 4. O texto é provisório e o Epic 10 o substitui.
8. Testes gdUnit4: regras de correspondência (dia, período, já disparado, `requires_beats`, reagendado), disparo na escola, pendente fora dela e tocado na chegada, `resolve_beat`, save e load dos três campos (e save antigo sem eles), validação do `ContentDB`, ícone da faixa e fila do hub. Suíte inteira verde e fumaças com o mesmo hash.

## Tasks / Subtasks

- [x] **T1. Dado e regras puras** (AC: 1, 2, 4)
  - [x] Teste vermelho primeiro: `tests/systems/story/test_story_rules.gd`.
  - [x] `resources/story/story_beat_data.gd` (`class_name StoryBeatData`, `Resource`, `@export`s do AC 1; `period` usa `CalendarState.Period`; `requires_beats: Array[StringName]`).
  - [x] `CalendarState`: `@export var fired_beats: Array[StringName] = []`, `@export var pending_beats: Array[StringName] = []`, `@export var beat_retry_days: Dictionary = {}` (`StringName`/`String` → `int`). Atualizar o comentário do topo (Story 4.4).
  - [x] `systems/story/story_rules.gd` (`class_name StoryRules`, `RefCounted`, só `static`):
    - `day_of(beat, calendar) -> int`: `beat_retry_days.get(id, beat.day)`.
    - `is_due(beat, calendar, day, period) -> bool`: dia e período batem, não está em `fired_beats` nem em `pending_beats` e todos os `requires_beats` estão em `fired_beats`.
    - `due_beats(beats, calendar, day, period) -> Array[StoryBeatData]`: ordenado por id (determinístico).
    - `mark_fired(calendar, id)`, `mark_pending(calendar, id)`, `take_pending(calendar) -> Array[StringName]` (devolve e esvazia).
    - `reschedule(calendar, beat, today)`: tira de `fired_beats` e grava `beat_retry_days[id] = today + 1`.
  - [x] Testes: bate só no (dia, período) exatos; já disparado não bate; pendente não bate de novo; `requires_beats` faltando não bate; reagendado bate no dia + 1 e não no dia original; ordem por id.

- [x] **T2. Autoload `StoryDirector`** (AC: 2, 3, 4)
  - [x] Teste vermelho primeiro: `tests/systems/story/test_story_director.gd`.
  - [x] `systems/story/story_director.gd` (sem `class_name`, sem estado próprio, D3), registrado em `project.godot` depois do `Calendar`.
  - [x] Conecta `GameEvents.period_changed` (`_on_game_events_period_changed`). Usa `GameState.player`; sem jogador, não faz nada.
  - [x] Para cada beat devido: na escola → `_fire` (marca `fired_beats`, `Log.info("story", …)`, `GameEvents.beat_triggered.emit(id)`); fora → `mark_pending` + `GameEvents.beat_pending.emit(id)`.
  - [x] `play_pending(data) -> void`: dispara os pendentes em ordem (cada um emite `beat_triggered`). Quem chama é o hub (T4).
  - [x] `resolve_beat(data, beat_id, won)`: AC 4. Log quando reagenda.
  - [x] `GameEvents`: `signal beat_triggered(beat_id: StringName)` e `signal beat_pending(beat_id: StringName)`, com `##`.
  - [x] Testes: com `at_school` verdadeiro, `Calendar.advance_period` até o beat → `fired_beats` tem o id e o sinal veio uma vez; com `at_school` falso → pendente, sem `beat_triggered`; `play_pending` → disparado e lista vazia; `Exploration.come_back` atravessando o período do beat deixa pendente; `resolve_beat` perdido com retry → volta no dia seguinte. Restaurar `GameState.player` e `at_school` no `after_test`.

- [x] **T3. ContentDB e beat de demonstração** (AC: 1, 7)
  - [x] Teste vermelho primeiro (em `tests/common/test_content_db.gd` ou arquivo novo).
  - [x] `ContentDB`: `STORY_BEATS_DIR := "res://data/story/beats/"`, `_beats` via `_load_kind(…, "StoryBeatData")`, `story_beat(id)`, `has_story_beat(id)`, `story_beat_ids()`, `story_beats() -> Array[StoryBeatData]` (ordem por id). Validador: id snake_case igual ao nome do arquivo, `day >= 1`, `period` em 0..2, `requires_beats` existentes, `title_key`/`text_key` não vazios. Atualizar a lista de tipos no topo.
  - [x] Beat de demonstração em `data/story/beats/` (ver Decisões) com chaves `STORY.<ID>_TITLE` / `STORY.<ID>_TEXT` no `ui.csv`; reimportar o `.translation`.
  - [x] Testes: o beat de demonstração carrega e passa no validador; um beat inválido de teste (pasta temporária ou `Resource` montado em código) gera os erros esperados.

- [x] **T4. Faixa e hub** (AC: 3, 6)
  - [x] Teste vermelho primeiro: `tests/scenes/test_calendar_strip.gd` (ou o existente) e `tests/scenes/test_school_hub_flow.gd`. (sem vermelho registrado: os testes rodaram só depois do código; ver Debug Log)
  - [x] `CalendarStrip`: ícone de carta + rótulo `tr("STORY.PENDING")` ("Algo aconteceu na escola") logo abaixo da faixa, com fundo próprio como o das moedas. Visível quando `pending_beats` não está vazio. `refresh(data)` lê; conecta `beat_pending` e `beat_triggered` no `_enter_tree` e chama `refresh(GameState.player)`. Expor `pending_visible() -> bool` para teste.
  - [x] Hub: um apresentador de beats (no `school_hub.gd` ou `scenes/school/beat_presenter.gd`) escuta `beat_triggered` e põe numa fila; mostra um por vez com `OverworldUi.open_choice(self, "%s\n\n%s" % [tr(title), tr(text)], [tr("STORY.CONTINUE")])`; o próximo só abre quando o diálogo fecha. Não abre com outra tela por cima (`dialog_open`, grupo `blocks_player_movement`, transição) e tenta de novo quando ela sai.
  - [x] Chegada no hub: depois da transição (e do aviso `TRAVEL.FAINTED`, quando a chegada é `SCHOOL_DORM`), chamar `StoryDirector.play_pending(GameState.player)`. Ordem: transição → aviso de derrota → beats pendentes → banner da semana pendente pode ficar como hoje (banner é camada 28 e não é diálogo).
  - [x] Debug do hub (N/P) continua igual: um beat devido no período avançado toca na hora.
  - [x] Testes: faixa mostra/esconde o ícone pelos sinais; hub com 2 pendentes abre um diálogo, depois do "Continuar" abre o segundo, depois nada; chegada `SCHOOL_DORM` com pendente mostra primeiro o aviso de derrota.

- [x] **T5. Save** (AC: 5)
  - [x] Teste vermelho primeiro em `tests/systems/save/test_save_serializer.gd`.
  - [x] `SaveSerializer`: grava `fired_beats`, `pending_beats` (listas de strings) e `beat_retry_days` (dicionário string → int) em `calendar`; lê com padrão vazio, ignorando valores que não são string/inteiro, sem duplicar ids. Ids desconhecidos ficam (o conteúdo pode chegar depois).
  - [x] Testes: ida e volta dos três campos; save sem as chaves → vazios; lixo no JSON não quebra.
  - [x] `deferred-work.md`: linha da 4.4 na tabela de save antigo.

- [x] **T6. Fechamento** (AC: 8)
  - [x] Suíte inteira verde, 0 órfãos; fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.
  - [x] `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem `SCRIPT ERROR`.
  - [x] Todos os arquivos novos em LF, com `.uid` versionado.
  - [x] Debug Log com os vermelhos; File List; Completion Notes; teste manual da 4.4 na lista do fim do Epic 4.

### Review Findings

- [x] [Review][Patch] (Decisão do Project Lead: só conta ao fechar) O beat só entra em `fired_beats` quando o jogador fecha o diálogo; até lá fica em `pending_beats` (fila salva), na escola ou fora dela. Sobrevive a troca de cena, save e load [systems/story/story_director.gd, scenes/school/school_hub.gd]
- [x] [Review][Patch] (Decisão do Project Lead: pendente conta) Requisito pendente, ou devido no mesmo (dia, período), conta como cumprido; o dependente fica na fila logo depois dele. Só o requisito que nunca aconteceu perde o beat [systems/story/story_rules.gd]
- [x] [Review][Patch] StoryDirector age sobre `GameState.player` mesmo quando outro `PlayerData` fez o tempo andar; ignorar o sinal se o calendário do jogador não está no (dia, período) recebido [systems/story/story_director.gd:36]
- [x] [Review][Patch] `beats_override` vazio cai no conteúdo real (não dá para pedir zero beats) e é estado no autoload: tornar explícito (null = ContentDB) e registrar o desvio de D3 [systems/story/story_director.gd:19]
- [x] [Review][Patch] Validador aceita requisito impossível: auto-requisito, ciclo, requisito agendado depois do dependente, e id de arquivo que não é StoryBeatData em `_ids_in` [common/content_db.gd:228]
- [x] [Review][Patch] `resolve_beat` aceita beat que nunca disparou, usa o dia de hoje (depois do desmaio pula um dia) e não tira o id de `pending_beats`: só beats disparados, retry em `day_of(beat) + 1` [systems/story/story_director.gd:61]
- [x] [Review][Patch] Load não sanea id que está em `fired_beats` e em `pending_beats` (o beat toca de novo) e aceita dia de retry ≤ 0 [systems/save/save_serializer.gd]
- [x] [Review][Patch] Comentário de `_retry_days_to_dict` descreve a leitura, não a escrita [systems/save/save_serializer.gd]
- [x] [Review][Patch] Hub conecta `beat_triggered` no `_ready` sem guarda (padrão diferente da faixa); o director conecta sem `is_connected` [scenes/school/school_hub.gd:118]
- [x] [Review][Patch] Diálogo do beat abre de forma síncrona dentro da emissão de `period_changed`, antes dos outros ouvintes: abrir no fim do quadro [scenes/school/school_hub.gd]
- [x] [Review][Patch] Teste da espera pela transição passaria sem a espera e depende de tempo real (`await_millis(400)`): tornar determinístico [tests/scenes/test_school_hub_flow.gd]
- [x] [Review][Patch] `test_calendar_strip` não restaura `GameState.player` [tests/scenes/test_calendar_strip.gd]
- [x] [Review][Patch] Teste de desconexão da faixa só confere `beat_pending` (falta `beat_triggered`) [tests/scenes/test_calendar_strip.gd]
- [x] [Review][Patch] Comentário "3 passos" com laço de 4 [tests/systems/story/test_story_director.gd]
- [x] [Review][Patch] Multiplayer: beats ficam pendentes para sempre e o ícone preso na faixa; anotar no `deferred-work.md` como pedem as Dev Notes [_bmad-output/implementation-artifacts/deferred-work.md]
- [x] [Review][Patch] T4 marcada com "Teste vermelho primeiro" sem vermelho registrado: anotar no subitem [story, T4]

## Dev Notes

### Decisões do Project Lead (confirmadas em 2026-12-07)

- **Cena provisória:** sem executor de cutscene até o Epic 10 (o Dialogue Manager é spike do Epic 6), o beat toca como `ChoiceDialog` com título e texto do caderno. O `cutscene_id` já fica no dado.
- **Semântica de "devido":** o beat dispara só no `period_changed` exato do seu (dia, período). Por isso nenhum beat pode ficar em Dia 1 / manhã (o jogo começa ali sem `period_changed`); o validador do `ContentDB` acusa. O `Calendar.advance_to_next_day` já emite cada período pulado, então dormir ou desmaiar não perde beat.
- **Beat que passou sem disparar** (por `requires_beats` faltando): fica perdido; não há recuperação automática. O conteúdo do Epic 10 deve encadear por dias, não depender disso.
- **Beat de demonstração:** um só, em dia e período fáceis de alcançar no teste manual (proposta: `demo_primeiro_aviso`, Dia 2, tarde), com texto provisório. O Epic 10 troca pelo conteúdo real (beats 3–12 do narrative-design).
- **Estado no `CalendarState`** (como manda a P2 da arquitetura), e não num `StoryState` novo: são três campos e o save do calendário já tem o padrão de chaves opcionais.

### Estado atual do código (ler antes de mexer)

- `systems/calendar/calendar.gd` (autoload `Calendar`, sem estado): `advance_period(data)` emite `day_advanced` → `week_started` → `period_changed(day, period)` nessa ordem; `advance_to_next_day` emite cada período. Não mudar a ordem.
- `common/game_events.gd`: sinais no passado e tipados (`day_advanced`, `week_started`, `period_changed`, `egg_hatched`). Acrescentar `beat_triggered` e `beat_pending`.
- `common/game_state.gd`: `at_school()` / `set_at_school()` (estado de execução: o hub marca `true` no `_ready` e `false` no `_exit_tree`; a região marca `false`), `travel_arrival`, `pending_week_banner`.
- `systems/exploration/exploration.gd`: `come_back` avança os períodos **ainda na região** (`at_school` falso) → os beats desse trecho ficam pendentes, que é o comportamento certo. `faint` chama `Calendar.advance_to_next_day` também na região.
- `scenes/school/school_hub.gd`: `_ready` marca `at_school`, posiciona, cria a bolsa e o `OverworldUi`, e chama `_announce_arrival(arrival)`, que espera a transição sair (`tree_exited`, `CONNECT_ONE_SHOT`) e abre o aviso `TRAVEL.FAINTED` pelo `_open_choice`. Os pendentes entram depois desse aviso.
- `scenes/common/overworld_ui.gd`: `open_choice`, `dialog_open`, `cancel_dialogs`, `bag_toggle_allowed`; banner pendente da semana com espera da transição. Reusar `open_choice` para o beat.
- `scenes/hud/calendar_strip.gd` (camada 5): monta pelos argumentos do sinal, conecta no `_enter_tree`, `refresh(data)`; fundo próprio para as moedas (`_coins_background`). O ícone de carta segue o mesmo padrão (desenho em `draw`, sem asset).
- `common/content_db.gd`: `_load_kind(dir, class_name)`, `_lookup`, `_sorted_ids`, `validate()`. Seguir o padrão dos itens (Story 4.1).
- `systems/save/save_serializer.gd`: bloco `calendar` com `_int`, `_dict`, `_array`; chaves opcionais da 4.2 e 4.3 como modelo.
- Multiplayer vai direto para a região (`at_school` falso, sem hub): os beats ficam pendentes e não há volta. Não tratar nesta story; anotar no `deferred-work.md` se aparecer.

### Arquitetura e padrões

- P2 Beats Agendados: `StoryBeatData` (`id`, `day`, `period`, `cutscene_id`, `preconditions`, `blocks_period`), `StoryDirector` escuta `period_changed`, `CalendarState.fired_beats`, pendente até voltar à escola, `beat_triggered`, `retry_next_day`. Aqui `preconditions` vira `requires_beats` (a única condição que existe hoje; flags de missão e amizade chegam no Epic 6). [Source: game-architecture.md#P2]
- `blocks_period` só é dado nesta story; o `ScheduleGenerator` da 4.5 o lê para não sortear aula em cima do beat.
- Estrutura: `resources/story/`, `systems/story/`, `data/story/beats/`. `systems/` não importa `scenes/`: o `StoryDirector` só emite; o hub apresenta. [Source: game-architecture.md#Project Structure]
- Log na categoria fixa `story`, nível INFO para beat disparado. [Source: game-architecture.md#Logging]
- Autoloads de serviço sem estado próprio (D3). [Source: game-architecture.md, D3]

### Desvios previstos

- Cutscene de verdade, câmera roteirizada, pular/acelerar: Epic 10.
- Console de debug `beat trigger <id>`: o console F1 ainda não existe; ficam as teclas N/P do hub.
- Condições além de `requires_beats` (amizade, missão, ambição): Epic 6.
- Quem chama `resolve_beat(…, false)` é o confronto do Epic 10; aqui só a API e os testes.

### Teste manual (lista do fim do Epic 4)

1. Jogo novo, no hub: apertar P até o Dia 2, tarde → o diálogo do beat de demonstração abre; "Continuar" fecha; apertar P de novo não repete.
2. Jogo novo, sair pelo cais no Dia 2 de manhã e voltar (chega à noite): na região a faixa não mostra nada; ao voltar, depois da transição, o beat toca.
3. Ícone de carta: aparece só fora da escola com beat pendente. Hoje o tempo só passa fora da escola na volta e no desmaio, sob a transição, então quase não é visto; conferir que ele some no hub e não fica preso. (Uso real quando o tempo passar na região, no Epic 5.)
4. Perder uma luta na região com um beat no dia seguinte de manhã: acorda no dormitório, aviso de derrota, depois o beat.
5. Salvar no dormitório depois do beat e carregar: o beat não toca de novo.

### Project Structure Notes

- Novos: `resources/story/story_beat_data.gd`, `systems/story/story_rules.gd`, `systems/story/story_director.gd`, `data/story/beats/<demo>.tres`, talvez `scenes/school/beat_presenter.gd`; testes `tests/systems/story/test_story_rules.gd`, `test_story_director.gd`. Versionar os `.gd.uid`.
- Alterados: `project.godot` (autoload), `common/game_events.gd`, `common/content_db.gd`, `resources/calendar/calendar_state.gd`, `systems/save/save_serializer.gd`, `scenes/hud/calendar_strip.gd`, `scenes/school/school_hub.gd`, `data/localization/ui.csv` + `.translation`, testes existentes de save, ContentDB, faixa e fluxo do hub, `deferred-work.md`.

### Project Context Rules

- GDScript tipado, Tab, UTF-8, **LF**; `##` em pt-BR com o porquê; handlers `_on_<emissor>_<evento>`.
- UI em código, textos por `tr("DOMINIO.CHAVE")`, nenhuma string literal em UI nova; testes com literais pt-BR e locale fixado e restaurado.
- Tela nova segue o guia de foco e a regra de "tela por cima de outra" (o `ChoiceDialog` já cumpre).
- Classes usadas por cena entram por `preload`.
- Teste vermelho antes do código, com a falha no Debug Log.
- Toda luta sem aluno continua idêntica: hash das fumaças.
- Testes de cena da região: `get_tree().get_multiplayer().multiplayer_peer = null` no before e restaurar no after (o `OfflineMultiplayerPeer` padrão é lido como multiplayer).
- Sem commit sem pedido; branch e PR novos (`feat/4-4-agendador-beats`). Se o PR #10 (4.3) ainda não estiver no `main`, a branch sai da `feat/4-3-hub-escola`.
- Comandos: testes `addons\gdUnit4\runtest.cmd --godot_binary "D:\Softwares\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --ignoreHeadlessMode -c -a res://tests`; import `... --headless --path . --import`; fumaças `tools/smoke/run_smokes.ps1` com `GODOT` apontando para o mesmo binário.

### Previous Story Intelligence (4.3)

- A chegada no hub espera a transição sair antes de abrir diálogo (`tree_exited` com `CONNECT_ONE_SHOT`); o banner pendente faz o mesmo. Encadear os beats depois do aviso de derrota, sem abrir dois diálogos juntos.
- A revisão da 4.3 achou: diálogo aberto durante luta, ações durante a viagem, banner perdido na troca de cena, testes que não exercitam o handler, locale não fixado. Evitar desde o começo: testar o handler pelo sinal real e a fila do hub com o hub na árvore (`travel_runner` injetável já existe).
- `at_school` muda no `_ready`/`_exit_tree` do hub; os testes do `StoryDirector` devem fixar e restaurar.
- O `ContentDB` loga erro no boot para conteúdo quebrado; um beat de demonstração inválido apareceria em todos os testes.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 4.4] (AC)
- [Source: game-architecture.md#P2 Beats Agendados], #Logging, #Project Structure, D3
- [Source: narrative-design.md#Story Beats] (beats 1–12 da v1.0; dias fixos; aulas nunca condicionam beats)
- [Source: ux-designs/.../EXPERIENCE.md] Beat pendente: ícone de carta na faixa, "Algo aconteceu na escola", toca ao voltar (UX-DR21)
- [Source: implementation-artifacts/4-3-hub-da-escola-saida-e-volta.md] (hub, chegada, `OverworldUi`, `ChoiceDialog`)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (planejamento e revisão); `dev-simples` (Haiku) em T1+T3+T5 e na correção de formatação; `dev-medio` (Sonnet) em T2+T4.

### Debug Log References

- T1 vermelho: `test_story_rules.gd` não compilou (`Could not find type "StoryBeatData"`, `Identifier "StoryRules" not declared`). Depois: 14 verdes.
- T3 vermelho: `tests/common` com 3 erros e 6 falhas (`Nonexistent function 'has_story_beat'`/`'story_beats'`, `Invalid access ... 'STORY_BEATS_DIR'`). Depois: 60 verdes.
- T5 vermelho: `tests/systems/save` com 10 falhas de asserção nos 4 casos novos. Depois: 56 verdes. Suíte após T1/T3/T5: 1010.
- T2 vermelho: `test_story_director.gd` não compilou (`Identifier "StoryDirector" not declared`). Uma falha seguinte era erro do teste (contagem de avanços do retry), corrigida no teste.
- T4: os testes da faixa e do hub foram escritos antes do código, mas só rodaram depois; a falha vermelha não foi registrada. As primeiras falhas foram erros da implementação (ícone não construído; pendentes criados antes do hub tocavam na chegada), corrigidos.
- Revisão do Opus: condição com Tabs no meio da linha e strings com quebra de linha literal no `school_hub.gd` e no teste do hub; corrigido pelo `dev-simples` sem mudar comportamento.
- Fechamento (conferido pelo Opus): suíte com 1032 casos, 0 falhas, 0 órfãos; fumaças OK com o hash `6dbc93124bba5bb80fe9ffd2192308f3` nas duas rodadas; `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem SCRIPT ERROR; arquivos em LF.
- Revisão (16 patches, `dev-medio`; formatação refeita pelo `dev-simples`): vermelhos — rules 8 falhas em 20 (requisito pendente, dependência no mesmo período, nova assinatura do `reschedule`); director sem compilar (`next_pending`/`mark_seen` ausentes, override tipado); ContentDB 6 falhas (requisito impossível); save 4 falhas (saneamento); faixa 2 falhas (ícone na escola); hub 9 falhas e 30 erros (fluxo antigo). Depois (conferido pelo Opus): 1060 casos, 0 falhas, 0 órfãos; fumaças OK com o hash `6dbc93124bba5bb80fe9ffd2192308f3`; `school_hub.tscn` e `main.tscn` sem SCRIPT ERROR; LF e nenhum Tab no meio de linha.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- **Dado e regras:** `StoryBeatData` e `StoryRules` (`is_due` no (dia, período) exato, sem disparado/pendente, com `requires_beats` disparados; ordem por id; `reschedule` para dia + 1). Estado em `CalendarState` (`fired_beats`, `pending_beats`, `beat_retry_days`), chaves opcionais no save sem subir a versão.
- **`StoryDirector`** (autoload depois do `Calendar`): na escola dispara (`beat_triggered`), fora fica pendente (`beat_pending`); `play_pending`, `resolve_beat`, `beat_data(id)` (a mesma fonte de `_beats()`, para o override dos testes) e `beats_override` (vazio = ContentDB).
- **ContentDB:** `data/story/beats/`, validador (id, dia ≥ 1, período 0..2, não Dia 1 manhã, requisitos existentes, chaves de texto). `requires_beats` é conferido contra a pasta validada. 6 fixtures inválidos em `tests/fixtures/content/beats_bad/`.
- **Beat de demonstração:** `demo_primeiro_aviso` (Dia 2, tarde), texto provisório.
- **Faixa:** ícone de carta desenhado + "Algo aconteceu na escola" à esquerda das moedas, visível com pendentes; atualiza pelos sinais.
- **Hub:** fila de beats, um `ChoiceDialog` por vez com "Continuar"; espera diálogo, transição, viagem e telas que seguram o avatar (re-tenta no `_process`). Chegada: transição → aviso de derrota → `play_pending`.
- **Depois da revisão:** o beat só vira visto (`fired_beats`) quando o jogador fecha o diálogo; até lá fica em `pending_beats`, na escola ou fora (`StoryDirector.next_pending`/`mark_seen`; `play_pending` saiu). Requisito pendente ou no mesmo período conta como cumprido, com a fila em ordem de dependência. O ícone de carta só aparece fora da escola. `beats_override` virou `Variant` (null = ContentDB), desvio consciente do D3 só para teste. Validador acusa auto-requisito, ciclo e requisito depois do dependente. `resolve_beat` só age em beat visto e reagenda para o dia seguinte ao do beat. Load saneia as listas.
- **Sem teste automatizado:** o desenho da carta; a reabertura do beat depois de uma troca de cena real; a re-tentativa pelo `_process` com a transição no ar (há teste da espera na chegada e de outro diálogo aberto); a ordem entre o banner da semana e os beats; save e load no jogo real. Ficam para o teste manual do fim do Epic 4.

### File List

- `resources/story/story_beat_data.gd` (+ `.uid`) (A)
- `systems/story/story_rules.gd`, `story_director.gd` (+ `.uid`) (A)
- `data/story/beats/demo_primeiro_aviso.tres` (A)
- `resources/calendar/calendar_state.gd` (M)
- `common/content_db.gd` (M), `common/game_events.gd` (M), `project.godot` (M, autoload)
- `systems/save/save_serializer.gd` (M)
- `scenes/hud/calendar_strip.gd` (M), `scenes/school/school_hub.gd` (M)
- `data/localization/ui.csv` (M), `data/localization/ui.pt_BR.translation` (M, reimportado)
- Testes novos: `tests/systems/story/test_story_rules.gd`, `test_story_director.gd` (+ `.uid`); `tests/fixtures/content/beats_bad/*.tres` e `beats_bad_deps/*.tres` (A)
- Testes alterados: `tests/common/test_content_db.gd`, `tests/systems/save/test_save_serializer.gd`, `tests/scenes/test_calendar_strip.gd`, `tests/scenes/test_school_hub_flow.gd` (M)
- `_bmad-output/implementation-artifacts/deferred-work.md` (M), `sprint-status.yaml` (M)

### Change Log

- 2026-12-07: Story 4.4 implementada (StoryDirector, beats como dado no ContentDB, pendentes fora da escola com ícone na faixa, fila de beats no hub, reagendamento e save). Status → review.
- 2026-12-09: Code review: 16 patches aplicados (beat só conta ao fechar, requisito pendente conta, guarda do jogador, validador de requisito impossível, `resolve_beat`, saneamento do save, testes determinísticos). Status → done.
