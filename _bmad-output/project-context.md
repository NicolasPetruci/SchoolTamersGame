---
project_name: 'School Tamers'
user_name: 'Nicolas'
date: '2026-11-28'
sections_completed: ['technology_stack', 'engine_rules', 'performance_rules', 'organization_rules', 'testing_rules', 'platform_rules', 'anti_patterns']
status: 'complete'
rule_count: 69
optimized_for_llm: true
---

# Project Context for AI Agents

_This file contains critical rules and patterns that AI agents must follow when implementing game code in this project. Focus on unobvious details that agents might otherwise miss._

---

## Technology Stack & Versions

- Godot 4.7 (feature tag "4.7", Forward Plus), GDScript tipado (sem C#)
- Addon Lit 1.1.2 (iluminação 2D) — plugin habilitado + autoload `LitManager` + 28 shader globals `lit_*` em `project.godot`
- Rede: `ENetMultiplayerPeer` + `@rpc` nativo (porta 8910, 1 cliente)
- Persistência: `ResourceSaver`/`ResourceLoader` em `user://saves/slot_N.tres`
- Física 2D padrão (Jolt configurado só para 3D); driver Windows D3D12
- Sem framework de testes, sem CI, sem export presets
- Versionar os `.gd.uid` junto com cada `.gd`; nunca remover os blocos `lit_*` de `[shader_globals]`

## Critical Implementation Rules

### Engine-Specific Rules (Godot)

**Lifecycle & construção**
- UI é construída 100% por código em `_build_ui()`; os `.tscn` têm só o nó raiz (+ colisão/câmera). Não crie hierarquias de UI no editor nem `Theme` novo sem pedir.
- `combat.gd` NÃO monta nada em `_ready()`: tudo acontece em `start_combat(player_team, enemy_team)`, porque quem instancia seta `network_mode`/`remote_peer_id`/`unit_owner_peer_by_index` entre `add_child()` e `start_combat()`.
- Combate não troca de cena: é instanciado como filho de `main.gd` e liberado com `queue_free()` ao emitir `finished(victory)`. Ao entrar, pausar via `set_physics_process(false)` (avatar + monstros) e `wild_spawn_timer.paused`; restaurar tudo nos handlers de fim.
- Arte de personagens/props é desenhada em `_draw()` com `draw_colored_polygon`; chame `queue_redraw()` após mudar estado visual.

**CanvasLayer (empilha por valor GLOBAL, não por hierarquia)**
- Camadas fixas: bolsa overworld 10 · diálogo curandeiro 15 · combate 20 · bolsa em combate 25 · save slots 30. Overlay novo por cima do combate precisa de layer > 20.
- `CanvasLayer` não tem `visibility_changed` — não conecte esse sinal nele (já causou bug).

**Autoloads**
- `GameState.player` é a fonte da verdade do PlayerData; registrado em `player.gd._ready()`.
- `SaveManager.pending_load_data` é setado antes de `change_scene_to_file` e consumido/zerado por `player.gd._ready()`.
- "Novo Jogo"/"Continuar" devem chamar `NetworkManager.disconnect_game()` para garantir modo solo.

**Lit (iluminação)**
- Lit é GLOBAL: ignora CanvasLayer. Luz do overworld vaza no combate → desligar tochas (`set_torch_enabled(false)`) ao entrar e reaplicar `lit_ambient.color = lit_ambient.color` ao sair.
- Polígono de cor sólida que deve receber luz: `material = LitReceiver.shared_material()`; obstáculo que deve fazer sombra: adicionar `LightOccluder2D`.
- Importar `lit_receiver.gd` e classes novas via `const X := preload(...)`, não por `class_name` global (cache do Godot atrasa).

**Input / picking**
- `get_viewport().physics_object_picking = true` é obrigatório para clique em `CollisionObject2D` (ex.: NPC).
- Células de combate usam `IsoCellButton` (hit-test em losango + `on_raw_input`); nunca use `pressed` nativo nelas — o fluxo toque/arrasto-unidade/arrasto-câmera depende do input cru.

**Signals**
- Comunicação filho→pai por sinal (`player_bumped`, `heal_requested`, `finished`, `item_use_requested`, `creature_swap_requested`); conexão com `.bind(...)` para passar contexto.

### Performance Rules

- Sem meta de FPS definida; manter o padrão atual de "redesenhar só quando muda": `_refresh_grid_ui()` é chamado por evento (ação/turno), nunca em `_process`.
- `_refresh_grid_ui()` percorre TODAS as células (até 20×20 = 400) e, em modo host, dispara `rpc_apply_state` a cada chamada — não chame em loop nem várias vezes por ação sem necessidade.
- `_unit_at(pos)` é busca linear em `units`; ok para poucos combatentes (≤ ~8). Se o número de unidades crescer, trocar por dicionário pos→unidade.
- Luzes: só uma `LitPointLight2D` por avatar; sombras (`shadow_enabled`) têm custo — não ligue em luzes decorativas sem pedir.
- Reutilizar `LitReceiver.shared_material()` (um único ShaderMaterial); nunca criar `ShaderMaterial.new()` por nó.
- `rpc_receive_position` é unreliable e roda todo physics frame — não adicionar payload pesado nele; estado pesado vai em RPC reliable pontual.
- `SaveManager.slot_summary()` lê do disco com `CACHE_MODE_IGNORE` — não chamar por frame.
- Sem object pooling hoje; nós de combate são recriados a cada luta e liberados com `queue_free()` — aceitável na escala atual.

### Code Organization Rules

**Estrutura**
- `resources/<conceito>/` = classe `Resource` (dados) + seus `.tres` de exemplo na MESMA pasta. Lógica de jogo NÃO vai aqui (só helpers de dados como `add_xp`, `get_value`).
- `scenes/<cena>/` = `.tscn` + script(s) da cena. Nós auxiliares criados só por código (ex.: `HealerNpc`, `SceneryProp`) ficam na pasta da cena que os usa.
- `common/` = autoloads e utilitários estáticos sem estado (`IsoGrid`, `Dice`).
- Tabelas de regra estáticas (enums + dicionários constantes) são `RefCounted` com `static func` (`DamageType`, `EffectCatalog`, `CreatureType`, `EffectLevelScaling`).
- Estado efêmero de batalha vive em `CombatUnit` (RefCounted), nunca no `CreatureData`.

**Naming**
- Classes em inglês, PascalCase, sufixo `Data` para Resources (`CreatureData`, `AttackData`); arquivo em snake_case com o mesmo nome (`creature.gd`, `attack.gd`).
- Exemplos de conteúdo: `exemplo_<nome>.tres`; conteúdo "real" sem prefixo (`tocha.tres`, `portal_do_fim.tres`).
- Valores de enum em MAIÚSCULAS e em português sem acento (`COMBATE`, `DILACERANTE`, `ROUBO_DE_VIDA`).
- Privados com `_` (`_build_ui`, `_deal_damage`); RPCs com prefixo `rpc_`; handlers de sinal `_on_<emissor>_<evento>`.
- Textos de jogo (labels, log) em português SEM acento ("Vitoria!", "Opcoes").

**Estilo**
- GDScript com tipagem estática (`var x: int`, `:=`, retornos tipados); `Array[T]` tipado.
- Tab para indentação, UTF-8, LF.
- Comentários `##` em português explicando o PORQUÊ (decisão, bug evitado, simplificação). Ao mudar comportamento, atualizar o comentário correspondente.
- Campos de ajuda só leitura no Inspector usam `@tool` + getter computado + setter vazio (ver `AttackData.damage_category_reference`).
- Commits em português no imperativo ("Adiciona…", "Corrige…").

### Testing Rules

- Não há framework de teste instalado (nem GUT nem gdUnit4). NÃO adicione um sem o usuário pedir; não invente comandos de teste.
- Verificação atual é manual: rodar o jogo (F5), tecla **C** no overworld para combate de debug (Slime vs Lobo, só solo). Ao entregar uma mudança, dizer explicitamente que não foi testada em execução se for o caso.
- Lógica nova de regra deve ficar em funções puras/estáticas testáveis (ex.: em `resources/` ou como `static func`), não presa a nós de UI — facilita adotar testes depois.
- Alvos prioritários se testes forem adotados: `CreatureData.add_xp`/evolução, `Stat`, `DamageType.get_arcane_relation`, `EffectLevelScaling`, `InventoryData.add_item`.
- Mudanças em combate devem ser checadas nos 3 modos: `network_mode` "local", "host" e "client" (multiplayer com 2 instâncias, host + `127.0.0.1`).
- Rolagens usam `randi()` global (`Dice.roll`) sem seed fixa — para reproduzir um caso, setar `seed()` temporariamente, não alterar `Dice`.

### Platform & Build Rules

- Plataforma atual: PC Windows (driver `d3d12`); `/android/` no `.gitignore` indica Android como alvo futuro — evitar APIs exclusivas de desktop sem fallback e não depender de hover como única forma de ver informação (tooltip já é duplicado em `inspect_label` por clique).
- Sem `export_presets.cfg`: não criar presets/CI sem pedir.
- Inputs definidos em `project.godot`: `toggle_bag` (Espaço), `debug_combat` (C); movimento usa `ui_left/right/up/down`. Novos controles → criar ação no Input Map, nunca checar keycode direto.
- Movimento do overworld é convertido para iso: `Vector2(x - y, (x + y) * 0.5)`; posições sempre presas por `IsoGrid.clamp_to_bounds()`.
- Layout de HUD usa `get_viewport().get_visible_rect().size` (stretch `canvas_items`/`expand`) — posicionar por âncoras/tamanho da tela, não por pixels absolutos assumindo uma resolução.
- Multiplayer: porta 8910 UDP, `MAX_PEERS = 1` (1v1 em LAN, sem descoberta). Não assumir mais de 2 jogadores.
- Saves em `user://saves/` (no Windows: `%APPDATA%\Godot\app_userdata\School Tamers\saves`).

### Critical Don't-Miss Rules

**Dados / serialização**
- Enums são salvos como INTEIRO em `.tres` e saves. Novos valores em `DamageType.Type`, `EffectCatalog.Kind`, `CreatureType.Type`, `AttributeType`, `CostType`, `PassiveTraitData.Kind` etc. SEMPRE no fim — nunca reordenar/inserir no meio.
- Criatura de `.tres` usada como inimigo/spawn: sempre `.duplicate(true)` (senão todos compartilham o mesmo HP). EXCEÇÃO intencional: no combate solo o time do jogador é `GameState.player.inventory.tamed_creatures` SEM cópia — dano/XP persistem de propósito.
- Comparar itens carregados de save por `resource_path`, não por referência (ver `player.gd:_has_torch`). `InventoryData` empilha por referência.
- Pool selvagem existe em DUAS listas paralelas em `main.gd` (`wild_creature_pool` e `WILD_CREATURE_PATHS`) — editar as duas no mesmo índice. Constantes de grid duplicadas em `IsoGrid` e nos `@export` de `main.gd`.

**Combate**
- Todo dano passa por `_deal_damage(target, amount)` (respeita Ressurreição/Sobrevida/Portal do Fim). Nunca `vida.modify(-x)` direto para dano.
- Toda ação de turno termina em `_end_action()` (ticks de buffs/guardas/negativos + próximo turno). Ações bônus (bolsa: item/troca) NÃO chamam `_end_action` — decrementam `player_bonus_actions_remaining`.
- Efeito negativo: no máximo 1 por alvo (`active_negative_effect`), um novo substitui. Guardas empilham em `active_guards`.
- Efeito que altera campo do `CreatureData` (max_dodges, movement, máximo de Stat) PRECISA de reversão em `_revert_expired_guard`/`_revert_expired_negative_effect`. Risco conhecido: se o combate acabar antes de expirar, a alteração fica permanente — não crie novos efeitos assim; prefira estado em `CombatUnit`.
- Naturais: 1 = falha crítica (alvo ganha ataque garantido, custo gasto); 20 = crítico com dano ×2 e SEM gastar custo. Manter essa regra em ataques novos.
- Distância de grid é Chebyshev (`_grid_distance`, 8 direções). Bloqueio de célula: `_is_movement_blocked` (inclui buracos fora de `valid_cells`); `_is_valid_cell` só checa a caixa da arena.
- Dois sistemas de efeito coexistem: `EffectData` (7 tipos, itens e habilidades sem `has_catalog_reference`) e `EffectCatalog` (64). Não remover o antigo — `.tres` existentes dependem dele.

**Multiplayer**
- Toda lógica de combate/overworld deve considerar 3 modos: solo (`multiplayer_peer == null`), host, cliente. Cliente NUNCA rola dado nem muda estado: envia `rpc_request_action`; host valida e executa pelas mesmas funções do solo.
- RPC só com tipos primitivos (int/String/Array/Dictionary) — nunca Resource ou CombatUnit. Para criaturas, mandar o caminho do `.tres`.
- Nós com RPC precisam de nome determinístico igual nos dois peers (`Player<id>`, `WildMonster<id>`, `Combat`) — RPC roteia por NodePath.
- Do lado do cliente, `multiplayer.get_peers()` inclui o host (peer 1) — deduplicar.
- Features ainda não sincronizadas (terreno, arena procedural, bolsa, efeitos ativos): manter desabilitadas fora de `network_mode == "local"` em vez de dessincronizar.

**Regras do sistema "Son of History"**
- Valores e mecânicas de `DamageType`, `EffectCatalog`, `EffectLevelScaling` e de cada Guarda vêm de fonte externa (Notion do autor) e algumas são interpretações marcadas no código como provisórias. Não "corrigir" regra estranha (ex.: Fraqueza arcana = Resiste) sem confirmar com o usuário.
- `CreatureType` é só classificação/flavor — NÃO entra no cálculo de dano.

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

Last Updated: 2026-11-28
