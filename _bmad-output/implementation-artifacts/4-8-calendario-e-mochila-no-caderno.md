---
baseline_commit: e20f55b
---

# Story 4.8: Calendário e mochila no Caderno

Status: review

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want ver a minha semana e a minha mochila no caderno,
so that eu planeje os dias.

## Acceptance Criteria

1. **Calendário: cabeçalho.** A página esquerda mostra:
   - "Calendário";
   - a linha "Semana N · dia D do mês M";
   - uma grade de 7 colunas (Seg a Dom) por 3 linhas (Manhã, Tarde, Noite) da semana atual.
   - O dia de hoje tem o contorno `star-gold`. A célula do período atual tem uma marca no texto, não só cor.
2. **Calendário: conteúdo da grade.**
   - Cada aula sorteada aparece na sua célula com o nome curto da disciplina e o estado no texto: "✓" assistida, "✗" faltada, nada se pendente.
   - A aula obrigatória da punição tem um "!".
   - O evento da semana aparece na célula dele. Os beats que já dispararam nesta semana aparecem no dia e no período deles, com o título.
   - Beats futuros não aparecem.
3. **Calendário: resumo.** Abaixo da grade:
   - "Cota da semana: X de Y aulas", com X assistidas e Y aulas da grade;
   - "Advertências: A / limite", com a mesma regra de " !" da faixa do calendário;
   - durante a punição, "Punição: faltam N dias".
   - A página direita lista as aulas da semana em ordem, com dia, período, disciplina e estado. É o que dá para ler com o controle.
4. **Bolsa: a mochila.**
   - A aba Bolsa é a mochila de couro com 4 bolsos: Criaturas, Cura, Gerais, Chave (FR55).
   - O bolso escolhido fica na página esquerda e o conteúdo dele na direita.
   - Cada bolso guarda o próprio cursor (`remember_cursor`).
   - Bolso vazio mostra "Bolso vazio.".
5. **Bolsa: Criaturas.** O bolso Criaturas tem tudo o que a bolsa antiga faz fora do combate:
   - o time;
   - a ficha da criatura;
   - os pontos de atributo pendentes;
   - o botão do repertório.
6. **Bolsa: usar item fora do combate.**
   - Escolher a Poção de Cura (ou outro item de cura com efeito CURA) abre a escolha da criatura do time.
   - A criatura escolhida recupera 1d20, pelos dados do mundo, até o máximo da vida.
   - O item é gasto só se curou algo. Não cura criatura desmaiada nem com a vida cheia: a linha dela fica desabilitada e um texto diz o motivo.
   - Itens sem efeito fora do combate (buffs, gerais, chave) mostram a descrição e não são usáveis.
   - O resultado aparece na página: "Fagulha recuperou 12 de vida.".
7. **Espaço abre o Caderno na Bolsa.**
   - No solo, fora do combate, `toggle_bag` abre o Caderno direto na aba Bolsa. Valem as mesmas guardas do Tab.
   - Com o Caderno aberto, o Espaço fecha o Caderno.
   - A bolsa antiga (`bag_ui`) fica só no combate e no multiplayer, onde o Caderno não existe.
8. **Atualização.** Com a aba aberta, o Calendário e a Bolsa se refazem quando o dado muda: item usado, XP, aula. Abrir sempre mostra o estado atual.
9. **Controle e mouse.**
   - Tudo funciona por teclado, controle e mouse.
   - O foco entra no conteúdo da aba com o direcional (direita a partir das abas) e volta para as abas com a esquerda ou B. Um B a mais fecha o Caderno.
   - O Caderno continua com no máximo dois níveis: aba e escolha da criatura.
10. **Visual.** Cores do DESIGN.md: aula `#f7d98a`, hoje `star-gold`, linhas da grade `paper-shade`. Nunca `serpent-red`. Cabe em 640×360 e 1152×648.
11. Testes gdUnit4. Suíte inteira verde e fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.

## Tasks / Subtasks

Cada tarefa começa pelo teste vermelho. Salve a falha num arquivo do scratchpad assim que ela aparecer.

- [x] **T1. Uso de item fora do combate (sistema, sem cena)** (AC: 6)
  - [x] `systems/items/item_use.gd` (static, sem nó):
    - `can_use_outside_combat(item: ItemData) -> bool`: só `HealingItemData` com efeito `CURA`.
    - `target_error(item, creature) -> StringName`: `&""` se pode; senão `&"fainted"` ou `&"full"`.
    - `use_on(data: PlayerData, stack: ItemStackData, creature: CreatureData, rng := Dice.world) -> Dictionary`: devolve `{used, healed}`. Rola 1d20, ou o valor fixo se `uses_dice` for falso, limita ao que falta da vida (`vida`), tira 1 do inventário só se curou e emite um sinal de inventário/criatura se já existir um (procure em `GameEvents`).
  - [x] Testes com rng semeado: cura, teto na vida máxima, desmaiada recusa, cheia recusa, o item some só se curou e o último da pilha some.

- [x] **T2. Aba Calendário** (AC: 1, 2, 3, 8, 10)
  - [x] `scenes/notebook/calendar_page.gd`: um `Control` construído em código, criado pelo Caderno para a aba 0. Lê `GameState.player.calendar`, `CalendarRules`, `LessonService.lesson_at`, `week_event`, `fired_beats` (título pelo `StoryBeatData` no `ContentDB`/`StoryDirector`, só os que caem nesta semana) e `WarningService`/`school_hub.detention_days_left`. Se a conta for de cena, mova-a para um static de sistema.
  - [x] A cota usa a mesma conta da faixa (`calendar_strip.quota_marks` ou o que ela usa), para os dois nunca discordarem.
  - [x] Textos novos no fim do `ui.csv`: cabeçalho, dias curtos, períodos, cota, punição e lista.
  - [x] Testes com um `PlayerData` montado: grade com ✓/✗/!, hoje marcado, evento, beat disparado aparece, beat futuro não, cota e advertências, lista da direita.

- [x] **T3. Aba Bolsa** (AC: 4, 5, 6, 8, 9, 10)
  - [x] `scenes/notebook/bag_page.gd`: os 4 bolsos (botões) na página esquerda e o conteúdo na direita.
  - [x] O bolso Criaturas reaproveita a ficha, os pontos e o repertório de `scenes/bag_ui/bag_ui.gd`. Extraia o que for preciso para um script comum (por exemplo `scenes/bag_ui/creature_sheet.gd`), usado pela bolsa antiga no combate e pelo Caderno. O combate não pode mudar.
  - [x] Item de cura → lista do time, com as linhas recusadas desabilitadas e o motivo → `ItemUse.use_on` → resultado na página.
  - [x] O repertório (`repertoire_ui`) abre por cima, como hoje, e devolve o foco à Bolsa ao fechar.
  - [x] Testes: 4 bolsos, cursor por bolso, vazio, usar poção cura e gasta, recusa desmaiada/cheia, item geral não usável, ficha e pontos aparecem.

- [x] **T4. O Caderno hospeda as páginas** (AC: 8, 9)
  - [x] `NotebookUi` ganha a troca de conteúdo por aba: Calendário e Bolsa têm página; as outras seguem com o estado vazio. Também ganha a navegação de foco aba ↔ conteúdo (direita entra, esquerda ou B volta, B nas abas fecha), sem quebrar Q/E, LB/RB e os testes da 4.7.
  - [x] Refazer a página aberta quando o dado muda (sinais de `GameEvents` que já existem: XP, aula, advertências, inventário) e a cada abertura.
  - [x] `open_on(tab)`: abre já numa aba (para o Espaço).

- [x] **T5. Espaço abre o Caderno na Bolsa** (AC: 7)
  - [x] `school_hub.gd` e `main.gd`: no solo, `toggle_bag` chama `notebook_ui.open_on(1)` com as guardas do Caderno, lido no `_input` como o Tab. Com o Caderno aberto, ele mesmo fecha no Espaço.
  - [x] No multiplayer e no combate, a bolsa antiga segue igual.
  - [x] Ajustar os testes existentes que abriam a bolsa antiga pelo Espaço no solo.

- [x] **T6. Fechamento** (AC: 11)
  - [x] Suíte inteira verde, 0 órfãos; fumaças com o hash; `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem `SCRIPT ERROR`.
  - [x] Olhar Calendário e Bolsa numa janela real em 1152×648 e 640×360.
  - [x] LF, `.uid` versionados, nenhum Tab no meio da linha. Preencher File List e Completion Notes.

## Dev Notes

### Decisões do Project Lead (2026-12-18)

- O Espaço abre o Caderno na Bolsa. A aba Bolsa faz tudo o que a bolsa antiga faz fora do combate (ficha, pontos e repertório). A bolsa antiga fica só no combate e no multiplayer.
- A poção não cura criatura desmaiada: ela volta no Dormitório. O item só é gasto se curou.
- O Calendário mostra só os beats que já dispararam. Os futuros ficam em segredo.

### Suposições

- A página direita do mockup ("Anotações": lembretes de missão, ovo e carta) fica para a voz do caderno (4.11) e para as missões. Nesta story, a página direita do Calendário é a lista das aulas da semana.
- "Ver dia" (botão A no mockup) não entra: a lista da direita já mostra cada aula.
- As moedas da faixa do mockup chegam na 4.9.

### Estado atual do código

- **Caderno (4.7):**
  - `scenes/notebook/notebook_ui.gd` herda de `scenes/common/modal_screen.gd`.
  - As 8 abas já existem, cada uma com o estado vazio. A memória de aba e de cursor fica em `GameState.notebook_tab` e `notebook_cursors`.
  - As abas são botões sem foco pelo mouse (`hover_focus` falso). O clique direito em botão de `make_button` cancela.
- **Grade:**
  - `CalendarState.lessons` (`ScheduledLesson`: `day`, `period`, `lesson_id`, `skill_id`, `status` PENDENTE/ASSISTIDA/PERDIDA e `mandatory`) e `week_event` (`ScheduledEvent`).
  - `LessonService.lesson_at` e `current_event` leem essa grade.
  - `CalendarRules` dá `week_of`, `weekday_of`, `month_of` e `day_of_month`.
- **Cota:** `scenes/hud/calendar_strip.gd` (`quota_marks`, `warnings_text`, `warnings_color`).
- **Beats:**
  - `CalendarState.fired_beats` guarda os ids. `StoryBeatData` tem `day`, `period` e `title_key`.
  - Para achar os dados, `systems/story/story_director.gd` usa o `beats_override` nos testes.
- **Bolsa antiga:**
  - `scenes/bag_ui/bag_ui.gd` (455 linhas): abas por bolso, `combat_mode`, `forced_swap`, ficha da criatura, `_on_attribute_point_chosen` e o botão do repertório.
  - No combate abre por `combat.gd._open_combat_bag`, na camada 25.
  - No mapa abre por `toggle_bag` em `school_hub.gd` e em `main.gd`.
- **Cura no combate:** `combat_controller._handle_use_item` rola `Dice.roll(magnitude)` se `uses_dice` e aplica `CURA`. Fora do combate não existe uso.
- **Vida:** `CreatureData.vida` (`Stat`) e `is_alive()`.

### Arquitetura e padrões

- A regra do item fica em `systems/`, sem `scenes/`. As páginas leem o estado e chamam o sistema. Nenhum estado novo vai para o save.
- UI em código. Classes novas entram por `preload`. Os textos vão por `tr()`, com as chaves no fim do `ui.csv`, e depois reimport.
- A base modal e os guias de foco estão no `project-context.md`. Os números de balanceamento, se surgirem, vão para o `BalanceConfig`.

### Previous Story Intelligence (4.7)

- `push_input` não chega ao `_unhandled_input`. A Tab física é `ui_focus_next`: tudo que abre o Caderno fica no `_input`.
- Passar o mouse sobre um botão que troca de estado ao ganhar foco muda o estado sem querer. Nos bolsos, troque pelo clique, como nas abas.
- Olhar numa janela real pegou o que o teste não via. O layout tem que caber até em 480×270.

### Teste manual (lista do fim do Epic 4)

1. Espaço abre o Caderno na Bolsa e fecha de novo.
2. Usar a Poção de Cura numa criatura ferida, e tentar numa desmaiada.
3. O Calendário mostra ✓/✗ depois de assistir e faltar.
4. A bolsa no combate segue igual.

### Project Context Rules

- GDScript tipado, Tab só na indentação, UTF-8 e LF. Comentários `##` em pt-BR dizendo o porquê.
- Implementação pelo `dev-simples` ou pelo `dev-medio`; o Opus planeja e revisa.
- Branch `feat/4-8-calendario-mochila`, a partir do `main` depois do merge da 4.7. Commit e PR só a pedido.
- Comandos: os mesmos da [4.4](4-4-agendador-de-beats-da-historia.md).

### References

- [Source: epics.md#Story 4.8]; FR55
- [Source: EXPERIENCE.md#Information Architecture (Caderno do Aluno: Calendário, Bolsa)]
- [Source: DESIGN.md#Components (Página do caderno)]
- Mockup: `ux-designs/ux-school-tamers-2026-11-29/mockups/key-notebook.html` (aba Calendário)
- [Story 4.7](4-7-a-moldura-do-caderno-do-aluno.md)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (planejamento e revisão); dev-medio (sonnet) em T1 a T5.

### Debug Log References

- T1/T2: vermelho `Preload file ... does not exist` (scratchpad/red_48_t1.txt, red_48_t2.txt).
- T3: vermelho `Preload` de `bag_page.gd` inexistente (red_48_t3.txt). T4: `calendar_page` inexistente no Caderno (red_48_t4.txt). T5: 10 falhas no Espaço do hub e da região (red_48_t5.txt).
- Suíte final: 1605 casos, 0 falhas, 0 órfãos (eram 1526). Fumaças OK. `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem erro.
- Janela real em 1152×648 e 640×360: grade, resumo, lista, bolsos e escolha da criatura cabem; ✓, ✗ e "!" existem na fonte (capturas em scratchpad/c_*.png e b_*.png).

### Completion Notes List

- `ItemUse` (systems/items): só item de cura com efeito CURA; recusa desmaiada e vida cheia; gasta só se curou; emite o novo `GameEvents.inventory_changed`. Usa `rng.randi_range` porque o `Dice.roll` usa o RNG do combate e não aceita semente.
- `CalendarPage`: grade 7×3, hoje em `star-gold`, período atual com "▸", aulas com ✓/✗/!, cota pela mesma conta da faixa, advertências, punição e a lista da semana. Modo compacto para páginas muito baixas (480×270).
- `detention_days_left` saiu do hub para `WarningService`.
- `BagPage`: 4 bolsos (troca por clique ou foco, não por hover), cursor por bolso em `GameState.notebook_cursors` ("bag_pocket", "bag_cursor_N"), ficha e pontos pelo novo `scenes/bag_ui/creature_sheet.gd` (o combate usa o mesmo, sem mudança), repertório por cima, escolha da criatura em segundo nível com B voltando.
- `NotebookUi` hospeda as duas páginas, mede pelos retângulos reais (também no resize), navega aba ↔ página e refaz a página nos sinais do `GameEvents`.
- O Espaço abre o Caderno na Bolsa (no `_input`) e o fecha. A bolsa antiga fica no combate e no multiplayer.
- Desvio: na célula da grade, o beat é "*" e o evento é "+"; o título completo fica na lista da direita (o título não cabe na célula em 640×360).
- Desvio: o Espaço com o Caderno aberto sempre fecha, nunca aperta o botão focado (`toggle_bag` e `ui_accept` dividem a tecla); Enter e A apertam.
- Desvio: na aba Calendário, sem controle focável, a direita segue trocando de aba como na 4.7.

### File List

- common/game_events.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- systems/items/item_use.gd (novo, com .uid)
- systems/calendar/warning_service.gd
- scenes/bag_ui/bag_ui.gd
- scenes/bag_ui/creature_sheet.gd (novo, com .uid)
- scenes/notebook/notebook_ui.gd
- scenes/notebook/calendar_page.gd (novo, com .uid)
- scenes/notebook/bag_page.gd (novo, com .uid)
- scenes/main/main.gd
- scenes/school/school_hub.gd
- tests/systems/items/test_item_use.gd (novo, com .uid)
- tests/scenes/test_calendar_page.gd (novo, com .uid)
- tests/scenes/test_bag_page.gd (novo, com .uid)
- tests/scenes/test_notebook_pages.gd (novo, com .uid)
- tests/scenes/test_notebook_space.gd (novo, com .uid)
- tests/scenes/test_school_hub_warnings.gd
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-18: Story criada. Status → ready-for-dev.
- 2026-12-18: T1 a T6 concluídas. Status → review.
