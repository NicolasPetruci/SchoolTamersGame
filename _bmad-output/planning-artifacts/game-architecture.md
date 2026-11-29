---
title: 'Game Architecture'
project: 'School Tamers'
date: '2026-11-29'
author: 'Nicolas'
version: '1.0'
stepsCompleted: [1, 2, 3, 4, 5, 6, 7, 8, 9]
status: 'complete'
engine: 'Godot 4.7.2'
platform: 'PC Windows (Steam)'

# Source Documents
gdd: '_bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md'
epics: '_bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/epics.md'
brief: null
narrative: '_bmad-output/planning-artifacts/narrative-design.md'
brownfield: ['_bmad-output/project-context.md', 'docs/architecture.md', 'docs/combat-system.md', 'docs/data-models.md', 'docs/source-tree-analysis.md', 'docs/component-inventory.md', 'docs/asset-inventory.md']
---

# Game Architecture

## Executive Summary

School Tamers continua no **Godot 4.7.2 com GDScript**. O `combat.gd` monolítico se divide em regras
puras, estado e controlador, com comandos serializáveis e uma janela de reação para o aluno. Serviços em
autoload cuidam do calendário, da história, da amizade, das missões e da economia, e o conteúdo vive em
dados referenciados por id, com save JSON versionado. O PvP usa Steam (GodotSteam + `SteamMultiplayerPeer`,
com um cliente como host), o diálogo usa o Dialogue Manager 4 e as regras puras são testadas com gdUnit4.

**Estrutura:** híbrida por domínio (`resources/`, `systems/`, `scenes/`, `data/`, `assets/`), com 18 sistemas centrais.
**Padrões:** 4 novos e 5 padrão. **Pronto para:** a fase de épicos e histórias, depois de 3 spikes conhecidos.

## Document Status

This architecture document was created through the GDS Architecture Workflow.

**Steps Completed:** 9 of 9 (Complete)

---

## Project Context

### Game Overview

**School Tamers**: RPG de criação de monstros com combate tático por turnos em grade isométrica,
regido por d20 (sistema Son of History). O aluno de uma escola numa ilha voadora cria criaturas
a partir de ovos e as apoia em combate com 1 ação por rodada, inclusive como reação fora do turno.
O ano letivo tem 4 mapas, regiões que fecham para sempre e uma história fixa (Kishōtenketsu) com
beats em dias fixos do calendário.

### Technical Scope

**Platform:** PC Windows (teclado/mouse e controle). Android fica fora da v1.0.
**Genre:** RPG (primário) + Turn-Based Tactics (combate).
**Project Level:** alta complexidade, dev solo, base brownfield (protótipo Godot 4.7 + GDScript
com combate completo).

### Core Systems

| Sistema | Complexidade | Estado hoje | Referência no GDD |
|---|---|---|---|
| Combate tático em grade (d20, 25 danos, 64 efeitos, terreno, IA) | Alta | Existe, monolítico (`combat.gd`, ~3.400 linhas) | Turn-Based Tactics, M1 |
| Aluno no combate (ação a qualquer momento, reações com gatilho) | Alta | Não existe | M1, pilar 3 |
| Ovos, chocagem, incubadoras (11), adornos, estábulo, time de 3 | Média | Não existe | M2 |
| Calendário (dia, 3 períodos, semana, quadrimestre), aulas sorteadas, cota, advertências | Alta | Não existe | Core Loop, M4 |
| Agendador de beats e cutscenes no motor (dia + período) | Média | Não existe | Narrativa |
| Diálogo como dado (variantes por ambição e raça, escolhas que valem pontos) | Alta | Só um diálogo Sim/Não do curandeiro | M3, Narrativa |
| Amizade 1–7, missões de grau, 7 tipos de missão, estados de missão | Média | Não existe | M3 |
| Exploração: 2 ecossistemas por região, encontros escondidos por período, ninhos, drop de ovo | Média | Overworld 12×12 com monstros visíveis | M3, Level Design |
| Provação (xamã + criatura alfa, maestria, repetição semanal, pontos) | Média | Não existe | M4 |
| Economia: moedas, mesada, carta dos pais, lojas, aluguel | Baixa | Inventário básico | Economy |
| Progressão: aluno 1–15, criatura 1–30 (curva nova), skills 10/4 | Média | Criatura 1–30 linear | Progression |
| Criação do aluno (classe, raça com bônus, ambição) | Baixa | Não existe | Character System |
| PvP rankeado online (matchmaking, ligas, combate sincronizado) | **Muito alta** | LAN ENet 1 host + 1 cliente, combate simplificado | M5 |
| Save (3 slots, só na escola, guarda tudo) | Média | `Resource` inteiro via `ResourceSaver` | Technical Specs |
| Localização PT-BR / EN / IT | Média | Nenhuma; textos sem acento no código | Narrativa (Produção) |
| Render isométrico 32×16, sprites 16×16, iluminação Lit com tocha | Média | Tiles 64×32 por código, Lit 1.1.2 | Art Direction |
| Áudio por período + trilhas de combate, Provação e PvP | Baixa | Nenhum | Audio |
| Entrada unificada (teclado/mouse e controle em todo o combate) | Média | Só mouse/teclado | Controls |

### Technical Requirements

- **Desempenho:** 60 FPS estáveis no overworld e no combate com arena de 20×20, na máquina mínima de
  referência (requisitos mínimos do Moonlighter, a fixar aqui na arquitetura).
- **Carregamento:** até 20 s para abrir o jogo, carregar um save ou entrar numa região.
- **Rede:** PvP 1v1 online com matchmaking. O modelo de rede ainda não foi definido; o GDD deixou
  essa decisão para a arquitetura.
- **Save:** local, 3 slots, sem proteção contra trapaça na v1.0 (decisão consciente).
- **Entrada:** todo o combate, inclusive as reações, tem que ser jogável só com o controle.
- **Conteúdo como dado:** cerca de 29 a 41 mil palavras na v1.0, em 3 idiomas. Diálogo, beats e
  cutscenes ficam separados do código.

### Complexity Drivers

**Alta complexidade:**
1. **PvP online:** sair de LAN para matchmaking pela internet e sincronizar o combate completo,
   incluindo efeitos, guardas, reações fora de turno, terreno e troca.
2. **Reações do aluno fora do turno:** gatilhos disparados por eventos do combate ("errou um
   ataque", "usou Técnica", "acertou 2 vezes seguidas") e uma ação ativa a qualquer momento. Isso pede
   um barramento de eventos de combate e uma janela de interrupção, compatível com a rede.
3. **Desmontar o `combat.gd`:** regras, UI, IA e rede estão no mesmo arquivo. Isso é pré-requisito
   para o aluno no combate, para o PvP e para testar as regras.
4. **Calendário e agendamento:** dias, períodos, aulas sorteadas e beats fixos, tudo em
   convivência e persistido no save.

**Elementos novos (sem padrão pronto):**
- A janela de reação do aluno, que pode ser usada a qualquer momento e funcionar online.
- O modificador de amizade por raça e ambição, e as variantes de fala por marcador.
- As regiões que fecham para sempre: o conteúdo e as missões expiram por data.

### Technical Risks

- **Escopo da v1.0 para dev solo**, que o próprio GDD aponta como risco: PvP online, 20 espécies com
  sprite de macho e fêmea, 11 incubadoras, 8×4 visuais do aluno e 3 idiomas.
- **Serviço de matchmaking:** é dependência externa, com custo e infraestrutura ainda indefinidos.
- **Trapaça no PvP:** como o save local é a fonte do time, é possível editar o save. Aceito
  conscientemente na v1.0.
- **Save por `Resource` completo:** é sensível a renomear ou reordenar campos e enums, e o volume
  vai crescer com o calendário, as missões e as amizades.
- **Arte gerada por código hoje:** a troca para spritesheets 16×16 e tiles 32×16 muda o pipeline de
  render.
- **Regras do SoH ainda em aberto:** B18, B19 e B20, além de interpretações provisórias no código.
- **Sem testes nem CI:** a regra atual do projeto é não adicionar um framework de testes sem pedir.

---

## Engine & Framework

### Selected Engine

**Godot 4.7.2** (linha estável 4.7, versão de manutenção), GDScript tipado.

**Rationale:**
- **Brownfield:** o protótipo de combate completo já existe em Godot 4.7.
- **Encaixe com o jogo:** a engine é forte em 2D isométrico em pixel art, é gratuita e de código
  aberto, e serve bem a um dev solo.
- **Multiplayer:** tem rede de alto nível nativa (`MultiplayerAPI`, ENet, WebRTC e WebSocket), base
  para o PvP.
- **Localização:** tem localização nativa (`TranslationServer`, com CSV ou gettext `.po`), necessária
  para PT-BR, EN e IT.
- **Futuro:** a 4.7 trouxe exportação para Android estável, útil para o pós-v1.0.

**Versão:** atualizar o projeto para a **4.7.2** (decidido; só correções, sem incompatibilidades
conhecidas) e fixar em 4.7.x. Nenhuma troca de versão menor (4.8) durante a v1.0 sem uma decisão
registrada.

### Project Initialization

Não se aplica: o projeto é brownfield. Não há template inicial. A reorganização do projeto existente
é tratada nos passos 6 (Estrutura) e 7 (Padrões).

### Engine-Provided Architecture

| Componente | Solução | Notas |
|---|---|---|
| Rendering | Renderer 2D (CanvasItem); hoje em Forward Plus, D3D12 no Windows | O renderer (Forward Plus ou Compatibility) é decisão do passo 4, porque o alvo é máquina modesta |
| Iluminação 2D | Addon Lit 1.1.2 (terceiro) | Já integrado; é global e ignora `CanvasLayer` |
| Física | Física 2D padrão (colisão no overworld) | O combate é por grade lógica, sem física |
| Áudio | `AudioServer`, com barramentos e `AudioStreamPlayer` | Faltam os barramentos (Música, SFX, UI) |
| Input | Input Map, com ações por teclado, mouse e controle | Todo controle novo vira ação no Input Map |
| Cenas | `SceneTree`, `change_scene_to_file` e autoloads | O combate é um overlay sobre o overworld, não uma troca de cena |
| Serialização | `Resource` com `ResourceSaver`/`ResourceLoader` (`.tres`) | Base do save atual |
| Localização | `TranslationServer` (CSV ou `.po`) | Ainda não usado |
| Rede | `MultiplayerAPI` (`@rpc`, ENet hoje) | Só LAN hoje |
| Build | Export templates do Godot | Ainda não há `export_presets.cfg` |

### Remaining Architectural Decisions

1. **Modelo de rede do PvP:** autoridade (servidor dedicado, host-cliente ou lockstep determinístico),
   transporte e serviço de matchmaking e ligas.
2. **Arquitetura do combate:** como desmontar o `combat.gd` (regras puras, estado, UI, IA, ponte de
   rede) e o barramento de eventos para as reações do aluno.
3. **Estado do jogo e calendário:** onde vivem o dia, o período, a semana, as advertências, as missões
   e as amizades, e como os beats são agendados.
4. **Formato do diálogo e das cutscenes como dado:** sistema próprio ou addon; variantes por marcador;
   integração com a localização.
5. **Save:** versionamento e migração do formato, e o que entra no save.
6. **Pipeline de render e arte:** `TileMapLayer` isométrico 32×16, atlas de sprites 16×16 e o renderer.
7. **Conteúdo como dado:** espécies, itens, skills, aulas, NPCs e missões, com formato e validação.
8. **Testes:** adotar ou não GUT ou gdUnit4 para as regras puras (hoje é proibido sem o seu pedido).
9. **Entrada:** foco e navegação por controle no combate e nos menus.
10. **Áudio:** barramentos e transição de faixa por período.
11. **Desempenho:** o orçamento de 60 FPS no 20×20 e a máquina de referência.

### Development Environment: AI Tooling (MCP)

Decidido incluir:

| MCP | Repo | Uso | Requisitos |
|---|---|---|---|
| **GoPeak** | HaD0Yun (Gopeak-godot-mcp / Doyunha-Gopeak), MIT | Mais de 95 ferramentas: cenas, GDScript com LSP, depuração (DAP), captura de tela, injeção de input e inspeção em runtime | Godot 4.x, Node.js 18+; plugins `godot_mcp_editor` (cenas e recursos) e `godot_mcp_runtime` (runtime e screenshots) no projeto |
| **Context7** | upstash/context7, Apache-2.0 | Documentação atual do Godot 4.7 para os agentes | Node.js (npx) |

**Setup:**
- `npx -y gopeak` (conferir no README do GitHub a forma atual de instalação, npm ou Bun 2.4.0).
- `claude mcp add context7 -- npx -y @upstash/context7-mcp`.
- Os plugins do GoPeak entram em `addons/`. São ferramenta de desenvolvimento: ficam fora do build de
  exportação.

---

## Architectural Decisions

### Decision Summary

| # | Categoria | Decisão | Versão | Justificativa |
|---|---|---|---|---|
| D1 | Rede / PvP | **Steam**: GodotSteam (lobbies + Steam Networking com relay da Valve) e `SteamMultiplayerPeer`, com um cliente como host | GodotSteam 4.17 (Steamworks SDK 1.63+); suporte à 4.7 a confirmar em spike | Relay gratuito e rede robusta; mantém os `@rpc` e o modelo atual de host autoritativo. Escolha do designer |
| D2 | Combate | Desmontar o `combat.gd` em regras puras, estado, controlador, IA, view e ponte de rede; comandos serializáveis; barramento de eventos; janela de reação | — | Pré-requisito para as reações do aluno, o PvP e os testes |
| D3 | Estado | `GameState` + serviços em autoload (Calendar, StoryDirector, Quests, Friendship, Economy); estado em sub-recursos do `PlayerData`; máquina de modos de jogo | — | Lógica separada do dado salvo; sinais desacoplam os sistemas |
| D4 | Diálogo | **Dialogue Manager 4** (nathanhoad) | 4.x (mínimo Godot 4.6); suporte à 4.7 a confirmar em spike | Script de texto leve e sem estado, com condições, mutações e exportação para tradução |
| D5 | Save | `Dictionary` versionado em JSON, com migrações, `to_dict`/`from_dict` e conteúdo por id | — | Robusto à refatoração; mesmo formato do time no PvP; não carrega scripts embutidos |
| D6 | Render | `TileMapLayer` isométrico 32×16, sprites 16×16 em atlas, filtro *nearest*, escala inteira a partir de 640×360; renderer **Compatibility** se o Lit funcionar nele, senão Forward+ | Godot 4.7.2 | Caber na GTX 660 (mínimo do Moonlighter) |
| D7 | Conteúdo | `Resource`s com id em texto estável e registro `ContentDB`, mais um validador no editor | — | Conteúdo fora do código; referências estáveis entre o save e o PvP |
| D8 | Testes | **gdUnit4 6.x**, só para regras puras | 6.2.0 (feito para Godot 4.5+) | Autorizado pelo designer; revoga a regra "sem framework de testes" |
| D9 | Localização | `TranslationServer` com chaves; CSV para a UI e exportação do Dialogue Manager para as falas; fonte com acentos | — | PT-BR, EN e IT; revoga a regra "textos sem acento" |
| D10 | Entrada | Ações no Input Map com controle; navegação por foco; cursor de grade; botão "Intervir"; prompt de reação com 1 botão | — | Requisito do GDD: combate jogável só com controle |
| D11 | Áudio | Barramentos Master, Música, SFX e UI; `MusicDirector` com crossfade por período e por contexto | — | Padrão proposto, não discutido |
| D12 | IA | Manter as regras atuais; script de prioridades para a criatura alfa; sem behavior tree | — | Padrão proposto, não discutido |

**Verificação de versões (2026-11-29):**
- **Godot:** 4.7.2 estável.
- **GodotSteam:** 4.17 (Steamworks SDK 1.63+); o build para a 4.7 não foi confirmado.
- **Dialogue Manager:** 4.x exige Godot 4.6+; o suporte à 4.7 não foi confirmado.
- **gdUnit4:** 6.2.0 (2026-07-30), para Godot 4.5+.

### Networking (D1: Steam)

- **Transporte:** `SteamMultiplayerPeer` no lugar do `ENetMultiplayerPeer`. Os `@rpc` existentes continuam
  valendo. O LAN atual sai, porque o GDD substitui o coop pelo PvP.
- **Matchmaking:** lobbies do Steam com metadados `league` e `version`. A busca filtra pela mesma liga e
  pela mesma versão do jogo, e afrouxa para ligas vizinhas depois de um tempo de espera.
- **Autoridade:** quem cria o lobby é o host. Ele rola os dados e executa as regras, e o cliente só envia
  comandos, como no modelo atual. O host pode trapacear; o GDD aceita isso conscientemente na v1.0.
- **Time na partida:** cada jogador envia o próprio time como `Dictionary` (D5), com conteúdo por id. O
  host valida que os ids existem no `ContentDB` e que os valores estão dentro dos limites das regras.
- **Ligas:** a pontuação (vitória: 1d10 + sequência; derrota: −1d20) é calculada pelo host e mostrada aos
  dois jogadores. Cada um grava os próprios pontos num **leaderboard do Steam** (`ForceUpdate`), e a liga
  sai da faixa de pontos. A promoção (100 pontos + 3 vitórias seguidas) fica em Steam Stats e numa cópia
  no save.
- **Dependências:** conta Steamworks (taxa de app do Steam) e lançamento no Steam. No desenvolvimento,
  usar o AppID de teste 480 (Spacewar).
- **Riscos:** o build do GodotSteam para o Godot 4.7 precisa de **spike antes do E8**. O jogo fica preso
  ao Steam (outras lojas exigiriam outro transporte).

### Combat Architecture (D2)

| Módulo | Responsabilidade |
|---|---|
| `CombatRules` (static, puro) | Acerto, dano, modificadores, efeitos, críticos. Testável, sem nós |
| `CombatState` | Unidades, iniciativa, rodada, grade, terreno. Serializável para a rede |
| `CombatController` | Fluxo de turno, aplica comandos, emite eventos, abre a janela de reação |
| `CombatEvents` | Sinais tipados: `attack_missed`, `technique_used`, `hit_landed`, `unit_fell`, `turn_started` etc. |
| `ReactionSystem` | Liga os gatilhos das skills do aluno aos eventos; janela de reação (solo: espera; PvP: até 15 s) |
| `CombatAI` | Decide o comando dos inimigos; alfa com prioridades próprias |
| `CombatView` | Grade, HUD, câmera, input e prompts. Só lê o estado e envia comandos |
| `CombatNetBridge` | Leva comandos do cliente ao host e o estado do host ao cliente |

**Comandos:** `{type, actor, target, cell, skill_id, ...}`, sempre em `Dictionary`. A IA, o jogador
local, o aluno e o cliente remoto produzem comandos do mesmo jeito.

**"Intervir a qualquer momento":** pontos de interrupção antes e depois de cada comando resolvido.

### State Management (D3)

- `GameState.player: PlayerData` (raiz salva) com sub-recursos `CalendarState`, `StoryState`,
  `QuestState`, `FriendshipState`, `EconomyState`, `StudentData`.
- Autoloads de serviço sem estado próprio: `Calendar`, `StoryDirector`, `Quests`, `Friendship`, `Economy`.
- `GameMode` (máquina de estados): Overworld, Combat, Dialogue, Cutscene, Menu. Só um modo controla o
  input por vez.

### Data Persistence (D5)

- **Formato:** `user://saves/slot_N.json`, com `{save_version, saved_at, player: {...}}`.
- **Migração:** uma função por versão, `migrate_vN_to_vN+1(dict)`.
- **Conteúdo:** os dados de conteúdo nunca vão para o save, só os ids (`species_id`, `item_id`).
- **Saves do protótipo:** os `.tres` atuais não serão migrados, porque o protótipo não tem jogadores.

### Asset Management (D6, D7)

- **Carregamento por cena:** os dados de cada região são carregados ao entrar nela, e o `ContentDB` é
  carregado no início, porque é pequeno. Meta de 20 s ou menos.
- **Pixel art:** filtro *nearest*, `snap_2d_transforms_to_pixel` ligado e janela com escala inteira.

### Architecture Decision Records

- **ADR-01 (D1): Steam em vez de Nakama.** O designer prefere o ecossistema Steam (relay gratuito) e
  aceita a dependência do Steam e o risco de compatibilidade a validar.
- **ADR-02 (D5): Save em JSON.** Troca a conveniência do `ResourceSaver` por robustez a mudanças de
  esquema e por compatibilidade com a rede.
- **ADR-03 (D8): Testes adotados.** Revoga a regra do project-context, por decisão explícita do designer.
- **ADR-04 (D9): Textos com acento e localizados.** Revoga a regra "textos sem acento".
### Deployment & Identity (L7)

- **Build:** export preset **Windows Desktop (x86_64)**, criado no épico E10. Os addons de
  desenvolvimento ficam fora do export.
- **Distribuição:** Steam, enviado pelo SteamPipe. No desenvolvimento, usar o AppID 480 (Spacewar).
- **Identidade:** o **SteamID** identifica o jogador no PvP e nas ligas. Não há login próprio nem servidor
  de contas.
- **Saves:** continuam locais (3 slots). Steam Cloud fica fora da v1.0 [pode ser ligado depois sem mudar
  o formato].

### Performance Budget (L4)

| Meta | Valor | Como medir |
|---|---|---|
| Frame no combate | ≤ 16,6 ms (60 FPS) com arena de 20×20, 5 unidades e luzes Lit | Profiler do Godot + monitor no overlay F3 |
| Frame no overworld | ≤ 16,6 ms com o ecossistema inteiro carregado | Idem |
| Carregamento | ≤ 20 s para iniciar, carregar save ou entrar em região | Timer no `Log` (INFO) |
| Máquina de referência | Mínimo do Moonlighter: Core 2 Quad 2,7 GHz, 4 GB RAM, GTX 660 | Teste manual no E10 |

**Regras:**
- A grade só é redesenhada quando algo muda, nunca em `_process`.
- No máximo 2 `LitPointLight2D` com sombra ao mesmo tempo.
- Atlas de sprites em vez de texturas soltas.
- Dados de região carregados ao entrar nela.

---

## Cross-cutting Concerns

Estes padrões valem para TODOS os sistemas e são obrigatórios em toda implementação.

### Error Handling

**Strategy:** o GDScript não tem exceções, então:
- **Erro de programação** (estado impossível): `assert()`, que só dispara em build de debug, mais
  `push_error()`.
- **Erro esperado** (arquivo, rede, conteúdo): a função retorna `Error` ou um `Dictionary` de resultado
  `{ok: bool, value, error: String}`. Quem chama decide o que fazer. Nunca falhar em silêncio.
- **O jogo nunca fecha** por erro recuperável. O jogador vê uma mensagem curta e localizada; o detalhe
  vai para o log.

**Error Levels:**
- **Crítico:** save corrompido, conteúdo com id inexistente. O sistema degrada com segurança: o slot
  aparece como "corrompido" e o backup `.bak` é oferecido; o id inválido é ignorado com aviso.
- **Recuperável:** queda de rede no PvP, timeout da janela de reação (a reação é pulada).
  - Quem desconecta perde **20 pontos fixos** de liga e a sequência de vitórias zera.
  - **O oponente não ganha pontos**, e a sequência dele não muda [ASSUMPTION].
  - Os pontos do desconectado são aplicados pelo próprio cliente na próxima vez que ele abrir o jogo.
- **Aviso:** valor fora da faixa esperada, que é corrigido para o limite (*clamp*) e registrado.

**Example:**

```gdscript
func load_slot(slot: int) -> Dictionary:
	var path := "user://saves/slot_%d.json" % slot
	if not FileAccess.file_exists(path):
		return {ok = false, error = "save.not_found"}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data == null:
		Log.error("save", "JSON inválido no slot %d" % slot)
		return {ok = false, error = "save.corrupted"}
	return {ok = true, value = SaveMigrator.migrate(data)}
```

### Logging

**Format:** `[HH:MM:SS.mmm][NÍVEL][categoria] mensagem` em texto puro.
**Destination:** console e `user://logs/game/latest.log` (subpasta própria, porque o Godot grava os logs dele em `user://logs`), guardando os 5 últimos arquivos. Se outra instância do jogo estiver com o `latest.log` aberto, a nova usa `latest_<pid>.log`.

**Log Levels:**
- **ERROR / WARN:** sempre, inclusive em release.
- **INFO:** marcos (troca de modo, save, início e fim de combate, beat disparado).
- **DEBUG:** só em build de debug (`OS.is_debug_build()`).
- **Categorias fixas:** `combat`, `net`, `save`, `story`, `calendar`, `content`, `ui`, `audio`.
- **Caminhos quentes** (`_process`, laços da grade): sem log, ou só DEBUG com uma guarda antes.
- **Rolagens de dado:** o log que o jogador vê é UI do jogo, não o `Log`.

**Example:**

```gdscript
Log.info("story", "Beat %s disparado (dia %d, %s)" % [beat.id, Calendar.day, Calendar.period_name()])
```

### Configuration

**Approach:** separar por tipo.
- **Constantes de regra:** `static const` em classes de regra (`CombatRules`, `DamageType`).
- **Valores de balanceamento:** `Resource` `BalanceConfig` (`res://data/balance/balance.tres`). Inclui a
  curva de XP, os limiares de amizade, os bônus por raça, o % da carta dos pais, as advertências, a
  janela de reação de 15 s e a penalidade de 20 pontos por desconexão. Os sistemas leem dele; nada de
  número mágico espalhado.
- **Preferências do jogador:** `ConfigFile` em `user://settings.cfg` (volume por barramento, tela
  cheia, idioma, remapeamento de controles). Isso corrige o protótipo, que hoje não persiste as opções.
- **Plataforma:** `project.godot` e export presets.

### Event System

**Pattern:** sinais tipados do Godot em três níveis.
1. **Filho para pai:** sinal direto, como hoje (`finished`, `item_use_requested`).
2. **Dentro do combate:** `CombatEvents`, uma instância por combate (não é global). As reações do aluno
   escutam esses eventos.
3. **Entre sistemas:** autoload `GameEvents`, por exemplo `period_changed`, `beat_triggered`,
   `quest_state_changed`, `friendship_level_changed`, `egg_hatched`, `letter_received`.

O processamento é síncrono. Para depurar, o `GameEvents` guarda os últimos 100 eventos em memória quando
o build é de debug.

**Event Naming:** `snake_case`, no passado, no formato `<objeto>_<verbo no particípio>`. Os parâmetros
são tipados.

**Example:**

```gdscript
# game_events.gd (autoload)
signal period_changed(day: int, period: int)
signal friendship_level_changed(npc_id: StringName, new_level: int)

# emissor
GameEvents.period_changed.emit(day, period)
# ouvinte
GameEvents.period_changed.connect(_on_game_events_period_changed)
```

### Debug Tools

**Available Tools:**
- **Overlay (F3):** FPS, modo de jogo, dia e período, combate atual e seed.
- **Console de dev (F1):** comandos como `period next`, `day set N`, `give item <id> N`,
  `friendship <npc> <nível>`, `beat trigger <id>`, `combat start <species_id...>`, `seed <n>` (preenche o
  `forced_seed` do próximo combate) e `save dump`.
- **Combate de debug:** a tecla C sai e vira o comando `combat start`.

**Activation:** só em build de debug (`OS.is_debug_build()`). As ferramentas não entram no build de
release.

---

## Project Structure

### Organization Pattern

**Pattern:** híbrido por domínio. `resources/` guarda os tipos de dado, `systems/` a lógica, `scenes/` a
apresentação, `data/` o conteúdo e `assets/` os arquivos brutos.

**Rationale:** evolui a estrutura atual sem reescrita. Separa a lógica testável (`systems/`) das cenas
(UI) e o conteúdo (`data/`) do código, como pedem as decisões D2, D7 e D8.

**Migração:** arquivos que mudarem de lugar são movidos **pelo editor do Godot**, que preserva os `.uid`,
e aos poucos, um épico por vez. Ninguém move arquivos em massa fora do editor.

### Directory Structure

```
SchoolTamersGame/
├── project.godot
├── addons/
│   ├── lit/                       # iluminação 2D (terceiro)
│   ├── dialogue_manager/          # D4 (terceiro)
│   ├── godotsteam/                # D1 (GDExtension, terceiro)
│   ├── gdUnit4/                   # D8 (terceiro, só desenvolvimento)
│   └── godot_mcp_*/               # GoPeak (só desenvolvimento, fora do export)
├── common/                        # autoloads e utilitários sem estado de jogo
│   ├── game_state.gd              # GameState (PlayerData ativo)
│   ├── game_events.gd             # GameEvents (sinais entre sistemas)
│   ├── game_mode.gd               # GameMode (Overworld/Combat/Dialogue/Cutscene/Menu)
│   ├── log.gd                     # Log
│   ├── content_db.gd              # ContentDB (registro por id)
│   ├── settings.gd                # Settings (ConfigFile do jogador)
│   ├── music_director.gd          # MusicDirector
│   ├── dice.gd                    # Dice (RNG com seed por combate)
│   ├── iso_grid.gd
│   └── lit_receiver.gd
├── resources/                     # TIPOS de dado (classes Resource); só helpers de dado
│   ├── creature/ attack/ ability/ effect/ effect_catalog/ damage_type/ creature_type/ ...  # (existentes)
│   ├── student/                   # StudentData (classe, raça, ambição, nível, skills 10/4)
│   ├── species/                   # SpeciesData (ecossistema, período, sexo, chocagem, sinergia)
│   ├── egg/                       # EggData, IncubatorData, AdornmentData
│   ├── npc/                       # NpcData (atitudes de raça/ambição, missões de grau)
│   ├── quest/                     # QuestData (tipo, estados, expiração)
│   ├── lesson/                    # LessonData (disciplina, tipo XP/skill, atividade)
│   ├── story/                     # StoryBeatData (dia, período, cena, condições)
│   ├── region/                    # RegionData, EcosystemData (16 espécies por período)
│   ├── equipment/                 # EquipmentData (aluno: 5 slots; criatura: 3 slots)
│   ├── balance/                   # BalanceConfig
│   └── state/                     # CalendarState, StoryState, QuestState, FriendshipState, EconomyState
├── systems/                       # LÓGICA de jogo, sem UI
│   ├── combat/                    # CombatRules, CombatState, CombatController, CombatEvents,
│   │                              # ReactionSystem, CombatAI, commands/
│   ├── calendar/                  # Calendar (autoload), ScheduleGenerator (aulas sorteadas)
│   ├── story/                     # StoryDirector (autoload)
│   ├── social/                    # Friendship (autoload), FriendshipRules
│   ├── quests/                    # Quests (autoload)
│   ├── economy/                   # Economy (autoload), ParentLetters
│   ├── eggs/                      # Hatchery (chocagem, clima/incubadora)
│   ├── progression/               # XpCurve, StudentProgression, RaceBonus
│   ├── exploration/               # EncounterTable, NestSpawner, EggDrop
│   ├── trials/                    # TrialService (Provação: itens off, maestria, repetição semanal, pontos)
│   ├── save/                      # SaveService, SaveMigrator, Serializer (to_dict/from_dict)
│   └── net/                       # SteamService, Lobby/Matchmaking, LeagueService, CombatNetBridge
├── scenes/                        # APRESENTAÇÃO e orquestração de cena
│   ├── main_menu/ options/ save_slots/
│   ├── character_creation/        # classe, raça, ambição, nome
│   ├── school/                    # hub da ilha: salas, incubadoras, estábulo, loja, dormitório...
│   ├── region/                    # overworld de região (TileMapLayer iso), encontros, ninhos
│   ├── combat/                    # CombatView, iso_cell_button, HUD, prompt de reação
│   ├── dialogue/                  # balão/caixa do Dialogue Manager
│   ├── cutscene/                  # executor de cutscene roteirizada por dados
│   ├── lessons/                   # minigames e quizzes das aulas
│   ├── pvp/                       # telas de lobby, liga e resultado
│   ├── ui/                        # componentes reutilizáveis (bolsa, toast, menus)
│   └── debug/                     # overlay F3, console F1 (só debug)
├── data/                          # CONTEÚDO (instâncias), referenciado por id
│   ├── species/ items/ skills/ npcs/ quests/ lessons/ incubators/ adornments/
│   ├── regions/region_1/          # ecosystem_litoral.tres, ecosystem_pazienza.tres
│   ├── story/                     # beats (.tres) e cutscenes
│   ├── dialogue/                  # arquivos .dialogue (Dialogue Manager), por NPC/cena
│   ├── balance/balance.tres
│   └── localization/              # ui.csv (pt_BR/en/it) + traduções de diálogo
├── assets/                        # ARQUIVOS brutos
│   ├── art/ (creatures/ students/ npcs/ tiles/ ui/ portraits/ illustrations/ icons/)
│   ├── audio/ (music/ sfx/ ui/)
│   └── fonts/
├── tests/                         # gdUnit4: espelha systems/ (tests/systems/combat/...)
└── docs/
```

### System Location Mapping

| Sistema | Local | Responsabilidade |
|---|---|---|
| Regras de combate | `systems/combat/combat_rules.gd` | Acerto, dano, efeitos, puro e testável |
| Fluxo de combate e reações | `systems/combat/` | Controller, eventos, janela de reação, comandos |
| UI de combate | `scenes/combat/` | Grade, HUD, câmera, input; só lê o estado e emite comandos |
| Calendário e aulas | `systems/calendar/` + `scenes/lessons/` | Dia e período, cota, advertências / atividades |
| História | `systems/story/` + `data/story/` + `scenes/cutscene/` | Beats por dia e período / roteiro / execução |
| Diálogo | `data/dialogue/` + `scenes/dialogue/` | Falas com variantes / caixa de diálogo |
| Amizade, NPCs e missões | `systems/social/`, `systems/quests/` + `data/npcs/`, `data/quests/` | Regras de pontos e estados / conteúdo |
| Ovos e criaturas | `systems/eggs/`, `resources/egg/`, `data/species/` | Chocagem, incubadoras, adornos |
| Exploração | `systems/exploration/` + `scenes/region/` | Encontros por período, ninhos, drop |
| Economia | `systems/economy/` | Moedas, mesada, carta dos pais, lojas |
| Provação | `systems/trials/` + `CombatAI` (alfa) | Itens desabilitados, maestria, repetição semanal, pontos de Provação |
| Equipamento | `resources/equipment/` + `CombatRules` | Slots do aluno e da criatura; bônus de atributo entram nas regras |
| Ser auxiliado | `CombatController` (comando `side_switch`) + `SpeciesData.rivals` | Selvagem troca de lado por rivalidade ou teste de Carisma |
| Save | `systems/save/` | JSON versionado, migrações |
| PvP | `systems/net/` + `scenes/pvp/` | Steam, lobby, ligas / telas |
| Conteúdo | `common/content_db.gd` + `data/` | Carregamento e validação por id |
| Localização | `data/localization/` | CSV e traduções |
| Debug | `scenes/debug/` | Overlay e console |

### Naming Conventions

#### Files
- Scripts e cenas em `snake_case` com o mesmo nome da classe (`combat_rules.gd`, `school_hub.tscn`).
- Instâncias de conteúdo: `<id>.tres`, com o id em `snake_case` ASCII (`lobo_negro_do_mar.tres`).
- Diálogos: `<npc_id>.dialogue` ou `<beat_id>.dialogue`.
- Arte: `<entidade>_<variação>_<estado>.png` (`lobo_negro_do_mar_f_idle.png`).
- Áudio: `mus_<contexto>.ogg` e `sfx_<evento>.wav`.

#### Code Elements

| Elemento | Convenção | Exemplo |
|---|---|---|
| Classes | PascalCase, em inglês; sufixo `Data` para Resource de dado, `State` para estado salvo | `SpeciesData`, `CalendarState`, `CombatController` |
| Funções e variáveis | snake_case; privados com `_` | `apply_command()`, `_resolve_hit()` |
| Constantes | UPPER_SNAKE | `MAX_TEAM_SIZE` |
| Enums | PascalCase no tipo, valores em UPPER_SNAKE sem acento; novos valores sempre no fim | `Period.MANHA` |
| Sinais | snake_case no passado | `period_changed`, `attack_missed` |
| RPC | prefixo `rpc_` | `rpc_submit_command` |
| Ids de conteúdo | `StringName` em snake_case ASCII | `&"tessalia_ceres"` |
| Chaves de tradução | `UPPER_SNAKE` com ponto de domínio | `UI.BAG_TITLE`, `NPC.TEO.GREETING` |

#### Game Assets
- Sprites 16×16 em atlas por entidade (macho e fêmea em linhas separadas).
- Tiles 32×16 em um `TileSet` por ecossistema.

### Architectural Boundaries

1. `systems/` **nunca** importa nada de `scenes/`. A cena observa o sistema (sinais) e envia comandos.
2. `resources/` só tem dado e helpers de dado, sem regra de jogo.
3. `data/` só tem instâncias. Nenhum script de lógica fica lá.
4. Texto de jogador nunca fica no código: sempre uma chave de tradução.
5. Só `systems/net/` conhece o Steam. O resto do código usa a `MultiplayerAPI` e o `CombatNetBridge`.
6. Só `systems/save/` lê ou escreve em `user://saves`.
7. Addons de desenvolvimento (gdUnit4, GoPeak) ficam fora do export de release.

---

## Implementation Patterns

These patterns ensure consistent implementation across all AI agents.

### Novel Patterns

#### P1. Janela de Reação do Aluno (Reaction Window)

**Purpose:** o aluno age fora da ordem de turnos, como reação a um gatilho ou como ação ativa a qualquer
momento, sem quebrar o fluxo do combate, no solo e no PvP.

**Components:**
- `CombatEvents`: emite os eventos que podem ser gatilho.
- `ReactionSystem`: guarda as skills ativas do aluno com `trigger` (`attack_missed`, `technique_used`,
  `hit_streak_2` etc.) e verifica se a ação da rodada está disponível.
- `CombatController`: ao receber `reaction_available`, **pausa** a resolução numa fase `REACTION_WINDOW`.
- `CombatView`: mostra o prompt (1 botão confirma, outro recusa).

**Data Flow:**
1. Um comando resolve → `CombatEvents.attack_missed.emit(ctx)`.
2. `ReactionSystem` verifica se a skill tem esse gatilho, se a ação da rodada está livre e se o recurso
   basta. Se sim, chama `controller.open_reaction_window(student_id, skill_id, ctx)`.
3. O controller entra na fase `REACTION_WINDOW`:
   - **Solo:** espera sem limite.
   - **PvP:** `BalanceConfig.reaction_window_sec` = **15 s**; quando estoura, conta como recusa.
4. A resposta vira um comando `{type = "student_reaction", skill_id, accept}` e é resolvida antes de o
   fluxo continuar. Se aceita, consome a ação da rodada.
5. **Ação ativa ("Intervir"):** o botão só enfileira um comando `student_action`. O controller o executa
   no próximo **ponto de interrupção**, que é antes ou depois de cada comando resolvido.
6. **Vários gatilhos no mesmo evento:** uma janela só, listando as opções. O aluno tem 1 ação por rodada.

**State:** a ação do aluno fica em `CombatState.student_action_available[side]` e é renovada no início
de cada rodada.

**Implementation Guide:**

```gdscript
# reaction_system.gd
func _on_attack_missed(ctx: Dictionary) -> void:
	if ctx.attacker_side == _student_side:
		return  # o gatilho de Ataque Rápido é a criatura INIMIGA errar
	var options := _skills_with_trigger(&"attack_missed")
	if options.is_empty() or not _state.student_action_available[_student_side]:
		return
	_controller.open_reaction_window(_student_side, options, ctx)
```

**Usage:** toda skill de reação nova só declara um `trigger: StringName` no `SkillData`. Nenhum código de
combate muda.

#### P2. Beats Agendados (Scheduled Story Beats)

**Purpose:** a história acontece em dias fixos, enquanto as aulas são sorteadas.

**Components:**
- `StoryBeatData` com `id`, `day`, `period`, `cutscene_id`, `preconditions`, `blocks_period`.
- `StoryDirector` escuta `GameEvents.period_changed`.
- `CalendarState.fired_beats` guarda os beats já disparados.
- `ScheduleGenerator` sorteia as aulas **excluindo** os períodos com `blocks_period`.

**Data Flow:**
1. `period_changed`.
2. O `StoryDirector` busca os beats de (dia, período) que ainda não dispararam.
3. Se o aluno está explorando, o beat fica pendente até ele voltar à escola. Se está na escola, a cutscene
   toca agora.
4. O id do beat é marcado em `fired_beats` e `GameEvents.beat_triggered` é emitido.

**Edge cases:**
- **Confronto da v1.0 perdido:** o beat é reagendado para o dia seguinte (`retry_next_day = true`).
- **Save:** a lista `fired_beats` vai no save.

#### P3. Pontos de Amizade com Atitudes

**Purpose:** aplicar a tabela do GDD sem `if` espalhado.

**Implementation Guide:**

```gdscript
# friendship_rules.gd (static, puro)
static func points_for(tier: int, aversions: int, affinities: int) -> int:
	var net := clampi(affinities - aversions, -2, 2)  # 1 aversão + 1 afinidade se anulam (A12)
	return BalanceConfig.FRIENDSHIP_TABLE[net + 2][tier]  # tier: 0=negativa, 1=neutra, 2=positiva
```

As atitudes vêm de `NpcData.race_affinities`, `race_aversions`, `ambition_affinities` e
`ambition_aversions`. A aversão de raça é ignorada quando o nível de amizade é 5 ou mais.

#### P4. Conteúdo com Prazo de Região

**Purpose:** missões e ninhos deixam de existir quando a região fecha.

Toda `QuestData` e `NestData` tem `region_id`. Quando `GameEvents.region_closed(region_id)` é emitido,
`Quests` passa as missões `ACTIVE` e `AVAILABLE` daquela região para `EXPIRED`. Nenhum sistema checa a
data diretamente.

### Communication Patterns

**Pattern:** sinais para notificar e chamadas diretas para pedir.
- **Pai para filho:** chamada direta.
- **Filho para pai:** sinal.
- **Entre sistemas:** `GameEvents`.
- **Para pedir algo a um serviço:** chamar o autoload (`Economy.spend(…)`).
- **Proibido:** caminho absoluto de nó (`/root/...`) e `get_parent().get_parent()`.

**Example:**

```gdscript
# a cena pede, o serviço decide e anuncia
if Economy.spend(item.price):
	GameState.player.inventory.add(item.id, 1)
# Economy emite GameEvents.coins_changed, e o HUD escuta
```

### Entity Patterns

**Creation:** fábricas estáticas a partir do `ContentDB`. Nunca `load("res://...tres")` espalhado.

**Example:**

```gdscript
var wild := CreatureFactory.from_species(&"caranguejo_de_coral", 4)  # já duplicado e com nível
var egg := EggFactory.from_species(&"lobo_negro_do_mar")
```

Sem *object pooling*, como hoje: a escala de no máximo 4 inimigos e uma grade de até 400 células não
exige.

### State Patterns

**Pattern:** máquina de estados **explícita** (enum + `match` + função de transição), sem flags soltas.
Vale para `GameMode`, a fase do `CombatController` (`TURN_START`, `AWAITING_COMMAND`, `RESOLVING`,
`REACTION_WINDOW`, `TURN_END`, `FINISHED`) e o estado de missão (`AVAILABLE`, `ACTIVE`, `COMPLETED`,
`FAILED`, `EXPIRED`).

**Example:**

```gdscript
func _set_phase(next: Phase) -> void:
	assert(next in ALLOWED[_phase], "transição inválida %s→%s" % [_phase, next])
	_phase = next
	phase_changed.emit(next)
```

### Data Patterns

**Access:** só pelo `ContentDB`. O conteúdo é somente leitura em tempo de jogo; o estado mutável fica nos
`*State` do `PlayerData`.

**Example:**

```gdscript
var npc: NpcData = ContentDB.npc(&"tessalia_ceres")
var level: int = GameState.player.friendship.level_of(npc.id)
```

### UI Layer Map (CanvasLayer)

O valor de `CanvasLayer.layer` é global. Todo overlay novo usa esta tabela:

| Camada | Overlay |
|---|---|
| 10 | Bolsa no overworld |
| 12 | Caderno do Aluno |
| 15 | Diálogo e cutscene |
| 20 | Combate (grade e HUD) |
| 22 | Prompt de reação |
| 23 | Popup do dado e log de rolagens |
| 25 | Bolsa em combate |
| 28 | Banners (corte diagonal) e transições |
| 30 | Save slots |
| 40 | Debug (overlay F3, console F1) |

**Controle desconectado no PvP:** o jogador afetado pausa só localmente (UI de "Reconecte o controle"); o
`CombatNetBridge` não pausa o host, e o timer da janela de reação continua contando no host.
### Consistency Rules

| Padrão | Convenção | Como é garantido |
|---|---|---|
| Toda ação de combate | É um comando `Dictionary` passado por `CombatController.submit()` | Revisão de código; o `CombatNetBridge` só aceita comandos |
| Rolagem de dado | Só via `Dice`, com o RNG do combate (seed no host) | Proibido chamar `randi()` fora do `Dice` |
| Dano | Só via `CombatRules` / `_deal_damage` | Testes do gdUnit4 nas regras |
| Estado efêmero de batalha | Fica no `CombatState`/`CombatUnit`, nunca no `CreatureData` | Testes + regra do project-context |
| Texto para o jogador | `tr("CHAVE")` | Validador de localização (sem string literal em UI) |
| Conteúdo | Por id (`StringName`) | Validador do `ContentDB` no editor |
| Números de balanceamento | No `BalanceConfig` | Revisão: nada de número mágico |
| Enums salvos | Valor novo sempre no fim | Regra existente do project-context |
| Toda lógica nova | Em `systems/`, com teste se for regra pura | Estrutura do passo 6 |
### Testing Patterns (L5)

- **Local:** `tests/` espelha `systems/` (`tests/systems/combat/test_combat_rules.gd`).
- **Escopo:** só funções puras e serviços sem nó (regras de combate, XP, amizade, calendário, migração
  de save). A UI não é testada automaticamente.
- **Determinismo:** `Dice.set_seed(n)` (ou `Dice.begin_combat(n)`) no início de cada teste com dado.
- **Execução:** pela CLI do gdUnit4 antes de cada commit de regra, e no CI quando ele existir: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests`. O `--ignoreHeadlessMode` é necessário porque os testes rodam sem janela (só testes sem UI). Os relatórios saem em `reports/` (ignorada no git; apagar antes de abrir o editor).

**Example:**

```gdscript
# tests/systems/social/test_friendship_rules.gd
extends GdUnitTestSuite

func test_one_aversion_lowers_neutral() -> void:
	assert_int(FriendshipRules.points_for(1, 1, 0)).is_equal(-1)

func test_aversion_and_affinity_cancel() -> void:
	assert_int(FriendshipRules.points_for(2, 1, 1)).is_equal(1)
```

---

## Development Environment

### Prerequisites

- **Godot 4.7.2** (editor padrão, não .NET).
- **Git** (o repositório já existe).
- **Node.js 18+**, para os MCPs GoPeak e Context7.
- **Conta Steamworks** antes do E8. No desenvolvimento, o cliente Steam aberto e o AppID 480.
- Addons a instalar, cada um no seu épico:
  - **gdUnit4 6.x** (E1);
  - **Dialogue Manager 4** (E6, depois do spike);
  - **GodotSteam 4.17+** (E8, depois do spike).

### AI Tooling (MCP Servers)

| MCP Server | Purpose | Install Type |
|---|---|---|
| GoPeak (HaD0Yun) | Editar, rodar, inspecionar e depurar o projeto Godot | Node.js via npx + plugins `godot_mcp_editor` e `godot_mcp_runtime` |
| Context7 (upstash) | Documentação atual do Godot 4.7 | Node.js via npx |

Esses MCPs dão ao assistente de IA acesso direto ao Godot para inspecionar cenas e assets e gerar código
com o contexto do projeto.

### Setup Commands

```powershell
# MCPs (no diretório do projeto)
claude mcp add gopeak -- npx -y gopeak
claude mcp add context7 -- npx -y @upstash/context7-mcp
```

Confira no README do GoPeak a forma atual de configuração (caminho do executável do Godot e perfil de
ferramentas).

### First Steps

1. Atualizar o projeto para o Godot 4.7.2 e abrir uma vez no editor, para reimportar.
2. Instalar o gdUnit4 e criar `tests/` (início do E1).
3. Configurar os MCPs conforme a seção acima.
4. Começar o E1 extraindo `CombatRules` do `combat.gd`, com testes, sem mudar o comportamento.
5. Rodar os 3 spikes antes dos épicos que dependem deles (E6, E8, E9).

---

## Architecture Validation

### Validation Summary

| Verificação | Resultado | Observação |
|---|---|---|
| Compatibilidade entre as decisões | ✅ (após correção) | C1: exemplo usava autoload `Inventory` inexistente. C2: conflitos com o project-context |
| Cobertura do GDD | ✅ (após correção) | Adicionados Provação (`systems/trials/`), equipamento, "ser auxiliado" e plano de desempenho |
| Completude dos padrões | ✅ (após correção) | Adicionado o padrão de testes |
| Mapeamento dos épicos | ✅ | E1 a E10 mapeados |
| Completude do documento | ✅ (após correção) | Adicionados o sumário executivo e deploy/identidade |

### Coverage Report

**Systems Covered:** 18/18 sistemas do contexto.
**Patterns Defined:** 4 novos (P1 a P4) e 5 padrão (comunicação, criação, estado, dados, testes).
**Decisions Made:** 12 (D1 a D12), sendo D11 e D12 padrão proposto.

### Epic Mapping

| Épico | Local | Padrões |
|---|---|---|
| E1 Base de regras | `systems/combat/` (CombatRules), `tests/` | D2, testes |
| E2 Aluno no combate | `systems/combat/` (ReactionSystem), `resources/student/`, `scenes/character_creation/` | P1 |
| E3 Ovos | `systems/eggs/`, `resources/egg/`, `data/species/` | Fábricas, ContentDB |
| E4 Escola e calendário | `systems/calendar/`, `systems/economy/`, `scenes/school/`, `scenes/lessons/` | P2, D3 |
| E5 Primeira região | `systems/exploration/`, `scenes/region/`, `data/regions/` | P4 |
| E6 NPCs e missões | `systems/social/`, `systems/quests/`, `data/dialogue/` | P3, D4 |
| E7 Provação | `systems/trials/`, `CombatAI` | Estados |
| E8 PvP | `systems/net/`, `scenes/pvp/` | D1, comandos |
| E9 Arte e áudio | `assets/`, `TileMapLayer`, `MusicDirector` | D6, D11 |
| E10 Fim do mês e polimento | `data/story/`, `scenes/cutscene/`, Performance Budget | P2 |

### Issues Resolved

- **C1:** o exemplo de comunicação agora usa `GameState.player.inventory`.
- **C2:** esta arquitetura **prevalece** sobre o `project-context.md` onde houver conflito:
  - `randi()` global → `Dice` com seed por combate;
  - proibição de testes → gdUnit4;
  - textos sem acento → localização com acentos;
  - `combat.gd` monolítico → módulos;
  - save em `.tres` → JSON.

  O project-context deve ser **regenerado** com o `gds-generate-project-context`.
- **L1 a L7:** aplicadas (Provação, equipamento, "ser auxiliado", desempenho, testes, sumário
  executivo, deploy).

### Required Spikes (riscos conhecidos)

| Spike | Antes de | Se falhar |
|---|---|---|
| GodotSteam + `SteamMultiplayerPeer` na 4.7.2 | E8 | Compilar o GodotSteam como módulo da 4.7.2 ou reavaliar a D1 |
| Dialogue Manager 4 na 4.7.2 | E6 | Fixar a versão compatível ou usar um sistema próprio em JSON |
| Lit no renderer Compatibility | Começo do E9 | Ficar no Forward+ e medir na GTX 660 |

### Validation Date

2026-11-29