---
baseline_commit: 5fdc1df9356154eb681cea25060d27adb0e8084c
---

# Story 3.5: XP, níveis e evolução

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want que minhas criaturas cresçam lutando,
so that eu veja o progresso.

## Acceptance Criteria

1. **Curva de XP no `BalanceConfig` (FR31, A10).**
   - `BalanceConfig.creature_xp_curve_factor: int = 50`, no grupo "Progressão" (novo): chegar ao nível N exige `factor × N × (N − 1)` de XP acumulada.
     - Nv 2 = 100, Nv 3 = 300, Nv 4 = 600, Nv 5 = 1000, Nv 30 = 43500.
     - Passar do Nv N ao N+1 custa `100 × N`.
   - A conta fica em `systems/progression/xp_curve.gd` (`class_name XpCurve`, static, pura):
     - `total_for_level(level, config = null) -> int`;
     - `to_next_level(level, config = null) -> int`;
     - `victory_xp(enemy_level, config = null) -> int`.
   - `CreatureData.xp_required_for_level` vira um repasse para `XpCurve.total_for_level`, para o `add_xp` e a bolsa não mudarem de chamada. O "N × 100" linear do protótipo sai, e o comentário do `current_xp` passa a citar a curva nova.
2. **XP da vitória (FR31).**
   - Cada inimigo vale `xp_percent_of_enemy_level × (nível × enemy_xp_level_factor)`, ou seja 10% de (nível × 100) = 10 × N.
     - `BalanceConfig.enemy_xp_level_factor: int = 100`, junto do `xp_percent_of_enemy_level` (0,1).
     - Esse valor **não** depende mais da curva: hoje o `combat._apply_victory_xp` usa `xp_required_for_level(level) × 0,1`, que mudaria com a curva nova.
   - O total da luta é dividido igualmente entre **todas** as criaturas que entraram em campo (`state.player_creatures_used`), **inclusive as caídas**. A divisão é inteira e o resto se perde, como hoje.
   - No coop, nada muda: cada unidade viva ganha o total.
   - Fuga e derrota não dão XP (como hoje).
3. **Caída que sobe de nível volta com 1 de Vida (FR31).**
   - Uma criatura sem Vida antes do XP que sobe 1 ou mais níveis termina com `vida.current_value = 1`. O `increase_max` não a cura pelo ganho de Vida máxima.
   - Uma caída que não sobe continua com 0.
   - Uma criatura de pé que sobe continua ganhando o aumento da Vida máxima na atual (comportamento de hoje do `Stat.increase_max`).
   - O log da luta diz "X se levanta com 1 de Vida!".
4. **Ganhos por nível (decisão 1).**
   - Cada nível dá +2 de Vida máxima e +1 de Vigor máximo.
   - Nos níveis 5, 10, 15, 20, 25 e 30, a criatura ganha 1 ponto de atributo (`pending_attribute_points`), que a bolsa já deixa distribuir.
   - O crescimento de energia continua por espécie (`GrowthData`).
   - O nível máximo é 30: o XP continua somando, mas não sobe mais.
   - Vários níveis numa vitória só sobem todos e aplicam tudo de cada nível.
5. **Evolução automática por nível.**
   - Ao chegar ao `min_level` de um estágio da `evolution_line` (Filhote no 1, Desenvolvido no 9, Alfa no 16 nas 4 linhas de hoje), a criatura evolui sozinha:
     - o nome da espécie muda;
     - os tipos mudam, se o estágio der;
     - entram os +1 de atributo do estágio e a passiva.
   - Pular de nível por cima de um estágio aplica os estágios do meio na ordem. Isso já é o `_check_evolution`; esta story prova com testes.
   - O `species_id` não muda na evolução, para a sinergia (2.7) continuar valendo.
6. **Criatura nova e save antigo com o XP coerente.**
   - A `CreatureFactory.from_species(id, level)` deixa `current_xp = XpCurve.total_for_level(level)`. Assim uma criatura criada no Nv 5 não precisa refazer o XP desde 0.
   - No load (`player.gd`, o mesmo laço do `backfill_species_id`, time + estábulo), `current_xp = maxi(current_xp, XpCurve.total_for_level(level))`.
     - O nível salvo nunca cai.
     - A barra "XP a/b" da bolsa fica coerente.
   - A regra entra na tabela de save antigo do `deferred-work.md`.
7. **Testes da curva e da evolução (AC do epics).**
   - `tests/systems/progression/test_xp_curve.gd`:
     - os valores da curva (Nv 1 = 0, Nv 2 = 100, Nv 3 = 300, Nv 30 = 43500);
     - o custo por nível;
     - o XP de vitória (Nv 1 = 10, Nv 7 = 70);
     - o `BalanceConfig` muda o resultado.
   - `tests/resources/test_creature_progression.gd` (ou equivalente):
     - `add_xp` sobe 1 e vários níveis;
     - +2 Vida / +1 Vigor por nível;
     - pontos nos níveis 5/10/15/20/25/30;
     - teto no 30;
     - evolução das 4 linhas reais do `ContentDB` no 9 e no 16, com nome e `species_id`;
     - estágios pulados aplicados na ordem;
     - a caída que sobe volta com 1.
   - Divisão da vitória pela cena de combate de verdade (molde do `test_combat_team_scene`): 2 criaturas usadas, uma delas caída, dividem o XP, e a caída que sobe volta com 1.
   - A `CreatureFactory` e o save antigo com o XP coerente.
8. **Banner de subida e evolução (decisão 2).**
   - Depois de uma vitória em que alguma criatura subiu de nível ou evoluiu, o combate mostra um banner antes de fechar, além das linhas do log.
     - Uma linha "SUBIU DE NÍVEL! X → Nv N" por criatura e, se evoluiu, mais uma "EVOLUIU! X virou Y (estágio)" por estágio (revisão: as duas, decisão do Project Lead).
     - O banner fica numa `CanvasLayer` acima da UI do combate e some com clique, Enter ou Espaço. A luta só fecha depois disso.
     - Sem subida nem evolução, nada muda: a luta fecha como hoje.
     - Só no modo local; o coop segue só com o log (revisão, decisão do Project Lead).
   - Os textos vão pelo `tr()` com chaves novas no `data/localization/ui.csv`:
     - `COMBAT.LEVEL_UP_TITLE`, `COMBAT.LEVEL_UP_LINE`, `COMBAT.EVOLVED_LINE`, `COMBAT.BANNER_CONTINUE`.
     - Reimportar depois de editar.
   - A lista do banner sai de uma função pura (ex.: `XpCurve`/combate monta `Array[Dictionary]` com nome, nível novo e evoluções) e é testável sem UI.
   - Teste de cena: vitória que sobe nível mostra o banner com a linha certa; vitória sem subida não mostra; fechar o banner encerra a luta.
9. **Sem regressão.**
   - O `test_balance_config` ganha os campos novos.
   - O `test_creature_factory` continua passando.
   - As fumaças passam com o hash `6dbc93124bba5bb80fe9ffd2192308f3`. O XP de vitória não muda de valor (10 × N), mas uma linha nova no log ou um nível novo pode mudar o hash. Se mudar, parar e explicar antes de aceitar.

## Tasks / Subtasks

- [x] **T1. Curva e balanceamento** (AC: 1, 2, 7)
  - [x] Testes primeiro: `test_xp_curve.gd` e os campos novos no `test_balance_config.gd`.
  - [x] `systems/progression/xp_curve.gd`, os campos `creature_xp_curve_factor` e `enemy_xp_level_factor` no `BalanceConfig` e no `data/balance/balance.tres`, e o repasse em `CreatureData.xp_required_for_level`.
- [x] **T2. Subida de nível e evolução** (AC: 3, 4, 5, 7)
  - [x] Testes primeiro em `tests/resources/test_creature_progression.gd`: subir 1 e vários níveis, ganhos (decisão 1), pontos, teto, evolução real no 9 e no 16, estágios pulados, `species_id` igual, caída com 1 de Vida.
  - [x] `CreatureData.add_xp`: guardar se estava caída e, se subiu, deixar Vida em 1. Ganhos de Vida/Vigor conforme a decisão 1.
- [x] **T3. Vitória no combate** (AC: 2, 3)
  - [x] Teste de cena: vitória com 2 criaturas usadas, uma caída; cada uma recebe a metade; a caída que sobe volta com 1 e o log diz isso.
  - [x] `combat._apply_victory_xp` com `XpCurve.victory_xp`; mensagem "se levanta com 1 de Vida" no `_award_xp`.
- [x] **T4. Banner de subida e evolução** (AC: 8)
  - [x] Testes primeiro: a função pura que monta as linhas do banner (subiu, evoluiu, nada) e o teste de cena (mostra, não mostra, fechar encerra a luta).
  - [x] Coletar no `_award_xp` o que subiu/evoluiu; banner no `combat.gd` antes de emitir o fim da luta; chaves no `ui.csv` e reimportar.
- [x] **T5. Fábrica, save antigo e validação final** (AC: 6, 9)
  - [x] Testes: `from_species(id, 5)` com `current_xp = 1000`; criatura de save com XP abaixo do piso sobe ao piso no load (função pura, ex.: `XpCurve.floor_xp(creature)`), sem perder nível.
  - [x] `CreatureFactory`, laço do `player.gd`, linha da 3.5 no `deferred-work.md`.
  - [x] Suíte inteira e fumaças (hash). Registrar no Debug Log os testes que passaram de primeira, porque muito do sistema já existe desde a 1.x.

### Review Findings

- [x] [Review][Decision] Save antigo com XP para subir: o `floor_xp` só sobe o XP. Uma criatura Nv 1 salva com 100–199 XP (curva velha pedia 200) já tem XP para o Nv 2, mas fica Nv 1 até a próxima vitória, e a bolsa mostra "XP: 150/100". Opções: subir os níveis devidos no load ou deixar para a próxima vitória. **Resolvido: sobe no load** (`XpCurve.settle`).
- [x] [Review][Decision] Formato do banner: o AC 8 diz "uma linha por criatura: SUBIU DE NÍVEL! ... ou, se evoluiu, EVOLUIU! ...", e o código mostra a linha de subida **e** uma linha por estágio. Opções: seguir o AC (a evolução substitui a linha de subida) ou manter as duas. **Resolvido: manter as duas** (AC 8 atualizado).
- [x] [Review][Decision] Banner no coop: só aparece no modo local. O AC 8 não limita o modo; a decisão 2 pede para não quebrar o coop. O cliente não ganha XP (pré-existente). Opções: manter só local (coop com log) ou mostrar também no host. **Resolvido: só no solo** (Desvios previstos).
- [x] [Review][Patch] Clique não fecha o banner: `dim` e `center` com `MOUSE_FILTER_IGNORE`, o clique cai no `grid_viewport`/`IsoCellButton` do combate (STOP) e nunca vira `_unhandled_input`; a roda do mouse também fecharia; Enter aperta o botão com foco por baixo [scenes/combat/level_up_banner.gd:41]
- [x] [Review][Patch] O comentário `##` do `_player_creatures_used` ficou em cima do `_level_up_events` [scenes/combat/combat.gd:124]
- [x] [Review][Patch] Teste de cena não confere o texto da linha ("SUBIU DE NÍVEL!", "Nv N") nem a linha de evolução; `_evolutions_of` sem teste [tests/scenes/combat/test_combat_victory_xp.gd]
- [x] [Review][Patch] Teste de Enter chama `_unhandled_input` direto; falta passar pelo roteamento real de input (clique e tecla) [tests/scenes/combat/test_combat_victory_xp.gd:106]
- [x] [Review][Patch] `level_up()` (debug/manual) deixa o XP abaixo do piso do nível; o próximo `add_xp` precisa cobrir o buraco [resources/creature/creature.gd:113]
- [x] [Review][Patch] Teste das 4 linhas não confere `c.level` depois de cada `add_xp` [tests/resources/test_creature_progression.gd]
- [x] [Review][Patch] `docs/data-models.md` ainda lista `vida_per_level`/`vigor_per_level` no `GrowthData` [docs/data-models.md:74]
- [x] [Review][Defer] Nada impede o banner de travar uma corrida headless se um dia o smoke tiver vitória com subida [scenes/combat/level_up_banner.gd] — deferred, protegido hoje pelos dados do smoke
- [x] [Review][Defer] O laço de load do `player.gd` (piso de XP) não tem teste automatizado [scenes/player/player.gd:68] — deferred, falta harness do overworld (igual à 3.2/3.4)

## Dev Notes

### Decisões do Project Lead (confirmadas em 2026-12-06)

1. **Vida/Vigor por nível:** valores fixos no `BalanceConfig` (`creature_vida_per_level = 2`, `creature_vigor_per_level = 1`), iguais para toda espécie, como diz o GDD. O `GrowthData` passa a cuidar só das energias. O Slime de debug (3 de Vida por nível) passa para 2.
2. **Aviso de subida e evolução:** log da luta **e** um banner na tela no fim da vitória (AC 8). O banner espera o jogador fechar; a luta só termina depois. Ver no `combat.gd` como a vitória emite o fim hoje (sinal/`queue_free`) e encaixar o banner antes, sem quebrar a fuga, a derrota e o coop. As fumaças rodam sem jogador: o banner não pode travar o fluxo headless delas (fechar sozinho quando não houver input, ou o smoke não passar por vitória com subida). Conferir antes de aceitar.

### Estado atual do código (ler antes de mexer)

- **`resources/creature/creature.gd` (`CreatureData`):** quase tudo já existe.
  - `MAX_LEVEL = 30`, `ATTRIBUTE_BONUS_LEVELS = [5,10,15,20,25,30]`, `pending_attribute_points`, `current_xp` (acumulado).
  - `xp_required_for_level(n) = n × 100`: a curva linear velha.
  - `level_up()`: sobe 1 sem XP, usado pela `CreatureFactory`.
  - `add_xp(amount) -> int`: laço de níveis, com `last_evolutions` preenchido para o log.
  - `_apply_level_growth()`: `growth.*_per_level` em `vida`, `vigor` e nas 6 energias pelo `Stat.increase_max`, que soma no máximo **e** no atual. O ponto entra nos níveis da lista, e depois roda `_check_evolution()`.
  - `_check_evolution()` / `_apply_evolution_stage()`: aplicam os estágios até o de `stage_index_for_level(level)`, um a um.
  - `apply_attribute_point(attr)`.
- **`GrowthData`** (`resources/growth/growth.gd`): o padrão é `vida_per_level = 2`, `vigor_per_level = 1` e energias em 0. Só o `data/species/slime.tres` muda isso (Vida 3).
- **Linhas de evolução:**
  - `resources/evolution/exemplo_dragao_do_fim.tres` (Filhote 1 / Desenvolvido 9 / Alpha 16);
  - `lobo_negro_do_mar.tres`, `serpente_basilisco.tres`, `tartaruga_de_cristal.tres` (1 / 9 / 16).
  - `test_content_db.test_new_species_have_3_stage_evolution_lines` já confere a estrutura, mas nenhum teste sobe XP até evoluir.
- **`scenes/combat/combat.gd`:**
  - `_apply_victory_xp()` (~linha 1563) soma `round(xp_required_for_level(level) × xp_percent_of_enemy_level)` por inimigo. No modo local, divide pelo número de chaves de `_player_creatures_used` (`state.player_creatures_used`, preenchido na entrada da 1ª e em cada troca, `combat_controller.gd:1342`; as caídas continuam nele). No coop, cada viva ganha o total.
  - `_award_xp()` loga "ganha N XP e sobe para o nivel M!", o aviso de pontos e "evolui para …" com o `last_evolutions`.
- **`CreatureFactory.from_species(id, level)`** (`common/creature_factory.gd`): sobe com `level_up()` e não mexe no `current_xp`.
- **Bolsa** (`bag_ui.gd:349`): "XP: a/b para o nivel N+1" com `xp_required_for_level(level + 1)`. Continua certa com o repasse.
- **`player.gd`:** o laço de load sobre `tamed_creatures + stable_creatures` (3.4) é o lugar do piso de XP.
- **Nenhum teste de XP existe hoje** além do `test_balance_config` (`xp_percent_of_enemy_level`) e do `test_creature_factory.test_level_up_applies_growth`. Como o sistema já roda, vários testes novos podem passar de primeira: registrar isso.

### Arquitetura e padrões

- `XpCurve` em `systems/progression/` (listado na arquitetura: "XpCurve, StudentProgression, RaceBonus"), static e puro.
- Números de balanceamento no `BalanceConfig` (project-context: "curva de XP" é o 1º exemplo), sem número mágico.
- `CreatureData` (em `resources/`) chamando `XpCurve` é um desvio pequeno: o `add_xp` já é regra dentro do recurso desde a 1.x. Mover o `add_xp` para `systems/` fica para quando o save JSON (4.1) separar dado e regra.
- O combate não aplica regra na view: o XP da vitória já está no `combat.gd` (pré-existente). Não mover nesta story; só trocar a conta.
- O log da luta é texto literal sem acento (padrão atual do `_log`). As linhas novas seguem esse padrão; localizar o log do combate é dívida antiga.

### Desvios previstos

- O XP do aluno (Epic 4, aulas de XP) não é desta story.
- Os pontos de atributo de uma criatura guardada no estábulo continuam sem tela (adiado da 3.4).
- Uma criatura guardada não ganha XP: só as que entraram em campo.
- Banner só no solo (revisão): no coop a vitória segue só com o log. O cliente nem recebe XP hoje (pré-existente); o banner no coop fica para quando o coop tiver XP dos dois lados.

### Teste manual (lista do fim do Epic 3, antes da 4.1)

1. Vencer um selvagem com 1 criatura: o log mostra "ganha 10 XP" (inimigo Nv 1) e a bolsa mostra "XP: 10/100 para o nivel 2".
2. Trocar de criatura no meio da luta e vencer: as duas dividem o XP.
3. Deixar a 1ª cair, trocar e vencer: a caída também ganha. Se subir, volta com 1 de Vida.
4. Debug: levar uma criatura ao Nv 9 (vitórias ou debug) e ver "evolui para … (Desenvolvido)" no log, o banner "EVOLUIU!" e o nome novo na bolsa.
4b. Vitória que sobe de nível: o banner "SUBIU DE NÍVEL!" aparece e some com clique/Enter; vitória sem subida fecha direto.
5. Salvar e carregar: nível e XP iguais.

### Project Context Rules

- Typed GDScript, comentários `##` em pt-BR com o porquê, testes gdUnit4 com literais pt-BR.
- Números no `BalanceConfig`; nada de número mágico.
- Lógica nova em função pura (`XpCurve`).
- Dados só pelo `Dice` (esta story não rola nada).
- Teste vermelho antes do código, com a falha no Debug Log; dizer quando passou de primeira.
- Sem commit sem pedido; **um PR novo por story** (branch `feat/3-5-xp-niveis`). Reimportar depois de mexer em `.tres`/csv.
- Ao entregar sem testar em execução, dizer isso. O teste manual fica para o fim do Epic 3.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 3.5] e FR31 ("10% de (nível do inimigo × 100) por inimigo; curva crescente 50·N·(N−1) [A10]")
- [Source: gdds/gdd-school-tamers-2026-11-28/gdd.md#Criaturas] (linha 399: curva, +2 Vida/+1 Vigor, pontos 5/10/…/30; linha 400: evolução Nv 1/9/16; linhas 232–233: caídas ganham XP e voltam com 1 de Vida)
- [Source: game-architecture.md#Project Structure] (`systems/progression/` com `XpCurve`)
- [Source: implementation-artifacts/3-4-time-de-3-e-estabulo.md] (estábulo, `player_creatures_used`, laço de load)
- [Source: _bmad-output/project-context.md] (BalanceConfig, testes, log)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- T1 vermelho: `test_xp_curve.gd` não compilava (`XpCurve` não existia). Verde depois do `xp_curve.gd` e dos campos novos do `BalanceConfig` (22 casos).
- T2: 7 dos 11 testes de `test_creature_progression.gd` **passaram de primeira**, porque subida, pontos, teto e evolução existiam desde a 1.x. Foram eles: 1 nível, +2/+1, vários níveis, pontos 5..30, teto 30, evolução das 4 linhas no 9/16, estágios pulados em ordem. A curva nova entrou pelo repasse da T1. Falharam 4: Vida fixa no slime (3 → 2) e os 3 da caída (`last_revived` não existia).
- T3/T4 vermelho: `LevelUpBanner` não existia. No verde, `does_not_contain` não existe no gdUnit4 e foi trocado por `starts_with("SUBIU DE NÍVEL!")`.
- T5 vermelho: `XpCurve.floor_xp` não existia.
- Suíte completa: 783 casos, 0 falhas (eram 756 na 3.4, +27).
- Revisão: o headless não faz picking de mouse na GUI (`gui_get_hovered_control()` fica null com `push_input` e com `Input.parse_input_event`). O teste do clique confere o fundo do banner com `MOUSE_FILTER_STOP` cobrindo a tela e o `gui_input` dele (clique fecha, roda não). Antes da correção, com `push_input`, a roda fechava o banner e o Enter apertava o botão com foco por baixo: os dois testes falharam assim e passam agora. O Enter vai pelo `push_input` de verdade.
- Revisão: suíte 788 casos, 0 falhas; fumaças OK com o mesmo hash.
- Fumaças: OK, hash `6dbc93124bba5bb80fe9ffd2192308f3` igual nas duas rodadas, sem mudança. As linhas da vitória vêm depois do último turno do jogador, que é onde o hash para, e o slime do smoke (Nv 3, 300 XP) não sobe com os 50 XP do lobo Nv 5, então o banner não aparece no smoke.

### Completion Notes List

- `XpCurve` (`systems/progression/xp_curve.gd`): `total_for_level`, `to_next_level`, `victory_xp`, `floor_xp`. A configuração vem do `BalanceConfig`: o grupo "Progressão" tem `creature_xp_curve_factor = 50`, `creature_vida_per_level = 2` e `creature_vigor_per_level = 1`, e `enemy_xp_level_factor = 100` fica no grupo "Combate".
- `CreatureData`:
  - `xp_required_for_level` repassa ao `XpCurve`;
  - `add_xp` levanta a caída que sobe com 1 de Vida (`last_revived`);
  - Vida/Vigor por nível vêm do `BalanceConfig` (decisão 1). Os campos `vida_per_level`/`vigor_per_level` saíram do `GrowthData` e do `slime.tres`.
- Combate:
  - `_apply_victory_xp` usa `XpCurve.victory_xp`, que dá o mesmo valor de antes (10 × N);
  - o log ganhou "X se levanta com 1 de Vida!";
  - o "evolui para" agora mostra o nome de espécie de cada estágio. Antes, pulando dois estágios, os dois saíam com o nome do último.
- Banner (decisão 2), `LevelUpBanner` (camada 28):
  - mostra uma linha de subida por criatura e uma por estágio;
  - fecha com clique, Enter ou Espaço, e o `finished(true)` do combate espera ele fechar;
  - só aparece no modo local: no coop a vitória segue só com o log, porque o cliente não roda o XP;
  - as linhas saem da função pura `LevelUpBanner.lines`, com 4 chaves novas no `ui.csv`.
- `CreatureFactory.from_species` põe o XP no piso do nível, e o load do `player.gd` aplica `XpCurve.floor_xp` no time e no estábulo. A linha da 3.5 entrou na tabela de save antigo do `deferred-work.md`.
- Testado só por testes automáticos e fumaças, nada em execução. O teste manual fica na lista do fim do Epic 3 (Dev Notes).

- Revisão (2026-12-06), 3 decisões e 7 correções aplicadas:
  - o banner fecha com clique no fundo (STOP), ignora a roda, lê o Enter no `_input` e tira o foco do combate;
  - `XpCurve.settle` no load sobe os níveis que o XP já paga;
  - `level_up()` põe o XP no piso do nível;
  - o comentário do `_player_creatures_used` voltou para o lugar;
  - os testes de cena conferem o texto da linha e a evolução pulada (Nv 8 → 16) com o nome de cada estágio;
  - o teste das 4 linhas confere o nível;
  - `docs/data-models.md` foi atualizado.

### File List

- `_bmad-output/implementation-artifacts/3-5-xp-niveis-e-evolucao.md` (novo)
- `_bmad-output/implementation-artifacts/sprint-status.yaml`
- `_bmad-output/implementation-artifacts/deferred-work.md`
- `systems/progression/xp_curve.gd` (novo)
- `scenes/combat/level_up_banner.gd` (novo)
- `resources/balance/balance_config.gd`
- `data/balance/balance.tres`
- `resources/creature/creature.gd`
- `resources/growth/growth.gd`
- `data/species/slime.tres`
- `common/creature_factory.gd`
- `scenes/combat/combat.gd`
- `scenes/player/player.gd`
- `data/localization/ui.csv`
- `data/localization/ui.pt_BR.translation` (reimportado)
- `tests/systems/progression/test_xp_curve.gd` (novo)
- `tests/resources/test_creature_progression.gd` (novo)
- `tests/scenes/combat/test_combat_victory_xp.gd` (novo)
- `tests/scenes/combat/test_level_up_banner.gd` (novo)
- `tests/resources/test_balance_config.gd`
- `tests/common/test_creature_factory.gd`
- `docs/data-models.md` (revisão)
- `.uid` dos scripts novos

### Change Log

- 2026-12-06: Code review: 3 decisões (sobe no load, banner com as duas linhas, banner só no solo), 7 correções, 2 adiados, 9 descartados. Status done.
- 2026-12-06: Story 3.5 implementada (curva de XP, XP de vitória dividido com caídas, caída volta com 1 de Vida, Vida/Vigor fixos por nível, banner de subida/evolução, XP no piso para criatura nova e save antigo).
