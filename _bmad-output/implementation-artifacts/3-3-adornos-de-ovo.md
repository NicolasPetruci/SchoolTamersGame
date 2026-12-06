---
baseline_commit: 3cfabca88acc018787b9303dbdcf30755ed9ea13
---

# Story 3.3: Adornos de ovo

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want usar adornos opcionais,
so that eu molde a criatura.

## Acceptance Criteria

1. **Adorno como conteúdo (FR29, D7).**
   - Existe `AdornmentData` (`resources/egg/adornment_data.gd`), que **estende `ItemData`** (entra na bolsa pelo `InventoryData.add_item`, na aba "Gerais").
   - Campos:
     - `id: StringName`, igual ao nome do arquivo;
     - `kind: Kind` (`ATRIBUTO`, `SKILL`, `CHOCAR`);
     - `creature_type: CreatureType.Type`, o tipo de criatura do adorno (um por tipo, GDD);
     - `attribute: CombatAttributes.AttributeType` e `attribute_bonus: int = 1`, para `ATRIBUTO`;
     - `ability: AbilityData`, para `SKILL`;
     - `hatch_days_cut: int = 1`, para `CHOCAR`.
   - Os adornos moram em `data/adornments/<id>.tres` e o `ContentDB` os registra: `adornment(id)`, `has_adornment(id)`, `adornment_ids()`.
   - O validador do `ContentDB` recusa:
     - id fora do padrão ou diferente do nome do arquivo;
     - tipo de criatura inválido;
     - `ATRIBUTO` com atributo inválido ou bônus menor que 1;
     - `SKILL` sem `ability`;
     - `CHOCAR` com `hatch_days_cut` menor que 1.
   - O preço do adorno fica no `BalanceConfig` (`adornment_price`, [ASSUMPTION] de valor), no grupo "Ovos". Não há `Economy` (Story 4.9), então nada é cobrado nesta story.
2. **Qual adorno serve (decisão 4).**
   - Um adorno serve num ovo se o `creature_type` dele for **qualquer um** dos `types` da espécie do ovo. Exemplo: o Lobo (Bestas + Espirituais) aceita adorno de Bestas ou de Espirituais.
   - Um adorno por ovo. Aplicar consome 1 adorno da bolsa, e ele não sai mais do ovo.
   - Só ovo que ainda não está pronto recebe adorno.
   - Um adorno `CHOCAR` num ovo com 1 dia restante é recusado, com o motivo (não desperdiçar o item).
3. **Efeitos (decisões 2 e 3; valores no `.tres` de cada adorno, [ASSUMPTION]).**
   - `CHOCAR`: ao aplicar, o ovo perde `hatch_days_cut` dias (padrão 1), mas nunca fica abaixo de 1 dia restante.
   - `ATRIBUTO`: no nascimento, a criatura ganha `attribute_bonus` (padrão +1) no atributo do adorno, respeitando o teto de +5 (`CombatAttributes.add_value`).
   - `SKILL`: no nascimento, a criatura nasce com a `ability` do adorno como `special_ability` (uma cópia), substituindo a da espécie, se houver.
   - O ovo choca **sem** adorno quando a incubadora está certa (já é assim na 3.2; o teste confirma).
4. **Estado salvo.**
   - `EggState` ganha `@export var adornment_id: StringName = &""` (vazio = sem adorno).
   - O efeito de atributo e skill é aplicado por `Hatchery.hatch`, depois da `CreatureFactory`.
   - Um adorno que sumiu do `ContentDB` quando o ovo choca: a criatura nasce sem o efeito, com um `Log.warn`. O nascimento não falha.
   - Save antigo: o ovo sem `adornment_id` carrega vazio, sem adorno. A regra entra na tabela de save antigo do `deferred-work.md`.
5. **Tela da incubadora (UX "Incubadora": ovo → incubadora → adorno opcional → contagem).**
   - Passo novo `ADORNMENT` na `incubator_ui`:
     - lista só os adornos da bolsa que servem no ovo, com nome, efeito curto e quantidade;
     - tem a linha "Sem adorno", que volta à lista sem aplicar nada;
     - mostra o motivo de cada recusa.
   - Ao pôr o ovo na incubadora (passo INCUBATOR), se o ovo não tiver adorno e houver adorno que sirva na bolsa, a tela segue para o passo ADORNMENT. Senão, volta à lista como hoje.
   - No passo INCUBATOR, o botão "Adorno" aparece quando o ovo não está pronto, não tem adorno e há adorno que sirva. Assim dá para aplicar depois.
   - A linha do ovo na lista mostra o adorno aplicado.
   - `ui_cancel` no passo ADORNMENT volta à lista sem aplicar.
   - O passo segue o guia "Foco e entrada em tela/menu novo" do `project-context.md`: foco no primeiro adorno, anel, mouse, redesenho no mesmo índice.
6. **Fonte de adornos nesta story (decisão 1).** A loja (4.9) e a carta dos pais (4.10) ainda não existem. A ação de debug `debug_give_adornment` (tecla H, só em build de debug, sem multiplayer, sem menu aberto, como a G) dá 1 adorno, em ciclo pelos `ContentDB.adornment_ids()`.
7. **Conteúdo mínimo.** Pelo menos 4 adornos, cobrindo os 3 tipos de efeito e os ovos de hoje:
   - `ATRIBUTO` de Bestas;
   - `CHOCAR` de Golens;
   - `SKILL` de Dracônicos, com uma `AbilityData` própria;
   - um de Espirituais, para provar que o 2º tipo do Lobo serve.
   Nomes e textos em pt-BR por chave no `ui.csv`; os nomes do `item_name` ficam no `.tres`, como os itens de hoje.
8. **Ovo inicial, multiplayer e fumaças.**
   - O ovo inicial (3.1) nasce na hora, sem passo de adorno (desvio declarado).
   - No multiplayer, nada muda: o debug não dá adorno.
   - As fumaças não mudam, e o hash `6dbc93124bba5bb80fe9ffd2192308f3` também não.

## Tasks / Subtasks

- [x] **T1. Dado e registro** (AC: 1, 7)
  - [x] `resources/egg/adornment_data.gd` (`class_name AdornmentData extends ItemData`, com `enum Kind { ATRIBUTO, SKILL, CHOCAR }`, valores novos sempre no fim).
  - [x] `ContentDB`: `ADORNMENTS_DIR := "res://data/adornments/"`, `_adornments` via `_load_kind(..., "AdornmentData")`, `adornment`, `has_adornment`, `adornment_ids` e as regras no `validate_kind` (id = arquivo, como raça/classe/skill). Atualizar o comentário do topo com o tipo novo.
  - [x] `BalanceConfig.adornment_price` (grupo "Ovos") e o valor no `data/balance/balance.tres`.
  - [x] Os 4 adornos em `data/adornments/` (AC 7). A `AbilityData` do adorno `SKILL` vai como sub-recurso do `.tres`.
  - [x] Testes: o `ContentDB` carrega os 4; fixtures em `tests/fixtures/content/adornments_bad/` para cada recusa do validador; o preço vem do `balance.tres`.
- [x] **T2. Regras no `Hatchery`** (AC: 2, 3, 4)
  - [x] `EggState.adornment_id`.
  - [x] `InventoryData.remove_item(item: ItemData, quantity := 1) -> bool` e `count_of(item) -> int` (tira a pilha vazia). Teste próprio.
  - [x] `Hatchery.fits(egg, adornment) -> bool` (qualquer tipo da espécie) e `Hatchery.adornments_for(egg, inventory) -> Array[AdornmentData]` (só os que servem, em ordem de id).
  - [x] `Hatchery.adornment_error(state, egg, adornment, inventory) -> String` e `Hatchery.apply_adornment(...) -> String`. Chaves novas: `HATCHERY.ERR_NO_ADORNMENT` (não está na bolsa), `HATCHERY.ERR_ADORNMENT_TYPE` (não serve), `HATCHERY.ERR_HAS_ADORNMENT` (ovo já tem), `HATCHERY.ERR_LAST_DAY` (`CHOCAR` com 1 dia). Reusar `ERR_NO_EGG` e `ERR_EGG_READY`.
  - [x] `apply_adornment`: consome 1 da bolsa, grava o `adornment_id` e, se `CHOCAR`, corta os dias (mínimo 1).
  - [x] `Hatchery.hatch`: depois da `CreatureFactory`, aplica `ATRIBUTO` (`attributes.add_value`) ou `SKILL` (`special_ability = ability.duplicate(true)`). Adorno sumido: `Log.warn` e segue.
  - [x] Testes: serve no 1º e no 2º tipo, recusa outro tipo, um por ovo, ovo pronto, bolsa sem o item, último dia, corte nunca abaixo de 1, o item sai da bolsa, a criatura nasce com +1 (e com teto +5), a criatura nasce com a habilidade (cópia, não o mesmo objeto do `.tres`), sem adorno nasce igual à espécie, adorno sumido nasce sem efeito.
- [x] **T3. Tela da incubadora** (AC: 5)
  - [x] `Step.ADORNMENT` no fim do enum. `_build_adornments`, linha "Sem adorno", botão "Adorno" no passo INCUBATOR, texto do adorno na linha do ovo.
  - [x] `choose_incubator` com sucesso → ADORNMENT quando cabe (AC 5); senão LIST.
  - [x] API para teste: `is_choosing_adornment()`, `adornment_button()`, `choose_adornment(adornment)`, `skip_adornment()`.
  - [x] Textos `INCUBATOR.ADORN_*` e `HATCHERY.ERR_*` novos no `ui.csv`, mais os efeitos curtos ("+1 em Combate", "Choca 1 dia antes", "Nasce com Sopro Quente"); reimportar.
  - [x] Testes no `test_incubator_ui.gd`: pôr o ovo com adorno na bolsa abre o passo com foco no 1º adorno; sem adorno na bolsa volta à lista; o anel; Esc real (`push_input`) volta sem aplicar; aplicar mostra a mensagem e a linha do ovo; o botão "Adorno" só aparece quando cabe; recusa com o motivo em literal pt-BR.
- [x] **T4. Debug** (AC: 6, 8)
  - [x] Ação `debug_give_adornment` (H, `physical_keycode` 72) no `project.godot`. No `main.gd`, no mesmo bloco guardado de N e G (debug, solo, sem combate, sem menu, sem diálogo).
  - [x] Lógica testável fora da cena: `DayDriver.give_adornment(data, index) -> AdornmentData` (em ciclo, `add_item` na bolsa). Teste no `test_day_driver.gd`.
- [x] **T5. Save antigo e validação final** (AC: 4, 8)
  - [x] Linha na tabela "Regras de save antigo" do `deferred-work.md`: na 3.3, `EggState.adornment_id` vazio = sem adorno; adorno sumido do `ContentDB` não dá efeito.
  - [x] Teste: `.tres` de save com ovo sem `adornment_id` (fixture em `tests/fixtures/saves/`) carrega sem adorno; ida e volta pelo `ResourceSaver` mantém o `adornment_id` e o adorno na bolsa (mesma instância do `ContentDB` depois do load).
  - [x] Reimportar, rodar a suíte inteira e as fumaças. O hash não muda.
  - [x] Teste vermelho antes de cada código, com a falha anotada no Debug Log (retro do Epic 2, item 1).

### Review Findings

- [x] [Review][Decision] Adorno antes da incubadora — o botão "Adorno" aparece para um ovo fora da incubadora (o `_adorn.visible` não confere `incubator_type`, ao contrário do `_remove`). O jogador aplica o adorno antes de pôr o ovo, um `CHOCAR` corta os dias de um ovo que não conta, e depois o passo do adorno é pulado. O UX pede ovo → incubadora → adorno → contagem. Resolvido — Project Lead: exigir a incubadora (`HATCHERY.ERR_NOT_IN_INCUBATOR`; botão só com o ovo na incubadora).
- [x] [Review][Patch] O passo ADORNMENT abre (e o botão aparece) quando nenhum adorno pode ser aplicado: `_can_adorn` só confere o tipo, não o `adornment_error` (ex.: só um `CHOCAR` e o ovo com 1 dia; a única saída é "Sem adorno") [scenes/incubator/incubator_ui.gd `_can_adorn`, `_build_adornments`]
- [x] [Review][Patch] Esc no passo ADORNMENT volta dois passos: aberto pelo botão "Adorno", o `go_back` cai na lista em vez do passo da incubadora; e o Esc apaga a mensagem "N dias" que o "Sem adorno" mantém [scenes/incubator/incubator_ui.gd `go_back`]
- [x] [Review][Patch] Atributo fora do enum quebra o passo: `AttributeType.keys()[adornment.attribute]` estoura com um `.tres` inválido (o `ContentDB` só loga o erro e registra o adorno assim mesmo) [scenes/incubator/incubator_ui.gd `_adornment_effect`]
- [x] [Review][Patch] `apply_adornment` ignora o retorno do `remove_item`: se a contagem e a remoção divergirem, o adorno vai para o ovo sem sair da bolsa [systems/eggs/hatchery.gd `apply_adornment`]
- [x] [Review][Patch] Testes: o teste do teto muda a espécie real e só a devolve na linha seguinte (vai para o `after_test`); a checagem "a espécie não mudou" compara com um valor lido depois; o teste do adorno sumido não confere o aviso; faltam a fixture de id fora do padrão e a de `kind` inválido; `test_debug_actions_exist` não confere `debug_give_adornment` [tests/systems/eggs/test_hatchery.gd, tests/common/test_content_db.gd, tests/scenes/test_day_driver.gd]
- [x] [Review][Defer] A bolsa empilha, conta e tira por referência do objeto, não por id: uma segunda instância do mesmo adorno (cache ignorado no load, `duplicate()`) vira outra pilha [resources/inventory/inventory.gd] — deferred, pre-existing (o `ItemData` não tem id; a 4.1/4.9 dá id a todo item)
- [x] [Review][Defer] O ovo guarda só o id do adorno; o efeito de atributo/skill é relido do `ContentDB` no nascimento, então mudar o `.tres` no balanceamento muda o efeito de um adorno já pago [systems/eggs/hatchery.gd `_apply_birth_effect`] — deferred, decisão de save da 4.1
- [x] [Review][Defer] O `ContentDB` registra conteúdo que falhou na validação (só loga no boot); vale para todos os tipos [common/content_db.gd `_load_kind`] — deferred, pre-existing

## Dev Notes

### Decisões do Project Lead (2026-12-05, todas aprovadas como recomendado)

1. **Origem:** só a tecla de debug H dá adornos nesta story. O preço já fica no `BalanceConfig` para a 4.9 cobrar.
2. **"Trocar a skill":** o adorno traz uma `AbilityData`, e a criatura nasce com ela como `special_ability` (substitui a da espécie). Os 4 ovos de hoje não têm habilidade especial.
3. **Valores:** `ATRIBUTO` +1 num atributo do adorno (teto +5); `CHOCAR` −1 dia, nunca abaixo de 1. Valores no `.tres` de cada adorno, marcados como [ASSUMPTION] para o balanceamento.
4. **Tipo:** o adorno serve se casar com **qualquer** tipo da espécie (diferente da incubadora, que usa só o 1º tipo). Um adorno por ovo, consumido ao aplicar, sem tirar depois.

### Estado atual do código (ler antes de mexer)

- **`ItemData`** (`resources/item/item.gd`): `item_name`, `description`, `icon`, `max_stack`. Sem `id`. Subclasses: `HealingItemData` (aba Cura) e `KeyItemData` (aba Chave); qualquer outra cai em `general_items` (aba Gerais). A bolsa (`bag_ui.gd`, `_build_item_tab`) já lista "Gerais" sem código novo.
- **`InventoryData`**: `add_item` empilha por **igualdade de referência** (`stack.item == item`). Por isso o adorno sempre vem do `ContentDB` (instância em cache). Não existe `remove_item`: o combate tira 1 da pilha à mão (`combat_controller.gd:528`, `combat.gd:1368`). Criar `remove_item` sem mexer no combate.
- **`ContentDB`**: `_load_kind(dir, "Classe")` por pasta, id = nome do arquivo; `validate_kind` confere `res.id == id` para raça, classe e skill. Copiar esse padrão para o adorno. O boot loga os erros do `validate()`.
- **`EggState`**: `species_id`, `days_left`, `incubator_type`. **`HatcheryState`**: `eggs`, `rented_incubators`.
- **`Hatchery`** (3.2, com a revisão): `ensure_state`, `rent`, `place`, `remove` (tira até ovo pronto), `is_ready`, `is_counting`, `on_day_advanced`, `hatch_error` (inclui `ERR_NO_SPECIES`), `hatch`. As funções devolvem "" ou a chave do motivo.
- **`EggFactory.incubator_type_for`**: o 1º tipo. Para o adorno, ler `ContentDB.species(id).types` inteiro.
- **`CombatAttributes.add_value(attr, amount)`**: já respeita −10..+5.
- **`AbilityData`**: `ability_name`, `description`, `effect` (`EffectData.EffectType`: CURA, BUFF_ATAQUE, …), `magnitude`, `range_squares`. Exemplo pronto em `data/species/lobo_sombrio.tres` ("Grito Intimidador"). O combate usa `creature.special_ability` (`combat_controller.gd:1144`, `combat.gd:1873`) e a bolsa mostra "Habilidade especial: …" (`bag_ui.gd:408`).
- **`incubator_ui.gd`** (3.2 + revisão): `enum Step { LIST, INCUBATOR, HATCHING, NAME }`, `_go(step, focus_index)`, `_build_list/_build_incubators`, `_link_focus`, `_focus_step`, `_button` (hover sem roubar foco do nome), `_egg_text`, `_stop_hatching`. `choose_incubator` recusa tipo errado antes de alugar e, ao pôr o ovo, mostra `INCUBATOR.PLACED(_ONE)` e volta à LIST. `select_egg` com ovo pronto + time cheio abre o INCUBATOR para tirar o ovo.
- **`main.gd`**: o bloco de debug N/G já está guardado (debug, solo, sem combate, `blocks_player_movement` vazio, sem diálogo `overworld_dialog`). A H entra no mesmo `if`.
- **`DayDriver.give_egg(data, index)`**: molde do `give_adornment`.
- **Teclas usadas:** Espaço (bolsa), C (combate), R (Intervir), N, G, E. A H (72) está livre.

### Arquitetura

- `resources/egg/` já prevê `AdornmentData` [Source: game-architecture.md#Project Structure]. Lógica em `systems/eggs/` (`Hatchery`), sem UI.
- Conteúdo por id estável no `ContentDB`; nunca `load()` de `.tres` espalhado [Source: game-architecture.md#Entity Patterns, #Data Patterns].
- Enum salvo: valor novo sempre no fim (`Kind`, `Step`).

### Desvios previstos

- O adorno é um `ItemData` (bolsa) e também conteúdo com id no `ContentDB`. O `ItemData` de hoje não tem id; só o adorno ganha (`id`), até a Story 4.1/4.9 dar id a todo item.
- O ovo inicial (3.1) nasce na hora e não passa pelo adorno.
- O adorno serve em qualquer tipo da espécie, enquanto a incubadora usa só o 1º (decisão 4).

### Teste manual

1. Novo Jogo. G duas vezes (Lobo e Serpente, ou conforme o ciclo) e H quatro vezes. A bolsa, aba Gerais, mostra os 4 adornos.
2. Na estação, alugar Bestas e pôr o Lobo: a tela abre os adornos que servem (Bestas e Espirituais). Escolher o de Bestas: a linha do ovo mostra o adorno, e a bolsa tem um a menos.
3. Tentar outro adorno no mesmo ovo: o botão "Adorno" não aparece.
4. Pôr um ovo de Golens com o adorno de chocar: os dias caem 1.
5. N até o Lobo ficar pronto, chocar e ver na bolsa o +1 em Combate. A criatura com o adorno de skill mostra "Habilidade especial: …".
6. Salvar, carregar e conferir o adorno no ovo e na bolsa.

### Project Context Rules

- Typed GDScript, comentários `##` em pt-BR, UI em código e textos por `tr()`, testes gdUnit4 com literais pt-BR (nunca `tr(chave)` contra `tr(chave)`).
- Guia "Foco e entrada em tela/menu novo" item por item.
- Camadas: telas do mapa 12 (a incubadora), diálogo 15, combate 20, banners 28.
- Só dados reais (sem 1d3): os adornos não rolam dado.
- Teste vermelho antes do código, com a falha no Debug Log.
- Sem commit sem pedido. Mover arquivo só pelo editor. Reimportar depois de mexer no `ui.csv`.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 3.3] e FR29
- [Source: gdds/.../gdd.md#M2 — Ovos e criaturas, #Inventory and Equipment, #Economy and Resources] (um adorno por tipo, comprado; Adorno entalhado = atributo, Ninho de palha = chocar)
- [Source: gdds/.../decision-log.md, 2026-11-28 "ovos"]
- [Source: ux-designs/.../EXPERIENCE.md] ("Incubadora: escolher ovo → incubadora ou clima → adorno opcional → contagem de dias")
- [Source: game-architecture.md#Project Structure, #Entity Patterns, #Data Patterns]
- [Source: implementation-artifacts/3-2-chocagem-por-dias-clima-e-incubadora.md] (Hatchery, tela, revisão e desvios)
- [Source: implementation-artifacts/deferred-work.md] (tabela de save antigo)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- T1 vermelho: `test_content_db` e `test_balance_config` sem rodar (`AdornmentData` não existia; `adornment_price` ausente). Depois, o `ContentDB` não registrava os adornos porque o `_is_type`/`_kind_label` não conheciam `AdornmentData` ("nao e' do tipo esperado"); corrigido.
- T2 vermelho: `Parse Error: Cannot find member "ERR_ADORNMENT_TYPE" in base "Hatchery"` (e `ERR_HAS_ADORNMENT`, `ERR_LAST_DAY`).
- T3 vermelho: 7 de 8 testes novos do `test_incubator_ui` falharam (`is_choosing_adornment`, `adornment_button` inexistentes).
- T4 vermelho: `Static function "give_adornment()" not found in base "DayDriver"`.
- T5: os 2 testes de save passaram de primeira, porque o `EggState.adornment_id` já tinha entrado na T2. Ficam como guarda de regressão (fixture de save sem o campo e ida e volta pelo `ResourceSaver`).
- Teste com tipagem: `entalhe is HealingItemData` não compila com `entalhe` tipado como `AdornmentData`; o teste usa uma variável `Resource`.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- **Adorno como item e conteúdo:** `AdornmentData extends ItemData` (`id`, `kind` ATRIBUTO/SKILL/CHOCAR, `creature_type`, `attribute`/`attribute_bonus`, `ability`, `hatch_days_cut`). O `ContentDB` carrega `data/adornments/` e valida id, tipo de criatura e o campo de cada efeito. `BalanceConfig.adornment_price = 30` ([ASSUMPTION]; a 4.9 cobra).
- **Conteúdo:** Entalhe de Bestas (+1 Combate), Pena Espiritual (+1 Sentidos, Espirituais: serve no Lobo pelo 2º tipo), Ninho de Palha de Golens (−1 dia) e Amuleto Dracônico (nasce com "Sopro Quente", BUFF_ATAQUE 2).
- **Regras no `Hatchery`:** `fits` (qualquer tipo da espécie), `adornments_for`, `adornment_error`, `apply_adornment` (tira 1 da bolsa, grava o id; chocar corta os dias, nunca abaixo de 1) e o efeito no nascimento (`attributes.add_value` com teto; `special_ability` como cópia). Adorno sumido: nasce sem efeito, com `Log.warn`.
- **Bolsa:** `InventoryData.remove_item` e `count_of`, sem mexer no combate. O adorno aparece na aba "Gerais" sem código novo na bolsa.
- **Tela:** passo `ADORNMENT` (no fim do enum). Depois de pôr o ovo, abre se há adorno que sirva; botão "Adorno" no passo da incubadora; linha "Sem adorno"; Esc volta sem aplicar; a linha do ovo mostra o adorno. Foco, anel e mouse pelo mesmo `_go`/`_link_focus`.
- **Debug:** tecla H (`debug_give_adornment`, 72) no mesmo bloco guardado de N e G; lógica em `DayDriver.give_adornment`, testada. A ligação no `main.gd` segue sem teste automatizado (mesmo adiado da 3.2: falta harness do overworld).
- **Save antigo:** linha da 3.3 na tabela do `deferred-work.md`.
- 699 testes passando; hash das fumaças inalterado (`6dbc93124bba5bb80fe9ffd2192308f3`).
- **Revisão de código (2026-12-05):** 1 decisão, 5 correções, 3 adiados (no `deferred-work.md`), 3 descartados. Corrigido:
  - adorno só com o ovo na incubadora (decisão do Project Lead): `HATCHERY.ERR_NOT_IN_INCUBATOR` no `Hatchery` e o botão "Adorno" só aparece com o ovo incubado;
  - o passo do adorno só abre, e o botão só aparece, com um adorno que dá para aplicar agora (`Hatchery.usable_adornments`); a recusa na tela continua tratada;
  - o Esc volta um passo: para a incubadora quando o passo veio do botão; para a lista, mantendo o "N dias", quando veio de pôr o ovo;
  - atributo fora do enum não quebra o passo (`find_key`);
  - `remove_item` procura a pilha que tem o item e o `apply_adornment` confere o retorno antes de gravar no ovo;
  - testes: teto com o valor devolvido no `after_test`, a espécie comparada com o valor lido antes, o aviso do adorno sumido conferido no log, fixtures de id fora do padrão e de tipo de efeito inválido, a ação da tecla H no Input Map;
  - achado na correção: a categoria `"eggs"` não estava na lista fixa do `Log`, e cada log de ovo (desde a 3.2) virava aviso de categoria desconhecida. Entrou na lista, com teste.
  - Os testes das fixtures, da ação da H e do aviso passaram de primeira: cobrem código que já existia.
  705 testes, hash das fumaças inalterado.

### File List

- `resources/egg/adornment_data.gd` (A), `resources/egg/adornment_data.gd.uid` (A)
- `data/adornments/entalhe_de_bestas.tres` (A)
- `data/adornments/pena_espiritual.tres` (A)
- `data/adornments/ninho_de_palha_de_golens.tres` (A)
- `data/adornments/amuleto_draconico.tres` (A)
- `common/content_db.gd` (M): registro e validação dos adornos
- `resources/balance/balance_config.gd` (M), `data/balance/balance.tres` (M): `adornment_price`
- `resources/inventory/inventory.gd` (M): `remove_item`, `count_of`
- `resources/egg/egg_state.gd` (M): `adornment_id`
- `systems/eggs/hatchery.gd` (M): regras e efeito no nascimento
- `scenes/incubator/incubator_ui.gd` (M): passo `ADORNMENT` e botão "Adorno"
- `scenes/main/day_driver.gd` (M): `give_adornment`
- `scenes/main/main.gd` (M): tecla H
- `project.godot` (M): ação `debug_give_adornment`
- `data/localization/ui.csv` (M) e `ui.pt_BR.translation` (regenerado): `INCUBATOR.ADORN_*`, `INCUBATOR.EGG_ADORNED`, `HATCHERY.ERR_*` dos adornos
- `tests/common/test_content_db.gd` (M), `tests/resources/test_balance_config.gd` (M), `tests/systems/eggs/test_hatchery.gd` (M), `tests/scenes/test_incubator_ui.gd` (M), `tests/scenes/test_day_driver.gd` (M), `tests/systems/calendar/test_day_clock.gd` (M)
- `tests/fixtures/content/adornments_bad/*.tres` (A, 6 arquivos na dev, mais 2 na revisão)
- `tests/fixtures/saves/player_ovo_antes_da_3_3.tres` (A)
- `_bmad-output/implementation-artifacts/deferred-work.md` (M): regra de save antigo da 3.3
- `common/log.gd` (M): categoria `eggs` (revisão)
- `tests/fixtures/content/adornments_bad/Id_Ruim.tres`, `kind_invalido.tres` (A, revisão)

### Change Log

- 2026-12-05: Story 3.3 criada, com as 4 decisões do Project Lead. Status: ready-for-dev.
- 2026-12-05: Story 3.3 implementada: adornos como item e conteúdo, regras no `Hatchery`, passo de adorno na incubadora, tecla de debug H e regra de save antigo. 699 testes, hash das fumaças inalterado. Status: review.
- 2026-12-05: Revisão de código: adorno só com o ovo na incubadora (decisão), 5 correções aplicadas, 3 adiados. 705 testes, hash das fumaças inalterado. Status: done.
