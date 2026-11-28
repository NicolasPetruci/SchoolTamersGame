# School Tamers — Inventário de Componentes

**Data:** 2026-11-28

## 1. Autoloads (singletons)

| Nome | Script | Responsabilidade | API principal |
|---|---|---|---|
| `GameState` | `common/game_state.gd` | Guarda o `PlayerData` ativo | `player`, `register_player(data)` |
| `SaveManager` | `common/save_manager.gd` | 3 slots em `user://saves` | `save_game(slot, pos)`, `load_slot(slot)`, `has_save`, `slot_summary`, `pending_load_data` |
| `NetworkManager` | `common/network_manager.gd` | Sessão ENet em LAN | `host_game()`, `join_game(ip)`, `disconnect_game()`, `get_lan_ip_candidates()`; sinais `player_connected`, `player_disconnected`, `connection_succeeded`, `connection_failed`, `host_ready` |
| `LitManager` | addon Lit (`uid://brf2hvdtyyw3q`) | Empacota luzes/oclusores e publica shader globals | — |

## 2. Utilitários (`common/`)

| Classe | Tipo | Uso |
|---|---|---|
| `IsoGrid` | RefCounted (estático) | `to_world`, `to_grid`, `clamp_to_bounds` — grid 12×12, tile 64×32 |
| `Dice` | RefCounted (estático) | `roll(lados)` |
| `lit_receiver.gd` | RefCounted (via `preload`) | `shared_material()` — `ShaderMaterial` único com `lit_receiver_fast.gdshader` |

## 3. Cenas de jogo

| Cena | Nó raiz | Script | Papel |
|---|---|---|---|
| `main_menu/main_menu.tscn` | Control | `main_menu.gd` | **Cena inicial**; 5 botões |
| `main_menu/options_menu.tscn` | Control | `options_menu.gd` | Volume master, tela cheia |
| `multiplayer_menu/multiplayer_menu.tscn` | Control | `multiplayer_menu.gd` | Hospedar / Entrar por IP |
| `save_slots/save_slots.tscn` | CanvasLayer (30) | `save_slots.gd` (`SaveSlotsUI`) | Overlay reutilizável: `open_for_load()` / `open_for_save(provider)`; sinal `closed` |
| `main/main.tscn` | Node2D | `main.gd` | Overworld: chão, cenário, NPC, jogador(es), monstros, encontros, RPCs |
| `player/player.tscn` | CharacterBody2D + CollisionShape2D (cápsula r10 h28) + Camera2D (zoom 1,5) | `player.gd` | Movimento iso (160 px/s), inventário inicial, tocha, sync de posição |
| `wild_monster/wild_monster.tscn` | CharacterBody2D + cápsula | `wild_monster.gd` | Vagueia, detecta esbarrão; sinal `player_bumped` |
| `bag_ui/bag_ui.tscn` | CanvasLayer (10) | `bag_ui.gd` | Bolsa em abas; `combat_mode` p/ uso em luta; sinais `item_use_requested`, `creature_swap_requested` |
| `combat/combat.tscn` | CanvasLayer (20) | `combat.gd` | Combate inteiro; `start_combat(...)`; sinal `finished(victory)` |

## 4. Nós criados por código

| Classe | Base | Criado por | Papel |
|---|---|---|---|
| `HealerNpc` | StaticBody2D | `main.gd` | Clique próximo → `heal_requested` |
| `SceneryProp` | StaticBody2D | `main.gd` | Pedra/árvore do overworld com colisão e `LightOccluder2D` |
| `CombatUnit` | RefCounted | `combat.gd` | Estado por unidade em combate |
| `IsoCellButton` | Button | `combat.gd` | Hit-test em losango + repasse de input cru |

## 5. Interface (toda construída por código)

| Tela / elemento | Onde | Elementos |
|---|---|---|
| Menu principal | `main_menu.gd:_build_ui` | Fundo, título, `VBoxContainer` de botões 240×44 |
| Opções | `options_menu.gd` | `HSlider` volume, `CheckBox` tela cheia, Voltar |
| Multiplayer | `multiplayer_menu.gd` | Hospedar, label de IPs, `LineEdit` IP, Entrar, status, Voltar |
| Slots de save | `save_slots.gd` | 3 botões com resumo, status, Voltar |
| Bolsa | `bag_ui.gd` | Título, 4 abas, `ScrollContainer` 580×380, linhas com ícone, detalhe da criatura (barras de Vida/Vigor/energias, atributos, ataques, habilidade, passiva), botões de ponto de atributo, Salvar Jogo, Fechar |
| Diálogo do curandeiro | `main.gd:_show_heal_confirmation` | `CanvasLayer` 15, Sim/Não |
| HUD de combate | `combat.gd:_build_ui` | Janela do tabuleiro (tela inteira, `clip_contents`), turno, barra de vida, painel de ação, inspeção, log minimizável, barra de ação inferior |

Não há `Theme` próprio, fontes customizadas nem design system — os estilos são overrides pontuais (`add_theme_*_override`, `StyleBoxFlat` translúcido atrás de labels).

## 6. Sinais entre componentes

| Emissor | Sinal | Receptor |
|---|---|---|
| WildMonster | `player_bumped` | `main.gd:_on_wild_monster_bumped` |
| HealerNpc | `heal_requested` | `main.gd:_show_heal_confirmation` |
| Combat | `finished(victory)` | `main.gd:_on_combat_finished` / `_on_client_combat_finished` |
| BagUI (combate) | `item_use_requested(stack)` / `creature_swap_requested(creature)` | `combat.gd` |
| SaveSlotsUI | `closed` | (nenhum conectado hoje) |
| NetworkManager | `player_connected`, `connection_succeeded`, `connection_failed` | `multiplayer_menu.gd` |

## 7. RPCs

| Método | Script | Modo | Direção |
|---|---|---|---|
| `rpc_receive_position(pos, facing)` | player.gd | any_peer, unreliable | dono → outros |
| `rpc_receive_position(pos)` | wild_monster.gd | authority, unreliable | host → cliente |
| `rpc_spawn_wild_monster(id, path, pos)` | main.gd | authority, reliable | host → cliente |
| `rpc_spawn_scenery(props)` | main.gd | authority, reliable | host → cliente |
| `rpc_start_coop_combat(host_id, client_id)` | main.gd | authority, reliable | host → cliente |
| `rpc_request_action(action)` | combat.gd | any_peer, reliable | cliente → host |
| `rpc_apply_state(state)` | combat.gd | authority, reliable | host → cliente |

## 8. Inputs (`project.godot`)

| Ação | Tecla | Uso |
|---|---|---|
| `toggle_bag` | Espaço | abre/fecha a bolsa no overworld |
| `debug_combat` | C | combate de teste (só solo) |
| `ui_left/right/up/down` (padrão) | setas | andar no overworld; pan da câmera no combate |
| Mouse esquerdo | — | clicar/arrastar células, NPC, botões |
| Roda do mouse | — | zoom no combate |
