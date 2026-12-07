---
baseline_commit: 55f98fbffa76b34dc484d4758b8cab670b6d58b1
---

# Story 4.1: Save em JSON versionado

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want um save que nunca corrompa,
so that eu não perca o meu mês.

## Acceptance Criteria

1. **Arquivo JSON por slot (D5, NFR9).**
   - O jogo grava `user://saves/slot_N.json` (N = 1, 2, 3) com `{save_version, saved_at, player, overworld_position}`.
     - `saved_at` é o unix time.
     - `player` vem de `to_dict` do `PlayerData`.
   - São 3 slots locais, sem proteção contra trapaça (NFR9).
   - Só `systems/save/` lê ou escreve em `user://saves` (regra 6 da arquitetura).
   - O autoload `SaveManager` continua com o mesmo nome e a mesma API pública (`has_save`, `save_game`, `load_slot`, `slot_summary`, `pending_load_data`), para a bolsa, o menu e o `player.gd` não mudarem de chamada. A lógica passa para `systems/save/`.
2. **Conteúdo só por id.**
   - O JSON nunca contém `res://`, scripts ou recursos embutidos. Só tem ids estáveis (`species_id`, `race_id`, `student_class_id`, ids de skill, adorno e item) e os números de estado da instância.
   - Uma criatura salva guarda só o que muda na instância:
     - `species_id`, `creature_name`, `level`, `current_xp`, `pending_attribute_points`;
     - os 8 atributos;
     - atual e máximo de Vida, Vigor e das 6 energias;
     - `birth_adornment_id` (novo; ver AC 5).
   - Tipos, ataques, defesas, passiva e linha de evolução vêm da espécie: `CreatureFactory.from_species(species_id, level)` e depois os valores salvos por cima.
   - Os itens da bolsa vão por id, com quantidade (decisão 2).
3. **Ida e volta sem perda.**
   - `from_dict(to_dict(x))` devolve um estado igual para cada parte do `PlayerData`: aluno, time, estábulo e a ordem dos dois, bolsa (3 listas), calendário e chocadeira (ovos com adorno, incubadoras alugadas), e também a posição no mapa.
   - O resultado tem os mesmos números de combate: atributos, Vida, Vigor, energias, ataques da espécie no nível e evolução no estágio certo.
   - Ids desconhecidos no load (espécie, skill, adorno, item, raça ou classe que saiu do `ContentDB`) são ignorados com `Log.warn("save", ...)`, sem quebrar o load.
     - A criatura de espécie desconhecida é descartada.
     - A skill desconhecida sai do repertório.
     - O item desconhecido sai da bolsa.
4. **Gravação que não corrompe e o `.bak`.**
   - Ao salvar num slot que já tem save, o arquivo atual vira `slot_N.json.bak` antes de gravar o novo.
   - O novo é gravado num `.tmp` e só então renomeado para `slot_N.json`. Uma falha no meio deixa o save anterior intacto.
   - `save_game` devolve false (e loga) se a gravação falhar.
5. **Regras de save antigo entram no `from_dict` (lista do `deferred-work.md`).**
   - Chave ausente ou nula no dicionário cai no padrão de hoje:
     - aluno nulo segue nulo;
     - `StudentProgression.ensure_resources`;
     - `active_skills` vazio cai nas 4 primeiras conhecidas;
     - `Hatchery.ensure_state`;
     - estábulo vazio;
     - adorno do ovo vazio;
     - `XpCurve.settle` nas criaturas.
   - `birth_adornment_id` é novo:
     - a `Hatchery` grava o id do adorno na criatura ao chocar;
     - no load, um adorno de skill reaplica a `special_ability` dele;
     - os adornos de atributo já estão nos atributos salvos, então não são reaplicados.
   - A tabela de save antigo do `deferred-work.md` é marcada "migrada na 4.1", com o lugar novo de cada regra.
6. **Versão e migrações em ordem.**
   - `SaveMigrator.CURRENT_VERSION = 1`. `SaveMigrator.migrate(dict)` roda `migrate_vN_to_vN+1` em ordem, de `save_version` até a atual, e devolve o dicionário na versão atual.
   - Um save sem `save_version` é tratado como v0 e passa por todas.
   - Um save de versão **maior** que a atual não carrega: o slot aparece como "Página rasgada" (AC 7) com aviso no log, sem tentar ler.
   - Os testes de migração usam uma cadeia de mentira (v0 → v1 → v2) para provar a ordem, além da migração real.
7. **"Página rasgada" e o backup (UX-DR21).**
   - JSON inválido, raiz que não é dicionário, versão do futuro ou `player` ausente fazem o slot aparecer como "Página rasgada" na tela de slots. O slot não carrega.
   - Se o `.bak` do slot for válido, a tela oferece "Usar o backup":
     - o `.bak` passa a ser o `slot_N.json`;
     - o arquivo rasgado é guardado como `slot_N.json.torn`, para ninguém perder nada;
     - o slot carrega normalmente.
   - Sem `.bak` válido, a página rasgada só informa.
   - Os textos da tela de slots passam pelo `tr()`, com chaves no `ui.csv` (`SAVE.*`); hoje são literais.
8. **Saves `.tres` do protótipo (decisão 1).**
   - Na primeira listagem de slots, um `slot_N.tres` sem `slot_N.json` é importado uma vez:
     - lido pelo caminho de hoje (`ResourceLoader`, `CACHE_MODE_IGNORE`), com os remendos de hoje (`backfill_species_id`, `ensure_resources`, `ensure_state`, `XpCurve.settle`);
     - convertido pelo `to_dict` e gravado como `slot_N.json`;
     - o `.tres` é renomeado para `slot_N.tres.old`.
   - Um `.tres` que não carrega vira "Página rasgada" sem backup.
   - O slot do protótipo era `slot_0..2`; o JSON é `slot_1..3` (o `slot_0.tres` vira o `slot_1.json`).
9. **Testes (AC do epics).**
   - Ida e volta de cada parte (AC 3), "sem `res://` no JSON", ids desconhecidos, `.bak` e `.tmp`, migração em ordem com a cadeia de mentira, versão do futuro, página rasgada com e sem backup, importação do `.tres` (fixture), `birth_adornment_id`.
   - Os testes usam uma pasta de teste (`user://test_saves/`), nunca a pasta real.
   - Fumaças com o mesmo hash.
   - Os testes que hoje fazem ida e volta pelo `ResourceSaver` continuam valendo para o caminho de importação. Os que fingem ser o `SaveManager` passam a usar o JSON.

## Tasks / Subtasks

- [x] **T1. Ids de item** (AC 2; decisão 2)
  - [x] Testes primeiro: todo item da bolsa tem id; o `ContentDB` acha o item pelo id; o validador recusa id repetido ou fora do padrão.
  - [x] `ItemData.id`; registro dos itens no `ContentDB` (pasta `data/items/`, mais os adornos que já têm id); poção, item genérico, chave antiga e tocha com id; o `player.gd` pega os itens iniciais pelo `ContentDB`.
- [x] **T2. Serializador** (AC 2, 3, 5)
  - [x] Testes primeiro: ida e volta de `CreatureData`, `StudentData`, `InventoryData`, `CalendarState`, `HatcheryState` e `PlayerData`; JSON sem `res://`; ids desconhecidos com aviso; chave ausente com o padrão; `birth_adornment_id` reaplica a skill.
  - [x] `systems/save/save_serializer.gd` (`class_name SaveSerializer`, static): `player_to_dict`/`player_from_dict` e as partes. A Hatchery passa a gravar `birth_adornment_id`.
- [x] **T3. Migrador** (AC 6)
  - [x] Testes primeiro: cadeia de mentira em ordem; sem `save_version` = v0; versão do futuro recusada.
  - [x] `systems/save/save_migrator.gd` com `CURRENT_VERSION = 1` e a cadeia real (v0 → v1: só põe a versão; a importação do `.tres` gera a v1 direto).
- [x] **T4. Arquivo, `.bak`, `.tmp` e página rasgada** (AC 1, 4, 6, 7)
  - [x] Testes primeiro, numa pasta de teste: gravar e ler; o `.bak` aparece no segundo save; o `.tmp` não sobra; JSON inválido e raiz errada dão "rasgada"; o backup restaura e guarda o `.torn`.
  - [x] `systems/save/save_service.gd` (pasta configurável para os testes); o `SaveManager` vira repasse com a mesma API.
- [x] **T5. Importação do `.tres` e tela de slots** (AC 7, 8)
  - [x] Testes primeiro: fixture `.tres` importada vira JSON e `.old`; `.tres` quebrado vira rasgada; os textos da tela por literal pt-BR; o botão "Usar o backup" só com `.bak` válido.
  - [x] Importação no `SaveService`; tela de slots com "Página rasgada" e "Usar o backup", com textos pelo `tr()` e as chaves `SAVE.*` no `ui.csv` (reimportar). Seguir a regra de tela sobreposta do `project-context.md`.
- [x] **T6. Ligação e validação final** (AC 5, 9)
  - [x] `player.gd` com o `SaveGameData` em memória vindo do JSON (os remendos de load saem dali e ficam no `from_dict`); tabela do `deferred-work.md` marcada como migrada.
  - [x] Suíte inteira, fumaças (hash), Debug Log com os vermelhos e com o que passou de primeira.

### Review Findings

- [x] [Review][Patch] Importação do `.tres` do protótipo falha: a tocha, a chave e o item genérico mudaram de pasta sem `uid`, e o save antigo aponta para o caminho velho. Remapear os caminhos antes do load e testar com uma fixture no formato do protótipo [systems/save/save_service.gd:_import_legacy_if_needed]
- [x] [Review][Patch] Gravação ou restauração interrompida deixa o slot "Vazio" e o `.bak` inalcançável. Sem `.json` e com `.bak` válido, o slot deve aparecer rasgado com "Usar o backup" [systems/save/save_service.gd:read/slot_info]
- [x] [Review][Patch] Valor de tipo errado no JSON (`null`, objeto) quebra o load no `int()`/`float()` e o `str(null)` vira "<null>". Converter com guarda e cair no padrão [systems/save/save_serializer.gd]
- [x] [Review][Patch] Criatura chocada com adorno de skill antes da 4.1 perde a habilidade na importação: inferir o `birth_adornment_id` pela `special_ability` salva [systems/save/save_service.gd:_import_legacy_if_needed]
- [x] [Review][Patch] Sem aviso no load para classe desconhecida do aluno e para espécie/adorno desconhecido do ovo (AC 3) [systems/save/save_serializer.gd:student_from_dict/hatchery_from_dict]
- [x] [Review][Patch] Um `.torn` novo apaga o anterior sem log (AC 7 "ninguém perder nada"): numerar os `.torn` [systems/save/save_service.gd:write/restore_backup]
- [x] [Review][Patch] Listar os slots loga "Slot N carregado" três vezes: o marco INFO de load só no load de verdade [systems/save/save_service.gd:read]
- [x] [Review][Patch] Quebra de linha literal dentro da string do botão do slot (risco de CRLF): usar `
` [scenes/save_slots/save_slots.gd:111]
- [x] [Review][Patch] A mensagem "Jogo salvo!" não some ao reabrir em outro modo [scenes/save_slots/save_slots.gd:_refresh]
- [x] [Review][Patch] Tela de slots sem foco nem `ui_cancel`: dar foco ao primeiro slot habilitado e fechar com Esc no `_input`, testes pelo `push_input` (regra de tela sobreposta) [scenes/save_slots/save_slots.gd]
- [x] [Review][Patch] `test_day_clock` e `test_stable` ainda dizem imitar o SaveManager com o `ResourceSaver` (AC 9): rotular como caminho da importação [tests/systems/calendar/test_day_clock.gd:71, tests/systems/eggs/test_stable.gd:136]
- [x] [Review][Patch] Docs e o comentário do `SaveGameData` ainda descrevem o save `.tres` pelo ResourceSaver [docs/*.md, resources/save/save_game_data.gd:8]
- [x] [Review][Patch] O load não confere as regras da bolsa e da chocadeira: quantidade ≤ 0, item na aba errada, time com mais de 3, nível fora de 1..30, dias negativos, incubadora inválida, mais de 10 skills, pontos negativos [systems/save/save_serializer.gd]
- [x] [Review][Patch] O validador não acusa o mesmo id em `data/items` e `data/adornments` (o adorno ganharia no `item()`) [common/content_db.gd:validate]
- [x] [Review][Patch] Jogo novo sem poção ou tocha no `ContentDB` segue calado: logar erro [scenes/player/player.gd]
- [x] [Review][Defer] Ataques e habilidade especial não vão para o save (voltam da espécie). Quando a 7.4 (Pergaminho) ensinar ataque, o save precisa guardar os aprendidos [systems/save/save_serializer.gd:creature_to_dict] — deferred, nada muda ataques hoje
- [x] [Review][Defer] Se o nível do modelo de uma espécie subir no conteúdo, as criaturas salvas abaixo dele sobem no load com Vida/Vigor do nível velho [common/creature_factory.gd:18] — deferred, pre-existing
- [x] [Review][Defer] A importação carrega `.tres` de `user://`, que pode trazer script embutido [systems/save/save_service.gd:_import_legacy_if_needed] — deferred, roda uma vez e o arquivo é do próprio jogador; o caminho antigo já fazia isso

## Dev Notes

### Decisões do Project Lead (confirmadas em 2026-12-06)

1. **Saves `.tres` do protótipo:** importar uma vez para JSON (AC 8), em vez de descartar como diz a arquitetura ("os `.tres` atuais não serão migrados"). Motivo: os remendos já existem e você já tem saves de teste.
2. **Ids de item:** `ItemData.id` com registro no `ContentDB` (`data/items/`), como as espécies e os adornos, em vez de usar o caminho do `.tres` como id. O caminho muda se o arquivo for movido, e o PvP e a loja (4.9) vão precisar do id.

### Estado atual do código (ler antes de mexer)

- **`common/save_manager.gd` (autoload `SaveManager`):**
  - grava `SaveGameData` (`player_data` duplicado, `overworld_position`, `saved_at_unix`) com o `ResourceSaver` em `user://saves/slot_%d.tres`, slots 0..2;
  - `load_slot` usa `CACHE_MODE_IGNORE`;
  - `slot_summary` tem textos literais ("Vazio", "sem criaturas");
  - não há `.bak`, versão nem migração.
- **`resources/save/save_game_data.gd`:** passa a ser só o "pacote" em memória entre a tela de slots e o `player.gd`. Não vai mais para o disco, exceto na importação.
- **`scenes/save_slots/save_slots.gd`:** a tela de 3 slots (LOAD do menu principal, SAVE da bolsa) com fundo STOP e textos literais. O carregar troca para `main.tscn` com `SaveManager.pending_load_data`.
- **`scenes/player/player.gd` (l. 59–71):** o load faz `ensure_resources`, `backfill_species_id` + `XpCurve.settle` (time + estábulo) e `Hatchery.ensure_state`. O jogo novo (l. 72+) põe o ovo, a poção ×3 e a tocha (pelo `resource_path` da tocha, l. 97).
- **Árvore salva hoje:**
  - `PlayerData`: `player_name`, `inventory`, `student`, `calendar`, `hatchery`;
  - `InventoryData`: `tamed_creatures`, `stable_creatures`, `healing_items`, `general_items`, `key_items`, com `ItemStackData` = `item` + `quantity`;
  - `StudentData`: nome, aparência, `race_id`, `student_class_id`, `ambition`, atributos, `known_skills`, `active_skills`, `level`, `vida`/`vigor`/`energia` (`Stat`), `energy_resource_key`, `pending_attribute_points`;
  - `CalendarState.day`; `HatcheryState`: `eggs` (`EggState` com `species_id`, `days_left`, `incubator_type`, `adornment_id`) e `rented_incubators`.
- **`CreatureData`:**
  - campos da espécie (tipos, ataques, defesas, passiva, linha, movimento, esquiva, retrato, `hatch_*`), que **não** vão para o save;
  - campos da instância (AC 2);
  - `special_ability` pode ter sido trocada pelo adorno de skill (`Hatchery._apply_birth_effect`, `systems/eggs/hatchery.gd:216`);
  - o adorno de atributo soma nos atributos;
  - `apply_attribute_point` soma nos atributos;
  - ninguém chama `add_attack` fora da criação.
- **Itens:** `ItemData` (`item_name`, `description`, `icon`, `max_stack`), `HealingItemData` (+ `effect`), `KeyItemData` (+ `story_flag`), `AdornmentData` (já tem `id`, no `ContentDB`). Os outros não têm id: `resources/healing_item/exemplo_pocao_pequena.tres`, `resources/item/exemplo_item_generico.tres`, `resources/key_item/exemplo_chave_antiga.tres`, `resources/key_item/tocha.tres`.
- **`ContentDB` (`common/content_db.gd`):** registros por pasta (espécies, raças, classes, skills, adornos), `ID_PATTERN`, `validate_*`, `_load_kind`. Os itens entram no mesmo molde.
- **Testes de save de hoje:** `test_creature_factory` (`OLD_SAVE_PATH`), `test_student_data`, `test_day_clock`, `test_stable`, `test_student_factory` fazem ida e volta pelo `ResourceSaver` imitando o `SaveManager`.
- **Tabela de save antigo:** `deferred-work.md` (seção "Regras de save antigo — entrada da Story 4.1"), 11 linhas.

### Arquitetura e padrões

- D5 / Data Persistence: `{save_version, saved_at, player}`, `migrate_vN_to_vN+1`, só ids; ADR-02.
- `systems/save/` com `SaveService`, `SaveMigrator` e `Serializer` (estrutura da arquitetura). Desvio: o autoload continua `SaveManager`, como repasse, para não mexer nos chamadores.
- Exemplo `load_slot` da arquitetura: `{ok, error = "save.not_found" | "save.corrupted", value}`. O `SaveService` usa esse formato de resultado.
- Erros críticos: save corrompido → slot "corrompido" e o `.bak` oferecido; id inválido → ignorado com aviso.
- Logs na categoria `save` (já existe). Marco INFO a cada save e load.
- `JSON.stringify` com indentação (`"\t"`), para dar para ler o save; números inteiros voltam como `float` no `JSON.parse_string`, então converter com `int()` no `from_dict`.
- StringName vai como String no JSON e volta com `StringName(...)`.

### Desvios previstos

- O save só na escola (FR39) é da 4.3; esta story mantém o "Salvar" da bolsa.
- Steam Cloud fica fora da v1.0.
- `fired_beats` (4.4), moedas (4.9) e advertências (4.6) entram no dicionário nas stories delas, cada uma com a sua migração se mudar o formato.

### Teste manual (lista do fim do Epic 4)

1. Salvar num slot, sair e carregar: aluno, time, estábulo, bolsa, dia, ovos e posição iguais.
2. Salvar de novo no mesmo slot: aparece o `slot_N.json.bak` em `%APPDATA%/Godot/app_userdata/<projeto>/saves`.
3. Estragar o `slot_N.json` num editor de texto: o slot vira "Página rasgada" e o "Usar o backup" carrega o anterior.
4. Um save `.tres` antigo é importado na primeira abertura da tela de slots.

### Project Context Rules

- GDScript tipado, comentários `##` em pt-BR com o porquê, testes gdUnit4 com literais pt-BR.
- Só `systems/save/` toca em `user://saves`; os testes usam outra pasta.
- Textos pelo `tr()` com chaves no `ui.csv` (LF; reimportar).
- Tela de slots segue o guia de foco e a regra de tela sobreposta (retro do Epic 3).
- Teste vermelho antes do código, com a falha no Debug Log. Vale também para as correções da revisão (retro do Epic 3, item 3).
- Sem commit sem pedido; um PR novo por story (branch `feat/4-1-save-json`).
- Ao entregar sem testar em execução, dizer isso.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 4.1] (AC), FR39, NFR4, NFR9, UX-DR21
- [Source: game-architecture.md#Data Persistence (D5)], ADR-02, regra 6, exemplo `load_slot`, `systems/save/`
- [Source: implementation-artifacts/deferred-work.md#Regras de save antigo — entrada da Story 4.1]
- [Source: implementation-artifacts/epic-3-retro-2026-12-06.md] (itens 1–4)
- [Source: _bmad-output/project-context.md] (foco, tela sobreposta, testes)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- T1 vermelho: `test_items_are_registered_by_id`, `test_adornments_are_items_by_id_too` e `test_validator_checks_items` falharam (sem `ContentDB.item`/`has_item`, sem `ItemData.id`) e passaram depois de registrar `data/items/`. Suíte: 791 verdes.
- T2 vermelho: `test_save_serializer.gd` não compilou (`SaveSerializer` não declarado). Depois do serializador, do `CreatureData.birth_adornment_id` e do reimport: 10/10 verdes de primeira.
- T3 vermelho: `test_save_migrator.gd` não compilou (`SaveMigrator` não declarado). Depois: 7/7 verdes de primeira.
- T4 vermelho: `test_save_service.gd` não compilou (`SaveService` não declarado). Depois: 17/17 verdes de primeira. O `ERROR: ... slot_2.tres:1 - Parse Error` no log é do teste do `.tres` quebrado (esperado).
- T5 vermelho: `test_save_slots.gd` com 4 falhas (sem os acessores e com textos literais). Depois da tela nova e das chaves `SAVE.*`: 7/7 verdes.
- T6: suíte inteira com 833 verdes, 0 falhas e 0 órfãos. Fumaças OK, hash `6dbc93124bba5bb80fe9ffd2192308f3` nas duas rodadas.
- Revisão (2026-12-07), vermelhos antes das correções (retro do Epic 3, item 3):
  - `test_save_service`: 4 falhas. Na importação da fixture `slot_0_prototipo.tres`, o log mostrou `[ext_resource] referenced non-existent resource at: res://resources/healing_item/exemplo_pocao_pequena.tres`, o que confirma o achado. Também falharam o `.bak` sem JSON, os `.torn` numerados e o marco "carregado" na listagem.
  - `test_save_serializer`: 3 falhas (tipos errados, regras da bolsa e da chocadeira, avisos de classe e ovo).
  - `test_save_slots`: 5 falhas (`
`, status, foco nos dois casos, Esc).
  - `test_content_db`: não compilou (sem `validate_shared_ids`).
- Revisão, verde: 42/42 em `tests/systems/save` de primeira. O teste do Esc precisou de um ajuste: o `assert_signal` rodava depois que a tela já tinha sido liberada, então ele passou a checar uma flag do `closed` e se a tela saiu da árvore. Suíte inteira com 846 verdes, 0 órfãos. Fumaças com o mesmo hash.

### Completion Notes List

- **Formato:** `user://saves/slot_N.json` (N = 1..3) = `{save_version: 1, saved_at, player, overworld_position: {x, y}}`, com JSON indentado por tab. O `player` só tem ids e números da instância.
- **`SaveSerializer`** (`systems/save/save_serializer.gd`):
  - A criatura volta por `CreatureFactory.from_species(species_id, level)` (crescimento, ataques e evolução da espécie) e depois recebe os valores salvos (nome, XP, pontos, 8 atributos, Vida, Vigor, 6 energias), seguidos do `XpCurve.settle`.
  - O `birth_adornment_id` reaplica só o adorno de skill. O de atributo já está nos atributos salvos.
- **Ids desconhecidos:**
  - Espécie, item ou skill desconhecidos saem com `Log.warn("save")`.
  - Desvios: raça ou classe desconhecida fica no aluno, com aviso (o aluno não some; a classe já cai no aviso do `ensure_resources`). O ovo de espécie desconhecida fica na chocadeira (o `Hatchery` já recusa chocar com `ERR_NO_SPECIES`, e o jogador vê o ovo).
- **`SaveMigrator`:** `CURRENT_VERSION = 1`, cadeia `[migrate_v0_to_v1]`. A versão do futuro ou inválida é recusada (`save.future_version`, `save.bad_version`). A cadeia de mentira entra por parâmetro, para os testes.
- **`SaveService`** (pasta configurável):
  - Grava primeiro no `.tmp`. O arquivo atual, se legível, vira `.bak`; se estiver rasgado, vai para `.torn` e não apaga um `.bak` bom. Depois o `.tmp` é renomeado (com o destino removido antes, porque o rename do Windows não sobrescreve).
  - `read` devolve `{ok, error, value}`. `slot_info` dá o que a tela mostra, e `restore_backup` faz o "Usar o backup".
  - A importação do `slot_{N-1}.tres` roda no primeiro `read`/`slot_info` do slot, com os remendos de antes, e o `.tres` vira `.tres.old`. Um `.tres` quebrado deixa o slot rasgado, sem backup.
- **`SaveManager`:** virou um repasse com a mesma API (`has_save`, `save_game`, `load_slot`, `slot_summary`, `pending_load_data`), mais `slot_info`, `restore_backup`, `summary_text` e `service` (que os testes trocam pela pasta de teste).
  - **Mudança de numeração:** os slots agora são 1..3 também na API. Só a tela de slots chamava com número.
- **Tela de slots:**
  - Textos pelo `tr()`, com 15 chaves `SAVE.*` no `ui.csv` (reimportado). O "Lv" virou "Nv".
  - O slot rasgado mostra "Página rasgada", e o "Usar o backup" aparece ao lado só quando há um `.bak` legível.
  - No modo salvar, o slot rasgado pode ser sobrescrito (o rasgado vai para `.torn`).
  - `gui_release_focus()` ao abrir, pela regra de tela sobreposta. Cada atualização lê cada slot uma vez só.
- **`player.gd`:** os remendos do load saíram. Agora rodam no `player_from_dict` e na importação.
- **Outros:** a tabela do `deferred-work.md` ganhou a coluna "Onde (4.1)". O teste de ida e volta do `test_student_data` pelo `ResourceSaver` ficou documentado como caminho da importação, e o equivalente em JSON foi para o `test_save_serializer`.
- **Correções da revisão (15):**
  - A importação troca os caminhos velhos dos itens (`LEGACY_ITEM_PATHS`) numa cópia antes do `ResourceLoader`, e infere o `birth_adornment_id` pela `special_ability`. Testada com a fixture real em `tests/fixtures/saves/`.
  - Um slot sem JSON e com `.bak` bom aparece rasgado, com o backup oferecido.
  - Os `.torn` são numerados.
  - O marco "carregado" foi para o `SaveManager.load_slot`.
  - O serializador converte com `_int`/`_str`/`_id` e reaplica as regras da bolsa: `add_item` por tipo, pilhas < 1 saem e o time de sobra vai para o estábulo. Também reaplica as da chocadeira (dias ≥ 0, tipo de incubadora válido, aluguel sem repetir) e as do aluno (até 10 skills, até 4 ativas, pontos ≥ 0, aparência no intervalo).
  - Avisos para classe, espécie do ovo e adorno do ovo desconhecidos.
  - Tela de slots: `
`, o status limpa ao reabrir, foco no primeiro slot usável (ou no "Voltar"), Esc fecha pelo `_input`.
  - `ContentDB.validate_shared_ids` acusa um id usado ao mesmo tempo em item e em adorno.
  - O `player.gd` loga erro quando falta um item inicial.
  - Comentários de `test_day_clock`/`test_stable`/`SaveGameData` e os docs (`architecture`, `development-guide`, `project-overview`, `index`) foram atualizados.
- **Teste em execução:** não fiz. A tela de slots com mouse real, um save real e um `.tres` real do protótipo ficam para o teste manual do fim do Epic 4 (lista nas Dev Notes).

### File List

- `common/content_db.gd` (M)
- `common/save_manager.gd` (M)
- `data/items/chave_antiga.tres` (movido de `resources/key_item/exemplo_chave_antiga.tres`)
- `data/items/item_generico.tres` (movido de `resources/item/exemplo_item_generico.tres`)
- `data/items/pocao_pequena.tres` (movido de `resources/healing_item/exemplo_pocao_pequena.tres`)
- `data/items/tocha.tres` (movido de `resources/key_item/tocha.tres`)
- `data/localization/ui.csv` (M)
- `data/localization/ui.pt_BR.translation` (M, reimport)
- `resources/creature/creature.gd` (M)
- `resources/egg/adornment_data.gd` (M)
- `resources/inventory/exemplo_bolsa.tres` (M)
- `resources/item/item.gd` (M)
- `scenes/player/player.gd` (M)
- `scenes/save_slots/save_slots.gd` (M)
- `systems/combat/combat_unit.gd` (M)
- `systems/eggs/hatchery.gd` (M)
- `systems/save/save_serializer.gd` (A)
- `systems/save/save_migrator.gd` (A)
- `systems/save/save_service.gd` (A)
- `tests/common/test_content_db.gd` (M)
- `tests/fixtures/content/items_bad/id_trocado.tres` (A)
- `tests/fixtures/content/items_bad/Item_Ruim.tres` (A)
- `tests/resources/test_student_data.gd` (M)
- `tests/scenes/test_save_slots.gd` (A)
- `tests/systems/save/test_save_serializer.gd` (A)
- `tests/systems/save/test_save_migrator.gd` (A)
- `tests/systems/save/test_save_service.gd` (A)
- `tests/fixtures/saves/slot_0_prototipo.tres` (A, revisão)
- `tests/fixtures/content/items_clash/entalhe_de_bestas.tres` (A, revisão)
- `tests/systems/calendar/test_day_clock.gd` (M, revisão)
- `tests/systems/eggs/test_stable.gd` (M, revisão)
- `resources/save/save_game_data.gd` (M, revisão)
- `docs/architecture.md`, `docs/development-guide.md`, `docs/project-overview.md`, `docs/index.md` (M, revisão)
- `_bmad-output/implementation-artifacts/deferred-work.md` (M)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (M)

### Change Log

- 2026-12-07: Story 4.1 implementada: save em JSON versionado com `.bak`, `.tmp`, página rasgada, importação do `.tres` e ids de item. Status → review.
- 2026-12-07: Code review: 15 patches aplicados (importação real do protótipo, backup sem JSON, tipos do JSON, regras da bolsa/chocadeira, foco e Esc da tela, validador, docs), 3 adiados, 8 descartados. Status → done.
