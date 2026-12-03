---
baseline_commit: 7b9e1eb785206a4ae4b3fd9de78ff113490f5ffa
---

# Story 1.8: Os 64 efeitos do SoH no estado de combate

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want status funcionando e sumindo no fim da luta,
so that nada vaze para a criatura salva.

## Acceptance Criteria

1. **Escala e CD (FR10).** Os 64 efeitos do `EffectCatalog` (20 Guardas, 26 Controles de Grupo, 18 Efeitos Especiais) são aplicados com a escala por nível de `EffectLevelScaling` (magnitude e duração, quando o ataque ou a habilidade pede) e a resistência por CD de hoje (`10 + nível`, `5 + nível`, `15 + nível`, ou a CE de quem lançou, conforme o efeito). Nenhum efeito cai no ramo "ainda não tem mecânica".
2. **Vive no combate.** O estado dos efeitos fica só em `CombatUnit`/`CombatState` (`active_guards`, `active_negative_effect`, `temp_defenses`, modificadores, veneno, regeneração, atordoamento). Quando a luta acaba, **nenhum campo de definição do `CreatureData` fica alterado**: atributos, defesas, movimento, esquivas, CE, tipos, afinidades, nível, passiva e os máximos de vida/vigor/energias. Vida, vigor e energia atuais mudam como hoje (dano, cura e custo são recurso da criatura, não status).
3. **Regras de pilha.** No máximo 1 efeito negativo por alvo (o novo substitui o anterior e o anterior é revertido); Guardas empilham.
4. **`EffectData` antigo.** Os 7 tipos antigos (`CURA`, `BUFF_ATAQUE`, `DEBUFF_ATAQUE`, `BUFF_DEFESA`, `DEBUFF_DEFESA`, `ATORDOAR`, `ENVENENAR`) continuam funcionando (itens e habilidades que ainda usam `EffectData`).
5. **Módulo novo.** A aplicação, a resistência e a reversão dos efeitos saem do `combat.gd` para `systems/combat/` e passam a ser chamadas pelo `CombatController` (sem os ganchos `apply_effect`/`apply_catalog_effect` da Story 1.5 nem os sinais `guard_expired`/`negative_effect_expired`).
6. **Mesmo jogo.** Mesmos textos de log e mesma ordem de `Dice.*`: o hash da fumaça (`862de3af90f42fcbcaab8ce288d92e2c`) continua igual e `smoke_attack.gd`/`smoke_bump.gd` terminam iguais.
7. **Testes.** gdUnit4: os 64 tipos aplicam sem cair no ramo vazio; escala por nível; CD com seed fixo (resiste e não resiste); 1 negativo substitui o outro; Guardas empilham; expiração reverte (defesa temporária, modificador); `EffectData` antigo; o `CreatureData` volta intacto depois de aplicar todos os efeitos e terminar a luta.

## Tasks / Subtasks

- [x] **T1. `CombatEffects`** (AC: 1, 3, 4, 5)
  - [x] `systems/combat/combat_effects.gd`, `class_name CombatEffects extends RefCounted`, uma instância por controlador (`controller.effects`), recebendo o `CombatController` (usa `state`, `deal_damage`, `_say`/`_changed` e `Dice`).
  - [x] Mover do `combat.gd`, **sem mudar regra, texto nem ordem de rolagem**: `_apply_effect` (EffectData antigo), `_apply_catalog_effect`, `_apply_guard`, `_apply_temp_defense`, `_remove_one_temp_defense`, `_revert_expired_guard`, `INSTANT_GROUP_CONTROLS`, `_is_instant_group_control`, `_roll_resistance`, `_consume_any_guard_to_resist`, `_consume_guard_to_resist`, `_resist_group_control`, `_resist_group_control_vs_caster`, `GROUP_CONTROL_INDEFINITE_TURNS`, `_resolve_group_control_duration`, `_apply_group_control`, `_apply_instant_group_control`, `_resist_special_effect`, `_apply_special_effect`, `_revert_expired_negative_effect`. Os públicos: `apply_effect(...)`, `apply_catalog_effect(...)`, `revert_expired_guard(...)`, `revert_expired_negative_effect(...)`.
  - [x] `_refresh_grid_ui()` dentro deles vira `_changed()` do controlador; `_log` vira `_say`.
- [x] **T2. Controlador chama os efeitos** (AC: 5)
  - [x] `use_attack`/`use_area_attack` (efeito bônus), `_handle_ability` e `_handle_use_item` chamam `effects.apply_*` direto; tirar os `Callable` `apply_effect`/`apply_catalog_effect`.
  - [x] `end_turn` chama `effects.revert_expired_guard`/`revert_expired_negative_effect` para o que expirou (mesma ordem de hoje: tiques do turno, Guardas expiradas, negativo expirado); tirar os sinais `guard_expired`/`negative_effect_expired` e as ligações no `combat.gd`.
  - [x] Item adiado da revisão 1.7: `deal_damage` passa a devolver o dano que de fato entrou (0 se Sobrevida/Ressurreição/Portal do Fim impediram, ou se o alvo já estava fora), e o `hit_landed` usa esse valor. Sem mudar log nem regra.
- [x] **T3. `combat.gd`** (AC: 5)
  - [x] Apagar as funções e constantes movidas e as ligações dos ganchos/sinais em `_connect_controller`. Se a view ainda precisar de algo dos efeitos (ex.: o tooltip de efeito ativo), ler do `CombatUnit` ou do `EffectCatalog`.
- [x] **T4. Testes** (AC: 7)
  - [x] `tests/systems/combat/test_combat_effects.gd`:
    - laço sobre os 64 `EffectCatalog.Kind`: aplicar com um alvo comum (sem Guarda para não bloquear) e conferir que nenhum log tem "ainda nao tem mecanica";
    - `CreatureData` intacto: tirar uma "foto" dos campos de definição (8 atributos, `defenses`, `movement`, `max_dodges`, `dodge_class`, `types`, `arcane_affinities`, `level`, `passive_trait`, máximos de vida/vigor/6 energias) de atacante e alvo; aplicar todos os efeitos; rodar turnos até expirar; comparar;
    - substituição: aplicar dois negativos persistentes seguidos → só o segundo fica, e o modificador/veneno do primeiro foi revertido;
    - Guardas empilham (`guard_magnitude_sum` soma duas Abençoar);
    - expiração: Resistência Física temporária some do `temp_defenses` no fim da duração; modificador de atributo some;
    - CD com `Dice.set_seed` (achar seed que resiste e que não resiste) para um controle com CD por nível (ex.: Cegueira `5 + nível` + Sentidos);
    - escala por nível: efeito bônus de ataque com `bonus_effect_use_level_scaling` usa `EffectLevelScaling.scale_magnitude`/`scale_duration_turns`;
    - `EffectData`: os 7 tipos.
  - [x] Ajustar `test_combat_actions.gd` (os ganchos de efeito saíram; conferir pelo estado do alvo, não pelo `Callable`).
  - [x] Suíte inteira verde.
- [x] **T5. Regressão** (AC: 6)
  - [x] Fumaças (hash igual). Pedir ao usuário: tecla C, usar uma Técnica com efeito bônus e a habilidade especial, ver o efeito no log e sumindo depois de alguns turnos.

### Review Findings

- [x] [Review][Decision] Substituir um negativo (e a Purificação) não reverte o anterior — **Decidido: reverter já.** AC3 pede "o anterior é revertido", mas `_apply_group_control`/`_apply_special_effect` só sobrescrevem `active_negative_effect` e a Purificação só zera o marcador: o modificador (Amaldiçoar, Sedução, Surdez), o `stunned_turns` e o veneno do anterior continuam. Regra veio igual do protótipo (AC6/Dev Notes: não mudar regra). Implementado `_undo_negative` (tira o atordoamento restante, o veneno e o debuff do anterior; um buff posterior no mesmo atributo fica).
- [x] [Review][Patch] Teste de substituição não confere a reversão pedida na T4 (MUDEZ→PROVOCAR não tem modificador/veneno) [tests/systems/combat/test_combat_effects.gd:115]
- [x] [Review][Patch] Teste dos 64 passa com efeito resistido (seed 1; só a linha "resiste") — achar, por efeito, um seed em que a mecânica roda [tests/systems/combat/test_combat_effects.gd:85]
- [x] [Review][Patch] Teste do CreatureData intacto: Execuções matam cedo (efeitos seguintes caem em unidade fora), só confere o alvo, não passa pelo início do turno (veneno/regeneração) — curar antes de cada efeito, conferir os dois e rodar `tick_start_of_turn`/regeneração [tests/systems/combat/test_combat_effects.gd:94]
- [x] [Review][Patch] `deal_damage`: comentário diz "0 se uma Guarda impediu" (Sobrevida/Ressurreição devolvem a vida perdida, até 0) e faltam testes de Ressurreição, Portal do Fim e dano maior que a vida [systems/combat/combat_controller.gd:749]
- [x] [Review][Patch] `_seed_for_natural` sem `assert != -1` [tests/systems/combat/test_combat_effects.gd:156]
- [x] [Review][Patch] Testes de habilidade dependem do `effect` padrão do `AbilityData` — fixar `BUFF_ATAQUE` [tests/systems/combat/test_combat_actions.gd]
- [x] [Review][Patch] Teste dos 7 tipos antigos não aplica `DEBUFF_ATAQUE`; falta teste de CD pela CE de quem lançou (Sedução) [tests/systems/combat/test_combat_effects.gd:203]
- [x] [Review][Patch] `WeakRef` sem `assert` de controlador vivo [systems/combat/combat_effects.gd:19]
- [x] [Review][Patch] Comentários velhos: `*_expired` no controlador, "combat.gd (_apply_guard/_revert_expired_guard)" e "quem chamou (combat.gd)" no `CombatUnit`, "Chamado de _end_action", `_revert_expired_guard`, `_get_vulnerability_multiplier` [systems/combat/combat_controller.gd:13, systems/combat/combat_unit.gd:38, systems/combat/combat_effects.gd:191]
- [x] [Review][Defer] Defesa temporária órfã: Guarda de Resistência gasta para resistir sai sem levar a `DefenseData`; Roubo de Resistências passa a defesa sem Guarda (fica até o fim da luta) [systems/combat/combat_effects.gd:252] — deferred, pre-existing
- [x] [Review][Defer] Roubo de Vida tira vida direto (`vida.modify`), sem passar pelo `deal_damage` (ignora Ressurreição/Sobrevida/Portal; `unit_fell` não dispara) [systems/combat/combat_effects.gd:405] — deferred, pre-existing
- [x] [Review][Defer] Mortes por efeito (Execuções, Justiça, Penetração, Perfuração) chamam `deal_damage` sem `source` (`unit_fell.by` nulo) [systems/combat/combat_effects.gd:436] — deferred, pre-existing
- [x] [Review][Defer] Fim de um negativo de veneno zera `poison_turns` inteiro, levando junto Envenenar antigo/Impureza [systems/combat/combat_effects.gd:575] — deferred, pre-existing
- [x] [Review][Defer] Efeito bônus do ataque ainda entra com `dmg > 0` quando o alvo fugiu pelo Portal do Fim ou caiu [systems/combat/combat_controller.gd] — deferred, pre-existing

## Dev Notes

### Escopo

- Mover os efeitos para o módulo de sistemas, ligados direto ao controlador. **A regra dos 64 efeitos não muda** — as mecânicas de hoje já são "interpretações provisórias" do autor (comentários no código); não "corrigir" sem o usuário (regra do project-context).
- **Fora:** rolagem de resistência no popup (dá para usar o `roll_made` depois, não está no AC), efeitos do aluno (Epic 4), IA usando efeitos (Story 1.9), fim de luta (Story 1.10).

### Estado atual (lido no código)

- `scenes/combat/combat.gd`, ~1864–2410: `_apply_effect` (EffectData antigo: cura, buff/debuff de Combate/Resistência por `apply_modifier`, atordoar, envenenar), `_apply_catalog_effect` (despacha por grupo), `_apply_guard` (20 Guardas, todas empilham por `add_guard`), Controles de Grupo (10 instantâneos em `INSTANT_GROUP_CONTROLS`, 16 persistentes em `active_negative_effect` com resistência por Guarda ou por CD + atributo), Efeitos Especiais (18) e as reversões.
- O controlador chama a cena pelos ganchos `apply_effect`/`apply_catalog_effect` (Story 1.5) e avisa expiração por `guard_expired`/`negative_effect_expired` (Story 1.4).
- `CreatureData` é tocado só em `vida`, `vigor` e energias (cura, roubo, Revigor, Energização) — os bônus de Camuflagem/Aceleração/Sobremana/Sobrevigor já são lidos ao vivo do `CombatUnit` (`effective_max_dodges`, `effective_movement`, `reserve_total`). A foto do teste confirma isso.
- `EffectLevelScaling` (`resources/growth/effect_level_scaling.gd`): `scale_magnitude(base, level)` e `scale_duration_turns(level)` por faixa de nível.

### Regra de ouro: mesmo jogo

- Mesma ordem de `Dice` (resistências e dados de efeitos) e mesmos textos. O hash `862de3af…` e a fumaça de ataque (Técnicas com efeito bônus) conferem.

### Arquivos

- **NEW:** `systems/combat/combat_effects.gd`, `tests/systems/combat/test_combat_effects.gd`.
- **UPDATE:** `systems/combat/combat_controller.gd`, `scenes/combat/combat.gd`, `tests/systems/combat/test_combat_actions.gd`.

### Testing standards

- gdUnit4; unidades com `CreatureData.new()` e `Stat.new(n)` para vida/vigor/energias; `Dice.set_seed` e o `_seed_for` das histórias anteriores para resistências.
- Lambdas copiam locais simples (usar Array/Dictionary). `--headless --editor --quit` depois de `class_name` novo.

### Previous Story Intelligence (Stories 1.4–1.7)

- Controlador: handlers encerram com `end_turn()` (dentro da resolução, só marca); `_say`/`_changed`; `deal_damage(target, amount, source)`.
- `CombatState` tem `unit_at`, `area_targets`, `player_unit`, `is_movement_blocked`, `is_valid_cell`, `is_standing_tree`.
- `CombatEvents.roll_made` existe (Story 1.6) para rolagens de d20.
- `systems/` não importa `scenes/`; nada de `Array.shuffle()`; scripts de edição em arquivo; `PYTHONIOENCODING=utf-8`.

### Git intelligence

- `930765d` revisão 1.7, `a54ceb6` Story 1.7, `09b55c2` criação da 1.7.

### Project Context Rules

- Efeito novo não altera campo do `CreatureData`; estado em `CombatUnit` (project-context).
- Valores do `EffectCatalog`/Guardas vêm do autor; algumas são interpretações provisórias: não "corrigir" sem confirmar.
- GDScript tipado, `class_name` em inglês, comentários `##` em português.
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.8] (FR10)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2)]
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (hit_landed com o dano rolado → esta história)
- [Source: _bmad-output/implementation-artifacts/1-7-arena-procedural-e-terreno-no-novo-modulo.md#Review Findings]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Primeira rodada: aviso de recursos ainda em uso na saída. Causa: ciclo CombatController ↔ CombatEffects (referências fortes). Corrigido com `WeakRef` no `CombatEffects`.
- Teste do `CreatureData` intacto: `temp_defenses` sobrava no `CombatUnit` depois de 1000 turnos. Causa: regra do protótipo (uma Guarda de Resistência consumida para resistir sai sem levar a defesa temporária; Roubo de Resistências move a defesa sem Guarda). Não é vazamento para o `CreatureData` (a unidade de combate é descartada), então a regra foi mantida e a asserção trocada por comentário. Registrar para o autor decidir.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: `systems/combat/combat_effects.gd` (`CombatEffects`) recebeu o bloco de efeitos do `combat.gd` extraído por script, sem mudar regra, texto nem ordem de `Dice`. Públicos: `apply_effect`, `apply_catalog_effect`, `revert_expired_guard`, `revert_expired_negative_effect`. `_log` → `_controller._say`, `_refresh_grid_ui` → `_controller._changed`. Referência fraca ao controlador (evita ciclo).
- T2: `CombatController.effects` criado no `_init`; efeito bônus de Técnica/área, habilidade e item chamam `effects.*` direto; `_finish_turn` reverte Guardas e negativo expirados na mesma ordem. Saíram os `Callable` `apply_effect`/`apply_catalog_effect` e os sinais `guard_expired`/`negative_effect_expired`. `deal_damage` devolve a vida que de fato saiu (0 em Portal do Fim/alvo fora; `max(0, antes − depois)` em Sobrevida/Ressurreição) e todos os `hit_landed` usam esse valor.
- T3: `combat.gd` sem o bloco de efeitos nem as ligações dos ganchos/sinais (~290 linhas a menos).
- T4: `test_combat_effects.gd` com 14 casos (catálogo 20/26/18, os 64 com mecânica, `CreatureData` intacto, substituição, Guardas empilham, Guarda bloqueia e é consumida, expiração de defesa temporária e de modificador, CD resiste/não resiste/cresce com nível, escala por nível, 7 tipos de `EffectData`, `deal_damage` devolve o dano aplicado). `test_combat_actions.gd` confere pelo estado do alvo. 198 testes passam.
- T5: fumaças — hash `862de3af90f42fcbcaab8ce288d92e2c` (14 turnos, arena 20×10) duas vezes; `smoke_attack` (normal e `bump`), `smoke_bump`, `smoke_rolls`, `smoke_popup_end` terminam iguais. Teste manual pedido ao usuário (tecla C, Técnica com efeito bônus e habilidade especial, ver o efeito no log e expirando).

### File List

- systems/combat/combat_effects.gd (NEW)
- tests/systems/combat/test_combat_effects.gd (NEW)
- systems/combat/combat_controller.gd (UPDATE)
- scenes/combat/combat.gd (UPDATE)
- tests/systems/combat/test_combat_actions.gd (UPDATE)

## Change Log

- 2026-11-29: Implementação da Story 1.8. Efeitos em `CombatEffects` (`systems/combat/`), chamados direto pelo `CombatController`; ganchos e sinais de efeito removidos; `deal_damage` devolve o dano aplicado e o `hit_landed` usa esse valor. 14 testes novos; 198 passam; hash da fumaça igual.
- 2026-11-29: Ajustes da revisão de código. Negativo substituído ou purificado agora é revertido (AC3; decisão do usuário): `CombatEffects._undo_negative` e `CombatUnit.remove_modifier`. Testes: reversão (debuff, veneno, atordoamento, buff posterior preservado, Purificação), os 64 com a mecânica rodando de fato, `CreatureData` intacto conferindo as duas unidades com início de turno, CD pela CE de quem lançou, `DEBUFF_ATAQUE`, `deal_damage` com Ressurreição/Portal/dano maior que a vida. `assert` no `WeakRef`, comentários atualizados. 204 testes passam; hash da fumaça igual. 5 itens adiados.
