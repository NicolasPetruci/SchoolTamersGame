---
baseline_commit: 124feb0818d9e7fbdc452ef2cb58a3530b3c2554
---

# Story 2.6: Repertório de 10 skills e 4 ativas

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want escolher quais 4 skills levo para a luta,
so that eu monte a minha estratégia.

## Acceptance Criteria

1. **Repertório no dado (FR20).** O `StudentData` guarda as skills **conhecidas** (`known_skills`, até `MAX_KNOWN_SKILLS = 10`) e, à parte, as **ativas** (`active_skills`, até `ACTIVE_SKILL_SLOTS = 4`). As ativas são sempre um subconjunto das conhecidas, sem repetição, e ficam na ordem das conhecidas. Os dois campos são `@export`, então vão para o save (o `SaveManager` grava o `PlayerData` inteiro por `ResourceSaver`).
2. **Aprender.** `StudentData.learn_skill(id)` põe a skill nas conhecidas e devolve `true`. Recusa (`false`, sem mudar nada) id vazio, id repetido e a 11ª skill (o "esquecer uma" das aulas é do Epic 4). Uma skill aprendida com vaga livre nas ativas entra nas ativas. A criação do aluno (`StudentFactory`) aprende a skill inicial da classe por esse caminho, então o aluno novo começa com ela ativa.
3. **Escolher as ativas.** `StudentData.set_active_skills(ids)` troca as ativas de uma vez e devolve `""` quando deu certo ou a chave do motivo quando recusa. Recusa, sem mudar nada:
   - mais de 4;
   - id repetido;
   - id que não é conhecido;
   - lista vazia quando o aluno conhece alguma skill (pelo menos 1 ativa);
   - repertório travado (AC 5).
4. **Save antigo.** Um aluno salvo antes desta story (`active_skills` vazio, `known_skills` com skills) continua lutando com as 4 primeiras conhecidas: `active_skill_ids()` cai nesse padrão quando `active_skills` está vazio. `active_skill_ids()` nunca devolve id fora das conhecidas. O Intervir (2.4) e o `ReactionSystem` (2.5) passam a ler as ativas escolhidas sem mudar o código deles.
5. **Travado na luta.** Durante um combate com aluno, o repertório fica travado: `set_active_skills` devolve `REPERTOIRE.REASON_IN_COMBAT` e nada muda. A cena de combate trava ao começar (`start_combat`, se `state.student != null`) e destrava ao sair da árvore (`_exit_tree`, que sempre roda no `queue_free` do fim da luta). A trava é só de execução (`var`, sem `@export`): não vai para o save, e um save nunca volta travado. A regra "troca só na escola" é do Epic 4 (Story 4.3, dormitório/hub); aqui vale só "fora de combate".
6. **Tela do repertório.** Fora de combate, a Bolsa do overworld ganha o botão "Repertório" (só com `combat_mode == false` e com aluno). Ele abre a tela do repertório numa `CanvasLayer` acima da bolsa e abaixo dos slots de save.
   - A tela lista as skills conhecidas, uma linha por skill, com nome, tipo (Ativa/Reação), custo, efeito e a marca de ativa.
   - Mostra o contador "Ativas: N de 4".
   - Marcar uma 5ª não muda a seleção e mostra em texto o motivo ("Já tenho 4 ativas. Tire uma antes.").
   - **Confirmar** aplica com `set_active_skills` e fecha.
   - **Cancelar**, B ou Esc fecham sem mudar nada.
   - Confirmar com 0 ativas fica desabilitado, com o motivo em texto.
   - Jogável só com teclado ou controle: o direcional anda nas linhas, A/Enter marca ou desmarca, e a primeira linha recebe o foco.
   - Nada depende só de cor: a marca é texto ou ícone com rótulo, e o foco usa `star-gold`.
7. **Aprender todas (debug).** Só em `OS.is_debug_build()`, a tela tem o botão "Aprender todas (debug)", que chama `learn_skill` para cada skill do `ContentDB` ainda não conhecida. Serve para o teste manual enquanto as aulas (Epic 4) não existem.
8. **Sem regressão.** O combate sem aluno é byte a byte o mesmo: as fumaças mantêm o hash `6dbc93124bba5bb80fe9ffd2192308f3`. O combate com aluno de save novo se comporta como antes, porque a skill inicial fica ativa.
9. **Textos.** Todo texto novo passa por `tr()` em `ui.csv` (PT-BR), com chaves `REPERTOIRE.*`. O botão da bolsa também usa chave, mesmo que o resto da bolsa ainda tenha texto fixo.
10. **Testes** (gdUnit4):
    - `learn_skill`: aprende, auto-ativa até 4, recusa a 11ª, o repetido e o vazio.
    - `set_active_skills`: cada recusa do AC 3 sem mudar nada, e o caminho feliz mantendo a ordem das conhecidas.
    - Fallback do save antigo; `active_skill_ids` filtra id desconhecido.
    - Trava: `start_combat` trava, liberar a cena destrava, e com a trava a troca é recusada.
    - Ida e volta pelo `ResourceSaver`/`ResourceLoader` (arquivo em `user://`, apagado no fim) guardando `active_skills`.
    - `StudentFactory`: a skill inicial já sai ativa.
    - Tela: lista, contador, toggle, a 5ª recusada com motivo, confirmar aplica, cancelar e `ui_cancel` descartam, foco inicial, confirmar desabilitado com 0.
    - Bolsa: o botão só aparece fora de `combat_mode` e com aluno.
    - O Intervir e as reações usam as ativas escolhidas: uma skill conhecida e não ativa não aparece no menu nem abre janela.

## Tasks / Subtasks

- [x] **T1. Repertório no `StudentData`** (AC: 1, 2, 3, 4, 5)
  - [x] `const MAX_KNOWN_SKILLS := 10`; `@export var active_skills: Array[StringName] = []`; `var active_skills_locked := false` (sem `@export`, com `##` explicando que é só de execução).
  - [x] `learn_skill(id) -> bool` e `set_active_skills(ids: Array[StringName]) -> String`, com os motivos em constantes `REASON_*` (chaves de tradução). Ao aplicar, guardar as ativas na ordem das conhecidas.
  - [x] `active_skill_ids()`: as `active_skills` que ainda são conhecidas, na ordem; se `active_skills` estiver vazio, as 4 primeiras conhecidas (save antigo). Atualizar o `##` (ele hoje diz "a Story 2.6 troca...").
  - [x] `StudentFactory.create` usa `learn_skill(student_class.initial_skill)` no lugar do `known_skills.append`.
- [x] **T2. Trava no combate** (AC: 5, 8)
  - [x] `combat.gd`: em `start_combat`, depois de definir `state.student`, `state.student.active_skills_locked = true`; em `_exit_tree`, destravar se houver aluno (guardar a referência no `start_combat` para destravar mesmo se o `state` mudar). Sem aluno, nada muda (o hash das fumaças fica igual).
- [x] **T3. Tela do repertório** (AC: 6, 7, 9)
  - [x] `scenes/repertoire/repertoire_ui.gd` (NEW, `extends CanvasLayer`, sem `class_name`, entra por `preload`, UI montada em código com `_build_ui()` como `reaction_prompt.gd`). `layer = 20` (bolsa 10, slots de save 30).
  - [x] API: `open(student)`, `close()`, sinais `confirmed` e `cancelled`. API de teste: `rows()`, `toggle(i)`, `selected_ids()`, `counter_text()`, `message_text()`, `confirm_button()`, `confirm()`, `cancel()`.
  - [x] Cada linha é um `Button` com foco (texto: "[x] Nome — Ativa · 10 Mana · efeito"). O tipo e o custo reaproveitam as chaves que já existem (`COMBAT.STUDENT.*`, `RESOURCE.*`, `skill.name_key`/`effect_key`; ver `combat.gd:_student_cost_text`). Se a skill não existir no `ContentDB`, mostrar o id cru com o motivo, como o menu do Intervir.
  - [x] Seleção local: só aplica no Confirmar. `ui_cancel` em `_unhandled_input` cancela. Foco na 1ª linha ao abrir; devolver o foco ao botão da bolsa ao fechar.
  - [x] Botão "Aprender todas (debug)" só em `OS.is_debug_build()`.
- [x] **T4. Botão na bolsa** (AC: 6)
  - [x] `bag_ui.gd`: botão "Repertório" (`tr("REPERTOIRE.OPEN")`) no `_bottom_row`, visível só sem `combat_mode` e com `GameState.player.student`. Abre a tela como filho da bolsa (`preload`). Atualizar a visibilidade em `open()`.
- [x] **T5. Textos** (AC: 9): chaves `REPERTOIRE.*` em `data/localization/ui.csv` para estes textos:
  - TITLE: "Meu repertório"
  - OPEN: "Repertório"
  - COUNTER: "Ativas: {count} de {max}"
  - ACTIVE_MARK e INACTIVE_MARK
  - CONFIRM e CANCEL
  - REASON_FULL: "Já tenho 4 ativas. Tire uma antes."
  - REASON_NONE: "Preciso levar pelo menos 1 skill."
  - REASON_IN_COMBAT: "Não dá para trocar no meio da luta."
  - REASON_UNKNOWN_SKILL, REASON_DUPLICATE, REASON_TOO_MANY
  - DEBUG_LEARN_ALL
  - EMPTY (nenhuma skill conhecida)

  Depois, reimportar com `--headless --editor --quit`.
- [x] **T6. Testes** (AC: 10)
  - [x] `tests/resources/test_student_data.gd` (NEW): repertório, recusas, fallback, trava, ida e volta pelo `ResourceSaver`.
  - [x] `tests/systems/progression/test_student_factory.gd`: a skill inicial ativa.
  - [x] `tests/scenes/test_repertoire_ui.gd` (NEW): a tela, com locale salvo e restaurado e textos literais.
  - [x] `tests/scenes/combat/test_combat_student_scene.gd`: trava no `start_combat` e destrava ao liberar; o menu do Intervir mostra só as ativas.
  - [x] `tests/systems/combat/test_combat_reactions.gd`: reação conhecida e não ativa não abre janela.
  - [x] Bolsa: teste do botão (cena da bolsa instanciada com `GameState.player` de teste, restaurado no `after_test`).
- [x] **T7. Regressão** (AC: 8): suíte inteira verde; `tools/smoke/run_smokes.ps1` com o hash `6dbc93124bba5bb80fe9ffd2192308f3`. Pedir o teste manual (Dev Notes).

## Dev Notes

### Escopo

- Entra: o dado do repertório, a trava em combate e a tela fora de combate, aberta pela Bolsa.
- Não entra:
  - o Caderno do Aluno (UX-DR4: Epic 4/9);
  - a regra "só na escola/dormitório" (Story 4.3);
  - aprender skills por aula ou Provação (Epic 4, FR35/FR58);
  - esquecer skill para abrir vaga;
  - skills novas de conteúdo (só existem as 4 iniciais).

### Decisões tomadas sem o usuário (seguir e registrar; a revisão pode questionar)

- **Onde a tela abre:** o Caderno (UX-DR4) ainda não existe, e a Bolsa é hoje a única UI de fora do combate. Por isso, um botão "Repertório" na Bolsa, sem atalho novo no Input Map. Quando o Caderno chegar, a tela vira uma aba ou entrada dele.
- **Mínimo de 1 ativa:** assim `active_skills` vazio sempre significa "save antigo", e o fallback (4 primeiras) não se confunde com a escolha do jogador.
- **A 11ª skill é recusada:** escolher qual esquecer é do Epic 4, quando houver aula.
- **A trava fica no `StudentData`:** é o objeto que o combate e a tela compartilham. O combate trava e destrava, e a regra fica testável sem cena. `_exit_tree` destrava mesmo quando a luta termina por fuga, derrota ou fechamento da cena.
- **"Aprender todas (debug)":** só em build de debug, para o teste manual (o aluno novo conhece 1 skill).
- **A ordem das ativas segue a ordem das conhecidas:** o menu do Intervir fica estável.

### Estado atual (lido no código)

- `resources/student/student_data.gd`:
  - `known_skills: Array[StringName]`, `ACTIVE_SKILL_SLOTS := 4`;
  - `active_skill_ids()` devolve `known_skills.slice(0, 4)`, com o comentário "a Story 2.6 troca pelo repertório".
- `systems/progression/student_factory.gd:45`: `student.known_skills.append(student_class.initial_skill)`.
- Quem lê as ativas:
  - `scenes/combat/combat.gd:_student_menu_options` (linha ~710: 4 vagas, vaga vazia = `COMBAT.STUDENT.EMPTY_SLOT`);
  - `systems/combat/combat_controller.gd:471` (o comando do aluno só aceita skill ativa);
  - `systems/combat/reaction_system.gd:eligible_options`.

  Nenhum deles muda: só a fonte (`active_skill_ids`).
- `scenes/combat/combat.gd:start_combat` (linha ~294): `state.student = student if network_mode == "local" else null`. Em coop não há aluno, então não há trava.
- `scenes/bag_ui/bag_ui.gd`:
  - `CanvasLayer` `layer = 10`, UI em código (`_build_ui`), `_bottom_row` com "Salvar Jogo" e "Fechar" (texto fixo, sem `tr`).
  - `combat_mode` indica que a bolsa foi aberta pelo combate (instância descartável); `forced_swap` esconde o `_bottom_row`.
  - `open()` é o lugar para atualizar a visibilidade.
  - O `save_slots` abre na raiz, com `layer = 30`.
- `scenes/main/main.gd:_unhandled_input`: `toggle_bag` abre e fecha a bolsa do overworld.
- Save: `SaveManager.save_game` faz `GameState.player.duplicate(true)` e `ResourceSaver.save`. `StudentData` é `Resource`, e campos `@export` novos entram sozinhos. Um save antigo carrega com o valor padrão (`[]`), daí o fallback do AC 4. O save JSON versionado é da Story 4.1, e ela leva os dois campos.
- `ContentDB.student_skill_ids()` lista as skills (para o botão de debug). `StudentSkillData` tem `name_key`, `effect_key`, `kind`, `cost_resource`, `cost_amount`.

### Regra de ouro

- Nenhuma lógica de combate muda: o combate só lê `active_skill_ids()`.
- Sem aluno, nada muda (hash das fumaças).
- A trava nunca vai para o save.

### Arquivos

- NEW:
  - `scenes/repertoire/repertoire_ui.gd` (+ `.uid`)
  - `tests/resources/test_student_data.gd` (+ `.uid`)
  - `tests/scenes/test_repertoire_ui.gd` (+ `.uid`)
  - talvez `tests/scenes/test_bag_ui.gd` (+ `.uid`)
- UPDATE:
  - `resources/student/student_data.gd`
  - `systems/progression/student_factory.gd`
  - `scenes/combat/combat.gd`
  - `scenes/bag_ui/bag_ui.gd`
  - `data/localization/ui.csv` e `ui.pt_BR.translation`
  - `tests/systems/progression/test_student_factory.gd`
  - `tests/scenes/combat/test_combat_student_scene.gd`
  - `tests/systems/combat/test_combat_reactions.gd`

### Testing standards

- gdUnit4. Para cenas, seguir `test_reaction_prompt.gd`/`test_combat_student_scene.gd`: locale salvo e restaurado em `before_test`/`after_test`, textos literais em PT-BR, `auto_free`.
- Testes que mexem em `GameState.player` guardam e restauram o valor original.
- Ida e volta do save: `ResourceSaver.save` num arquivo de `user://` com nome do teste, `ResourceLoader.load(..., CACHE_MODE_IGNORE)`, e apagar o arquivo no `after_test`.
- CLI: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests` (hoje passam 515).
- **Teste manual a pedir:**
  1. Novo Jogo, abrir a Bolsa (Espaço) e apertar "Repertório": aparece a skill da classe, ativa.
  2. "Aprender todas (debug)" mostra as 4 skills.
  3. Escolher outras ativas com teclado ou controle e confirmar.
  4. Apertar C (combate de debug): o Intervir mostra só as escolhidas, e uma reação que ficou de fora não abre janela.
  5. Salvar, carregar e conferir que a escolha ficou.

### Previous Story Intelligence (2.5)

- O `ReactionSystem` e o Intervir já leem `state.student.active_skill_ids()`, por isso basta trocar a fonte.
- Padrão de UI em código com API de teste (`reaction_prompt.gd`): `_build_ui()` com flag `_built`, foco em anel, `ui_cancel` em `_unhandled_input`. Não devolver o foco a um nó `is_queued_for_deletion()`. O texto do verbo fica no botão.
- Depois de mexer no `ui.csv`, reimportar, senão o teste vê a chave crua: aconteceu na 2.5 com `LOG_DEFENSE_UNUSED`.
- Python no Windows grava CRLF: usar `newline=''`.

### Git intelligence

- HEAD `124feb0` (Story 2.4). A Story 2.5 está pronta e revisada, mas **não commitada** (o usuário pediu commit só quando ele mandar). O diff desta story vai somar ao da 2.5 no working tree. Para a revisão, separar pelos arquivos da File List.

### Project Context Rules

- GDScript tipado, com `##` em português explicando o porquê. Classes novas de cena entram por `preload` (sem `class_name`). Versionar os `.gd.uid`. Depois de mexer em `class_name` ou CSV, rodar `--headless --editor --quit`.
- Todo controle é uma ação no Input Map, com teclado **e** controle. Telas jogáveis só com `ui_up/down/accept/cancel`.
- Layout pela viewport (âncoras), sem pixel fixo. Nada depende só de cor.
- Texto novo por `tr()`. Número de balanceamento vai no `BalanceConfig`. Os limites 10/4 são regra de design do GDD, ficam como constantes no `StudentData` (como o `ACTIVE_SKILL_SLOTS` que já existe).
- Feature que não é sincronizada fica desligada fora do solo (coop: sem aluno, sem trava).
- Só dados reais (d2/d4/d6/d8/d10/d12/d20). Esta story não rola dado.
- Commit só quando o usuário pedir.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.6] (FR20)
- [Source: _bmad-output/planning-artifacts/epics.md#Story 4.3] ("a troca das skills ativas passa a exigir estar na escola")
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md] (linha 182: "conhece até 10 skills e leva 4 ativas; a troca das ativas só acontece na escola")
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/decision-log.md] (2026-11-28: repertório 10/4 vindo do SoH)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md] (Caderno como menu principal no futuro; item de menu: direcional, A/Enter, B/Esc, foco `star-gold`; voz de caderno em primeira pessoa)
- [Source: _bmad-output/implementation-artifacts/2-5-janela-de-reacao-e-as-4-skills-iniciais.md] (padrão do prompt, Review Findings)

### Review Findings

Revisão de 2026-12-03 (Blind Hunter, Edge Case Hunter, Acceptance Auditor).

- [x] [Review][Decision] Skill aprendida ocupa vaga livre mesmo quando o jogador escolheu menos de 4 — `learn_skill` auto-ativa sempre que há menos de 4 ativas; não há como saber se o "menos de 4" foi escolha do jogador. Opções: manter o preenchimento automático; ou a skill nova entra inativa (só a inicial da criação sai ativa). **Resolvido:** mantém o preenchimento automático (sem mudança de código).
- [x] [Review][Decision] O avatar anda com as setas enquanto o repertório está aberto — o `player.gd` lê `Input.get_vector("ui_*")` por polling, então navegar nas linhas move o aluno no mapa e pode esbarrar num monstro e começar uma luta. Opções: congelar o avatar com o repertório aberto; congelar com a bolsa ou o repertório abertos; só fechar tudo quando a luta começa. **Resolvido:** o avatar fica parado com o repertório aberto (grupo `blocks_player_movement`); bolsa e repertório fecham quando a luta começa.
- [x] [Review][Patch] `learn_skill` ignora a trava: as ativas mudam no meio da luta [resources/student/student_data.gd:learn_skill]
- [x] [Review][Patch] Bolsa e repertório continuam abertos quando a luta começa, e o botão "Repertório" aparece com a bolsa aberta no meio da luta (mesma camada 20 do combate) [scenes/main/main.gd:_enter_combat, scenes/bag_ui/bag_ui.gd:_can_open_repertoire]
- [x] [Review][Patch] O foco escapa do repertório para a bolsa embaixo (sem anel de foco) [scenes/repertoire/repertoire_ui.gd:_refresh]
- [x] [Review][Patch] "Aprender todas (debug)" descarta a seleção local ainda não confirmada [scenes/repertoire/repertoire_ui.gd:_on_debug_learn_all]
- [x] [Review][Patch] `active_skills` com ids que não são mais conhecidos dá lista vazia em vez do padrão [resources/student/student_data.gd:active_skill_ids]
- [x] [Review][Patch] O fim de uma luta pode destravar a luta seguinte (bool sem dono; `_exit_tree` roda no fim do quadro) [scenes/combat/combat.gd:_exit_tree]
- [x] [Review][Patch] Largura do cartão calculada uma vez só (redimensionar a janela) [scenes/repertoire/repertoire_ui.gd:_build_ui]
- [x] [Review][Patch] `StudentFactory` ignora a recusa do `learn_skill` sem log [systems/progression/student_factory.gd:create]
- [x] [Review][Patch] Comentário do "Salvar" da bolsa ficou em cima da função nova [scenes/bag_ui/bag_ui.gd:_can_open_repertoire]
- [x] [Review][Patch] Mensagens com "4" fixo em vez de `{max}` [data/localization/ui.csv:REPERTOIRE.REASON_FULL, REASON_TOO_MANY]
- [x] [Review][Patch] Mouse sobre a linha não dá foco (EXPERIENCE.md: "o mouse sobre um item equivale ao foco") [scenes/repertoire/repertoire_ui.gd:_make_button]
- [x] [Review][Patch] Testes fracos: mensagem do repertório vazio não conferida; save só do `StudentData` (não pelo `PlayerData.duplicate(true)`); reação inativa sem controle positivo; `test_no_reaction_prompt_without_student` (2.5) passa sem chegar ao turno do inimigo [tests/]
- [x] [Review][Defer] Espaço é `ui_accept` e `toggle_bag` ao mesmo tempo: com foco num botão da bolsa ou do repertório, Espaço aperta o botão em vez de fechar a bolsa [project.godot, scenes/bag_ui/bag_ui.gd] — deferred, pre-existing
- [x] [Review][Defer] Skill conhecida que sumiu do conteúdo pode ser marcada e ocupa uma vaga ativa [scenes/repertoire/repertoire_ui.gd:_add_row] — deferred, pre-existing (ids renomeados são da migração do save, Story 4.1)

Dismissed (8): desvio de formato da linha (efeito num Label abaixo do botão; AC 6 atendido), tipo por `SKILL.KIND.*`, reparent do combate, teste de debug com mais de 10 skills, reconstrução das linhas a cada toggle, texto do botão da bolsa sem retradução, `confirmed` sem mudança, asserções fracas de fase da 2.5 já cobertas.

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Os erros "Remote Debugger: Unable to connect to host '127.0.0.1:0'" do `--headless --editor --quit` são do ambiente, não do projeto.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: `StudentData` ganhou `MAX_KNOWN_SKILLS = 10`, `active_skills` (`@export`), `active_skills_locked` (só de execução), `learn_skill` e `set_active_skills` com os motivos `REASON_*`. `active_skill_ids()` devolve as escolhidas que ainda são conhecidas, na ordem das conhecidas; com `active_skills` vazio (save antigo, ou alunos montados direto nos testes), devolve as 4 primeiras conhecidas. Por isso os testes antigos que fazem `known_skills.assign(...)` continuam valendo. O `StudentFactory` aprende a skill inicial por `learn_skill`, e ela já sai ativa.
- T2: `combat.gd` trava o repertório no `start_combat` (só com `state.student`, isto é, solo) e destrava no `_exit_tree`, guardando a referência em `_locked_student`. Sem aluno nada muda: hash das fumaças igual.
- T3: `scenes/repertoire/repertoire_ui.gd` (`CanvasLayer` 20, por `preload`). Uma linha-botão por skill conhecida ("[x] Nome (Tipo · custo)"), o efeito em texto, o contador "Ativas: N de 4" e a mensagem do motivo. Confirmar/Cancelar, `ui_cancel` cancela, foco na 1ª linha, devolve o foco ao fechar. A largura é 60% da viewport. "Aprender todas (debug)" só em `OS.is_debug_build()`. O custo usa a mesma regra do menu do Intervir; se a skill não está no conteúdo, aparece "id — skill desconhecida".
- T4: a Bolsa tem o botão "Repertório" (`tr`), visível só fora de `combat_mode`/`forced_swap` e com aluno. A tela abre como filha da bolsa e fecha junto com ela, sem aplicar a seleção.
- T5: 17 chaves `REPERTOIRE.*` no `ui.csv`, tradução reimportada.
- T6: testes novos: `test_student_data.gd` (10), `test_repertoire_ui.gd` (15, com a Bolsa), +3 em `test_combat_student_scene.gd`, +1 em `test_combat_reactions.gd` e 1 asserção nova em `test_student_factory.gd`. **544 testes passam** (eram 515).
- T7: fumaças OK com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.
- **Não testado em execução:** a tela com janela (leitura, foco com controle real, a tela sobre a bolsa). O teste manual está nos Dev Notes.

### File List

- scenes/repertoire/repertoire_ui.gd (NEW, + .uid)
- tests/resources/test_student_data.gd (NEW, + .uid)
- tests/scenes/test_repertoire_ui.gd (NEW, + .uid)
- resources/student/student_data.gd (UPDATE)
- systems/progression/student_factory.gd (UPDATE)
- scenes/combat/combat.gd (UPDATE)
- scenes/bag_ui/bag_ui.gd (UPDATE)
- scenes/main/main.gd, scenes/player/player.gd (UPDATE, revisão)
- data/localization/ui.csv, data/localization/ui.pt_BR.translation (UPDATE)
- tests/systems/progression/test_student_factory.gd, tests/scenes/combat/test_combat_student_scene.gd, tests/systems/combat/test_combat_reactions.gd (UPDATE)
- _bmad-output/implementation-artifacts/deferred-work.md (UPDATE)
- _bmad-output/implementation-artifacts/sprint-status.yaml, _bmad-output/implementation-artifacts/2-6-repertorio-de-10-skills-e-4-ativas.md (UPDATE)

## Change Log

- 2026-12-03: Implementação da Story 2.6. Repertório no `StudentData` (até 10 conhecidas, até 4 ativas escolhidas; save antigo cai nas 4 primeiras), trava do repertório durante o combate, tela do repertório aberta pela Bolsa fora de combate (com "Aprender todas" só em debug). 29 testes novos; 544 passam; hash das fumaças igual.
- 2026-12-03: Ajustes da revisão. Decisões: skill aprendida continua preenchendo vaga livre; o avatar fica parado com o repertório aberto. Patches: `learn_skill` respeita a trava; a trava tem dono (`lock_repertoire`/`unlock_repertoire`); bolsa e repertório fecham quando a luta começa (solo e cliente coop) e o botão some com o repertório travado; foco em anel e mouse dá foco; ativas obsoletas caem no padrão; largura relida a cada abertura; o "Aprender todas" mantém a seleção local; `StudentFactory` loga e recusa skill inicial inválida; mensagens com `{max}`; testes reforçados (incluindo o teste sem aluno da 2.5, que passava sem testar). 2 itens adiados (deferred-work). 555 testes passam; hash das fumaças igual.
