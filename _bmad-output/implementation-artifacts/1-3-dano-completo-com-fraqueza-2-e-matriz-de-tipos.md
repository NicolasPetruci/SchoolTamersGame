---
baseline_commit: 691d81aa95ef1e234e5c0e5c3591c7a6e9740425
---

# Story 1.3: Dano completo, com Fraqueza ×2 e matriz de tipos

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want tipos e defesas pesando como no SoH,
so that a escolha de criatura e de ataque importe.

## Acceptance Criteria

1. **Ordem do dano (FR5).** Dado um ataque que acertou, quando o dano é resolvido, a ordem é:
   1. tipo arcano (mesmo tipo do atacante ×1,25; Resiste ×0,5; **Fraqueza ×2**; Anula 0);
   2. Defesas (×0,5 por Defesa da categoria; Defesa Específica anula);
   3. **matriz de tipos de criatura 11×11** (×1,5 vantagem / ×0,5 resistência / 0 se imune);
   4. crítico (×2);
   5. altura (atacante adjacente e mais alto ×2).
   O dano final é no mínimo 1, exceto quando foi anulado (Anula, Defesa Específica) ou o alvo é imune (matriz 0).
2. **Fraqueza arcana muda.** Fraqueza arcana passa a multiplicar o dano por 2 e **não reflete** dano no atacante (decisão do autor, decision-log 2026-11-28). Resiste continua: ×0,5 e reflexo de 2× no atacante.
3. **Dano base (FR6).** Básico = atributo (mínimo 1). Técnica/Magia = 1d(dado) + max(atributo, 0). O atributo é o que `CombatUnit.get_attribute` devolve (é ali que o equipamento da Story 5.6 vai somar).
4. **Modificadores que continuam (FR6).** Reflexo de 2× no Resiste, Reforço +N% (Físico/Mágico/Arcano), Fraqueza de categoria ×1,5 (`BalanceConfig.category_weakness_multiplier`), Rei do Fim (Fraqueza vira Anula e soma fúria) e a fúria do Rei do Fim no dano de saída.
5. **Regras puras.** O cálculo fica em função pura no `CombatRules` (sem nó, sem log, sem dado), e o `combat.gd` só monta a entrada, aplica o resultado e escreve o log.
6. **Testes.** Um teste por modificador e testes de combinação: Fraqueza + crítico + altura; alvo imune; Anula; Defesa Específica; mínimo 1; Rei do Fim.

## Tasks / Subtasks

- [x] **T1. `CombatRules.resolve_damage` puro** (AC: 1, 2, 3, 4, 5)
  - [x] Em `systems/combat/combat_rules.gd`, criar `static func resolve_damage(ctx: Dictionary) -> Dictionary`. Entrada (todas as chaves com padrão neutro):
    - `base: int` — dano base já calculado (`basic_damage`/`technique_damage`, abaixo);
    - `has_damage_type: bool`, `damage_type: DamageType.Type`;
    - `attacker_affinities: Array`, `defender_affinities: Array` (afinidades arcanas);
    - `reforco_percent: int` — soma das Guardas de Reforço da categoria do ataque no atacante;
    - `defense_halvings: int` — Defesas da categoria (permanentes + temporárias);
    - `specific_blocks: bool` — alguma Defesa Específica do alvo cobre `damage_type`;
    - `vulnerability: float` — Fraqueza de categoria (1.0 ou o valor do `BalanceConfig`);
    - `defender_is_rei_do_fim: bool`;
    - `attacker_types: Array`, `defender_types: Array` (`CreatureType.Type`);
    - `critical: bool`, `height_advantage: bool`, `rage_bonus_percent: float`.
  - [x] Saída: `{damage: int, reflect: int, nullified: bool, immune: bool, rage_triggered: bool, steps: Array}`. `steps` é a conta passo a passo, em dados (não texto): `{step: StringName, mult: float}` ou `{step, value}`, com `step` em `&"same_type"`, `&"reforco"`, `&"resiste"`, `&"fraqueza"`, `&"anula"`, `&"rei_do_fim"`, `&"defense"`, `&"specific"`, `&"vulnerability"`, `&"type_matrix"`, `&"immune"`, `&"critical"`, `&"height"`, `&"rage"`. A Story 1.6 vai mostrar essa conta na tela.
  - [x] Ordem e arredondamento (iguais aos de hoje, mais a matriz):
    1. Sem tipo de dano: pula o arcano e as Defesas (ataque básico e golpes sem tipo).
    2. Arcano: `same_type` ×1,25 → `reforco` ×(1+N/100) → relação do alvo. Rei do Fim converte Fraqueza em Anula (`rage_triggered = true`). Anula → `damage 0, nullified`. Resiste → `reflect = max(1, round(base × mult)) × 2` (mult **antes** do ×0,5) e ×0,5. **Fraqueza → ×2, sem reflexo.**
    3. Físico/Mágico: `reforco` ×(1+N/100).
    4. Defesas: Defesa Específica que cobre o tipo → `damage 0, nullified` (vale para as 3 categorias, ver Dev Notes). Depois ×0,5 por `defense_halvings`, depois `vulnerability`.
    5. Matriz: multiplicador da matriz (`CreatureType.attack_multiplier`, ver T2). 0 → `damage 0, immune`.
    6. `damage = max(1, round(base × mult))` — **um único round aqui**, como hoje.
    7. Crítico: `damage × 2`. Altura: `damage × 2`. Fúria: `max(1, round(damage × (1 + rage)))` se `rage > 0` (como `_apply_rage_bonus`).
    8. Anulado ou imune: `damage = 0` e os passos 6-7 não rodam.
  - [x] `static func basic_damage(attribute: int) -> int` → `attribute if attribute > 0 else 1`.
  - [x] `static func technique_damage(natural_die: int, attribute: int) -> int` → `natural_die + max(attribute, 0)` (quem chama rola o dado).
- [x] **T2. Matriz de tipos de criatura** (AC: 1)
  - [x] Em `resources/creature_type/creature_type.gd` a matriz já existe (`MATRIX`, `get_multiplier`, `get_type_vs_defenders_multiplier`). **Não** reescrever a matriz.
  - [x] Criar `static func attack_multiplier(attacker_types: Array, defender_types: Array) -> float` em `CreatureType`: para cada tipo do atacante, `get_type_vs_defenders_multiplier(tipo, defender_types)`; devolve o **maior** deles (o atacante usa o tipo que mais o favorece). Atacante ou defensor sem tipos → 1.0.
  - [x] Atualizar o comentário de `CreatureData.types` (`resources/creature/creature.gd:26`), que hoje diz que tipo não afeta dano.
- [x] **T3. `combat.gd` usa `resolve_damage`** (AC: 1-5)
  - [x] Criar um helper `_damage_context(attacker, target, attack, base, critical) -> Dictionary` que lê do estado: afinidades, `guard_magnitude_sum` do Reforço da categoria, `_count_matching_defenses`, Defesa Específica, `_get_vulnerability_multiplier`, Rei do Fim, `creature.types`, `_has_height_advantage`, `rage_bonus_percent`.
  - [x] Trocar `_apply_attack_type_modifiers` + `_apply_height_bonus` + `_apply_rage_bonus` em: ataque básico normal e crítico (~2270, ~2279), contra-ataque garantido (~2253), `_use_attack` normal e crítico (~2474, ~2490) e ataque em área (~2643).
  - [x] Aplicar `rage_triggered` (somar `rage_increment_percent` até `rage_cap_percent`, como hoje em `_apply_arcane_modifiers`) **antes** de calcular o dano de saída de qualquer outro golpe; o efeito no próprio golpe é o mesmo de hoje (o golpe que dispara vira Anula).
  - [x] Converter `steps` em texto para o log com uma função `_format_damage_steps(steps, attacker, target, attack)`, mantendo as notas que existem hoje (mesmo texto onde a regra não mudou). Mensagem nova para Fraqueza: `"%s tem fraqueza a %s (dano em dobro)"`. Mensagem para imune pela matriz: `"%s e imune a %s"` (nome do tipo de criatura).
  - [x] Os logs "imune a esse tipo" que hoje testam `dmg == 0` continuam funcionando (0 vem de anulado ou imune).
  - [x] Apagar `_apply_arcane_modifiers`, `_apply_common_defense_modifiers` e `_apply_attack_type_modifiers` quando nada mais usar. Manter `_apply_height_bonus` só se outro lugar ainda usar (conferir com busca).
  - [x] **Não** mudar acerto, rolagens, efeitos bônus, reflexo (`_apply_reflect_damage`) nem `_deal_damage`.
- [x] **T4. Testes** (AC: 6)
  - [x] `tests/systems/combat/test_combat_rules_damage.gd` (arquivo novo, para não inchar o de acerto):
    - um teste por passo: mesmo tipo, Reforço, Resiste (dano e reflexo), **Fraqueza ×2 sem reflexo**, Anula, Rei do Fim (vira Anula e `rage_triggered`), Defesa ×0,5 (1 e 2 Defesas), Defesa Específica (inclusive em Arcano), Fraqueza de categoria ×1,5, matriz vantagem / resistência / imune, crítico, altura, fúria;
    - combinações: Fraqueza + crítico + altura (ex.: base 5 → 10 → 20 → 40); alvo imune com crítico e altura continua 0; mínimo 1 (base 1 com 2 Defesas → 1); anulado não reflete;
    - básico: `basic_damage(0) == 1`, `basic_damage(-2) == 1`, `basic_damage(4) == 4`; Técnica: `technique_damage(3, -2) == 3`, `technique_damage(3, 4) == 7`.
  - [x] `tests/resources/test_creature_type.gd`: `attack_multiplier` com 1 e 2 tipos de cada lado, sem tipos, e um par imune (ex.: Bestas contra Espirituais = 0).
  - [x] Conferir os números com a tabela de `CreatureType.MATRIX` antes de escrever o esperado (não chutar a relação).
  - [x] Suíte inteira verde; teste de integração da 1.2 (`test_combat_seed.gd`) continua verde.
- [x] **T5. Regressão e fumaça** (AC: 1-4)
  - [x] Fumaça por script (combate de debug com seed fixo, defendendo; e encontro por esbarrão) como na 1.2. O hash do log **vai mudar** (a matriz e a Fraqueza mudam o dano): conferir só que a luta termina sem erro e que o log mostra os passos novos.
  - [x] Pedir ao usuário um teste manual: tecla C, um combate usando Técnica.

### Review Findings

- [x] [Review][Decision] IA ataca alvo imune para sempre — resolvido: ajuste mínimo agora (opção a). agora um golpe pode dar 0 (matriz). A IA escolhe o inimigo mais próximo e segue batendo mesmo se ele for imune (ex.: Fera Vermelha Bestas contra Lobo Sombrio Bestas/Espirituais). Fada contra Fada é imune nos dois sentidos: luta travada se só houver básico. Opções: (a) agora, a IA pula alvo imune quando houver outro e, se todos forem imunes, defende; (b) deixar para a Story 1.9 (IA).
- [x] [Review][Patch] Alvo imune pela matriz ainda reflete o dano do Resiste no atacante [systems/combat/combat_rules.gd:156]
- [x] [Review][Patch] Defesa Específica checada depois do arcano: o log mostra "resiste… reflete o dobro"/Reforço antes de "dano anulado" e o Rei do Fim ganha fúria num golpe que a Específica bloquearia; checar a Específica primeiro [systems/combat/combat_rules.gd:141]
- [x] [Review][Patch] Nota "Defesa Arcano" no lugar de "Defesa Arcana" (texto antigo) [scenes/combat/combat.gd:_format_damage_steps]
- [x] [Review][Patch] "dano dobrado por altura" aparece em golpe de 0 de dano (imune/anulado) no básico, crítico e Técnica [scenes/combat/combat.gd:_terrain_note]
- [x] [Review][Patch] Porcentagem do Reforço recalculada a partir do float para o log; guardar o inteiro no passo [systems/combat/combat_rules.gd]
- [x] [Review][Patch] Comentários velhos: reflexo "Resiste/Fraqueza" e `combat_unit.gd:44` citando funções removidas; documentar que quem chama `resolve_damage` aplica a fúria do Rei do Fim [scenes/combat/combat.gd, scenes/combat/combat_unit.gd:44]
- [x] [Review][Patch] Testes que faltam: Reforço no Arcano, 2×2 tipos, imune + Resiste, e o mapeamento categoria → Reforço/Defesa do `_damage_context` [tests/]
- [x] [Review][Defer] Nota do Rei do Fim mostra o incremento mesmo quando a fúria já está no teto [scenes/combat/combat.gd] — deferred, pre-existing
- [x] [Review][Defer] Prévia de dano do tooltip (`_attack_tooltip`) ignora a matriz e soma atributo negativo [scenes/combat/combat.gd:1847] — deferred, vai com a conta na tela (Story 1.6)
- [x] [Review][Defer] Dados de exemplo caem em extremos da matriz (selvagens fazem ×0,25 na Fagulha; Fera Vermelha não fere o Lobo Sombrio) [resources/creature/*.tres] — deferred, balanceamento de conteúdo (Story 1.11 / bestiário)

## Dev Notes

### O que muda de regra (e o que não muda)

- **Muda:** Fraqueza arcana (×0,5 + reflexo → ×2 sem reflexo) e a matriz 11×11 de tipos de criatura passa a entrar no dano. As duas foram decididas pelo Nicolas no GDD v1.1 (decision-log linhas 19-20 e 68-69, 86).
- **Muda (consequência do FR5):** a Defesa Específica passa a valer também contra ataque Arcano (hoje só o caminho Físico/Mágico checa). O FR5 coloca "Defesas" como um passo único para todo ataque com tipo. Se o usuário discordar na revisão, é uma linha.
- **Não muda:** acerto, críticos (1/20), Resiste, Reforço, Fraqueza de categoria ×1,5, Rei do Fim, fúria, arredondamento, efeitos bônus, reflexo, veneno, queda de árvore.

### Estado atual (lido no código)

- `combat.gd:_apply_attack_type_modifiers` (~2303): sem tipo → `max(1, base)`; Arcano → `_apply_arcane_modifiers`; senão `_apply_common_defense_modifiers`. Devolve `{damage, reflect, notes}`.
- `_apply_arcane_modifiers` (~2354): ×1,25 mesmo tipo; Reforço Arcano; relação por `_get_defender_arcane_relation` (primeira afinidade do alvo que não é Igualdade); Rei do Fim troca Fraqueza por Anula e soma fúria **no alvo** (efeito colateral); Anula → 0; Resiste e **Fraqueza** hoje fazem o mesmo (×0,5 e reflexo 2×) — o comentário NOTA explica que foi transcrito "literalmente"; agora o autor decidiu Fraqueza ×2; Defesa Arcana ×0,5 por cópia; Fraqueza Arcana (efeito) ×1,5; `max(1, round(base × mult))`.
- `_apply_common_defense_modifiers` (~2414): Defesa Específica anula; Reforço Físico/Mágico; ×0,5 por Defesa da categoria; Fraqueza de categoria ×1,5; `max(1, round(...))`.
- Depois, em cada ação: crítico `× 2` (sobre o inteiro já arredondado), `_apply_height_bonus` (×2 se adjacente e mais alto, não mexe em 0) e `_apply_rage_bonus` (fúria do atacante, `max(1, round(...))`, não mexe em 0).
- Ataque básico e contra-ataque garantido: `attr if attr > 0 else 1`, sem tipo, com altura e fúria. O básico usa `_get_basic_attack_attribute_value` (Garras do Fim escolhe o maior entre Combate, Fortuna e Magia) — manter.
- `CreatureType` (`resources/creature_type/creature_type.gd`) já tem a matriz 11×11 (`MATRIX[atacante][defensor]`), `get_multiplier` (1,5 / 0,5 / 0) e `get_type_vs_defenders_multiplier` (multiplica pelos 2 tipos do defensor; um Imune zera). **Ninguém usa no dano hoje.** `CreatureData.types` tem até 2 tipos.

### Decisões de projeto desta história (para o dev seguir)

- **A matriz vale para todo golpe de criatura:** básico, contra-ataque garantido, Técnica, Magia e área. Ela compara as espécies, não o tipo de dano. Não vale para reflexo, veneno nem queda de árvore (não passam por `resolve_damage`).
- **Atacante com 2 tipos:** usa o tipo que mais o favorece (maior multiplicador). Defensor com 2 tipos: os dois contam (função existente). Assim o imune só acontece se nenhum tipo do atacante passa.
- **`steps` em dados, não em texto:** o `CombatRules` não escreve log; o `combat.gd` traduz. Isso prepara a Story 1.6 (conta na tela) e a localização com `tr()`.

### Regra de ouro: mesma sequência de rolagens

O dado de dano (`Dice.roll(attack.damage_dice)`) continua sendo rolado no mesmo lugar e na mesma quantidade (1 vez por ação; no ataque em área, 1 vez para todos os alvos). `resolve_damage` não rola nada.

### Arquivos

- **UPDATE:** `systems/combat/combat_rules.gd`, `resources/creature_type/creature_type.gd`, `resources/creature/creature.gd` (só comentário), `scenes/combat/combat.gd`.
- **NEW:** `tests/systems/combat/test_combat_rules_damage.gd`, `tests/resources/test_creature_type.gd`.

### Testing standards

- gdUnit4, `extends GdUnitTestSuite`, caminho espelhado. `before_test` com `Dice.set_seed(1)` se rolar dado.
- Para montar a entrada, um helper no teste `_ctx(overrides: Dictionary) -> Dictionary` com todos os padrões neutros.
- Comando: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests`. Apagar `reports/` depois. Depois de `class_name` novo, `--headless --editor --quit` uma vez.

### Previous Story Intelligence (Story 1.2)

- `CombatRules` já existe (acerto, críticos, altura, iniciativa); seguir o mesmo estilo: `static func`, comentários `##` em português com o porquê, retorno em `Dictionary` com `StringName` nas razões.
- `Array.shuffle()` e `pick_random()` usam o RNG global: proibidos; usar `Dice.shuffle`/`Dice.pick`.
- A revisão da 1.2 pegou o que a busca por `randi` não pegava: ao trocar um trecho, ler a função inteira, não só a linha.
- O teste de integração `tests/scenes/combat/test_combat_seed.gd` instancia o script do combate sem cena (`CombatScript.new()` + `auto_free`). Dá para usar o mesmo truque se precisar testar `_damage_context`.
- Edições em arquivo com acento: Python (`uv run python -I`) ou as ferramentas de edição; o PowerShell 5.1 quebra UTF-8 sem BOM. O editor Godot aberto pode bloquear um arquivo por um instante (OSError 22): tentar de novo.
- Fumaça: scripts em `scratchpad/smoke/` (`smoke_seed.gd` usa `Dice.world.seed = 777` antes de `_start_debug_combat`).

### Git intelligence

- `8cc0955` ajustes da revisão 1.2, `390c3e9` Story 1.2, `218409f` criação da 1.2. O `combat.gd` foi mexido em acerto, iniciativa, altura de acerto, críticos e no seed; o trecho de dano (~2225-2460, ~2466-2660) está como no protótipo.

### Project Context Rules

- GDScript tipado; `class_name` em inglês; comentários `##` em português.
- Lógica de regra nova em função pura em `systems/`, testável, sem nó. Dano só via `CombatRules` / `_deal_damage`.
- Valores do SoH (DamageType, EffectCatalog, Guardas) vêm do autor: não "corrigir" regra estranha sem confirmar (as duas mudanças desta história foram confirmadas no GDD).
- `CreatureType`: [ALVO] a matriz 11×11 entra no dano (×1,5 / ×0,5 / 0 imune) — atualizar a tag para [ATUAL] no project-context ao terminar.
- Ao mudar combate, considerar solo, host e cliente: o cliente não calcula dano (recebe o estado do host).
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.3] (FR5, FR6)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#Positioning and Tactics]
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/decision-log.md] (2026-11-28: Fraqueza ×2; matriz no dano)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2), #Consistency Rules]
- [Source: _bmad-output/implementation-artifacts/1-2-dados-com-seed-e-regras-de-acerto-testaveis.md#Review Findings]
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (testes de 1/20 adiados para esta história)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Fumaça com seed fixo (defendendo): mesmo hash de antes da história (`862de3af…`). Esperado: no combate de debug o Lobo (Bestas/Espirituais) ataca o Slime (Elementais) e o melhor tipo do atacante dá ×1, sem afinidade arcana em jogo.
- Fumaça atacando (nova, `smoke_attack.gd`): debug — Slime Elemental contra Lobo Besta/Espiritual mostra "vantagem de tipo de criatura (x1.5)" e "mesmo tipo arcano (+25%)"; esbarrão — Fera Besta contra Fagulha Dracônica/Celestial mostra "desvantagem de tipo de criatura (x0.25)". As duas lutas terminam sem erro.
- O heredoc do Git Bash quebrou com um script Python grande (aspas); passei a gravar os scripts de edição no scratchpad com a ferramenta de escrita.

### Completion Notes List

- **`CombatRules.resolve_damage(ctx)`** (puro): ordem do FR5 — arcano (mesmo tipo ×1,25, Reforço, Rei do Fim, Anula/Resiste/**Fraqueza ×2 sem reflexo**) → Defesas (Específica anula nas 3 categorias, ×0,5 por Defesa, Fraqueza de categoria) → matriz → um `round` com mínimo 1 → crítico ×2 → altura ×2 → fúria. Devolve `{damage, reflect, nullified, immune, rage_triggered, steps}`; `steps` são dados (`step`, `mult`, e `count` nas Defesas). Também `basic_damage`, `technique_damage` e `defender_arcane_relation`.
- Anulado pela Defesa Específica zera também o reflexo do Resiste (golpe anulado não reflete).
- **`CreatureType.attack_multiplier`**: melhor tipo do atacante contra todos os tipos do defensor (função existente); sem tipos = 1.
- **`combat.gd`**: `_resolve_damage` (monta a entrada com `_damage_context`, aplica a fúria do Rei do Fim no alvo e gera as notas com `_format_damage_steps`) usado no básico (normal e crítico), contra-ataque garantido, `_use_attack` (normal e crítico) e área. Removidos `_apply_attack_type_modifiers`, `_get_defender_arcane_relation`, `_apply_arcane_modifiers`, `_apply_common_defense_modifiers`, `_apply_height_bonus` e `_apply_rage_bonus`. Dado de dano rolado no mesmo lugar e quantidade de antes. Acerto, reflexo (`_apply_reflect_damage`), efeitos bônus e `_deal_damage` intocados.
- Logs: mesmos textos onde a regra não mudou; novos "tem fraqueza a X (dano em dobro)", "vantagem/desvantagem de tipo de criatura (xN)" e "X e imune a <tipos>". Básico e contra-ataque agora mostram as notas (matriz).
- **Testes:** 29 em `test_combat_rules_damage.gd` (um por modificador + combinações: Fraqueza+crítico+altura = 40, imune com crítico/altura/fúria = 0, ordem completa com um único arredondamento, mínimo 1, Específica em Arcano, anulado sem reflexo) e 5 em `test_creature_type.gd`. Suíte: 83 casos, 0 falhas.
- project-context: tag do `CreatureType` passou de [ALVO] para [ATUAL].
- **Pendente do usuário:** teste manual (tecla C, um combate usando Técnica).

### File List

- `systems/combat/combat_rules.gd` (modificado)
- `resources/creature_type/creature_type.gd` (modificado)
- `resources/creature/creature.gd` (modificado, só comentário)
- `scenes/combat/combat.gd` (modificado)
- `tests/systems/combat/test_combat_rules_damage.gd` (novo)
- `tests/resources/test_creature_type.gd` (novo)
- `_bmad-output/project-context.md` (modificado)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (modificado)
- `scenes/combat/combat_unit.gd` (modificado, revisão: comentário)
- `tests/scenes/combat/test_combat_damage_context.gd` (novo, revisão)
- `_bmad-output/implementation-artifacts/deferred-work.md` (modificado, revisão)

## Change Log

- 2026-11-29: Implementação da Story 1.3. Dano na ordem do FR5 em `CombatRules.resolve_damage`, Fraqueza arcana ×2 sem reflexo, matriz 11×11 de tipos de criatura em todo golpe de criatura, Defesa Específica também contra Arcano; 34 testes novos.
- 2026-11-29: Ajustes da revisão de código. Alvo imune não reflete o Resiste; Defesa Específica checada antes do arcano (sem nota de Resiste/Reforço nem fúria num golpe bloqueado); nota "Defesa Arcana"; nota de altura só com dano; Reforço inteiro no passo; IA pula alvo imune e defende se todos forem imunes; comentários atualizados; testes de Reforço arcano, 2×2 tipos, imune + Resiste, `_damage_context` e alvo da IA. 92 testes passam. 3 itens adiados.
