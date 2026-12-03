---
baseline_commit: c432fef1e3f949b0bf655710ed3c4dc6748d6f3d
---

# Story 1.6: Rolagens visíveis com a conta

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want ver cada rolagem com a conta,
so that eu sinta a mesa de RPG.

## Acceptance Criteria

1. **Popup do dado (NFR7).** Toda rolagem relevante — **acerto** (ataque básico, Técnica, área), **teste oposto** (alvo defendendo), **iniciativa** e **fuga** — abre um popup com o número do d20 e a conta completa, no formato do épico: `d20 (14) + Combate 3 = 17 vs CE 15: acerto!`. O teste oposto mostra as duas rolagens (atacante e defensor).
2. **Naturais diferenciados.** 20 natural aparece em `crit-success` (`#ffe066`) e 1 natural em `crit-fail` (`#8b5cf6`), com texto próprio (não só cor: acessibilidade do EXPERIENCE.md).
3. **Log de rolagens.** Um painel recolhível lista as **últimas 20** rolagens com as contas, da mais nova para a mais antiga. É separado do log de combate de hoje (8 linhas).
4. **Chaves de tradução.** Todo texto novo do popup e do log sai de `tr("CHAVE")` com chaves `DOMINIO.CHAVE` em `data/localization/ui.csv` (coluna `pt_BR` preenchida, com acentos; `en` e `it` com as colunas prontas e vazias). A localização completa é da Story 4.11 e o visual final é do Epic 9.
5. **Mesmo jogo.** As rolagens são só mostradas: nenhuma rolagem nova, nenhuma ordem nova de `Dice.*`, nenhuma linha nova no log de combate. O hash da fumaça (`862de3af90f42fcbcaab8ce288d92e2c`, 14 turnos) continua igual.
6. **Testes.** Testes gdUnit4: o controlador emite a rolagem com os números certos (acerto contra CE, teste oposto, sem esquiva, 1 e 20 naturais, área com um registro por alvo); a formatação monta o texto do formato do AC1 para cada tipo; o histórico guarda no máximo 20.

## Tasks / Subtasks

- [x] **T1. Registro de rolagem no `CombatEvents`** (AC: 1, 2, 5)
  - [x] Novo sinal `roll_made(roll: Dictionary)`. Formato do registro:
    - `kind: StringName` — `&"hit"`, `&"opposed"`, `&"initiative"`, `&"flee"`;
    - `actor: CombatUnit`, `target: CombatUnit` (ou `null`);
    - `natural: int` (o d20), `terms: Array` de `{label: StringName, value: int}` (atributo, altura, Abençoar), `total: int`;
    - `against: Dictionary` — o que a rolagem enfrenta: `{label: &"dodge_class", value: 15}` (CE), `{label: &"flee_threshold", value: 10}`, ou, no teste oposto, `{label: &"defense", natural, terms, total}` do defensor; vazio na iniciativa;
    - `outcome: StringName` — `&"hit"`, `&"miss"`, `&"critical"`, `&"fumble"`, `&"no_dodges"`, `&"auto_hit"` (Cegueira/Ilusório/Flutuar), `&"perfect_block"`, `&"defense_fumble"`, `&"fled"`, `&"flee_failed"`, `&"initiative"`.
  - [x] Registro é **dado**, não texto (o texto é da view, por chave).
- [x] **T2. Emitir nas rolagens que já existem** (AC: 1, 5)
  - [x] Controlador (`systems/combat/combat_controller.gd`):
    - `basic_attack`, `use_attack`, `use_area_attack`: 1 natural → `outcome &"fumble"`; 20 natural → `&"critical"` (a área emite um por alvo com o mesmo d20).
    - `resolve_attack_hit`: o caminho normal monta os termos (atributo usado, altura `state.height_to_hit_modifier`, Abençoar) e emite com o resultado do `CombatRules.resolve_hit` (`no_dodges`, `dodge_class` → `hit`/`miss`, `opposed` → `kind &"opposed"` com o `against` do defensor, `defense_fumble`, `perfect_block`); o atalho de Cegueira/Ilusório/Flutuar emite `auto_hit`.
  - [x] Cena (`scenes/combat/combat.gd`), enquanto essas partes não saem (Stories 1.7 e 1.10): `_roll_initiative` (um registro por unidade, termo Sentidos) e `_try_flee` (contra `BalanceConfig.flee_threshold`; 1 e 20 naturais). Emitir por `events.roll_made`.
  - [x] **Não** emitir para dano, Portal do Fim, resistência a efeito, queda de árvore nem cura: não estão no AC (anotar como próximo passo nas Dev Notes da história que mexer neles).
  - [x] **Nenhuma chamada nova a `Dice`** e nenhuma linha nova de `_say`/`_log`: só emitir com os números que já existem.
- [x] **T3. Texto por chave** (AC: 1, 2, 4)
  - [x] `scenes/combat/roll_text.gd` (`class_name RollText`, `static`): `format(roll: Dictionary) -> String` monta o texto com `TranslationServer.translate(chave)` / `tr` e `String.format`. Sinais: `+ Combate 3`, `− Altura 5` (valor negativo vira "−" e o número sem sinal). Atributos pelo nome traduzido (`ATTR.COMBATE`…).
  - [x] Exemplos esperados (pt_BR):
    - acerto: `Lia: d20 (14) + Combate 3 = 17 vs CE 15: acerto!`
    - erro: `… = 9 vs CE 15: errou.`
    - oposto: `Lobo: d20 (12) + Combate 2 = 14 vs Slime: d20 (9) + Resistência 3 = 12: acerto!`
    - 20/1: `d20 (20): crítico! Dano em dobro.` / `d20 (1): falha crítica!`
    - iniciativa: `Slime: d20 (7) + Sentidos 1 = 8 (iniciativa)`
    - fuga: `Slime: d20 (13) vs 10: fugiu!` / `… : não conseguiu fugir.`
  - [x] `data/localization/ui.csv` com `keys,pt_BR,en,it` e as chaves `ROLL.*`, `ATTR.*` (8 atributos), `ROLL_LOG.TITLE`, `ROLL_LOG.TOGGLE`; registrar o CSV em `project.godot` (`internationalization/locale/translations`) e garantir que o Godot importe (o `--headless --editor --quit` gera o `.translation`).
- [x] **T4. Popup e log na view** (AC: 1, 2, 3)
  - [x] `scenes/combat/dice_popup.gd` (`CanvasLayer`, **layer 23** pelo UI Layer Map), montado em código como o resto da HUD do combate: fundo `night-900` (`#141a2e`), número do d20 grande (fonte mono 24 px da DESIGN.md) e a conta ao lado; no oposto, os dois d20. 20 natural em `#ffe066`, 1 natural em `#8b5cf6`. Some sozinho depois de ~1,5 s (um `Tween`); uma rolagem nova substitui a atual. Animação de giro simples (~0,8 s) é opcional — o visual final é do Epic 9.
  - [x] Log de rolagens: botão "Rolagens" (chave `ROLL_LOG.TOGGLE`) que abre/fecha um painel com as últimas 20 (`ROLL_LOG.TITLE`), mais nova em cima. Histórico na view (`Array[String]`, corte em 20) — é apresentação.
  - [x] `combat.gd` liga `events.roll_made` ao popup e ao histórico em `_connect_controller`.
  - [x] O popup **não** pausa o combate nem espera clique (a fila de comandos continua síncrona); com a IA encadeando turnos no mesmo frame, o popup mostra a última e o log guarda todas. Ritmo/espera do popup é do Epic 9 (opção de velocidade do dado).
- [x] **T5. Testes** (AC: 6)
  - [x] `tests/systems/combat/test_combat_rolls.gd`: com `Dice.set_seed` e o `_seed_for` da 1.4, conferir os registros do `roll_made` para: acerto contra CE (termos e total), erro, sem esquiva, teste oposto (os dois lados), 1 e 20 naturais, Cegueira (`auto_hit`), área com 2 alvos (2 registros, mesmo `natural`).
  - [x] `tests/scenes/combat/test_roll_text.gd`: texto de cada tipo (comparar com as frases do T3; se a tradução não estiver carregada no teste, conferir pela chave e pelos números) e o sinal "−" para altura negativa.
  - [x] Histórico: no máximo 20, mais nova primeiro (função pura na view ou num helper estático).
  - [x] Suíte inteira verde.
- [x] **T6. Regressão** (AC: 5)
  - [x] As três fumaças: hash igual (`862de3af…`), e as outras terminam sem erro.
  - [x] Pedir ao usuário: tecla C, ver o popup no ataque, na Técnica, defendendo (teste oposto), na fuga e no começo da luta (iniciativa), e abrir o log de rolagens.

### Review Findings

- [x] [Review][Patch] O popup visível bloqueia cliques na grade por ~1,8 s depois de cada rolagem (o `HBoxContainer` interno fica com o filtro de mouse padrão) [scenes/combat/dice_popup.gd:_build]
- [x] [Review][Patch] A rolagem que encerra a luta não aparece: o combate é liberado no mesmo quadro e o popup some junto; o popup precisa sobreviver ao fim da luta até terminar de mostrar [scenes/combat/combat.gd:_connect_controller, scenes/combat/dice_popup.gd]
- [x] [Review][Patch] Área com 1 ou 20 natural grava N linhas iguais no log (o texto não tem alvo): um registro só para o d20 do feitiço [systems/combat/combat_controller.gd:use_area_attack]
- [x] [Review][Patch] 20 ou 1 natural na iniciativa só muda a cor; precisa de texto próprio (AC2, acessibilidade) [scenes/combat/roll_text.gd, data/localization/ui.csv]
- [x] [Review][Patch] Uma fonte só da verdade: o `attack_bonus` do acerto passa a ser a soma dos termos do registro; a fuga decide pelo mesmo resultado que registra; o ramo `_` do registro do acerto vira explícito (oposto, 1 e 20 da defesa) [systems/combat/combat_controller.gd:resolve_attack_hit, scenes/combat/combat.gd:_try_flee]
- [x] [Review][Patch] Visual da DESIGN.md: número do d20 em fonte mono (24 px) e `text-light` = `#f2ecdd`; rótulo do log 20 px mais estreito que o painel (barra horizontal) e posições por offset [scenes/combat/dice_popup.gd]
- [x] [Review][Patch] Testes: erro garantido contra CE; 1/20 da Técnica; área com 1 natural (um registro); textos de sem esquiva, Cegueira, 1/20 da defesa, oposto com erro e fuga com 1; "nenhum dado a mais" comparado com uma referência que não passa pela emissão; restaurar o idioma depois do teste de texto [tests/]
- [x] [Review][Defer] Log de rolagens fechado por padrão, sem atalho (Select / L) e cobrindo parte da HUD quando aberto [scenes/combat/dice_popup.gd] — deferred, visual final e controles do combate no Epic 9
- [x] [Review][Defer] Textos montados com `tr()` na criação não mudam se o idioma mudar com o jogo aberto [scenes/combat/dice_popup.gd] — deferred, troca de idioma na Story 4.11

## Dev Notes

### Escopo

- Só **mostrar** as rolagens que já acontecem. Nenhuma regra muda.
- **Fora:** rolagens de dano, Portal do Fim, resistência a efeitos, queda de árvore e cura (não pedidas no AC); rolagens do aluno (Epic 4), drop de ovo e pontos de liga (outros épicos) — o mesmo `roll_made` serve depois; visual final e velocidade do dado (Epic 9); cliente em rede (o cliente não tem controlador nem eventos; o popup é do host/solo até o `CombatNetBridge` do Epic 8 — anotar).

### Onde cada rolagem está hoje (depois da 1.5)

- `systems/combat/combat_controller.gd`: `basic_attack` (d20 do ataque básico), `use_attack` (Técnica), `use_area_attack` (área, um d20 para todos), `resolve_attack_hit` (d20 de defesa, só quando o alvo tem esquiva e defende), `deal_damage` (Portal do Fim — fora).
- `scenes/combat/combat.gd`: `_roll_initiative` (~955, d20 + Sentidos por unidade), `_try_flee` (~2657, `> flee_threshold`; 1 dá ataque garantido; 20 foge), `_roll_resistance` (~2317 — fora).
- A conta do acerto vem de `CombatRules.resolve_hit(natural, attack_bonus, dodges, dodge_class, defending, def_natural, resistencia)`; `attack_bonus = atributo + altura + Abençoar` é montado em `resolve_attack_hit` — é ali que os termos separados existem.

### Regra de ouro: mesmo jogo

- Só emitir sinal com números que já foram calculados. Não chamar `Dice` de novo para "mostrar". Não adicionar linha ao log de combate (o hash confere esse log).

### Design (DESIGN.md / EXPERIENCE.md)

- Popup: `dice-popup` (fundo `night-900`, número `text-light`, `natural20` = `crit-success`, `natural1` = `crit-fail`); "um d20 em pixel art que gira e assenta. O número aparece em `dice`. Ao lado, a conta 'd20 + atributo + altura = total vs CE'".
- Hierarquia: popup é **transitório** (some sozinho); o log é **secundário** (recolhível).
- Game feel (20: flash/parada/tremor; 1: dado torto) e "velocidade do dado" nas Opções são do Epic 9.

### Arquivos

- **UPDATE:** `systems/combat/combat_events.gd`, `systems/combat/combat_controller.gd`, `scenes/combat/combat.gd`, `project.godot` (tradução).
- **NEW:** `scenes/combat/roll_text.gd`, `scenes/combat/dice_popup.gd`, `data/localization/ui.csv`, `tests/systems/combat/test_combat_rolls.gd`, `tests/scenes/combat/test_roll_text.gd`.

### Testing standards

- gdUnit4; registros com `Array` (lambdas copiam locais simples); `_seed_for` para achar o ramo do d20.
- Testes de view (`RollText`, histórico) ficam em `tests/scenes/` (revisão 1.5).
- `--headless --editor --quit` depois de `class_name` novo **e** depois de criar o CSV (importa a tradução).

### Previous Story Intelligence (Stories 1.4 e 1.5)

- Toda ação é comando; o controlador emite `CombatEvents` (`hit_landed`, `attack_missed`, `technique_used`, `unit_fell`, `turn_started`). `roll_made` entra no mesmo lugar.
- Handlers que não encerram o turno: o `turn_ready(unit, false)` refaz o menu do jogador local.
- Scripts Python de edição gravados em arquivo (crase no shell apaga texto). Fumaças em `scratchpad/smoke/` (sem `class_name` no topo do script).
- O `combat.gd` monta a HUD em código (`_build_ui`); seguir esse padrão para o popup e o botão do log.

### Git intelligence

- `9a58429` revisão 1.5, `6e27a75` Story 1.5, `cebbd23` criação da 1.5, `d9fc55e` revisão 1.4.

### Project Context Rules

- GDScript tipado; `class_name` em inglês; comentários `##` em português.
- [ALVO] Todo texto para o jogador por `tr("CHAVE")`, com acentos, PT-BR/EN/IT; nenhuma string literal em UI nova (ADR-04 revoga "sem acento").
- UI Layer Map: popup do dado e log de rolagens = **23**.
- `systems/` não importa `scenes/` (o controlador emite dado; a view formata).
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.6] (NFR7)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md#Component Patterns (Popup do dado, Log de rolagens), #Game Feel & Juice, #Accessibility Floor]
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/DESIGN.md] (`dice-popup`, `crit-success`, `crit-fail`, fonte do dado)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/mockups/key-combat-hud.html] (popup do teste oposto)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#UI Layer Map, #D9 Localização]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Primeira importação: o Godot só gera `ui.pt_BR.translation`; as colunas `en` e `it` vazias não viram arquivo. O `project.godot` registra só o `pt_BR` (as outras entram na Story 4.11), com `locale/fallback="pt_BR"`.
- `smoke_seed.gd` duas vezes: **hash `862de3af90f42fcbcaab8ce288d92e2c`, 14 turnos — igual**. `smoke_attack.gd` (debug e `-- bump`) e `smoke_bump.gd` terminam sem erro.
- Fumaça nova `smoke_rolls.gd` (luta de debug real): o log do popup recebe as rolagens, por exemplo `Lobo Sombrio: d20 (17) + Combate 3 = 20 vs Slime Verde: d20 (14) + Resistência 2 = 16: acerto!` e `Slime Verde: d20 (16) + Sentidos 0 = 16 (iniciativa)`.

### Completion Notes List

- **`CombatEvents.roll_made(roll)`** com o registro em dados (`kind`, `actor`, `target`, `natural`, `terms`, `total`, `against`, `outcome`).
- **Controlador:** `_emit_roll`, `hit_terms` (atributo usado, altura ±5 e Abençoar quando diferentes de 0) e `_emit_natural_roll`. Emite no 1/20 do ataque básico, da Técnica e da área (um registro por alvo, mesmo d20) e em `resolve_attack_hit` (sem esquiva, CE, teste oposto com o d20 e a Resistência do defensor, 1/20 da defesa, Cegueira/Ilusório/Flutuar como `auto_hit`). Só números já calculados: nenhuma chamada nova a `Dice`, nenhuma linha nova de log.
- **Cena:** `_roll_initiative` (um registro por unidade, termo Sentidos) e `_try_flee` (contra `flee_threshold`, 1 e 20 naturais) emitem pelo `events.roll_made`. `DicePopup` (`CanvasLayer` camada 23, montado em código): d20 grande (24 px), a conta ao lado, os dois d20 no oposto; 20 em `#ffe066`, 1 em `#8b5cf6`, fundo `#141a2e`; some sozinho em ~1,5 s; botão "Rolagens" abre o painel com as últimas 20 (mais nova em cima). Ligado em `_connect_controller`.
- **Texto:** `RollText.format` monta pelo `TranslationServer` com as chaves `ROLL.*`, `ATTR.*` e `ROLL_LOG.*` de `data/localization/ui.csv` (pt_BR com acentos; en/it vazias). Valor negativo aparece como "− Altura 5".
- **Limites (registrados):** sem popup para dano, Portal do Fim, resistência a efeito, queda de árvore e cura (fora do AC); no cliente em rede não há popup (o cliente não tem controlador; Epic 8); o popup não pausa o combate (ritmo e velocidade do dado no Epic 9).
- **Testes:** `test_combat_rolls.gd` (8: acerto contra CE com termos e total, sem esquiva, oposto com os dois lados, 20 e 1, Cegueira, altura negativa, área com 2 registros e mesmo d20, nenhum dado a mais) e `test_roll_text.gd` (8: tradução carregada, formato do épico, erro com "−", oposto, naturais, iniciativa e fuga, histórico de 20, cores). Suíte: 159 casos, 0 falhas.
- **Pendente do usuário:** tecla C e ver o popup no ataque, na Técnica, defendendo (teste oposto), na fuga e na iniciativa; abrir o log de rolagens.

### File List

- `systems/combat/combat_events.gd` (modificado)
- `systems/combat/combat_controller.gd` (modificado)
- `scenes/combat/combat.gd` (modificado)
- `scenes/combat/roll_text.gd` (novo)
- `scenes/combat/dice_popup.gd` (novo)
- `data/localization/ui.csv` (novo, + `ui.csv.import` e `ui.pt_BR.translation` gerados pelo Godot)
- `project.godot` (modificado: tradução)
- `tests/systems/combat/test_combat_rolls.gd` (novo)
- `tests/scenes/combat/test_roll_text.gd` (novo)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (modificado)
- `_bmad-output/implementation-artifacts/deferred-work.md` (modificado, revisão)

## Change Log

- 2026-11-29: Implementação da Story 1.6. Registro `roll_made` no controlador e na cena (acerto, teste oposto, iniciativa, fuga), popup do dado e log das últimas 20 rolagens com texto por chave em `ui.csv`. Mesmo hash da fumaça. 16 testes novos.
- 2026-11-29: Ajustes da revisão de código. Popup sem bloquear cliques na grade; popup na raiz da árvore, para a rolagem decisiva continuar na tela depois do fim da luta (sai sozinho depois de sumir); área com 1/20 natural vira um registro só; 20/1 natural da iniciativa com texto próprio; bônus do acerto calculado pela soma dos termos mostrados e fuga decidida pelo mesmo resultado registrado; número do d20 em fonte mono e text-light #f2ecdd; posições por offset; testes de erro contra CE, 1/20 da Técnica, área com 1 natural, textos de sem esquiva/Cegueira/1 e 20 da defesa/oposto com erro/fuga com 1/iniciativa 20 e 1, "nenhum dado a mais" com referência independente; idioma restaurado depois do teste. 167 testes passam; hash da fumaça igual. 2 itens adiados.
