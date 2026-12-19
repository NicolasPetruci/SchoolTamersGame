---
project_name: 'School Tamers'
user_name: 'Nicolas'
date: '2026-11-29'
sections_completed: ['technology_stack', 'engine_rules', 'performance_rules', 'organization_rules', 'testing_rules', 'platform_rules', 'anti_patterns']
status: 'complete'
rule_count: 92
optimized_for_llm: true
architecture: '_bmad-output/planning-artifacts/game-architecture.md'
---

# Project Context for AI Agents

_This file contains critical rules and patterns that AI agents must follow when implementing game code in this project. Focus on unobvious details that agents might otherwise miss._

**Marcas:**
- **[ALVO]:** vale para código novo e para código migrado no épico certo.
- **[ATUAL]:** descreve o protótipo de hoje. Não "corrigir" esse código fora do épico que o migra.
- **Sem marca:** vale sempre.

Em qualquer conflito, `game-architecture.md` prevalece.

---

## Technology Stack & Versions

- Godot **4.7.2** (fixo em 4.7.x; trocar de versão menor exige decisão registrada). GDScript tipado, sem C#.
- Renderer: [ATUAL] Forward Plus. [ALVO] Compatibility, se o spike do Lit passar (decisão D6).
- Addon Lit 1.1.2 (iluminação 2D). Nunca remover os blocos `lit_*` de `[shader_globals]` no `project.godot`.
  Versionar os `.gd.uid` junto com cada `.gd`.
- [ALVO] Dialogue Manager 4.x, GodotSteam 4.17+ (`SteamMultiplayerPeer`) e gdUnit4 6.x. Instalados no
  épico de cada um, depois do spike quando houver (E6, E8, E1). Nenhum está instalado hoje.
- Desenvolvimento: MCPs GoPeak e Context7 (Node 18+). Os plugins do GoPeak ficam fora do export.

## Critical Implementation Rules

### Engine-Specific Rules (Godot)

**Lifecycle e construção**
- A UI é construída por código em `_build_ui()`; os `.tscn` têm só o nó raiz (+ colisão/câmera). Não criar
  hierarquia de UI nem `Theme` no editor sem pedir.
- O combate não monta nada em `_ready()`; tudo acontece em `start_combat(...)`, porque quem instancia ajusta
  o modo de rede entre `add_child()` e `start_combat()`.
- O combate é um overlay (CanvasLayer 20) sobre o overworld, não uma troca de cena. Ao entrar, pausar o
  avatar, os monstros e os timers; ao sair, restaurar.
- Camadas de CanvasLayer (o valor é GLOBAL): bolsa 10 · [ALVO] Caderno 12 (e telas do mapa: incubadora) · diálogo 15 · combate 20 ·
  [ALVO] prompt de reação 22 · [ALVO] popup do dado 23 · bolsa em combate 25 · [ALVO] banners 28 ·
  save slots 30 · [ALVO] debug 40 (tabela na arquitetura). `CanvasLayer` não tem `visibility_changed`.
- A arte desenhada em `_draw()` chama `queue_redraw()` depois de mudar o estado visual.

**Lit**
- O Lit é global e ignora CanvasLayer. Desligar as tochas do overworld ao entrar em combate e reaplicar o
  ambiente ao sair.
- Polígono que recebe luz usa `LitReceiver.shared_material()` (nunca `ShaderMaterial.new()` por nó).
  Obstáculo que faz sombra recebe um `LightOccluder2D`.
- Classes novas e o Lit entram por `preload`, não por `class_name` global (o cache atrasa).

**Sinais e eventos**
- Filho→pai: sinal direto, conectado com `.bind(...)` para passar contexto.
- [ALVO] Combate: `CombatEvents`, uma instância por combate (não é autoload). Entre sistemas: o autoload
  `GameEvents`.
- Nome de sinal em snake_case no passado (`period_changed`, `attack_missed`), com parâmetros tipados.
  Handler: `_on_<emissor>_<evento>`.
- Proibido: caminho absoluto de nó (`/root/...`) e `get_parent().get_parent()`.

**Autoloads**
- [ATUAL] `GameState`, `SaveManager`, `NetworkManager`, `LitManager`. `GameState.player` é registrado em
  `player.gd._ready()`; `SaveManager.pending_load_data` é consumido e zerado ali.
- [ALVO] Também `GameEvents`, `GameMode`, `Log`, `ContentDB`, `Settings`, `MusicDirector` e os serviços
  `Calendar`, `StoryDirector`, `Quests`, `Friendship`, `Economy`.
- [ALVO] Os serviços têm lógica e sinais, **sem estado próprio**; o estado salvo vive nos `*State` dentro de
  `GameState.player`.
- [ALVO] Só um `GameMode` controla o input por vez (Overworld, Combat, Dialogue, Cutscene, Menu).

**Input / picking**
- Todo controle novo vira ação no Input Map, com binding de teclado e de **controle**; nunca checar
  keycode direto. Todo o combate, inclusive as reações, tem que ser jogável só com o controle.
- `physics_object_picking = true` é obrigatório para clicar em `CollisionObject2D`. Células de combate usam
  `IsoCellButton` com input cru (nunca o `pressed` nativo).
- O movimento do overworld é convertido para iso com `Vector2(x - y, (x + y) * 0.5)` e preso por
  `IsoGrid.clamp_to_bounds()`.

**Foco e entrada em tela/menu novo (retro do Epic 2: problema em 5 de 7 stories)**
Toda tela ou menu novo segue esta lista. A revisão confere cada item.
Modelos: `scenes/repertoire/repertoire_ui.gd`, `scenes/combat/student_action_menu.gd` e `scenes/combat/reaction_prompt.gd`.
- **Abrir:** guardar o foco anterior (`get_viewport().gui_get_focus_owner()`) e dar foco ao primeiro item habilitado. Se não houver item, dar foco ao Cancelar.
- **Anel de foco:** ligar `focus_neighbor_top/bottom/left/right` e `focus_previous/next` em anel, só entre os controles da tela (veja o `_link_focus`). O foco nunca escapa para a tela de baixo (bolsa, barra de ações, grade).
- **Mouse:** `mouse_entered.connect(button.grab_focus)`, porque o mouse sobre um item equivale ao foco (EXPERIENCE.md). Os botões usam `focus_mode = FOCUS_ALL`.
- **Fechar:** `ui_cancel` no `_unhandled_input` com `set_input_as_handled()`. Devolver o foco ao controle guardado só se ele ainda for válido, estiver na árvore, estiver visível, não estiver na fila de liberação e tiver `focus_mode != FOCUS_NONE`.
- **Redesenho:** ao reconstruir as linhas, manter o foco no mesmo índice em vez de voltar ao topo.
- **Direcional:** com a tela aberta, as setas e o D-pad não movem a câmera do combate nem o avatar. No overworld, entrar no grupo `blocks_player_movement` ao abrir e sair ao fechar. No combate, o `_process` da câmera confere se há menu aberto.
- **Botão que abriu a tela:** depois do clique, o foco não fica nele, para o `ui_accept` (Espaço) não disparar de novo. Atenção: Espaço também é `toggle_bag` (item adiado).
- **Ciclo de vida:** a tela fecha sozinha quando a luta começa ou termina, e quando outra tela de prioridade maior abre (troca obrigatória, bolsa).
- **Camada e largura:** respeitar a tabela de camadas acima e recalcular a largura a cada abertura, nunca uma vez só.
- **Testes:** cobrir foco inicial, anel (o primeiro e o último dão a volta), `ui_cancel` e devolução do foco. Comparar textos com literais em pt_BR, nunca `tr(chave)` com `tr(chave)`.

**Tela por cima de outra (retro do Epic 3: problema em 4 de 5 stories)**

Vale para toda tela, banner ou aviso que abre sobre outra UI (combate, bolsa, estação, mapa).
- **Mouse:** o fundo da tela de cima é um `Control` com `MOUSE_FILTER_STOP` cobrindo a área toda. Sem isso, o clique cai na grade ou nos botões de baixo e nunca vira `_unhandled_input` (caso do banner da 3.5). O clique que fecha é tratado no `gui_input` desse fundo. A roda do mouse não fecha nada.
- **Teclado:** a tecla que confirma ou fecha uma tela de cima é lida no `_input`, antes da GUI, com `set_input_as_handled()`. Ao abrir, chamar `get_viewport().gui_release_focus()` (ou dar foco a um item da própria tela), para o Enter não apertar o botão com foco embaixo.
- **Abrir:** só abrir se nenhuma outra tela estiver aberta. O overworld já confere isso (`_can_open_station`/`_station_ui_open`). Teclas de debug e atalhos (N, G, H, E) também respeitam essa regra.
- **Base comum:** `scenes/common/modal_screen.gd` (`ModalScreen`, Story 4.7) aplica estas regras e as do guia de foco: fundo STOP que escurece, teclas no `_input` (gancho `_handle_input`), `ui_cancel` e clique direito em `_on_cancel()`, grupo `blocks_player_movement`, foco guardado e devolvido, `make_button()` e `link_focus()`. Telas novas herdam dela (`extends "res://scenes/common/modal_screen.gd"`). As antigas (bolsa, quiz, escolha da criatura, estações) migram quando forem mexidas.
- **Testes:** o headless não faz picking de mouse na GUI: `gui_get_hovered_control()` fica nulo com `push_input` e com `Input.parse_input_event`. Testar o filtro STOP e o `gui_input` do fundo, e as teclas pelo `get_viewport().push_input`, nunca chamando o handler direto. O clique de verdade entra no teste manual.

### Performance Rules

- Meta: **≤ 16,6 ms por frame** no combate de 20×20 com 5 unidades e luzes Lit, e no overworld.
  Carregamento de até 20 s. Máquina de referência: Core 2 Quad 2,7 GHz, 4 GB, GTX 660.
- A grade é redesenhada por evento (`_refresh_grid_ui()` depois de uma ação ou turno), nunca em `_process`.
  Ela percorre até 400 células e, no host, dispara RPC: não chamar várias vezes por ação.
- No máximo 2 `LitPointLight2D` com sombra ao mesmo tempo; não ligar sombra em luz decorativa.
- [ALVO] Sprites em atlas; dados de região carregados ao entrar nela; o `ContentDB` carrega no boot.
- Sem object pooling (a escala não exige). `_unit_at` com busca linear está ok até ~8 unidades.
- RPC unreliable a cada frame sem payload pesado; estado pesado vai em RPC reliable pontual.
- Não ler save do disco por frame (ex.: `slot_summary()`).
- Nada de log em caminho quente; no máximo DEBUG, com guarda.

### Code Organization Rules

**Estrutura** [ALVO] (mover arquivos **só pelo editor do Godot**, para preservar os `.uid`, um épico por vez)
- `resources/` = TIPOS de dado (`Resource`) + helpers de dado. Sem regra de jogo.
- `systems/` = LÓGICA sem UI (combat, calendar, story, social, quests, economy, eggs, progression,
  exploration, trials, save, net). **Nunca** importa `scenes/`.
- `scenes/` = apresentação. Observa os sistemas por sinal e envia comandos.
- `data/` = INSTÂNCIAS de conteúdo (`<id>.tres`, `.dialogue`, `balance.tres`, localização). Sem script.
- `assets/` = arte, áudio e fontes. `tests/` espelha `systems/`. `common/` = autoloads e utilitários.
- Só `systems/save/` toca em `user://saves`. Só `systems/net/` conhece o Steam.
- [ATUAL] Os `.tres` de exemplo ficam junto da classe em `resources/<conceito>/` (`exemplo_<nome>.tres`).

**Naming**
- Classes em inglês, PascalCase; `Data` para Resource de dado e `State` para estado salvo. Arquivo em
  snake_case com o mesmo nome.
- Ids de conteúdo: `StringName` em snake_case ASCII (`&"tessalia_ceres"`), iguais ao nome do arquivo.
- Enums: valores em UPPER_SNAKE sem acento; novo valor **sempre no fim** (eles são salvos como int).
- Privados com `_`; RPCs com `rpc_`; chaves de tradução no formato `DOMINIO.CHAVE` (`NPC.TEO.GREETING`).
- Tipagem estática em tudo (`:=`, retornos tipados, `Array[T]`). Tab, UTF-8, LF.
- Campo de ajuda só leitura no Inspector: `@tool` + getter computado + setter vazio.
- Comentários `##` em português explicando o PORQUÊ; atualizar o comentário ao mudar o comportamento.
  Commits em português no imperativo.

**Combate** [ALVO] (decisão D2)
- Toda ação, seja do jogador, do aluno, da IA ou remota, é um **comando `Dictionary`** enviado por
  `CombatController.submit()`. A view não aplica regra.
- As regras ficam em `CombatRules` (static, puro). O estado efêmero fica em `CombatState`/`CombatUnit`,
  **nunca** no `CreatureData`.
- Reação do aluno: a skill declara `trigger: StringName`; o `ReactionSystem` abre a janela (solo: espera;
  PvP: 15 s, do `BalanceConfig`). O botão "Intervir" enfileira o comando para o próximo ponto de
  interrupção. Vários gatilhos no mesmo evento abrem uma janela só.
- Máquinas de estado explícitas (enum + transições permitidas + `assert`), sem flags soltas.

### Testing Rules

- [ALVO] **gdUnit4** só para funções puras e serviços sem nó (regras de combate, XP, amizade, calendário,
  migração de save). A UI não é testada automaticamente.
- Os testes espelham `systems/` (`tests/systems/combat/test_combat_rules.gd`, com `extends GdUnitTestSuite`).
- Teste com dado chama `Dice.set_seed(n)` (ou `Dice.begin_combat(n)`) antes.
- Rodar os testes de regra pela CLI do gdUnit4 antes de commitar uma mudança de regra: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests` (sem janela, por isso o `--ignoreHeadlessMode`; relatórios em `reports/`, ignorada no git).
- [ALVO] O `Log` grava em `user://logs/game/latest.log` (os `godot*.log` do engine ficam em `user://logs`).
- Lógica nova de regra vai em função pura e testável, nunca presa a nó de UI.
- Ao mudar o combate, testar manualmente os 3 modos: solo, host e cliente (2 instâncias).
- Ao entregar algo não testado em execução, dizer isso explicitamente.

### Platform & Build Rules

- PC Windows, distribuído pelo **Steam**. [ALVO] Export preset Windows Desktop x86_64 (criado no E10).
  Addons de desenvolvimento ficam fora do export. Não criar presets nem CI antes disso sem pedir.
- [ATUAL] Rede ENet LAN, porta 8910, 1 cliente. [ALVO] `SteamMultiplayerPeer`, com quem cria o lobby como
  host. Dev com AppID 480. Identidade pelo SteamID.
- O cliente **nunca** rola dado nem muda estado; ele envia comandos, e o host valida e executa pelas mesmas
  funções do solo.
- O RPC leva só tipos primitivos (int, String, Array, Dictionary), nunca `Resource`. Nós com RPC têm nome
  determinístico igual nos dois peers (`Player<id>`, `Combat`). No cliente, `get_peers()` inclui o host:
  deduplicar.
- O layout da HUD usa o tamanho do viewport (stretch `canvas_items`/`expand`), não pixels fixos.
- [ALVO] Pixel art com filtro *nearest*, snap 2D e escala inteira a partir de 640×360.
- [ALVO] Preferências do jogador em `user://settings.cfg` (`ConfigFile`). Saves em
  `user://saves/slot_N.json`.
- Não depender de hover como única forma de ver informação (Android é um alvo futuro).

### Critical Don't-Miss Rules

**Dados e save**
- [ATUAL] O save é `.tres` com `ResourceSaver`. [ALVO] JSON versionado (`save_version`, migrações
  `migrate_vN_to_vN+1`, `to_dict`/`from_dict`). O conteúdo entra no save **só por id**, nunca embutido.
- Criatura de `.tres` usada como inimigo ou spawn: sempre `duplicate(true)` ([ALVO] pelo
  `CreatureFactory`). Exceção intencional: no solo, o time do jogador é o próprio `tamed_creatures`.
- Item vindo do save é comparado por `resource_path` ([ALVO] por id), nunca por referência.
- O pool selvagem é `BalanceConfig.wild_species_pool` (ids do `ContentDB`, espécies em
  `data/species/<id>.tres`); criatura nova só pela `CreatureFactory` (Story 1.11). As constantes de
  grid estão duplicadas em `IsoGrid` e em `main.gd`.
- [ALVO] Nunca `load("res://...tres")` espalhado: usar `ContentDB.<tipo>(id)`.
- [ALVO] Números de balanceamento ficam no `BalanceConfig` (curva de XP, limiares de amizade, carta dos
  pais, janela de reação, penalidade de desconexão). Nada de número mágico. Os bônus de raça e os dados de
  classe são conteúdo em `data/races/` e `data/classes/` pelo `ContentDB` (decisão da Story 2.1).

**Combate**
- Todo dano passa por `_deal_damage` / `CombatRules` (respeita Ressurreição, Sobrevida e Portal do Fim).
  Nunca `vida.modify(-x)` direto.
- Ação de turno termina em `_end_action()`. Ações bônus (bolsa: item ou troca) não encerram o turno.
- Naturais: 1 = falha crítica (o alvo ganha um ataque garantido e o custo é gasto); 20 = crítico ×2 **sem**
  gastar o custo.
- Efeito negativo: no máximo 1 por alvo (o novo substitui o anterior). Guardas empilham.
- Distância de Chebyshev. Bloqueio de célula por `_is_movement_blocked` (inclui buracos fora de
  `valid_cells`); `_is_valid_cell` só checa a caixa da arena.
- Dois sistemas de efeito coexistem (`EffectData` com 7, `EffectCatalog` com 64): não remover o antigo.
- Efeito novo **não** altera campo do `CreatureData`; usar estado em `CombatUnit`.
- Feature de combate ainda não sincronizada na rede fica desabilitada fora do modo solo, em vez de
  dessincronizar.
- Dados só via `Dice`: o combate usa o RNG próprio (`Dice.roll`, `range_i`, `chance`, `shuffle`…), com
  seed por combate no host (`Dice.begin_combat`, `forced_seed` no combate para repetir); o overworld usa
  `Dice.world`. Proibido `randi()`/`randf()`/`Array.shuffle()`/`pick_random()` fora do `Dice`.

**Texto e localização**
- [ATUAL] Textos sem acento direto no código. [ALVO] Todo texto para o jogador passa por `tr("CHAVE")`,
  com acentos, em PT-BR, EN e IT. Os nomes italianos de lugar não se traduzem. Nenhuma string literal em UI
  nova.

**Erros e log**
- Erro esperado: a função retorna `Error` ou `{ok, value, error}`. Erro de programação: `assert` +
  `push_error`. O jogo nunca fecha por erro recuperável.
- [ALVO] `Log.<nível>("categoria", msg)`. Categorias fixas: combat, net, save, story, calendar, content,
  ui, audio.
- [ALVO] Ferramentas de debug (F1 console, F3 overlay, combate de debug) só com `OS.is_debug_build()`.

**Regras do Son of History**
- Valores de `DamageType`, `EffectCatalog`, `EffectLevelScaling` e das Guardas vêm do autor; algumas são
  interpretações provisórias. Não "corrigir" regra estranha sem confirmar com o usuário.
- `CreatureType` → [ATUAL] a matriz 11×11 entra no dano (×1,5 / ×0,5 / 0 imune) em todo golpe de criatura,
  pelo melhor tipo do atacante (`CreatureType.attack_multiplier`, `CombatRules.resolve_damage`). Fraqueza
  arcana = ×2 sem reflexo.

---

## Usage Guidelines

**For AI Agents:**

- Read this file before implementing any game code
- Follow ALL rules exactly as documented
- When in doubt, prefer the more restrictive option
- Update this file if new patterns emerge

**For Humans:**

- Keep this file lean and focused on agent needs
- Update when technology stack changes
- Review quarterly for outdated rules
- Remove rules that become obvious over time

Last Updated: 2026-11-29
