---
baseline_commit: b4043c387967340dc96dfffa07d8acee13d607b7
---

# Story 1.1: Projeto na 4.7.2 com testes e ferramentas base

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a desenvolvedor,
I want o projeto na Godot 4.7.2 com gdUnit4, `Log` e `BalanceConfig`,
so that as próximas histórias tenham testes e números centralizados.

## Acceptance Criteria

1. **Godot 4.7.2.** Dado o projeto atual na 4.7, quando ele é aberto na **4.7.2**, então reimporta sem erros novos no Output, o combate de debug (tecla **C** no overworld) roda como antes, e `config/features` continua indicando `"4.7"`.
2. **gdUnit4.** Dado o gdUnit4 6.x instalado em `addons/gdUnit4/`, quando a CLI de testes roda (`addons/gdUnit4/runtest.cmd -a res://tests`, com `GODOT_BIN` apontando para o executável 4.7.2), então os testes em `tests/` passam e o processo sai com código 0.
3. **gdUnit4 fora do build.** O plano de exclusão do addon e de `tests/` no export fica registrado (ver Dev Notes → "Export"), já que ainda não existe `export_presets.cfg` (o preset é criado na Story 10.10).
4. **Log.** Dado o autoload `Log`, quando um sistema chama `Log.info("combat", "msg")`, então a linha sai no console **e** em `user://logs/latest.log` no formato `[HH:MM:SS.mmm][INFO][combat] msg`; ao iniciar o jogo, os logs anteriores giram e ficam no máximo 5 arquivos.
5. **Níveis do Log.** `Log.error` e `Log.warn` sempre registram; `Log.debug` só registra em build de debug (`OS.is_debug_build()`); a categoria precisa ser uma das fixas (`combat`, `net`, `save`, `story`, `calendar`, `content`, `ui`, `audio`); categoria inválida gera `push_warning` e registra mesmo assim.
6. **BalanceConfig.** Dado `data/balance/balance.tres` (classe `BalanceConfig`), quando o jogo inicia, então os números de regra listados em Dev Notes → "Números que migram" passam a ser lidos dele, **com os mesmos valores de hoje**, sem mudar o comportamento.
7. **Testes desta história.** Existem testes gdUnit4 para: formatação de linha do `Log` (função pura) e valores padrão do `BalanceConfig` iguais às constantes antigas.

## Tasks / Subtasks

- [x] **T1. Atualizar para a 4.7.2** (AC: 1)
  - [x] Confirmar a versão do executável (`<godot> --version` deve começar com `4.7.2.stable`). Se a 4.7.2 não estiver instalada, **parar e avisar o usuário** (não baixar nada sem permissão).
  - [x] Abrir o projeto uma vez na 4.7.2 (pode ser `--headless --editor --quit` para reimportar) e conferir que não há erros novos no Output.
  - [x] Rodar o jogo, entrar no overworld, apertar **C** e jogar o combate de debug até o fim, como teste de fumaça.
- [x] **T2. Instalar o gdUnit4 6.x** (AC: 2, 3)
  - [x] Instalar a versão 6.x mais recente compatível em `addons/gdUnit4/` (AssetLib ou release do GitHub `godot-gdunit-labs/gdUnit4`). Se a instalação pedir download, pedir permissão ao usuário antes.
  - [x] Habilitar o plugin em `[editor_plugins]` do `project.godot` **mantendo** o `res://addons/lit/plugin.cfg` já listado.
  - [x] Criar a pasta `tests/` e rodar `addons/gdUnit4/runtest.cmd -help` para confirmar as opções da versão instalada.
  - [x] Se o gdUnit4 6.x não funcionar na 4.7.2, registrar o erro e avisar o usuário: é o critério de queda para reavaliar a decisão D8 (alternativa: GUT).
- [x] **T3. Autoload `Log`** (AC: 4, 5, 7)
  - [x] Criar `common/log.gd` (`extends Node`, **sem** `class_name Log`, porque o nome do autoload já é global) e registrar em `[autoload]` como `Log="*res://common/log.gd"`, depois de `GameState`/`SaveManager`/`NetworkManager` e antes ou depois do `LitManager` (a ordem não importa para ele).
  - [x] API: `error(cat, msg)`, `warn(cat, msg)`, `info(cat, msg)`, `debug(cat, msg)`.
  - [x] Separar a formatação numa função estática pura (ex.: `static func format_line(level: String, category: String, message: String, time_ms: int) -> String`) para ser testável.
  - [x] Arquivo: `user://logs/latest.log`, aberto em `_ready()`. Na inicialização, girar: `latest.log` → `log_1.log` → … até `log_4.log` (5 arquivos no total), apagando o mais antigo.
  - [x] `error` também chama `push_error`; `warn` também chama `push_warning`.
  - [x] Fazer `flush()` após cada linha de ERROR e WARN.
- [x] **T4. `BalanceConfig`** (AC: 6, 7)
  - [x] Criar a classe `resources/balance/balance_config.gd` (`class_name BalanceConfig`, `extends Resource`) com um `@export` por número da lista "Números que migram", com o valor atual como padrão.
  - [x] Criar a instância `data/balance/balance.tres` (pasta `data/` é nova; ver Project Structure Notes).
  - [x] Acesso: `static func current() -> BalanceConfig` com carregamento preguiçoso e cache em variável estática; nenhum autoload novo.
  - [x] Trocar cada constante da lista pelo valor lido de `BalanceConfig.current()` no ponto de uso, mantendo um comentário `##` explicando que o número vive no `BalanceConfig`.
- [x] **T5. Testes** (AC: 2, 7)
  - [x] `tests/common/test_log.gd`: formato de linha, nível e categoria; categoria inválida.
  - [x] `tests/resources/test_balance_config.gd`: cada valor padrão igual ao antigo.
  - [x] Rodar `runtest.cmd -a res://tests` e confirmar saída 0.
- [x] **T6. Regressão manual** (AC: 1, 6)
  - [x] Combate de debug (tecla C) e um encontro por esbarrão no overworld, no modo solo.
  - [x] Abrir o menu multiplayer e conferir que ainda abre (não testar partida: a rede não muda nesta história).
  - [x] Salvar e carregar um slot.

### Review Findings

Revisão de código (gds-code-review, 2026-11-29). Camadas: Blind Hunter e Acceptance Auditor; o Edge Case Hunter parou antes de terminar.

- [x] [Review][Decision] Regressão manual marcada [x] sem teste à mão — **decidido:** o usuário testa à mão (tecla C, combate de debug na 4.7.2); a história só vai para done depois do ok dele. Detalhe original: — T1.3 e T6.1 pedem jogar o combate com tecla C; foi substituído por teste de fumaça por script. Precisa da confirmação manual do usuário ou de marcar como parcial.
- [x] [Review][Decision] `user://logs` pode ter mais de 5 arquivos — **decidido:** subpasta própria `user://logs/game/`; vira o patch abaixo. Detalhe original: — o Godot grava os próprios `godot*.log` na mesma pasta. Ou o AC4 conta só os arquivos do `Log`, ou o `Log` passa para uma subpasta própria (mudança de caminho em relação à arquitetura).
- [x] [Review][Patch] Duas instâncias no mesmo PC disputam `latest.log`: rotação ignora o retorno de `rename_absolute`/`remove_absolute` e a segunda instância trunca o log da primeira [common/log.gd:_ready, rotate_files]
- [x] [Review][Patch] Linhas de log antes do `_ready` do `Log` não vão para o arquivo: o `Log` é o último autoload [project.godot:[autoload]]
- [x] [Review][Patch] INFO/DEBUG ficam em buffer e se perdem num crash [common/log.gd:_write]
- [x] [Review][Patch] Horário pode voltar até 1 s: segundos e milissegundos vêm de duas leituras de relógio diferentes [common/log.gd:_local_ms_since_midnight]
- [x] [Review][Patch] Teste não detecta `balance.tres` quebrado: `current()` cai no `BalanceConfig.new()` e o teste só checa não-nulo [tests/resources/test_balance_config.gd]
- [x] [Review][Patch] `balance.tres` sem `uid` e sem valores próprios: os números vêm dos padrões do script, então mudar um padrão muda o jogo sem tocar no `.tres` [data/balance/balance.tres]
- [x] [Review][Patch] Qualquer duração negativa vira a padrão em `_apply_effect` (antes passava direto); o sentinela deve ser só `-1` [scenes/combat/combat.gd:_apply_effect]
- [x] [Review][Patch] Teste de rotação depende de pasta limpa: limpar `user://test_logs` também antes do teste [tests/common/test_log.gd]
- [x] [Review][Patch] O comando que funciona para rodar os testes (`--godot_binary ... --headless --ignoreHeadlessMode -c -a res://tests`) não está documentado para quem vem depois [_bmad-output/project-context.md:Testing Rules]
- [x] [Review][Patch] O `Log` passa a gravar em `user://logs/game/` (latest + 4); atualizar arquitetura e project-context [common/log.gd:LOG_DIR]
- [x] [Review][Defer] Cache estático compartilhado do `BalanceConfig`: alterar um valor em teste ou ferramenta vaza para o resto do jogo e dos testes [resources/balance/balance_config.gd] — deferred: não há mutação hoje; tratar quando surgir o primeiro teste que ajusta balanceamento
- [x] [Review][Defer] Nenhuma validação dos valores do `BalanceConfig` (mín > máx, dado 0) [resources/balance/balance_config.gd] — deferred: o validador de conteúdo vem com o `ContentDB` (Story 1.11)
- [x] [Review][Defer] Host e cliente podem ter `balance.tres` diferentes no PvP [scenes/combat/combat.gd] — deferred: checagem de versão no lobby do PvP (Epic 8)
## Dev Notes

### O que esta história é (e o que não é)

- É a **base técnica** do Epic 1: versão da engine, framework de testes, log e números centralizados.
- **Não** refatora o `combat.gd`, não muda regras e não troca `randi()` (isso é da Story 1.2). Comportamento de jogo idêntico é requisito.
- O projeto já está em 4.7 (`config/features=PackedStringArray("4.7", "Forward Plus")`). A 4.7.2 é uma versão de manutenção só com correções, sem incompatibilidades conhecidas com a 4.7. [Source: game-architecture.md#Selected Engine]

### Números que migram para o `BalanceConfig`

Só números de **regra de jogo**. Ficam de fora: layout de UI, câmera, iso, rede, save, cores e limites estruturais de dados (`MAX_LEVEL`, `MAX_ATTACKS`, `MAX_TAMED_CREATURES` etc.).

| Constante atual | Arquivo | Valor | Campo sugerido no `BalanceConfig` |
|---|---|---|---|
| `EFFECT_DURATION_TURNS` | `scenes/combat/combat.gd:16` | 3 | `effect_duration_turns` |
| `ARENA_MIN_WIDTH` / `ARENA_MAX_WIDTH` | `combat.gd:35-36` | 7 / 20 | `arena_min_width` / `arena_max_width` |
| `ARENA_MIN_HEIGHT` / `ARENA_MAX_HEIGHT` | `combat.gd:37-38` | 5 / 20 | `arena_min_height` / `arena_max_height` |
| `ARENA_MAX_CORNER_CUT` | `combat.gd:42` | 4 | `arena_max_corner_cut` |
| `ARENA_HOLE_RATIO` | `combat.gd:48` | 0.14 | `arena_hole_ratio` |
| `ROCK_HEIGHT` | `combat.gd:135` | 1 | `rock_height` |
| `MIN_OBSTACLES` / `MAX_OBSTACLES` | `combat.gd:136-137` | 4 / 7 | `min_obstacles` / `max_obstacles` |
| `TREE_MIN_HP` / `TREE_MAX_HP` | `combat.gd:138-139` | 1 / 5 | `tree_min_hp` / `tree_max_hp` |
| `TREE_FALL_DAMAGE_DICE` | `combat.gd:140` | 6 | `tree_fall_damage_dice` |
| `MAX_PLAYER_BONUS_ACTIONS` | `combat.gd:199` | 3 | `bonus_actions_per_combat` |
| `XP_PERCENT_OF_ENEMY_LEVEL_REQUIREMENT` | `combat.gd:1444` | 0.1 | `xp_percent_of_enemy_level` |
| `VULNERABILITY_MULTIPLIER` | `combat.gd:2327` | 1.5 | `category_weakness_multiplier` |
| Limiar de fuga (`roll > 10`) | `combat.gd:3241` | 10 | `flee_threshold` |
| `LITTER_CHANCE` | `scenes/main/main.gd:54` | 0.3 | `litter_chance` |

- Ler os trechos ao redor de cada linha antes de trocar: algumas constantes são usadas em mais de um lugar (buscar pelo nome no projeto inteiro).
- **Armadilhas encontradas na leitura do código:**
  - `EFFECT_DURATION_TURNS` é **valor padrão de parâmetro** em `_apply_effect(..., duration_turns: int = EFFECT_DURATION_TURNS)` (`combat.gd:2673`). Em GDScript o padrão de parâmetro precisa ser constante: usar um sentinela (ex.: `-1`) e resolver para `BalanceConfig.current().effect_duration_turns` dentro da função. Também aparece nas linhas 2513 e 3217.
  - `MAX_PLAYER_BONUS_ACTIONS` inicializa a variável de membro `player_bonus_actions_remaining` (linha 200), é reatribuído em `start_combat` (linha 437) e aparece no texto do botão "Bolsa (%d/%d)" (linha 1763). Ler do `BalanceConfig` nos três lugares; o comentário da linha 1764-1765 que cita o nome antigo deve ser atualizado.
  - `VULNERABILITY_MULTIPLIER` é retornado por uma função na linha 2338.
- **Não** mudar nenhum valor. Mudanças de regra vêm nas histórias 1.2 e 1.3.
- O `VULNERABILITY_MULTIPLIER` (×1,5) é a "Fraqueza de categoria" do protótipo; ele continua existindo (FR6). Não confundir com a Fraqueza arcana ×2, que é da Story 1.3.

### Arquivos que esta história altera (UPDATE)

- **`project.godot`**: hoje tem os autoloads `GameState`, `SaveManager`, `NetworkManager`, `LitManager` (este por `uid://`), o plugin do Lit em `[editor_plugins]`, as ações `toggle_bag` e `debug_combat` e **28 blocos `lit_*` em `[shader_globals]`**. Muda: novo autoload `Log` e o plugin do gdUnit4 em `[editor_plugins]`. **Preservar**: todos os blocos `lit_*`, os autoloads e o plugin do Lit. Editar pelo editor do Godot quando possível; se editar o texto, não reordenar nem apagar seções.
- **`scenes/combat/combat.gd`** (~3.400 linhas): só trocar as constantes da tabela pelo `BalanceConfig`. Nenhuma outra mudança.
- **`scenes/main/main.gd`**: só trocar `LITTER_CHANCE`.

### Arquivos novos (NEW)

- `common/log.gd` (autoload `Log`)
- `resources/balance/balance_config.gd` (`class_name BalanceConfig`)
- `data/balance/balance.tres`
- `tests/common/test_log.gd`, `tests/resources/test_balance_config.gd`
- `addons/gdUnit4/` (terceiro)

### Formato do log (da arquitetura)

```
[HH:MM:SS.mmm][NÍVEL][categoria] mensagem
```

- ERROR/WARN sempre; INFO para marcos; DEBUG só em build de debug.
- Categorias fixas: `combat`, `net`, `save`, `story`, `calendar`, `content`, `ui`, `audio`.
- Destino: console + `user://logs/latest.log`, guardando os 5 últimos arquivos.
- Nada de log em caminho quente (`_process`, laços da grade). Esta história não adiciona chamadas de log ao jogo além de uma linha INFO no boot (opcional: `Log.info("content", "BalanceConfig carregado")`).
[Source: game-architecture.md#Logging]

### Export

Ainda não existe `export_presets.cfg` (regra do projeto: não criar preset sem pedir). Quando o preset Windows for criado na **Story 10.10**, ele deve excluir `addons/gdUnit4/*`, `tests/*` e os plugins do GoPeak (filtro "Exclude" do preset). Registrar essa lembrança no Completion Notes desta história. [Source: game-architecture.md#Deployment & Identity]

### Testing standards

- gdUnit4: `extends GdUnitTestSuite`, um arquivo por unidade, em `tests/` espelhando o caminho do código (`tests/common/…`, `tests/resources/…`).
- Testes só de funções puras e dados (nada de cena).
- Rodar pela CLI antes de dar a história como pronta.
[Source: game-architecture.md#Testing Patterns]

### Project Structure Notes

- `data/` e `tests/` são pastas novas, previstas na arquitetura. `resources/balance/` também é nova e segue o padrão "uma pasta por conceito" de `resources/`.
- Mover arquivos **só pelo editor do Godot**, para preservar os `.uid`. Esta história não move nenhum arquivo existente.
- Versionar os `.gd.uid` gerados junto com cada `.gd` novo.

### Project Context Rules

- GDScript **tipado** em tudo (`:=`, retornos tipados). Tab, UTF-8, LF. Comentários `##` em português explicando o porquê.
- Classes em inglês, PascalCase; arquivo em snake_case com o mesmo nome.
- Importar classes novas por `preload` quando houver risco de cache de `class_name` (o `BalanceConfig` pode ser referenciado por `class_name`; se o editor não reconhecer na primeira abertura, usar `preload`).
- Autoloads: o novo `Log` não guarda estado de jogo.
- Erros esperados: retornar `Error`/`{ok, value, error}`; erro de programação: `assert` + `push_error`. O `Log` nunca derruba o jogo se não conseguir abrir o arquivo: segue só no console e emite um `push_warning`.
- Testes: a regra antiga "sem framework de testes" foi revogada pela arquitetura (ADR-03); o gdUnit4 é a escolha.
- Ao mudar combate, conferir os 3 modos (solo, host, cliente). Nesta história só se mexe em constantes; testar o solo e abrir o menu multiplayer basta.
- Commits em português no imperativo; **não commitar** sem o usuário pedir.
[Source: _bmad-output/project-context.md]

### Latest tech information

- **Godot 4.7.2**: versão de manutenção da 4.7 (estável desde junho de 2026); a migração 4.7 → 4.7.2 não tem quebras conhecidas.
- **gdUnit4 6.x**: o 6.0.0 exige Godot 4.5+; a 6.2.0 (2026-07-30) foi feita sobre a 4.5. Suporte explícito à 4.7 não foi confirmado: o T2 valida.
- **CLI do gdUnit4**: no Windows, `addons/gdUnit4/runtest.cmd`, com a variável de ambiente `GODOT_BIN` apontando para o executável (ex.: `setx GODOT_BIN "C:\...\Godot_v4.7.2-stable_win64.exe"`). O caminho dos testes é passado com `-a` (ex.: `-a res://tests`). Conferir as opções com `runtest.cmd -help` na versão instalada.
- Fontes: [gdUnit4 Command Line Tool](https://mikeschulze.github.io/gdUnit4/advanced_testing/cmd), [gdUnit4 GitHub](https://github.com/MikeSchulze/gdUnit4), [Godot 4.7.2](https://godotengine.org/article/maintenance-release-godot-4-7-2/).

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.1]
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Engine & Framework, #Architectural Decisions (D8), #Logging, #Configuration, #Testing Patterns, #Development Environment]
- [Source: _bmad-output/project-context.md]
- [Source: docs/architecture.md#Stack, #Testes, build e deploy]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5), via gds-dev-story

### Debug Log References

- Godot: `4.7.2.stable.official.ed1daf0bf` (`D:\Softwares\Godot_v4.7.2-stable_win64.exe\`). A 4.7.2 não estava instalada no início; o usuário a instalou durante a história.
- Reimportação headless (`--headless --editor --quit`) sem erros; overworld carregado por 240 quadros sem erro de script.
- Suíte gdUnit4: `addons/gdUnit4/runtest.cmd --godot_binary <console.exe> --headless --ignoreHeadlessMode -c -a res://tests` → 8 testes, 0 falhas, saída 0.
- Testes de fumaça por script (fora do repo, no scratchpad), na 4.7.2: combate de debug jogado até o fim (arena procedural, 3 ações bônus); encontro por esbarrão no modo solo jogado até o fim; 200 sorteios de encontro com ~21–25% de ninhada (esperado 30% × 5/6 = 25%); menu multiplayer instanciado; save/load no slot 2 vazio (apagado depois; o `slot_0` do usuário não foi tocado); `Log.info`/`Log.warn` gravando em `latest.log` no formato definido.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- **Teste manual feito pelo usuário (2026-11-29):** combate de debug com a tecla C, encontro e save/load na 4.7.2, tudo funcionando.
- **gdUnit4 v6.2.3** (não a v6.2.0 citada antes): a 6.2.3 traz a correção GD-1348 para o editor do Godot 4.7. Download do zip oficial do GitHub autorizado pelo usuário, incluindo a troca de versão.
- **CLI sem janela:** o gdUnit4 recusa o modo headless por padrão; os testes desta história não usam UI, então rodam com `--ignoreHeadlessMode`.
- **Relatórios do gdUnit4** são gerados em `reports/` na raiz; a pasta foi adicionada ao `.gitignore`. Atenção: ao abrir o editor com essa pasta presente, o Godot importa os `.png` dela. Para evitar, passar `-rd` com uma pasta fora do projeto, ou apagar `reports/` depois de rodar.
- **Log:** `common/log.gd` como autoload `Log` (sem `class_name`). Formato, categorias e rotação (latest + log_1..log_4) cobertos por testes. O Godot também grava os próprios logs (`godot*.log`) em `user://logs`; os nomes não colidem.
- **BalanceConfig:** `resources/balance/balance_config.gd` + `data/balance/balance.tres`, acesso por `BalanceConfig.current()` (cache estático, sem autoload). As 18 constantes da tabela foram trocadas com os mesmos valores. `_apply_effect` usa o sentinela `-1` para a duração padrão.
- **Aviso existente, não introduzido:** `LitCanvasModulate: multiple instances found` aparece ao abrir o combate (o combate cria o próprio `LitCanvasModulate` por cima do overworld, como descrito em `docs/architecture.md` §8). Não foi alterado.
- **Não feito pelo agente:** o teste jogando com teclado e mouse na janela do jogo (o controle de tela não conseguiu acessar a janela do Godot). Foi substituído pelos testes de fumaça por script acima. Recomendado: o usuário abrir o jogo, apertar C e jogar um combate.
- **Lembrete para a Story 10.10 (export):** o preset Windows deve excluir `addons/gdUnit4/*`, `tests/*`, `reports/*` e os plugins do GoPeak.

### File List

- `.gitignore` (modificado: ignora `/reports/`)
- `project.godot` (modificado: autoload `Log`, plugin do gdUnit4)
- `common/log.gd` (novo) + `common/log.gd.uid`
- `resources/balance/balance_config.gd` (novo) + `resources/balance/balance_config.gd.uid`
- `data/balance/balance.tres` (novo)
- `scenes/combat/combat.gd` (modificado: constantes de regra → `BalanceConfig`)
- `scenes/main/main.gd` (modificado: `LITTER_CHANCE` → `BalanceConfig`)
- `resources/ability/ability.gd` (modificado: só comentário)
- `tests/common/test_log.gd` (novo) + `.uid`
- `tests/resources/test_balance_config.gd` (novo) + `.uid`
- `addons/gdUnit4/**` (novo, terceiro: gdUnit4 v6.2.3, MIT)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (status da história)

### Change Log

- 2026-11-29: Projeto validado na Godot 4.7.2; gdUnit4 v6.2.3 instalado; autoload `Log`; `BalanceConfig` com 18 números de regra; 8 testes gdUnit4. Status → review.
- 2026-11-29: Code review (Blind Hunter + Acceptance Auditor; Edge Case Hunter não terminou). 2 decisões resolvidas, 10 patches aplicados: Log como primeiro autoload, aberto em `_enter_tree`, em `user://logs/game/`, flush em toda linha, horário de uma leitura só, rotação com checagem de erro e arquivo `latest_<pid>.log` quando outra instância usa o latest (limpo na rotação seguinte); `balance.tres` com uid e valores explícitos; teste do recurso real; sentinela `-1` exato em `_apply_effect`; teste de rotação isolado; comando de testes documentado. 3 itens adiados para `deferred-work.md`. Testes: 14/14. Status → done.
