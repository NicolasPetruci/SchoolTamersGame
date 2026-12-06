---
baseline_commit: 124feb0818d9e7fbdc452ef2cb58a3530b3c2554
---

# Story 2.7: Sinergia espécie × classe

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want que minha criatura renda mais com a minha classe,
so that a combinação importe.

## Acceptance Criteria

1. **Tabela no `BalanceConfig` (FR22).** O `BalanceConfig` ganha a tabela `species_class_synergy`, que liga o id da espécie (`ContentDB`) ao bônus por id de classe (`mago`, `espadachim`, `curandeiro`, `defensor`). Os valores vão de 0 a +3 (`SYNERGY_MIN = 0` e `SYNERGY_MAX = 3`). A consulta é `BalanceConfig.synergy_bonus(species_id, class_id) -> int`:
   - Devolve 0 para espécie fora da tabela, classe fora da linha ou qualquer id vazio.
   - Um valor fora de 0..3 é limitado à faixa e registrado com `Log.warn` (uma vez por consulta, sem travar a luta).
2. **Valores iniciais (GDD M2, [ASSUMPTION]).** O `balance.tres` traz a linha da única espécie de ovo que já existe: `dragao_do_fim_filhote` → Mago +3, Espadachim +2, Curandeiro 0, Defensor +1. As outras 3 linhas do GDD (Lobo Negro do Mar, Serpente Basilisco, Tartaruga de Cristal) entram na Story 3.1, junto com as espécies. As selvagens atuais (slime, lobo_sombrio, fera_vermelha) não têm linha e ficam com 0.
3. **Bônus no acerto.** Quando uma criatura do time do jogador (`TEAM_PLAYER`) ataca numa luta com aluno (`state.student != null`), o acerto soma `synergy_bonus(criatura.species_id, student.student_class_id)`. Isso vale para todos os acertos que passam por `hit_terms`: ataque básico, ataque com custo, área e a conta do teste oposto da Defesa Rápida (que só vê inimigo atacando, então não muda).
   - **Sem bônus** para: criatura inimiga, luta sem aluno (fumaças, coop, save sem aluno), bônus 0, criatura sem `species_id` e o ataque do próprio aluno pelo Intervir (`_student_hit`), porque a sinergia é da criatura.
4. **Na conta da rolagem.** O bônus entra como termo `{"label": &"SYNERGY", "value": n}` em `hit_terms`, então a regra e a tela usam a mesma soma (padrão da Story 1.6). Ele só aparece quando é diferente de 0. O popup e o histórico mostram "+ Sinergia 3" (chave `ROLL.TERM_SYNERGY`, pt_BR "Sinergia"). A ordem dos termos é atributo, altura, Abençoar, **Sinergia**, Atrapalhar.
5. **A Fagulha inicial tem espécie.** O jogo novo dá ao jogador a Fagulha com `species_id = &"dragao_do_fim_filhote"`, criada pela `CreatureFactory`. Hoje ela é um `duplicate(true)` do `.tres` e chega com `species_id` vazio, então nunca receberia a sinergia.
6. **Nada muda sem aluno.** As lutas sem aluno continuam idênticas: o hash das fumaças (`6dbc93124bba5bb80fe9ffd2192308f3`) não muda, e nenhuma rolagem nova de dado entra na sequência.

## Tasks / Subtasks

- [x] **T1. Tabela e consulta no `BalanceConfig`** (AC: 1, 2)
  - [x] Em `resources/balance/balance_config.gd`, novo `@export_group("Sinergia")`:
    - `const SYNERGY_MIN := 0` e `const SYNERGY_MAX := 3`;
    - `@export var species_class_synergy: Dictionary = {}`, com comentário do formato `{&"especie": {&"classe": int}}`.
  - [x] Padrão no script igual ao `.tres` (regra do arquivo): a linha do `dragao_do_fim_filhote`.
  - [x] `func synergy_bonus(species_id: StringName, class_id: StringName) -> int`, um método de instância chamado por `BalanceConfig.current().synergy_bonus(...)`:
    - devolve 0 quando falta a espécie, a linha ou a classe;
    - um valor fora da faixa é limitado com `clampi` e registrado com `Log.warn("balance", ...)`.
  - [x] Em `data/balance/balance.tres`, `species_class_synergy = {&"dragao_do_fim_filhote": {&"mago": 3, &"espadachim": 2, &"curandeiro": 0, &"defensor": 1}}`.
  - [x] Testes em `tests/resources/test_balance_config.gd` (criar o arquivo, ou usar o que já existir):
    - linha conhecida;
    - espécie, classe e ids desconhecidos ou vazios dão 0;
    - valor 5 vira 3 e valor −1 vira 0;
    - o `.tres` carregado tem os 4 valores do Dragão.
- [x] **T2. Termo de sinergia no acerto** (AC: 3, 4, 6)
  - [x] Em `systems/combat/combat_controller.gd`, `hit_terms`: depois de Abençoar e antes de `HINDER`, chamar `var synergy := _synergy_bonus(attacker)`. Se o valor não for 0, anexar `{"label": &"SYNERGY", "value": synergy}`.
  - [x] `func _synergy_bonus(unit: CombatUnit) -> int`:
    - devolve 0 se `state.student == null` ou se `unit.team != CombatState.TEAM_PLAYER`;
    - senão devolve `BalanceConfig.current().synergy_bonus(unit.creature.species_id, state.student.student_class_id)`.
  - [x] Não mexer em `_student_hit`, porque o aluno não ganha sinergia.
  - [x] Atualizar o comentário de `hit_terms`, que lista os termos.
- [x] **T3. Texto da conta** (AC: 4)
  - [x] Em `scenes/combat/roll_text.gd`, `term_label`: `&"SYNERGY"` → `_t("ROLL.TERM_SYNERGY")`.
  - [x] Em `data/localization/ui.csv`, adicionar `ROLL.TERM_SYNERGY,Sinergia,,` logo após `ROLL.TERM_HINDER`. Depois reimportar (veja os Dev Notes).
  - [x] Teste em `tests/scenes/combat/test_roll_text.gd`: a expressão com o termo SYNERGY 3 dá `"d20 (14) + Combate 2 + Sinergia 3"`.
- [x] **T4. Fagulha inicial com espécie** (AC: 5)
  - [x] Em `scenes/player/player.gd`, o jogo novo cria a criatura com `CreatureFactory.from_species(STARTER_SPECIES)`, sendo `const STARTER_SPECIES := &"dragao_do_fim_filhote"`.
    - Fallback: `starter_creature.duplicate(true)` com `Log.warn` se a fábrica devolver null (ContentDB sem a espécie).
    - Manter o `@export var starter_creature` para esse fallback; nenhuma `.tscn` sobrescreve esse campo, como `grep` confirma.
  - [x] Não preencher `species_id` no `.tres` da espécie: `tests/common/test_creature_factory.gd` exige o modelo vazio, porque o id vem da fábrica.
- [x] **T5. Testes de combate** (AC: 3, 4, 6)
  - [x] Em `tests/systems/combat/test_combat_synergy.gd` (novo), montar o estado como os testes de reação e de aluno já fazem (veja `test_combat_reactions.gd` e `test_combat_student_scene.gd`) e cobrir:
    - Dragão do jogador com aluno Mago: `hit_terms` tem `SYNERGY` 3, e o `roll_made` do ataque mostra o termo e o `total` com o +3.
    - Mesmo Dragão com aluno Curandeiro (0): sem termo.
    - Sem aluno: sem termo.
    - Inimigo atacando o jogador: sem termo, mesmo que a espécie dele esteja na tabela.
    - Criatura com `species_id` vazio: sem termo.
    - Regra de verdade: com `Dice.set_seed`, achar um natural que erra contra a CE sem o bônus e acerta com +3 (ou montar `dodge_class` para isso) e conferir que `resolve_attack_hit` devolve `true` só com o aluno Mago.
  - [x] Teste da T4: o jogo novo dá ao inventário uma criatura com `species_id == &"dragao_do_fim_filhote"`. Se instanciar o `player.tscn` for pesado demais, testar só o helper. Para isso, extrair `static func _new_starter() -> CreatureData` em `player.gd`.
- [x] **T6. Validação final** (AC: 6)
  - [x] Reimportar, rodar a suíte inteira e depois as fumaças. Hash esperado: `6dbc93124bba5bb80fe9ffd2192308f3`.

### Review Findings

- [x] [Review][Decision] Fagulha de save antigo fica sem sinergia — **Resolvida: preencher no load** (`CreatureFactory.backfill_species_id`, chamado no load do `player.gd`). um save de antes da 2.7 tem a Fagulha com `species_id` vazio, e nada preenche o id no load. A story adiou isso para a migração do save (4.1); a alternativa é preencher já no load pela `evolution_line` (o mesmo `.tres` em todos os estágios).
- [x] [Review][Patch] Teste de ordem passa mesmo sem SYNERGY (find = −1) e não monta Abençoar [tests/systems/combat/test_combat_synergy.gd]
- [x] [Review][Patch] `assert_object` em StringName no outcome; usar `assert_that` [tests/systems/combat/test_combat_synergy.gd]
- [x] [Review][Patch] Teste do `.tres` não distingue o `.tres` do padrão do script [tests/resources/test_balance_config.gd]
- [x] [Review][Patch] Fallback da Fagulha inicial sai sem `species_id` [scenes/player/player.gd]
- [x] [Review][Patch] Ids da tabela de sinergia (espécie e classe) não são validados como conteúdo [tests/common/test_content_db.gd]
- [x] [Review][Patch] Chave String (editada no Inspector) não é achada pela consulta com StringName [resources/balance/balance_config.gd]
- [x] [Review][Patch] Valor de célula não numérico quebra o `int()` no meio do acerto [resources/balance/balance_config.gd]
- [x] [Review][Patch] Aviso de valor fora da faixa repete a cada ataque; avisar uma vez por par [resources/balance/balance_config.gd]
- [x] [Review][Patch] Teste do ataque básico depende do seed sem conferir o natural (1/20 não mostra termos) [tests/systems/combat/test_combat_synergy.gd]
- [x] [Review][Patch] Caminho de fallback da criatura inicial sem teste [tests/systems/combat/test_combat_synergy.gd]
- [x] [Review][Patch] Conta "total 11" supõe Combate 0 sem pôr o atributo [tests/systems/combat/test_combat_synergy.gd]

## Dev Notes

### Onde está cada coisa hoje (lido antes de escrever esta story)

- **Acerto — uma fonte só:** `CombatController.hit_terms(attacker, target, attack_attribute)` (`systems/combat/combat_controller.gd` ~1771) monta os termos: atributo, `HEIGHT`, `BLESSING` e `HINDER`. `resolve_attack_hit` (~1483) **soma os termos** para chegar ao bônus e emite o `roll_made` com eles.
  - Chamadores: ataque básico (~887), ataque com custo (~1000), área (~1091) e a Defesa Rápida (~826, que usa o total do inimigo).
  - Pôr o termo dentro de `hit_terms` basta para a regra e a tela saírem juntas. **Não** somar o bônus em outro lugar.
- **Ataque do aluno:** `_student_hit` (~580) monta os próprios termos (só o atributo). Fica como está.
- **Time:** `CombatUnit.team`, com `CombatState.TEAM_PLAYER = 0` e `TEAM_ENEMY = 1`.
- **Aluno:** `state.student` só existe no modo `local` (`scenes/combat/combat.gd:320`). No coop e nas fumaças é null. A sinergia segue isso sem código extra.
- **Espécie:** `CreatureData.species_id` (`resources/creature/creature.gd:9`) é posto pela `CreatureFactory.from_species` e **não muda na evolução**. O que muda é `species`, o nome exibido. A chave da tabela é o id da linha (`dragao_do_fim_filhote` vale para o Dragão evoluído também).
- **Classe:** `StudentData.student_class_id` (`mago`, `espadachim`, `curandeiro`, `defensor`, como em `data/classes/<id>.tres`).
- **Rolagem na tela:** `RollText.expression` / `term_label` (`scenes/combat/roll_text.gd` ~63–79). Cada label novo precisa de um ramo no `match`; senão cai em `ATTR.<label>`, sem tradução.
- **Fagulha inicial:** `player.gd:67` faz `starter_creature.duplicate(true)` com o `.tres` pré-carregado, então `species_id` fica vazio. O debug (C), o mapa e as ninhadas já usam a `CreatureFactory`.

### Decisões

- **Tabela no `BalanceConfig`, não no `SpeciesData`:** é o que o AC do épico pede, e são números provisórios de balanceamento (GDD [ASSUMPTION] A1). A arquitetura cita "sinergia" no `SpeciesData`; se a Story 3.1 preferir mover a tabela para o conteúdo, a consulta `synergy_bonus` continua sendo o único ponto de leitura.
- **Só a linha que existe:** os ids das 3 espécies novas ainda não existem; quem cria esses ids é a 3.1. Linhas com id inventado agora podem não bater com o que a 3.1 criar. Valores do GDD para a 3.1:

  | Espécie | Mago | Espadachim | Curandeiro | Defensor |
  |---|---|---|---|---|
  | Lobo Negro do Mar | 0 | +3 | +1 | +2 |
  | Serpente Basilisco de Duas Cabeças | +2 | 0 | +3 | +1 |
  | Tartaruga de Cristal | +1 | 0 | +2 | +3 |

- **Save antigo:** uma Fagulha salva antes desta story continua com `species_id` vazio e fica sem sinergia. A correção é da migração do save (Story 4.1). Registrar no `deferred-work.md`. Para o teste manual, usar **jogo novo**.
- **Ordem dos termos:** a sinergia vem antes do Atrapalhar para as penalidades ficarem no fim da conta.
- **Sem dado novo:** a sinergia é fixa, então não altera a sequência de rolagens do seed.

### Armadilhas (lições das Stories 2.5 e 2.6)

- Depois de mexer no `ui.csv`, **reimportar** antes dos testes, senão a tradução fica velha e o teste de texto falha:
  `"D:/Softwares/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --editor --quit --path .`
  Os erros "Remote Debugger 127.0.0.1:0" no reimport são do ambiente e não indicam problema.
- O teste de "sem X" precisa provar que o caminho foi exercitado (lição do `test_no_reaction_prompt_without_student`): conferir que houve `roll_made` e que ele não tem o termo, em vez de só verificar a ausência.
- Testes que trocam `GameState.player` ou o locale devem restaurá-los no `after_test`.
- Editar com LF (`newline=''` no Python) e manter `##` nos comentários em português.
- O `BalanceConfig.current()` fica em cache estático. Nos testes da consulta, criar `BalanceConfig.new()` e preencher a tabela em vez de mexer no cache.

### Testes e comandos

- Suíte: `cmd //c "addons\\gdUnit4\\runtest.cmd --godot_binary D:\\Softwares\\Godot_v4.7.2-stable_win64.exe\\Godot_v4.7.2-stable_win64_console.exe --headless --ignoreHeadlessMode -c -a res://tests"` (hoje são 555 casos).
- Fumaças: `powershell -ExecutionPolicy Bypass -File tools/smoke/run_smokes.ps1 -Godot <exe>`. Esperado: o mesmo hash nas duas rodadas.

### Teste manual (para o Nicolas)

1. **Jogo novo** com aluno **Mago**, depois uma luta contra um selvagem no mapa. No popup ou histórico de rolagens, o ataque da Fagulha mostra "+ Sinergia 3".
2. Jogo novo com **Curandeiro**: nenhum termo de sinergia aparece.
3. O ataque do inimigo nunca mostra Sinergia.

### Project Structure Notes

- Arquivos alterados: `resources/balance/balance_config.gd`, `data/balance/balance.tres`, `systems/combat/combat_controller.gd`, `scenes/combat/roll_text.gd`, `data/localization/ui.csv` e a tradução, e `scenes/player/player.gd`.
- Arquivos novos: `tests/systems/combat/test_combat_synergy.gd`, e `tests/resources/test_balance_config.gd` se ainda não existir.
- Sem nó novo, sem cena nova e sem autoload novo.

### Project Context Rules

- Números de balanceamento ficam no `BalanceConfig`, sem número mágico [project-context: Critical Don't-Miss Rules].
- Criatura nova só pela `CreatureFactory` [project-context: Dados e save].
- Regra nova fica em função pura e testável. Testes com dado chamam `Dice.set_seed` ou `Dice.begin_combat` [project-context: Testing Rules].
- Mudança de combate: testar solo, host e cliente. Como só há aluno no solo, host e cliente só precisam continuar sem o termo.
- Dizer explicitamente o que não foi testado em execução.
- Dados só reais (d2/d4/d6/d8/d10/d12/d20). Esta story não rola dado.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.7] — AC do épico (FR22).
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#M2 — Ovos e criaturas] — tabela proposta e escala 0 a +3.
- [Source: gdd.md#Unit Types and Classes] — "sinergia de classe com o aluno vai de 0 a +3 no acerto".
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Configuration] — `BalanceConfig` como fonte dos números.
- [Source: _bmad-output/project-context.md] — regras de dados, combate e testes.
- [Source: _bmad-output/implementation-artifacts/2-6-repertorio-de-10-skills-e-4-ativas.md] — padrões de teste e armadilhas.

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Reimport depois do `ui.csv` (os erros "Remote Debugger 127.0.0.1:0" são do ambiente).
- Suíte: 570 casos, 0 erros, 0 falhas (eram 555; entraram 15).
- Fumaças: `OK: hash 6dbc93124bba5bb80fe9ffd2192308f3 nas duas rodadas`.

### Completion Notes List

- Análise de contexto concluída: guia do desenvolvedor criado.
- **T1:** criei `BalanceConfig.species_class_synergy`, com o mesmo padrão no script e no `.tres`. Só tem a linha do `dragao_do_fim_filhote` (Mago 3, Espadachim 2, Curandeiro 0, Defensor 1).
  - A consulta é o método de instância `synergy_bonus(species_id, class_id)`. Devolve 0 para id vazio, espécie ou classe fora da tabela e linha que não é `Dictionary`. Valor fora de 0..3 é limitado à faixa com `Log.warn`.
- **T2:** o termo `SYNERGY` entra em `hit_terms` depois de Abençoar e antes do Atrapalhar, pelo helper `_synergy_bonus`. Ele só vale com aluno, criatura do `TEAM_PLAYER` e bônus diferente de 0.
  - A regra e a conta saem da mesma soma, como já era para os outros termos. O ataque do aluno (`_student_hit`) não mudou.
- **T3:** adicionei `ROLL.TERM_SYNERGY` ("Sinergia") e o ramo correspondente em `RollText.term_label`.
- **T4:** o jogo novo cria a Fagulha por `CreatureFactory.from_species(STARTER_SPECIES)` em `_new_starter()`. Se a espécie não existir no ContentDB, cai no `starter_creature.duplicate(true)` com aviso. O `.tres` da espécie continua sem `species_id`.
- **T5:** criei `tests/systems/combat/test_combat_synergy.gd` com 9 casos:
  - Mago +3;
  - ordem dos termos;
  - classe com 0;
  - sem aluno;
  - inimigo;
  - criatura sem `species_id`;
  - um erro que vira acerto pela regra, com total e termo conferidos no `roll_made`;
  - o comando `basic_attack` completo;
  - a Fagulha inicial com `species_id`.
  - Mais 5 casos em `test_balance_config.gd` e 1 em `test_roll_text.gd`.
- **Sobre o ciclo red-green:** os testes foram escritos logo depois do código, não antes. Os testes do tipo "sem termo" conferem a lista de termos realmente montada, e o teste de regra só passa com o +3.
- ~~**Adiado:** Fagulha de save antigo sem `species_id`~~ → resolvido na revisão (ver abaixo).
- **Não testado em execução (com janela):** o popup e o histórico de rolagens mostrando "+ Sinergia 3" numa luta real. Os passos estão no "Teste manual" acima, e precisam de **jogo novo**.

- **Revisão (2026-12-05):** 1 decisão e 11 ajustes aplicados, 9 achados descartados.
  - **Save antigo:** `CreatureFactory.backfill_species_id` devolve o id da espécie no load. Ele procura a espécie do ContentDB com a mesma `evolution_line` (o mesmo `.tres` em todos os estágios, preservado no save, como o teste com `ResourceSaver` confirma). Quando a criatura não tem linha de evolução, compara pelo nome da espécie. Isso é chamado para cada `tamed_creatures` no load do `player.gd`.
  - **`synergy_bonus`:** aceita chave String (criada pelo Inspector) além de StringName. Valor não numérico dá 0. O aviso sai uma vez por par, guardado em `_synergy_warned`.
  - **Fallback da criatura inicial:** `_new_starter(species_id)` agora põe o `species_id` mesmo quando cai no `starter_creature`. Fica como método de instância, em vez do `static` que a T5 pedia, porque o fallback lê o export.
  - **Validação de conteúdo:** os ids da tabela de sinergia (espécie e classe) entram no `test_real_content_is_valid`.
  - **Testes reforçados:**
    - ordem completa dos termos, com Abençoar montado;
    - `assert_that` no outcome;
    - o natural do seed tem de ficar entre 2 e 19;
    - Combate 0 explícito;
    - o `.tres` conferido pelo texto do arquivo;
    - o caminho de fallback da criatura inicial.
  - **Descartados:**
    - o portão por time no coop (o aluno só existe no modo local);
    - creature nula (toda `CombatUnit` tem criatura);
    - HINDER, que é da 2.5;
    - hunks da 2.5 no diff;
    - o `Log.warn` sem teste dedicado (coberto pelo `_synergy_warned`);
    - o teste da criatura inicial só pelo helper, que a story permite;
    - o crítico e a falha crítica sem termos na conta, que é o comportamento de antes para todos os termos;
    - o `Log` dentro de um Resource, que ninguém chama em `@tool`.
- Suíte: 577 casos, 0 erros, 0 falhas. Fumaças: o mesmo hash nas duas rodadas.

### File List

- resources/balance/balance_config.gd
- data/balance/balance.tres
- systems/combat/combat_controller.gd
- scenes/combat/roll_text.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- scenes/player/player.gd
- tests/resources/test_balance_config.gd
- tests/scenes/combat/test_roll_text.gd
- tests/systems/combat/test_combat_synergy.gd (novo)
- tests/systems/combat/test_combat_synergy.gd.uid (novo)
- common/creature_factory.gd
- tests/common/test_creature_factory.gd
- tests/common/test_content_db.gd
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

## Change Log

- 2026-12-03: Story 2.7 implementada. Sinergia espécie × classe no `BalanceConfig`, termo `SYNERGY` no acerto e na conta da rolagem, e Fagulha inicial criada pela `CreatureFactory`. 15 testes novos.
- 2026-12-05: revisão de código. O `species_id` de save antigo é preenchido no load, a consulta de sinergia ficou mais robusta (chave String, valor inválido, aviso único) e os testes foram reforçados. Story concluída (done).
