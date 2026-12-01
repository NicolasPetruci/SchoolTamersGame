---
baseline_commit: bdc90307d2c4ab7f0c224c5cf37fea43f2d783da
---

# Story 2.1: Criar o aluno

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want definir nome, aparência, raça, classe e ambição do meu aluno,
so that ele seja meu desde o começo.

## Acceptance Criteria

1. **Fluxo (FR24, UX-DR22).** "Novo Jogo" abre a criação do aluno, linear: **Nome e aparência → Raça (com os bônus +3/−1 mostrados) → Classe (com a skill inicial) → Ambição → Confirmação**. Cada passo tem **voltar** (botão, B/Esc) sem perder o que já foi escolhido; voltar no primeiro passo retorna ao título. Jogável só com controle/teclado (foco nos botões, `ui_accept`/`ui_cancel`) e com mouse.
2. **Raças (GDD, Character System).** As 8 raças com os valores da tabela do GDD; toda raça soma **+3 e −1**. Humano escolhe 3 atributos diferentes para +1 e 1 para −1; Elfo escolhe 1 atributo para −1. A tela mostra o resultado nos 8 atributos antes de avançar e não deixa avançar com escolha incompleta ou inválida.
3. **Classes.** As 4 classes (Mago, Espadachim, Curandeiro, Defensor), cada uma mostrando sua skill inicial (Atrapalhar, Ataque Rápido, Cura Rápida, Defesa Rápida) com tipo, gatilho/efeito e custo do GDD.
4. **Ambição.** Maior domador do mundo, militar ou estudante comum (sem efeito em combate).
5. **Resultado.** Ao confirmar, um `StudentData` é criado com nome, aparência, raça, classe, ambição, os **bônus de raça aplicados** aos atributos (base 0, limites de `CombatAttributes`) e a skill inicial da classe em `known_skills`; ele vai para `PlayerData.student` e o jogo abre o overworld como hoje (starter, poção, tocha). O save `.tres` guarda o aluno junto com o `PlayerData`.
6. **Classe fixa.** Depois de criado, a classe do aluno **não pode ser trocada** (`StudentData.set_student_class` recusa se já houver classe; teste cobre).
7. **Conteúdo por id.** Raças e classes são conteúdo em `data/races/<id>.tres` e `data/classes/<id>.tres` (tipos `RaceData`/`StudentClassData` em `resources/student/`), registrados no `ContentDB` (`race(id)`, `race_ids()`, `student_class(id)`, `student_class_ids()`) e cobertos pelo validador; textos por `tr("CHAVE")` em `data/localization/ui.csv`.
8. **Testes.** gdUnit4: regra de bônus por raça (as 8 somam +3/−1; escolhas do Humano e do Elfo válidas e inválidas, incluindo o −1 sobre um atributo com + permitido; limites), criação do `StudentData` (atributos, skill inicial, ambição), classe fixa, `ContentDB` com raças e classes (ids ordenados, validação), e o fluxo da tela sem cena de jogo (avançar/voltar mantendo escolhas, confirmar cria o aluno pendente).

## Tasks / Subtasks

- [x] **T1. Tipos** (AC: 2, 3, 4, 5, 6)
  - [x] `resources/student/race_data.gd` (`class_name RaceData extends Resource`): `id: StringName`, `name_key`, `fixed_bonuses: Dictionary` (AttributeType → +n), `fixed_penalties: Dictionary` (AttributeType → −n), `choice_plus_count: int` (Humano 3), `choice_minus_count: int` (Humano/Elfo 1).
  - [x] `resources/student/student_class_data.gd` (`class_name StudentClassData extends Resource`): `id`, `name_key`, `initial_skill: StringName`, `skill_name_key`, `skill_kind_key` (Ativa/Reação), `skill_effect_key`, `skill_cost_text` (ex.: "10 Mana").
  - [x] `resources/student/student_data.gd` (`class_name StudentData extends Resource`): `student_name`, `appearance_index`, `race_id`, `student_class_id` (só por `set_student_class`, que devolve `false` se já houver), `ambition: Ambition` (enum `MAIOR_DOMADOR, MILITAR, ESTUDANTE_COMUM` — valor novo sempre no fim), `attributes: CombatAttributes`, `known_skills: Array[StringName]`, `level := 1`. Vida/Vigor/Energia ficam para a Story 2.2.
  - [x] `PlayerData.student: StudentData` (nulo em save antigo; não quebra o `.tres`).
- [x] **T2. Regra dos bônus** (AC: 2, 5)
  - [x] `systems/progression/race_bonus.gd` (`class_name RaceBonus`, estático, puro): `deltas(race: RaceData, plus_choices: Array, minus_choices: Array) -> Dictionary` e `validate(...) -> String` ("" = ok). Regras: escolhas de + distintas, na quantidade da raça; − na quantidade da raça; o − à escolha **pode** cair num atributo que recebeu + (decisão do Project Lead); nada fora dos 8 atributos. Aplicar com `CombatAttributes.add_value` (respeita −10..+5).
  - [x] `systems/progression/student_factory.gd` (`class_name StudentFactory`, estático): `create(name, appearance, race_id, plus_choices, minus_choices, class_id, ambition) -> StudentData` (usa `ContentDB` e `RaceBonus`; devolve `null` com `Log.error` se algo for inválido).
- [x] **T3. Conteúdo** (AC: 2, 3, 7)
  - [x] `data/races/`: `humano`, `elfo`, `anao`, `orc`, `goblinoide`, `semi_criatura`, `fada`, `amaldicoado` com os valores do GDD (Character System). `data/classes/`: `mago` (`atrapalhar`), `espadachim` (`ataque_rapido`), `curandeiro` (`cura_rapida`), `defensor` (`defesa_rapida`).
  - [x] `ContentDB`: generalizar o carregamento por pasta+tipo (`species` em `data/species/`, `race` em `data/races/`, `student_class` em `data/classes/`), com `validate()` cobrindo as três pastas (tipo certo por pasta) e checando, para raças, que fixos + escolhas somam +3/−1; para classes, que `initial_skill` não está vazio.
  - [x] Chaves de texto em `data/localization/ui.csv` (coluna `pt_BR`; `en`/`it` vazias como as atuais): títulos dos passos, botões (Voltar, Avançar, Confirmar), nomes das raças, classes, skills (nome, tipo, efeito), ambições, atributos, mensagens de validação. Reimportar (`--headless --editor --quit`).
- [x] **T4. Tela** (AC: 1, 2, 3, 4, 5)
  - [x] `scenes/character_creation/character_creation.tscn` + `.gd` (Control, UI montada em `_build_ui()` como `main_menu.gd`): 5 passos num só nó (estado `step` + painel por passo), dados da criação num dicionário/objeto que sobrevive ao voltar. Passo 1: `LineEdit` do nome (não vazio, máx. 16 caracteres) e seleção de aparência (`APPEARANCE_COUNT := 4` presets; visual provisório — cor/silhueta — até o Epic 9). Passo 2: lista das 8 raças, painel com +/− e, para Humano/Elfo, seletores das escolhas; prévia dos 8 atributos. Passo 3: 4 classes com a skill inicial. Passo 4: 3 ambições. Passo 5: resumo + Confirmar.
  - [x] Foco inicial em cada passo; `ui_cancel` = voltar; Avançar desabilitado enquanto o passo é inválido (com o motivo em texto).
  - [x] Confirmar: `StudentFactory.create(...)` → `GameState.pending_student = student` → `change_scene_to_file("res://scenes/main/main.tscn")`.
  - [x] `main_menu.gd`: "Novo Jogo" abre `res://scenes/character_creation/character_creation.tscn` (mantém `NetworkManager.disconnect_game()` e `SaveManager.pending_load_data = null`).
  - [x] `player.gd` (ramo de jogo novo): se `GameState.pending_student != null`, `data.student = ...`, `data.player_name = student.student_name`, zera o pendente. Ramo de "Continuar" não muda. Combate de debug (tecla C) e multiplayer continuam sem aluno.
- [x] **T5. Testes** (AC: 8)
  - [x] `tests/systems/progression/test_race_bonus.gd`, `tests/systems/progression/test_student_factory.gd`, `tests/resources/test_student_data.gd` (classe fixa), `tests/common/test_content_db.gd` (raças/classes; o teste "conteúdo real válido" passa a cobrir as três pastas), `tests/scenes/test_character_creation.gd` (instanciar a cena, preencher passos por métodos/sinais, voltar e conferir que nada se perde, confirmar e conferir `GameState.pending_student` — sem trocar de cena no teste: isolar o `change_scene` num método sobrescrevível/`Callable`).
  - [x] Cada teste novo falharia sem o código (retro do Epic 1, item 5). Suíte verde.
- [x] **T6. Regressão**
  - [x] `tools/smoke/run_smokes.ps1` passa (hash `6dbc9312…`; as fumaças usam o combate de debug/esbarrão, não o Novo Jogo).
  - [x] Pedir ao usuário: Novo Jogo → criar um Humano (escolhas), voltar até o nome e ir de novo até o fim, confirmar; ver o overworld; salvar e carregar e conferir que o aluno volta (nome do slot).

### Review Findings

- [x] [Review][Patch] **Seletor de atributo quebrado:** o "—" entra com id −1, que o `OptionButton` troca pelo índice (0) — o mesmo id de Combate. Escolher Combate mostra "—"; escolher "—" grava Combate; slot novo aparece vazio. Escolhas do Humano/Elfo erradas na tela real (testes chamavam os setters direto) [scenes/character_creation/character_creation.gd:_attribute_picker]
- [x] [Review][Patch] Testes da tela não passam pelos widgets (sinais `item_selected`/`pressed`, o que o seletor mostra, `_next.disabled`); falta conferir `GameState.pending_student` no confirmar [tests/scenes/test_character_creation.gd]
- [x] [Review][Patch] Cada escolha redesenha o passo e manda o foco de volta ao topo (Humano precisa voltar até cada seletor no controle; a rolagem volta ao topo) [scenes/character_creation/character_creation.gd:_render]
- [x] [Review][Patch] Cor de foco não é o `star-gold` da DESIGN.md (`#f2c14e`, não `#ffe066`); mouse sobre o item não vira foco (EXPERIENCE.md) [scenes/character_creation/character_creation.gd]
- [x] [Review][Patch] Texto para o jogador fora do `tr()`: custo da skill ("10 Mana") cru no `.tres`, "—" literal [data/classes/*.tres, scenes/character_creation/character_creation.gd]
- [x] [Review][Patch] Confirmar sem retorno quando a fábrica recusa; sem trava contra confirmar duas vezes; resumo mostra o nome sem `strip_edges`; fábrica aceita ambição −1/fora do enum e aparência fora da faixa [scenes/character_creation/character_creation.gd:confirm, systems/progression/student_factory.gd]
- [x] [Review][Patch] Validador de raça não confere chaves (0..7), valores positivos nem `id` igual ao nome do arquivo; faltam fixtures de tipo errado em `races/`/`classes/` [common/content_db.gd:validate_kind]
- [x] [Review][Patch] Testes que faltam: Elfo inválido (0/2 escolhas de −, + informado), `StudentData` puro (`set_student_class` true e id vazio), salvar/carregar `.tres` de verdade com o aluno, valores de todas as raças do GDD [tests/systems/progression/*]
- [x] [Review][Patch] Pequenos: `pending_student` não é limpo no Continuar/Multiplayer; limites −10/+5 repetidos na prévia; textos Voltar/Avançar não atualizam com o idioma; `sign`/`name` sombreiam globais; project-context ainda diz "bônus de raça" no `BalanceConfig` [scenes/main_menu/main_menu.gd, scenes/character_creation/character_creation.gd, systems/progression/student_factory.gd, _bmad-output/project-context.md]
- [x] [Review][Defer] Save antigo, multiplayer e fumaças entram sem aluno (`PlayerData.student == null`); da Story 2.2 em diante, quem usar o aluno precisa tratar o nulo (ou criar um padrão) [scenes/player/player.gd] — deferred, pre-existing
- [x] [Review][Defer] Os bônus nos `.tres` de raça usam o número do `AttributeType` (reordenar o enum troca os bônus em silêncio); a regra "valor novo no fim" protege, mas um validador por nome seria mais seguro [data/races/*.tres] — deferred, pre-existing

## Dev Notes

### Escopo

- Só a **criação** e o dado do aluno. **Fora:** rolagem 1d4 e recursos Vida/Vigor/Energia (Story 2.2), aluno no combate (2.3+), skills funcionando (2.5), repertório 10/4 (2.6), escolha do ovo inicial (Epic 3: o starter segue o Dragão do Fim), visual do aluno por classe (Epic 9), save em JSON (Epic com o D5).

### Conflitos e perguntas (retro do Epic 1, item 4 — decidir antes do dev)

Decididas pelo Project Lead em 2026-11-30, antes do dev:

1. **Humano/Elfo: o −1 à escolha pode cair num atributo que recebeu +?** **Pode.** O jogador pode anular um dos +1 com o −1. O validador de conteúdo confere só que a raça declara +3/−1 (fixos + escolhas), não o efeito final.
2. **Aparência:** **4 presets provisórios** (índice salvo) até a arte do Epic 9.
3. **Raças e classes como conteúdo** em `data/races/` e `data/classes/` pelo `ContentDB` (D7), com o validador conferindo o +3/−1 — não no `BalanceConfig`.

### Estado atual (lido no código)

- `scenes/main_menu/main_menu.gd`: UI por código; "Novo Jogo" → `NetworkManager.disconnect_game()`, `SaveManager.pending_load_data = null`, `change_scene_to_file("res://scenes/main/main.tscn")`.
- `scenes/player/player.gd:_ready`: com `SaveManager.pending_load_data`, restaura o `PlayerData` e a posição; senão, jogo novo — dá o starter (`data/species/dragao_do_fim_filhote.tres` duplicado), 3 poções e a tocha; `GameState.register_player(data)`.
- `resources/player/player.gd`: `PlayerData { player_name, inventory }` ("atributos do personagem ainda não definidos").
- `common/game_state.gd`: autoload com `player`; `register_player`.
- `common/save_manager.gd`: `.tres` do `SaveGameData { player_data (duplicado), overworld_position, saved_at_unix }` em `user://saves/slot_N.tres`; o `slot_summary` mostra a criatura líder — pode mostrar o nome do aluno se existir (opcional, sem mudar o formato).
- `common/content_db.gd` (Story 1.11): só espécies; `validate(dir)`, `validate_ids`, `_resource_paths` recursivo, `ID_PATTERN` snake_case; `tools/validate_content.gd` roda o mesmo no editor.
- `CombatAttributes` (`resources/combat_attributes/`): 8 atributos de −10 a +5, `add_value` com limite, `get_value`.
- `data/localization/ui.csv`: chaves `ROLL.*`/`ROLL_LOG.*`; só `ui.pt_BR.translation` é gerado (colunas vazias não geram arquivo).

### Valores (GDD, Character System — [ASSUMPTION] a validar em playtest)

| Raça (id) | Aumento | Diminuição |
|---|---|---|
| Humano (`humano`) | +1 em 3 atributos à escolha (diferentes) | −1 em 1 à escolha |
| Elfo (`elfo`) | +1 Magia, +1 Conhecimento, +1 Fortuna | −1 em 1 à escolha |
| Anão (`anao`) | +2 Resistência, +1 Perícia | −1 Magia |
| Orc (`orc`) | +2 Resistência, +1 Combate | −1 Carisma |
| Goblinoide (`goblinoide`) | +1 Perícia, +1 Sentidos, +1 Combate | −1 Conhecimento |
| Semi-Criatura (`semi_criatura`) | +1 Resistência, +1 Conhecimento, +1 Perícia | −1 Fortuna |
| Fada (`fada`) | +2 Magia, +1 Carisma | −1 Combate |
| Amaldiçoado (`amaldicoado`) | +1 Combate, +1 Magia, +1 Sentidos | −1 Carisma |

| Classe (id) | Skill inicial (id) | Tipo | Gatilho / efeito | Custo |
|---|---|---|---|---|
| Curandeiro (`curandeiro`) | Cura Rápida (`cura_rapida`) | Ativa | Cura 10% da Vida máxima da criatura aliada | 10 Mana |
| Espadachim (`espadachim`) | Ataque Rápido (`ataque_rapido`) | Reação | Criatura inimiga erra: acerto d20 + Combate contra a CE; dano 1d6 + Combate | 10 Vigor |
| Defensor (`defensor`) | Defesa Rápida (`defesa_rapida`) | Reação | Criatura inimiga usa Técnica/Magia: teste oposto 1d20 + Resistência; se vencer, o dano é anulado | 10 Vigor |
| Mago (`mago`) | Atrapalhar (`atrapalhar`) | Reação | Criatura inimiga acerta a aliada 2 vezes seguidas: o próximo golpe dela leva −1d4 no acerto | 10 Mana |

Ambições: maior domador do mundo, militar, estudante comum (só falas e amizade, Epic 6).

### Regra de ouro

- Não mexer no combate: as fumaças (hash `6dbc9312…`) seguem iguais. O "Continuar" carrega saves antigos (sem `student`) sem erro.
- Nada de `load()` espalhado: raças e classes pelo `ContentDB`.

### Arquivos

- **NEW:** `resources/student/{race_data,student_class_data,student_data}.gd`, `systems/progression/{race_bonus,student_factory}.gd`, `data/races/*.tres` (8), `data/classes/*.tres` (4), `scenes/character_creation/character_creation.{tscn,gd}`, testes em `tests/systems/progression/`, `tests/resources/test_student_data.gd`, `tests/scenes/test_character_creation.gd`.
- **UPDATE:** `common/content_db.gd`, `tools/validate_content.gd`, `resources/player/player.gd`, `common/game_state.gd` (`pending_student`), `scenes/main_menu/main_menu.gd`, `scenes/player/player.gd`, `data/localization/ui.csv`, `tests/common/test_content_db.gd`.

### UX (EXPERIENCE.md / DESIGN.md)

- Resolução base 640×360 com escala inteira; UI por código (`_build_ui()`), textos por `tr()`.
- Item de menu: direcional/analógico navega; A/Enter confirma; B/Esc volta um nível; foco em `star-gold`; mouse sobre item = foco.
- Cores/tipografia da DESIGN.md (night-900 de fundo, text-light; ver `DicePopup` para as constantes já usadas). Visual provisório é aceitável; o que importa é o fluxo e a navegação.

### Testing standards

- gdUnit4; regras puras (`RaceBonus`, `StudentFactory`) sem cena. A cena: instanciar com `auto_free`, `add_child`, chamar os métodos de passo; nunca trocar de cena no teste.
- `--headless --editor --quit` depois de `class_name` novo, CSV e pastas de conteúdo novas.

### Previous Story Intelligence (Epic 1)

- `ContentDB` sem `class_name` (autoload); no editor não há `Log` (ver o `is_inside_tree()` em `load_species`); validador em `tools/validate_content.gd`; fixtures em `tests/fixtures/content/`.
- Enums salvos: valor novo sempre no fim. Lambdas copiam locais simples. Scripts de edição em arquivo; `PYTHONIOENCODING=utf-8`.
- Retro do Epic 1: listar conflitos antes do dev (feito acima); conferir comentários de código movido; teste que falharia sem o código; fumaças por `tools/smoke/run_smokes.ps1`.

### Git intelligence

- `e5878b9` revisão 1.11, `bcf1d1e` log de rolagens, `9544ff9` Story 1.11 (`ContentDB`).

### Project Context Rules

- `data/` = instâncias `<id>.tres` (snake_case ASCII); `resources/` = tipos. Conteúdo só por id pelo `ContentDB`.
- Texto para o jogador por `tr("CHAVE")`; enums salvos com valor novo no fim; estado do jogador em sub-recursos do `PlayerData`.
- GDScript tipado, `class_name` em inglês, comentários `##` em português. Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.1] (FR24, UX-DR22)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md] (M1 aluno e skills iniciais; Character System: raças, ambição, atributos)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md] (fluxo da criação, navegação por controle)
- [Source: _bmad-output/planning-artifacts/game-architecture.md] (D7, `resources/student/`, `scenes/character_creation/`, `systems/progression/`)
- [Source: _bmad-output/implementation-artifacts/epic-1-retro-2026-11-30.md] (itens 4 e 5)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- `ContentDB._get(...)` não compilava: `_get` é método virtual do `Object` (assinatura `_get(StringName) -> Variant`). Renomeado para `_lookup`.
- Fumaça de ponta a ponta (título → Novo Jogo → criação → overworld) mostrou 4 avisos `!is_inside_tree()`: o `grab_focus` adiado caía em botões já tirados da árvore por um `_render` seguido. Trocado por `_focus_later`, que confere `is_instance_valid` e `is_inside_tree` antes de focar.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- Decisões do Project Lead antes do dev (2026-11-30): o −1 à escolha do Humano/Elfo **pode** cair num atributo com +; aparência com 4 presets provisórios; raças e classes como conteúdo em `data/`.
- T1: `RaceData` (fixos, escolhas, `total_plus`/`total_minus`), `StudentClassData` (skill inicial com nome, tipo, efeito e custo), `StudentData` (`Ambition` com valor novo no fim, `set_student_class` só uma vez, `known_skills`, `level`), `PlayerData.student`.
- T2: `RaceBonus` (`validate`, `deltas`, `apply` com os limites do `CombatAttributes`) e `StudentFactory.create` (nome sem espaços nas pontas; raça/classe pelo `ContentDB`; null com `Log.error` se inválido).
- T3: 8 raças em `data/races/` e 4 classes em `data/classes/` com os valores do GDD; `ContentDB` generalizado por pasta+tipo (`race`, `race_ids`, `student_class`, `student_class_ids`, `validate_kind`, `load_all`), validando +3/−1 das raças e a skill inicial das classes; `validate()` sem pasta cobre os três tipos; `tools/validate_content.gd` usa `load_all`. 54 chaves novas em `ui.csv` (as de atributo `ATTR.*` já existiam).
- T4: `scenes/character_creation/` (UI por código, 5 passos, estado que sobrevive ao voltar, Avançar desabilitado com o motivo, `ui_cancel` volta, foco inicial em cada passo); "Novo Jogo" abre a criação; `player.gd` põe o aluno pendente no `PlayerData` e usa o nome dele como `player_name`.
- T5: `test_race_bonus.gd` (5), `test_student_factory.gd` (6, inclui a classe fixa e a cópia do `PlayerData` como no save — no lugar do `tests/resources/test_student_data.gd` previsto), `test_character_creation.gd` (7), `test_content_db.gd` (+2) e fixtures em `tests/fixtures/content/{races,classes}/`. 299 testes passam.
- T6: `tools/smoke/run_smokes.ps1` passa (hash `6dbc93124bba5bb80fe9ffd2192308f3`). Fumaça extra (fora do repositório) do fluxo completo: aluno "Lia", fada, defensor, Magia +2, skill `defesa_rapida`, chega ao overworld. Teste manual pedido ao usuário.

### File List

- resources/student/race_data.gd, resources/student/student_class_data.gd, resources/student/student_data.gd (NEW, + .uid)
- systems/progression/race_bonus.gd, systems/progression/student_factory.gd (NEW, + .uid)
- data/races/{humano,elfo,anao,orc,goblinoide,semi_criatura,fada,amaldicoado}.tres (NEW)
- data/classes/{mago,espadachim,curandeiro,defensor}.tres (NEW)
- scenes/character_creation/character_creation.gd, character_creation.tscn (NEW, + .uid)
- tests/systems/progression/test_race_bonus.gd, tests/systems/progression/test_student_factory.gd, tests/scenes/test_character_creation.gd (NEW, + .uid)
- tests/fixtures/content/races/desbalanceada.tres, tests/fixtures/content/classes/sem_skill.tres (NEW)
- tools/smoke/*.gd.uid (NEW, gerados pelo editor para as fumaças versionadas)
- common/content_db.gd, common/game_state.gd, resources/player/player.gd, scenes/main_menu/main_menu.gd, scenes/player/player.gd, tools/validate_content.gd, tests/common/test_content_db.gd (UPDATE)
- data/localization/ui.csv, data/localization/ui.pt_BR.translation (UPDATE)
- _bmad-output/implementation-artifacts/sprint-status.yaml, _bmad-output/implementation-artifacts/2-1-criar-o-aluno.md (UPDATE)

## Change Log

- 2026-11-30: Implementação da Story 2.1. Criação do aluno (5 passos com voltar), `StudentData` no `PlayerData`, raças e classes como conteúdo no `ContentDB`, `RaceBonus` e `StudentFactory`. 20 testes novos; 299 passam; fumaças OK.
- 2026-11-30: Ajustes da revisão de código. Seletor de atributo corrigido (o "—" usava id −1, que virava o id de Combate); foco volta ao controle usado e a rolagem fica no lugar; cor de foco `star-gold` (#f2c14e) e mouse sobre item = foco; custo da skill e "—" por `tr()` (`skill_cost_amount` + `RESOURCE.*`); confirmar uma vez só e com aviso se falhar; fábrica recusa ambição/aparência inválidas; validador confere chaves e valores das raças, id = nome do arquivo e tipo errado (fixtures novas); `pending_student` limpo no Continuar/Multiplayer; project-context atualizado. 14 testes novos (widgets, foco, save `.tres` real, todas as raças, Elfo inválido, `StudentData`). 313 testes passam; fumaças OK. 2 itens adiados.
- 2026-11-30: Correção depois do teste manual do Project Lead: a tela de criação não ocupava a janela (`set_anchors_preset` sem os offsets deixava o tamanho em 0), a área do meio ficava com altura 0 e o campo do nome não aparecia. Agora usa `set_anchors_and_offsets_preset`; teste novo confere o tamanho da tela e que o campo do nome está visível. 314 testes passam.
