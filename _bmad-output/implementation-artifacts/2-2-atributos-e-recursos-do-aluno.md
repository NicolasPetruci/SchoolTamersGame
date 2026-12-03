---
baseline_commit: 581d5e654b97533d8c3fa47cdebffc8eabca1671
---

# Story 2.2: Atributos e recursos do aluno

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want rolar os atributos do aluno e ter recursos próprios,
so that a build seja minha.

## Acceptance Criteria

1. **Rolagem na criação (FR25).** A criação do aluno ganha um passo **Atributos**, depois da Classe: o aluno rola **1d4** (`Dice.world`, uma vez só — voltar e avançar não rola de novo) e distribui os pontos **livremente** nos 8 atributos, por cima dos bônus de raça, sem passar do teto do `CombatAttributes` (+5). A **distribuição padrão da classe** aparece como sugestão (um botão aplica; o jogador pode mudar tudo). Só avança com todos os pontos distribuídos. Fluxo final: Nome e aparência → Raça → Classe → **Atributos** → Ambição → Confirmação (6 passos; decisão do Project Lead, 2026-11-30).
2. **Rolagem a cada nível (FR25, [A9]).** A regra fica pronta para a subida de nível: `StudentProgression.level_up(student, rng)` sobe 1 nível (até `BalanceConfig.student_max_level = 15`) e soma 1d4 a `pending_attribute_points`; `spend_points(student, distribution)` aplica uma distribuição válida. A tela de subir de nível e o XP do aluno são do Epic 4.
3. **Recursos próprios (FR16).** O aluno tem **Vida, Vigor e a Energia da classe** como `Stat` próprios em `StudentData` (separados das criaturas), cheios na criação, com os valores base da classe (proposta aprovada, provisória):

   | Classe | Vida | Vigor | Energia |
   |---|---|---|---|
   | Mago | 16 | 10 | Mana 30 |
   | Curandeiro | 18 | 10 | Mana 30 |
   | Espadachim | 24 | 30 | Ki 10 |
   | Defensor | 28 | 30 | Ki 10 |

   O crescimento por nível dos recursos fica para o Epic 4 (com o XP do aluno).
4. **Salvo.** Atributos distribuídos, recursos (máximo e atual), tipo de energia e pontos pendentes vão no `.tres` com o `PlayerData`.
5. **Dados por classe.** Recursos base, tipo de energia e a ordem da distribuição padrão ficam nos dados de cada classe (`data/classes/*.tres`); o dado da rolagem e o nível máximo no `BalanceConfig`. Textos por `tr()`.
6. **Testes.** gdUnit4: rolagem 1–4 com seed; sugestão por classe (ordem, ciclo, pula atributo no teto); distribuição válida e inválida (soma errada, passa do +5, atributo inválido); `level_up` (nível, pontos pendentes, teto 15); recursos da classe no aluno criado; save `.tres` com recursos e pontos; tela: passo novo com o resultado do dado, sugestão, +/−, sem rolar de novo ao voltar, Avançar só com tudo distribuído, trocar de classe reaplica a sugestão.

## Tasks / Subtasks

- [x] **T1. Dados** (AC: 3, 5)
  - [x] `StudentClassData`: `base_vida`, `base_vigor`, `base_energy: int`, `energy_resource_key` (`RESOURCE.MANA` / `RESOURCE.KI`), `suggested_attributes: Array[int]` (ordem de prioridade — Mago: Magia, Conhecimento, Sentidos · Curandeiro: Magia, Carisma, Resistência · Espadachim: Combate, Perícia, Sentidos · Defensor: Resistência, Combate, Fortuna). Preencher os 4 `.tres`.
  - [x] `ContentDB.validate_kind` (classes): recursos > 0, `energy_resource_key` não vazio, `suggested_attributes` não vazio e só com os 8 atributos.
  - [x] `BalanceConfig`: `student_attribute_die := 4`, `student_max_level := 15` (+ `balance.tres`).
  - [x] `StudentData`: `vida: Stat`, `vigor: Stat`, `energia: Stat`, `energy_resource_key: String`, `pending_attribute_points: int` (padrões que não quebram o `.tres` da 2.1).
- [x] **T2. Regras** (AC: 1, 2)
  - [x] `systems/progression/student_progression.gd` (`class_name StudentProgression`, estático, puro com o RNG passado): `roll_points(rng) -> int` (1d`student_attribute_die`), `suggested_distribution(student_class, attributes, points) -> Dictionary` (1 ponto por atributo em ciclo pela ordem da classe, pulando quem chegaria acima de +5), `validate_distribution(attributes, distribution, points) -> String` ("" ou a chave do erro), `apply_distribution(attributes, distribution)`, `level_up(student, rng) -> int` (pontos ganhos; 0 no teto), `spend_points(student, distribution) -> bool`.
  - [x] `StudentFactory.create(..., distribution: Dictionary, points: int)`: aplica raça → distribuição (validada contra os `points` rolados) → recursos da classe (cheios).
- [x] **T3. Tela** (AC: 1)
  - [x] `character_creation.gd`: `Step.ATTRIBUTES` entre CLASS e AMBITION (o enum e os títulos crescem; os passos depois mudam de número). Ao entrar a primeira vez: `rolled_points = StudentProgression.roll_points(Dice.world)` e a sugestão da classe; voltar/avançar não rola de novo; trocar de classe (com pontos já rolados) reaplica a sugestão.
  - [x] Passo: resultado do dado ("Você rolou N no 1d4"), pontos restantes, por atributo: valor (raça + pontos) e botões − / + (com `focus_key`, como os outros controles), botão "Usar a sugestão da classe". Avançar desabilitado com o motivo enquanto sobrar ponto.
  - [x] Confirmação: mostra os atributos finais e os recursos (Vida, Vigor, Energia).
  - [x] API para o teste: `add_point(attr)`, `remove_point(attr)`, `apply_suggestion()`, `points_left()`.
- [x] **T4. Textos** (AC: 5): `CREATION.STEP_ATTRIBUTES`, `CREATION.ROLL_RESULT` ("Você rolou {n} no 1d4"), `CREATION.POINTS_LEFT`, `CREATION.SUGGESTION`, `CREATION.ERR_POINTS_LEFT`, `CREATION.ERR_POINTS_OVER`, `CREATION.RESOURCES`, `RESOURCE.VIDA`, `RESOURCE.KI` (o `RESOURCE.MANA`/`VIGOR` já existem).
- [x] **T5. Testes** (AC: 6): `tests/systems/progression/test_student_progression.gd`; atualizar `test_student_factory.gd` (nova assinatura, recursos, save `.tres` com recursos/pontos) e `test_character_creation.gd` (passo novo; `_fill_until_confirm` passa pelos 6 passos; o teste de layout continua). Cada teste novo falharia sem o código. Suíte verde.
- [x] **T6. Regressão**: `tools/smoke/run_smokes.ps1` (hash `6dbc9312…`); fumaça do fluxo completo (título → criação → overworld) com o aluno tendo recursos. Pedir ao usuário: Novo Jogo, ver a rolagem, usar a sugestão e mudar à mão, voltar e conferir que não rolou de novo, confirmar, salvar e carregar.

### Review Findings

- [x] [Review][Decision] Pontos que não cabem — **Seguido o recomendado (o Project Lead disse "pode seguir"): o que não cabe se perde** (`StudentProgression.spendable`; a distribuição gasta só o que cabe e o resto é descartado). com 1d4 na criação e a cada um dos 14 níveis, o aluno ganha de 15 a 60 pontos (média ~37), mas os 8 atributos só comportam 40 acima de zero (teto +5). Quando tudo chega ao teto, `spend_points` (tudo ou nada) nunca mais aceita e os pendentes se acumulam para sempre. Decidir: o que sobra além do que cabe se perde (gastar até encher), ou guardar para algo futuro.
- [x] [Review][Decision] Trocar de raça descarta a distribuição manual — **Seguido o recomendado: só volta à sugestão se ficar inválida** (`_keep_distribution_valid` na troca de raça e nas escolhas do Humano; a troca de classe continua reaplicando). `select_race` reaplica a sugestão sempre (o AC só pedia na troca de classe), e mudar as escolhas do Humano não revalida nada. Decidir: reaplicar só quando a distribuição atual ficar inválida (e revalidar também nas escolhas do Humano), ou manter.
- [x] [Review][Patch] Testes vazios ou fracos: `test_point_cannot_pass_the_cap` passa sem a trava do teto; "rola uma vez" pode passar por sorte (não confere que o RNG não foi consumido de novo); sugestão comparada com a própria função; widgets só pelo "+" (falta "−", botão da sugestão, `disabled`, foco); save não confere `current_value`, `vigor` e `pending_attribute_points` [tests/scenes/test_character_creation.gd, tests/systems/progression/test_student_factory.gd]
- [x] [Review][Patch] "−", "+" e "(+%d)" literais na tela; a 2.1 levou o "—" para o `tr()` — mesmo padrão aqui [scenes/character_creation/character_creation.gd:_render_attributes]
- [x] [Review][Patch] `CREATION.ERR_POINTS_OVER` usado para dois motivos (passou do teto e pontos demais) [systems/progression/student_progression.gd:validate_distribution]
- [x] [Review][Patch] Fábrica não limita `points` ao dado (`points <= student_attribute_die`); `spend_points` com 0 pendentes devolve sucesso; dado do aluno no `BalanceConfig` sem conferência de "dado real" [systems/progression/student_factory.gd, systems/progression/student_progression.gd]
- [x] [Review][Patch] Foco volta para um botão −/+ que ficou desabilitado depois do redesenho [scenes/character_creation/character_creation.gd:_render]
- [x] [Review][Patch] Validador de classe: falta fixture com atributo inválido na sugestão [tests/fixtures/content/classes/]
- [x] [Review][Patch] EXPERIENCE.md ainda lista o fluxo de 5 passos [_bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md:33]
- [x] [Review][Defer] Save da 2.1 carrega o aluno com Vida/Vigor/Energia 0/0 e sem pontos da criação; nada lê esses recursos ainda — vira bug quando o combate (2.3+) ou o Epic 4 usarem [resources/student/student_data.gd] — deferred, pre-existing
- [x] [Review][Defer] Ordem da sugestão nos `.tres` das classes em números do `AttributeType` (mesmo risco das raças) [data/classes/*.tres] — deferred, pre-existing

## Dev Notes

### Escopo

- Rolagem 1d4 + distribuição na criação, regra de subida de nível pronta (sem tela), recursos do aluno.
- **Fora:** XP do aluno e a tela de subir de nível (Epic 4), crescimento dos recursos por nível (Epic 4), recuperação só na escola / itens no campo (FR16 — escola é Epic 4, itens do aluno na 2.4), uso dos recursos em combate (2.3+).

### Decisões do Project Lead (2026-11-30, antes do dev)

1. Recursos base por classe: a tabela do AC3 (provisória, nos `.tres` das classes).
2. Passo novo **Atributos** depois da Classe (6 passos; a EXPERIENCE.md lista 5 — esta história amplia o fluxo).
3. Distribuição padrão: a ordem do T1, 1 ponto por atributo em ciclo.
4. Crescimento dos recursos por nível fica para o Epic 4.

### Pontos em aberto (sem decisão; seguir a proposta e registrar)

- O 1d4 dá entre 1 e 4 pontos no total (não 1d4 por atributo) — leitura literal do GDD ("rola 1d4 e distribui os pontos como quiser").
- A rolagem usa `Dice.world` (RNG do mundo, fora do combate), sem seed fixo; o teste passa o próprio RNG.

### Estado atual (lido no código)

- `scenes/character_creation/character_creation.gd` (2.1 + revisão): `enum Step { NAME, RACE, CLASS, AMBITION, CONFIRM }`, `STEP_TITLES`, estado em variáveis (`plus_choices`, `minus_choices`, `class_id`, `ambition`), `_render` com `_focus_key` para devolver o foco, `_button(text, cb, key)`, `_attribute_grid()` (prévia), `preview_attributes()` (raça), `confirm()` → `StudentFactory.create(...)`, `hand_off`. A tela ocupa a janela com `set_anchors_and_offsets_preset` (correção depois do teste manual).
- `systems/progression/student_factory.gd`: valida nome, ambição, aparência, raça/classe pelo `ContentDB`, `RaceBonus`; cria `StudentData` com `attributes`, `known_skills`.
- `resources/student/student_data.gd`: `Ambition`, `APPEARANCE_COUNT`, `set_student_class` uma vez, `level := 1`.
- `resources/student/student_class_data.gd`: skill inicial (nome, tipo, efeito, `skill_cost_amount`, `skill_cost_resource_key`).
- `common/content_db.gd`: `validate_kind` com regras por tipo (`_race_errors`; classe sem skill inicial; `id` = nome do arquivo).
- `CombatAttributes`: −10..+5 com `add_value`; `Stat(max, current)`.
- `Dice.world`: RNG do overworld (`Dice.world.randi_range`).

### Regra de ouro

- O combate não muda: fumaças com hash `6dbc9312…`.
- Save da 2.1 (aluno sem recursos) carrega sem erro (Stat com padrão 0); não há migração (protótipo sem jogadores).

### Arquivos

- **NEW:** `systems/progression/student_progression.gd`, `tests/systems/progression/test_student_progression.gd`.
- **UPDATE:** `resources/student/{student_class_data,student_data}.gd`, `data/classes/*.tres`, `resources/balance/balance_config.gd`, `data/balance/balance.tres`, `common/content_db.gd`, `systems/progression/student_factory.gd`, `scenes/character_creation/character_creation.gd`, `data/localization/ui.csv`, testes da 2.1.

### Testing standards

- gdUnit4; `RandomNumberGenerator` com `seed` fixo nos testes das regras; na tela, conferir que o passo não rola de novo (guardar o valor e voltar/avançar).
- `--headless --editor --quit` depois de `class_name` novo e CSV.

### Previous Story Intelligence (2.1)

- Revisão da 2.1: `OptionButton` troca id −1 pelo índice (use ids próprios); teste pelos widgets (sinais), não só pelos setters; foco volta ao controle usado (`focus_key`); cor de foco `star-gold` `#f2c14e`; texto só por `tr()`; não usar `_get` como nome de método (virtual do `Object`); tela raiz precisa de `set_anchors_and_offsets_preset` (bug visto no jogo).
- Retro do Epic 1: conflitos antes do dev (feito acima), teste que falharia sem o código, fumaças por `tools/smoke/run_smokes.ps1`.

### Git intelligence

- `2f350e6` revisão 2.1, `c670dd7` Story 2.1, `bdc9030` criação da 2.1.

### Project Context Rules

- Números de balanceamento no `BalanceConfig`; dados de classe como conteúdo em `data/classes/` (decisão da 2.1).
- Estado do jogador em sub-recursos do `PlayerData`; enums salvos com valor novo no fim; texto por `tr()`.
- Rolagem só pelo `Dice` (aqui `Dice.world`), nada de `randi()` solto.
- GDScript tipado, `class_name` em inglês, comentários `##` em português. Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.2] (FR16, FR25)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md] (Character System: pontos 1d4, distribuição padrão, recursos base; [A9])
- [Source: _bmad-output/implementation-artifacts/2-1-criar-o-aluno.md] (tela, fábrica, revisão)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- A sessão caiu no meio da implementação (antes dos testes); retomada a partir do estado no disco, conferido pelo `git status`/`git diff`.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- Decisões do Project Lead (2026-11-30): recursos base da tabela do AC3, passo Atributos depois da Classe, sugestão Mago (Magia, Conhecimento, Sentidos) · Curandeiro (Magia, Carisma, Resistência) · Espadachim (Combate, Perícia, Sentidos) · Defensor (Resistência, Combate, Fortuna), crescimento dos recursos no Epic 4.
- T1: `StudentClassData` ganhou `base_vida`, `base_vigor`, `base_energy`, `energy_resource_key`, `suggested_attributes` (preenchidos nos 4 `.tres`); `StudentData` ganhou `vida`, `vigor`, `energia`, `energy_resource_key`, `pending_attribute_points`; `BalanceConfig.student_attribute_die = 4` e `student_max_level = 15`; o validador de classes confere recursos e sugestão. `CombatAttributes.MIN_VALUE/MAX_VALUE` substituem os −10/+5 repetidos no `add_value` (o `export_range` continua com literais).
- T2: `StudentProgression` (`roll_points`, `suggested_distribution` em ciclo pulando o teto, `validate_distribution`, `apply_distribution`, `level_up` até o nível 15 com pontos pendentes, `spend_points`, `apply_class_resources`). `StudentFactory.create` recebe `distribution` e `points` (o 1d4 rolado) e valida antes de aplicar; recursos da classe cheios.
- T3: `Step.ATTRIBUTES` entre Classe e Ambição (6 passos); rola uma vez ao entrar (`roll_rng`, padrão `Dice.world`) e aplica a sugestão; trocar de classe ou de raça com pontos rolados reaplica a sugestão; botões −/+ por atributo com `focus_key`; "Usar a sugestão da classe"; confirmação mostra os recursos. Os símbolos "−"/"+" dos botões não passam por `tr()` (são sinais, não texto).
- T4: 9 chaves novas no `ui.csv`.
- T5: `test_student_progression.gd` (8), `test_student_factory.gd` (+3 e nova assinatura; o save `.tres` confere pontos e recursos), `test_character_creation.gd` (+7; fluxo de 6 passos), `test_content_db.gd` (validador de classes). 332 testes passam.
- T6: `run_smokes.ps1` OK (hash `6dbc93124bba5bb80fe9ffd2192308f3`); fumaça do fluxo completo: Defensor fada, rolou 3, sugestão gasta tudo, Vida 28 / Vigor 30 / Ki 10 no overworld. Teste manual pedido ao usuário.

### File List

- systems/progression/student_progression.gd (NEW, + .uid)
- tests/systems/progression/test_student_progression.gd (NEW, + .uid)
- resources/student/student_class_data.gd, resources/student/student_data.gd, resources/combat_attributes/combat_attributes.gd (UPDATE)
- data/classes/{mago,curandeiro,espadachim,defensor}.tres (UPDATE)
- resources/balance/balance_config.gd, data/balance/balance.tres (UPDATE)
- common/content_db.gd, systems/progression/student_factory.gd, scenes/character_creation/character_creation.gd (UPDATE)
- data/localization/ui.csv, data/localization/ui.pt_BR.translation (UPDATE)
- tests/systems/progression/test_student_factory.gd, tests/scenes/test_character_creation.gd, tests/common/test_content_db.gd (UPDATE)
- _bmad-output/implementation-artifacts/sprint-status.yaml, _bmad-output/implementation-artifacts/2-2-atributos-e-recursos-do-aluno.md (UPDATE)

## Change Log

- 2026-12-02: Implementação da Story 2.2. Passo Atributos na criação (1d4 uma vez, sugestão da classe, ±), regra de subida de nível com pontos pendentes, recursos do aluno por classe. 18 testes novos; 332 passam; fumaças OK.
- 2026-12-03: Ajustes da revisão de código. Pontos que não cabem nos atributos se perdem (nunca travam pendência); troca de raça/escolhas do Humano só reaplicam a sugestão se a distribuição ficar inválida (as duas decisões seguiram o recomendado, "pode seguir" do Project Lead); erro separado para pontos demais (`ERR_POINTS_TOO_MANY`); fábrica limita `points` ao dado; `spend_points` sem pendentes falha; foco não vai para botão desabilitado; "−", "+" e "(+n)" por `tr()`; EXPERIENCE.md com o fluxo de 6 passos; testes refeitos (teto de verdade, RNG usado uma vez, sugestão com ordem concreta, botões − e sugestão, foco, save com atual/vigor/pendentes, dados reais no `BalanceConfig`) e fixture de sugestão inválida. 339 testes passam; fumaças OK. 2 itens adiados.
