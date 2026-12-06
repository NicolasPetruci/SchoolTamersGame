---
baseline_commit: 5d98623a25c64b875a673d0f875bdb8ae9ba84dd
---

# Story 3.1: Escolher o ovo inicial

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want escolher 1 de 4 ovos e dar nome à criatura,
so that o laço comece desde o ovo.

## Acceptance Criteria

1. **Escolha depois da criação do aluno (FR26, UX-DR23).** Ao confirmar o aluno, abre a tela de escolha de ovo antes do overworld. A tela mostra os 4 ovos como cartões de papel, cada um com:
   - o nome da espécie;
   - a classe de foco;
   - a sinergia com as 4 classes em estrelas (0 a 3 ★, lida de `BalanceConfig.synergy_bonus`, nunca escrita à mão).

   A linha da classe do aluno vem destacada. Os ovos são: Dragão do Fim, Lobo Negro do Mar, Serpente Basilisco de Duas Cabeças e Tartaruga de Cristal.
2. **Nome da criatura.** Escolhido o ovo, o jogador dá o nome:
   - O campo vem preenchido com um nome padrão da espécie e aceita até 16 caracteres.
   - Nome vazio, ou só com espaços, não confirma e mostra o motivo.
   - Voltar (`ui_cancel`/Esc/B) devolve aos cartões sem perder a escolha.
3. **3 espécies novas no conteúdo.** `lobo_negro_do_mar`, `serpente_basilisco` e `tartaruga_de_cristal` existem como `CreatureData` em `data/species/<id>.tres`, lidas pelo `ContentDB`. Cada uma tem:
   - tipos, atributos, recursos, CE e esquivas;
   - 2 ataques;
   - linha de evolução própria (`EvolutionLineData` em `resources/evolution/`, 3 estágios nos níveis 1, 9 e 16, como o Dragão).

   Os valores são provisórios ([ASSUMPTION], tabela nos Dev Notes) e o validador do `ContentDB` aceita as três.
4. **Sinergia das 4 espécies.** O `BalanceConfig.species_class_synergy` (padrão do script e `balance.tres`) ganha as 3 linhas do GDD M2. Os ids são checados pelo `test_real_content_is_valid`, regra da Story 2.7.
5. **Tempo de chocagem no conteúdo.** O `CreatureData` ganha `@export var hatch_days: int` (1 a 10; o validador recusa valor fora da faixa). Os 4 ovos iniciais têm 5. A contagem de dias e a incubadora são da Story 3.2; nesta story o valor só existe e aparece no cartão ("Choca em 5 dias").
6. **O ovo substitui a Fagulha no jogo novo.**
   - No jogo novo, o time começa com a criatura do ovo escolhido. Ela é criada pela `CreatureFactory.from_species(id)`, com o `species_id` do ovo e o nome dado.
   - O `STARTER_SPECIES` do `player.gd` vira só o fallback de quando não houver escolha (fumaças, multiplayer, teste).
   - A escolha vai do menu para o overworld como o aluno vai: `GameState.pending_starter`, consumido e zerado no `player.gd`, e zerado também nos caminhos do menu principal (Continuar, Multiplayer) e quando a criação volta ao título.
7. **Saves antigos e caminhos sem aluno continuam iguais.** Um save com a Fagulha carrega como antes, sem trocar a criatura. Multiplayer e fumaças não passam pela tela. O hash das fumaças (`6dbc93124bba5bb80fe9ffd2192308f3`) não muda.
8. **Entrada e foco.** A tela segue o guia "Foco e entrada em tela/menu novo" do `project-context.md`:
   - foco inicial no cartão do ovo de foco da classe do aluno;
   - anel de foco entre os cartões e os botões;
   - o mouse dá foco;
   - `ui_cancel` volta para a criação do aluno (cartões) ou para os cartões (nome);
   - jogável só com o controle.

## Tasks / Subtasks

- [x] **T1. Conteúdo das 3 espécies** (AC: 3, 5)
  - [x] `CreatureData.hatch_days` (padrão 0 = "sem chocagem", para as selvagens atuais). O validador do `ContentDB` recusa valor < 0 ou > 10. Pôr `hatch_days = 5` no `dragao_do_fim_filhote.tres`.
  - [x] Criar `data/species/lobo_negro_do_mar.tres`, `serpente_basilisco.tres` e `tartaruga_de_cristal.tres`, com os valores da tabela dos Dev Notes. Usar o `dragao_do_fim_filhote.tres` como molde e os sub-recursos embutidos (deferred da 1.11: nada de recurso externo editável).
  - [x] Criar 3 linhas de evolução (`resources/evolution/<id>.tres`, 3 estágios). O `passive_trait` pode ficar nulo nos estágios novos, porque `_apply_evolution_stage` mantém a passiva quando o estágio não traz uma.
  - [x] Testes em `tests/common/test_content_db.gd`:
    - as 4 espécies de ovo existem;
    - `hatch_days == 5`;
    - a linha de evolução tem 3 estágios em 1, 9 e 16;
    - um fixture com `hatch_days = 11` é recusado.
- [x] **T2. Sinergia das 4 espécies** (AC: 4)
  - [x] Adicionar as 3 linhas no padrão do script e no `balance.tres`.
  - [x] Estender `test_balance_tres_has_dragon_synergy_row`, ou criar um teste irmão, para as 4 linhas (16 valores do GDD).
- [x] **T3. Lógica da escolha, sem UI** (AC: 1, 2, 6)
  - [x] Criar `systems/progression/starter_eggs.gd` (`class_name StarterEggs`), puro e testável:
    - `const EGG_SPECIES: Array[StringName] = [&"dragao_do_fim_filhote", &"lobo_negro_do_mar", &"serpente_basilisco", &"tartaruga_de_cristal"]`;
    - `const FOCUS_CLASS := {species: class_id}`, com Mago, Espadachim, Curandeiro e Defensor;
    - `static func stars(species_id, class_id) -> int`, que lê o `BalanceConfig`;
    - `static func default_focus(class_id) -> StringName`, o ovo de foco da classe;
    - `static func name_error(name) -> String` (vazio = ok), com limite de 16 caracteres e espaços nas pontas aparados;
    - `static func hatch(species_id, creature_name) -> CreatureData`, que chama `CreatureFactory.from_species` e põe o nome, ou devolve null para id desconhecido.
  - [x] Criar `tests/systems/progression/test_starter_eggs.gd`:
    - as estrelas batem com a tabela do GDD;
    - o foco por classe;
    - o nome vazio, com espaços e com 17 caracteres;
    - `hatch` com o `species_id` e o nome;
    - id desconhecido dá null.
- [x] **T4. Tela de escolha do ovo** (AC: 1, 2, 8)
  - [x] Criar `scenes/egg_choice/egg_choice.gd` + `.tscn` (`extends Control`, só o nó raiz no `.tscn`), com a UI em `_build_ui()` e textos por `tr()`. As cores e o foco seguem a da criação do aluno (`COLOR_FOCUS` star-gold).
  - [x] Dois passos, CARDS e NAME, com uma API para o teste: `select_egg(id)`, `set_creature_name(text)`, `confirm()`, `go_back()`, `cards()`, `selected_egg()`.
  - [x] Seguir o guia de foco do `project-context.md`. O teste cobre foco inicial, anel, `ui_cancel` nos dois passos e mouse.
  - [x] Textos novos no `ui.csv` (`EGG.*`):
    - título;
    - "Classe de foco: {class}";
    - "Choca em {days} dias";
    - rótulo e placeholder do nome;
    - erro de nome vazio;
    - Confirmar e Voltar;
    - nome padrão de cada espécie.

    Reimportar depois de editar.
  - [x] Estrelas como texto ("★★★", "★★☆"...), para não depender de arte. A linha da classe do aluno vem destacada.
- [x] **T5. Encaixe no fluxo do jogo novo** (AC: 6, 7)
  - [x] Em `character_creation.gd`, `_go_to_overworld` passa a ir para a `egg_choice.tscn`, ainda com o `hand_off(student)`. A tela do ovo lê a classe de `GameState.pending_student` e, ao confirmar, põe `GameState.pending_starter` e troca para `main.tscn`. Voltar dos cartões retorna à criação do aluno no passo de confirmação, sem perder o aluno.
  - [x] Em `common/game_state.gd`, criar `var pending_starter: CreatureData = null`. Zerar no `main_menu.gd` nos mesmos lugares que zeram o `pending_student`.
  - [x] Em `player.gd`, no jogo novo: se houver `pending_starter`, ela entra no time no lugar de `_new_starter()` e é zerada. Sem `pending_starter`, o comportamento atual continua.
  - [x] Testes:
    - `player.gd` com `pending_starter` (helper extraído, como o `_new_starter`);
    - criação → ovo → `pending_starter` pelo `StarterEggs.hatch`.
- [x] **T6. Validação final** (AC: 7)
  - [x] Reimportar, rodar a suíte inteira e as fumaças. O hash esperado é o mesmo, porque as fumaças não passam pela criação.
  - [x] Teste vermelho (retro do Epic 2, item 1): cada teste novo roda antes do código e a falha fica anotada no Debug Log.

### Review Findings

- [x] [Review][Decision] Cartões escuros em vez de "cartões de papel" — o AC 1 pede papel; o desvio 4 trocou por painel escuro. Aceitar o desvio até ter arte, ou fazer já um estilo de papel (fundo creme, texto escuro, destaque de foco em outra cor)? → **Project Lead: aceito até ter arte** (desvio 4 aceito).
- [x] [Review][Decision] Estilhaço de Cristal (Tartaruga) usa Magia, que a Tartaruga não tem (+0 sempre) — trocar o atributo do ataque, ou dar Magia à Tartaruga, ou manter? → **Project Lead: Resistência** (aplicado: `attribute_used = 4`, com teste).
- [x] [Review][Patch] Efeitos da Serpente trocados: Presa Dupla com 41 (Impureza) em vez de 39 (Envenenado); Olhar Petrificante com 54 (Amedrontado) em vez de 51 (Lentidão); teste dos efeitos [data/species/serpente_basilisco.tres:20,34]
- [x] [Review][Patch] Depois de confirmar o ovo, Voltar/ui_cancel/select_egg ainda agem até a troca de cena e podem zerar o pending_student [scenes/egg_choice/egg_choice.gd go_back/_unhandled_input/select_egg]
- [x] [Review][Patch] Mouse sobre Voltar/Confirmar tira o foco do campo do nome; o Espaço digitado aperta o botão [scenes/egg_choice/egg_choice.gd _button]
- [x] [Review][Patch] Esc no campo do nome: conferir com evento real (push_input) se o LineEdit come o ui_cancel; se comer, tratar no gui_input do campo [scenes/egg_choice/egg_choice.gd]
- [x] [Review][Patch] open_egg_choice duas vezes empilha telas; devolver a já aberta [scenes/character_creation/character_creation.gd open_egg_choice]
- [x] [Review][Patch] Nome cortado antes de aparar e ERR_NAME_LONG inalcançável: não cortar no set_creature_name (o campo já limita), deixar a regra no StarterEggs [scenes/egg_choice/egg_choice.gd set_creature_name]
- [x] [Review][Patch] Confirmar sem resposta quando o hatch falha por espécie ausente: mostrar erro (EGG.ERR_HATCH) [scenes/egg_choice/egg_choice.gd confirm]
- [x] [Review][Patch] Tela do ovo sozinha não guarda nem devolve o foco anterior (guia, Abrir/Fechar) [scenes/egg_choice/egg_choice.gd _ready/_close]
- [x] [Review][Patch] star_text com 3 fixo: usar BalanceConfig.SYNERGY_MAX [systems/progression/starter_eggs.gd star_text]
- [x] [Review][Patch] "Choca em 1 dias": chave no singular para 1 dia [scenes/egg_choice/egg_choice.gd _build_card]
- [x] [Review][Patch] AC 5 diz 1 a 10, o código aceita 0 (espécie sem ovo): teste que os 4 ovos ficam em 1..10 e anotar o desvio [tests/common/test_content_db.gd]
- [x] [Review][Patch] Testes: pending_starter nunca conferido (extrair hand_off do ovo e testar); devolução do foco ao voltar; after_test em test_egg_choice; queue_free com auto_free; estrelas das 16 células via StarterEggs.stars; padrão do script (BalanceConfig.new()) com as 3 linhas; test_content_db sem null antes do assert [tests/scenes/*, tests/systems/progression/test_starter_eggs.gd, tests/resources/test_balance_config.gd, tests/common/test_content_db.gd]
- [x] [Review][Defer] hatch_days é copiado para a criatura do time e vai para o save (os Dev Notes dizem que não) [resources/creature/creature.gd:13] — deferred: a Story 3.2 decide se o ovo é estado próprio; não usar "hatch_days > 0" para saber se é ovo
- [x] [Review][Defer] Glifos ★ ☆ ▶ dependem do fallback de fonte do sistema (sem fonte/tema no projeto) [systems/progression/starter_eggs.gd star_text] — deferred: entra com a fonte do projeto (arte/UI)
- [x] [Review][Defer] O campo do nome da criação do aluno (Story 2.1) tem o mesmo problema do LineEdit que come o `ui_cancel` (o primeiro Esc só sai da edição) [scenes/character_creation/character_creation.gd _render_name] — deferred, pre-existing; a correção é a mesma do `egg_choice` (`gui_input` do campo)

## Dev Notes

### Onde está cada coisa hoje

- **Criação do aluno:** `scenes/character_creation/character_creation.gd`, com 605 linhas e `enum Step {NAME, RACE, CLASS, ATTRIBUTES, AMBITION, CONFIRM}`.
  - O `confirm()` chama `StudentFactory.create` e `on_finished.call(student)`.
  - O `_go_to_overworld` faz `hand_off` (`GameState.pending_student`) e `change_scene_to_file("res://scenes/main/main.tscn")`.
  - **Copiar o estilo:** API pública usada pelo teste (`go_next`, `go_back`, `confirm`), `_render` por passo, `_focus_key` para manter o foco depois de redesenhar, e `LineEdit` com limite no passo do nome.
- **Jogo novo no overworld:** `player.gd` `_ready`. Sem save: consome o `pending_student` e, se o time está vazio, faz `add_creature(_new_starter())`, que vem do `STARTER_SPECIES` (Story 2.7). Com save: `ensure_resources` + `backfill_species_id`.
- **Espécies:** `CreatureData` em `data/species/<id>.tres`, lidas pelo `ContentDB` (o id é o nome do arquivo). Criatura nova só pela `CreatureFactory.from_species`, que põe o `species_id`. Modelo: `dragao_do_fim_filhote.tres`, com ataques embutidos, `types = [5, 4]` (Dracônicos, Celestiais), atributos, Vida 20, Vigor 12, Mana 30, CE 11 e 2 esquivas, e `evolution_line` em `resources/evolution/exemplo_dragao_do_fim.tres`.
- **Evolução:** `EvolutionLineData` (`line_name`, `stages`). Cada `EvolutionStageData` tem `stage_label`, `min_level`, `species_name`, `types`, `attribute_bonuses` e `passive_trait`. O `_apply_evolution_stage` só troca a passiva se o estágio trouxer uma.
- **Sinergia:** `BalanceConfig.synergy_bonus(species_id, class_id)`, que aceita chave StringName ou String. As ids da tabela são validadas no `test_real_content_is_valid`.
- **Tipos:** `CreatureType.Type` = BESTAS 0, HUMANOIDES 1, MORTOS_VIVOS 2, DEMONIOS 3, CELESTIAIS 4, DRACONICOS 5, FADAS 6, ELEMENTAIS 7, GOLENS 8, ESPIRITUAIS 9, SINTETICOS 10.

### Conteúdo provisório das 3 espécies [ASSUMPTION, a confirmar pelo Project Lead]

O GDD só traz o nome, a classe de foco e a sinergia; o resto é proposta. A regra é a mesma ordem de grandeza da Fagulha, com o perfil puxado para a classe de foco.

| Espécie (id) | Foco | Tipos | Perfil (atributos +) | Vida/Vigor/Energia | CE/esq. | Ataques (custo, dado) | Estágios (Nv 1/9/16) |
|---|---|---|---|---|---|---|---|
| Lobo Negro do Mar (`lobo_negro_do_mar`) | Espadachim | Bestas + Espirituais | Combate 2, Sentidos 2 | 22 / 14 / Ki 20 | 11 / 2 | Mordida das Marés (Vigor 5, d8), Uivo Abissal (Ki 10, d6, área 2) | Filhote / Desenvolvido / Alfa |
| Serpente Basilisco (`serpente_basilisco`) | Curandeiro | Bestas + Mortos-Vivos | Magia 2, Conhecimento 2 | 18 / 10 / Mana 30 | 10 / 2 | Presa Dupla (Vigor 5, d6, Envenenado), Olhar Petrificante (Mana 10, d8, Lentidão) | Filhote / Desenvolvida / Alfa |
| Tartaruga de Cristal (`tartaruga_de_cristal`) | Defensor | Golens + Elementais | Resistência 3, Combate 1 | 26 / 12 / Mana 20 | 12 / 1 | Casco Investido (Vigor 5, d6), Estilhaço de Cristal (Mana 10, d8, alcance 4) | Filhote / Desenvolvida / Alfa |

Todos com `hatch_days = 5` e `level = 1`. Passivas novas ficam para quando o design das espécies existir.

### Decisões tomadas na criação (o Project Lead pode mudar)

- **A criatura entra no time já na 3.1.** A contagem de dias da 3.2 ainda não existe. Se a 3.1 entregasse só um ovo, o jogador ficaria sem criatura para lutar até a 3.2. A 3.2 decide se o ovo inicial passa a nascer na incubadora.
- **Tela própria depois da criação**, não um passo da criação: são passos de outro domínio, e a Madre Tessália/cutscene (UX "Key Flows") chega com o hub (Epic 4).
- **Estrelas = valor da sinergia** (0 a 3).

### Armadilhas (retro do Epic 2)

- Foco e entrada: seguir o guia no `project-context.md`, porque deu patch em 5 de 7 stories.
- Teste vermelho de verdade e textos comparados com literais pt_BR, não com `tr()`.
- Reimportar depois do `ui.csv` (os erros "Remote Debugger 127.0.0.1:0" são do ambiente).
- Save antigo: a lista do `deferred-work.md` ("Regras de save antigo") ganha um item se esta story mudar o formato. Aqui `hatch_days` é do conteúdo, não do save, e não muda nada.
- Edição com LF; comentários `##` em português; restaurar locale e `GameState` no `after_test`.
- Só dados reais (d2–d20).

### Testes e comandos

- Suíte: `cmd //c "addons\\gdUnit4\\runtest.cmd --godot_binary D:\\Softwares\\Godot_v4.7.2-stable_win64.exe\\Godot_v4.7.2-stable_win64_console.exe --headless --ignoreHeadlessMode -c -a res://tests"` (hoje são 577 casos).
- Reimport: `"D:/Softwares/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --editor --quit --path .`
- Fumaças: `powershell -ExecutionPolicy Bypass -File tools/smoke/run_smokes.ps1 -Godot <exe>`

### Teste manual (para o Nicolas)

1. Novo Jogo, aluno Defensor. A tela do ovo abre com o foco na Tartaruga, com ★★★ na linha Defensor e "Choca em 5 dias".
2. Escolher o Lobo e dar o nome "Breu". No overworld, entrar numa luta: a criatura é o Breu, e a conta do acerto mostra "+ Sinergia 2" (Lobo × Defensor).
3. Voltar dos cartões para a criação do aluno, só com o controle.
4. Continuar um save antigo: a Fagulha continua lá.

### Project Structure Notes

- Arquivos novos: `data/species/{lobo_negro_do_mar,serpente_basilisco,tartaruga_de_cristal}.tres`, `resources/evolution/{3 linhas}.tres`, `systems/progression/starter_eggs.gd`, `scenes/egg_choice/egg_choice.{gd,tscn}` e os testes.
- Arquivos alterados: `resources/creature/creature.gd`, `common/content_db.gd` (validador), `data/species/dragao_do_fim_filhote.tres`, `resources/balance/balance_config.gd`, `data/balance/balance.tres`, `common/game_state.gd`, `scenes/character_creation/character_creation.gd`, `scenes/main_menu/main_menu.gd`, `scenes/player/player.gd`, `data/localization/ui.csv` e a tradução.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 3.1] (ajustado na retro do Epic 2)
- [Source: gdd.md#M2 — Ovos e criaturas] (ovos, classe de foco, tabela de sinergia)
- [Source: ux-designs/.../EXPERIENCE.md#Key Flows] (cartões de papel, estrelas, "5 dias")
- [Source: _bmad-output/project-context.md#Foco e entrada em tela/menu novo]
- [Source: _bmad-output/implementation-artifacts/epic-2-retro-2026-12-05.md]
- [Source: _bmad-output/implementation-artifacts/2-7-sinergia-especie-classe.md]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

Testes vermelhos (retro do Epic 2, item 1), cada um rodado antes do código:
- T1 `test_content_db.gd`: 4 de 17 falharam (3 erros, 2 falhas: espécies ausentes, `hatch_days` inexistente, fixture de 11 aceito). Verde: 48 testes de `tests/common`.
- T2 `test_balance_config.gd`: 12 falhas (as 3 linhas novas ausentes). Verde: 30 testes.
- T3 `test_starter_eggs.gd`: Parse Error, "Identifier StarterEggs not declared". Verde: 9 testes.
- T4 `test_egg_choice.gd`: Parse Error, "Preload file egg_choice.tscn does not exist". Verde: 14 testes.
- T5 `test_new_game_starter.gd`: 5 erros ("Nonexistent function _take_starter" e "egg_choice"). Verde: 5 testes; com `test_character_creation` e `test_egg_choice`, 46.
- T6: suíte inteira com 610 testes, 0 falhas e 0 órfãos (eram 577). Fumaças OK, hash `6dbc93124bba5bb80fe9ffd2192308f3` nas duas rodadas.

### Completion Notes List

- Análise de contexto concluída: guia do desenvolvedor criado.
- **Conteúdo:** 3 espécies novas, com valores provisórios ([ASSUMPTION], tabela dos Dev Notes), aprovadas pelo Project Lead. Cada uma tem linha de evolução própria (Filhote 1, Desenvolvido 9, Alfa 16) e nenhuma passiva. O `hatch_days` vai de 0 a 10 (0 = espécie sem ovo); o validador recusa fora da faixa e os 4 ovos têm 5.
- **Sinergia:** as 16 células do GDD estão no padrão do script e no `balance.tres`. As estrelas da tela são lidas do `BalanceConfig`, nunca escritas à mão.
- **Lógica:** o `StarterEggs` é puro. Ele dá:
  - as estrelas e o texto ★/☆;
  - a classe de foco e o ovo de foco da classe;
  - o nome padrão e a regra do nome (aparado, de 1 a 16);
  - o `hatch`, que recusa ovo fora dos 4 e nome inválido.
- **Tela:** dois passos (CARDS e NAME) e segue o guia de foco:
  - foco inicial no ovo da classe;
  - anel nos cartões + Voltar, e no campo + Confirmar + Voltar;
  - mouse = foco, sem foco em cartão desabilitado;
  - `ui_cancel` nos dois passos.

  No nome, os cartões ficam visíveis, porém desabilitados e fora do foco. Voltar ao mesmo ovo mantém o nome digitado; outro ovo traz o nome padrão dele.
- **Fluxo:**
  - Ao confirmar o aluno, a escolha do ovo abre **por cima** da criação.
  - Voltar dos cartões fecha a tela, zera o `pending_student` e reabre a confirmação, com o aluno inteiro.
  - Confirmar o ovo põe o `GameState.pending_starter` e troca para `main.tscn`.
  - O `player.gd` consome o `pending_starter` em `_take_starter()`, com fallback em `_new_starter()` (a Fagulha).
  - O `main_menu` (Novo Jogo, Continuar, Multiplayer) e o `_go_to_title` da criação zeram o `pending_starter`.
- **Desvios da story (anotados para a revisão):**
  1. A T5 dizia "`_go_to_overworld` vai para a `egg_choice.tscn`". Trocar de cena perderia o estado da criação, então a tela abre como filha da criação. É o que permite o "Voltar sem perder o aluno" do AC 2/T5.
  2. O nome padrão vem do `creature_name` da espécie (Fagulha, Maré, Sibila, Quartzo), não de chaves `EGG.*` no `ui.csv`: o nome é conteúdo, e a criatura nasce com ele. O cartão mostra o nome da espécie por `EGG.SPECIES_<ID>`.
  3. Os fixtures de chocagem ficam em `tests/fixtures/content/species_hatch/`, uma pasta própria para não somar erros nos testes de validação que já existem.
  4. Os cartões são painéis escuros (night/card) e não papel: a arte de "cartão de papel" do UX fica para quando houver arte.
  5. Há o erro `EGG.ERR_NAME_LONG`, além do de nome vazio. O campo já corta em 16, então ele só aparece pela API.

- **Code review (2026-12-05):** 3 camadas; 2 decisões (cartões escuros aceitos; Estilhaço em Resistência), 12 correções aplicadas, 3 adiados, 7 descartados. As principais:
  - efeitos da Serpente corrigidos para Envenenado (39) e Lentidão (51);
  - a tela do ovo ignora entrada depois de confirmar;
  - o mouse não tira o foco do campo do nome;
  - Esc no campo do nome volta direto (o LineEdit comia o `ui_cancel`, confirmado por teste com `push_input`);
  - `open_egg_choice` não empilha telas;
  - o nome não é cortado antes de aparar;
  - `hatch_error`, com `EGG.ERR_NO_EGG`, para ovo ausente;
  - a tela sozinha devolve o foco anterior;
  - estrelas pelo `SYNERGY_MAX`;
  - "Choca em 1 dia";
  - os 4 ovos ficam em 1..10 dias. O desvio do AC 5 (o campo aceita 0 = espécie sem ovo) fica anotado.
  - Os testes vermelhos (2 erros e 12 falhas, mais um Parse Error do `StarterEggs`) foram rodados antes. No fim: 622 testes, e o hash das fumaças não mudou.

### File List

- `resources/creature/creature.gd` (M): `hatch_days`
- `common/content_db.gd` (M): `MAX_HATCH_DAYS` e validação
- `common/game_state.gd` (M): `pending_starter`
- `data/species/dragao_do_fim_filhote.tres` (M): `hatch_days = 5`
- `data/species/lobo_negro_do_mar.tres` (A)
- `data/species/serpente_basilisco.tres` (A)
- `data/species/tartaruga_de_cristal.tres` (A)
- `resources/evolution/lobo_negro_do_mar.tres` (A)
- `resources/evolution/serpente_basilisco.tres` (A)
- `resources/evolution/tartaruga_de_cristal.tres` (A)
- `resources/balance/balance_config.gd` (M): 3 linhas de sinergia
- `data/balance/balance.tres` (M): 3 linhas de sinergia
- `data/localization/ui.csv` (M): chaves `EGG.*` (e o `ui.pt_BR.translation` regenerado)
- `systems/progression/starter_eggs.gd` (A)
- `scenes/egg_choice/egg_choice.gd` (A)
- `scenes/egg_choice/egg_choice.tscn` (A)
- `scenes/character_creation/character_creation.gd` (M): abre a escolha do ovo, Voltar e `_go_to_title`
- `scenes/main_menu/main_menu.gd` (M): zera `pending_starter`
- `scenes/player/player.gd` (M): `_take_starter()`
- `tests/fixtures/content/species_hatch/chocagem_longa.tres` (A)
- `tests/fixtures/content/species_hatch/chocagem_ok.tres` (A)
- `tests/common/test_content_db.gd` (M)
- `tests/resources/test_balance_config.gd` (M)
- `tests/systems/progression/test_starter_eggs.gd` (A)
- `tests/scenes/test_egg_choice.gd` (A)
- `tests/scenes/test_new_game_starter.gd` (A)
- Arquivos `.uid` gerados pelo reimport para os scripts novos.

### Change Log

- 2026-12-05: Story 3.1 implementada, com os 4 ovos iniciais, a tela de escolha e o nome da criatura, e a criatura do ovo no lugar da Fagulha no jogo novo. 610 testes, hash das fumaças inalterado. Status: review.
- 2026-12-05: Code review: 2 decisões, 12 correções, 3 adiados. 622 testes, hash das fumaças inalterado. Status: done.
