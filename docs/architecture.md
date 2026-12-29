# School Tamers — Arquitetura

**Data:** 2026-11-28
**Engine:** Godot 4.7 · **Linguagem:** GDScript · **Parte única** (monólito)

## 1. Resumo executivo

O jogo é organizado em três camadas:

1. **Dados (`resources/`)** — classes `Resource` (criatura, atributos, ataques, itens, inventário, save) e tabelas estáticas de regras (`DamageType`, `EffectCatalog`, `CreatureType`, `EffectLevelScaling`). Por serem `Resource`, a árvore inteira do jogador é serializada pelo próprio engine — o save não tem parser próprio.
2. **Estado global (`common/` autoloads)** — `GameState` (o `PlayerData` ativo), `SaveManager` (slots) e `NetworkManager` (sessão ENet).
3. **Cenas (`scenes/`)** — menus, overworld (`main.gd`), avatar, monstros e o combate (`combat.gd`), que concentra quase metade do código.

A UI é montada inteiramente por código em `_build_ui()`; os `.tscn` só declaram o nó raiz e, quando preciso, colisão/câmera.

## 2. Stack

| Categoria | Tecnologia | Detalhe |
|---|---|---|
| Engine | Godot 4.7, Forward Plus | `config/features=["4.7","Forward Plus"]` |
| Linguagem | GDScript tipado | `class_name` em quase todas as classes |
| Iluminação | Addon Lit 1.1.2 | `LitCanvasModulate`, `LitPointLight2D`, shader `lit_receiver_fast` |
| Rede | ENet + `@rpc` | porta 8910, 1 cliente |
| Save | JSON versionado (`systems/save/`, Story 4.1) | `user://saves/slot_{1..3}.json` (+ `.bak`) |
| Física | 2D padrão (overworld); Jolt configurado para 3D | colisão por `CharacterBody2D`/`StaticBody2D` |
| Render Windows | D3D12 | |

## 3. Fluxo de cenas

```
main_menu.tscn ──Novo Jogo──────────────▶ main.tscn (overworld, solo)
     │         ──Continuar──▶ SaveSlotsUI (overlay) ──slot──▶ main.tscn (com pending_load_data)
     │         ──Multiplayer──▶ multiplayer_menu.tscn ──conectou──▶ main.tscn (modo rede)
     │         ──Opções──▶ options_menu.tscn
     └─────────Sair

main.tscn ──esbarra em WildMonster / tecla C (debug)──▶ instancia combat.tscn como filho
          ◀──────────── signal finished(victory) ─────── combate é liberado (queue_free)
```

Troca de cena usa `get_tree().change_scene_to_file(...)`. O combate **não** troca de cena: é um `CanvasLayer` (layer 20) por cima do overworld, que fica pausado (`set_physics_process(false)` no avatar e monstros, timer de spawn pausado, tochas desligadas).

Camadas de `CanvasLayer`: bolsa do overworld 10 · combate 20 · bolsa em combate 25 · save slots 30 · diálogo do curandeiro 15.

## 4. Gerenciamento de estado

| Onde | O quê | Ciclo de vida |
|---|---|---|
| `GameState.player: PlayerData` | inventário, criaturas domadas | registrado por `player.gd._ready()`; vive enquanto o processo vive |
| `SaveManager.pending_load_data` | save escolhido em "Continuar" | setado pela tela de slots, consumido (e zerado) por `player.gd._ready()` |
| `NetworkManager.is_host` + `multiplayer.multiplayer_peer` | sessão de rede | criado no menu multiplayer; "Novo Jogo"/"Continuar" chamam `disconnect_game()` |
| `main.gd` | monstros selvagens, `in_combat`, timer de spawn, ambiente de luz | por instância do overworld |
| `combat.gd` + `CombatUnit` | estado de batalha (iniciativa, guardas, efeitos, terreno) | por combate; descartado no fim |

**Importante:** no combate solo, o time do jogador é `GameState.player.inventory.tamed_creatures` **sem cópia** — dano, XP e level-up são aplicados direto nas criaturas domadas (por isso existe o NPC curandeiro). Os inimigos e as criaturas de debug/coop são sempre `duplicate(true)`.

## 5. Overworld (`scenes/main/main.gd`)

- Grid isométrico 12×12, tile 64×32 (`IsoGrid` replica as constantes; precisam bater com os `@export` de `main.gd`).
- Chão: 144 `Polygon2D` com cor por `FastNoiseLite` (frequência 0.18), material `LitReceiver`.
- Cenário: 10–18 `SceneryProp` (pedra/árvore) em células livres, colisão em losango encolhido a 55% e `LightOccluder2D`.
- NPC curandeiro em posição fixa `(9,3)`; clique a ≤80 px → diálogo Sim/Não → cura total de vida/vigor/energias.
- Monstros: 1 inicial (Fera Vermelha); `Timer` de 60 s adiciona outro (máx. 6), preferindo espécie ainda não presente, a ≥96 px do jogador.
- Monstro vagueia (60 px/s, raio 220 px da "casa"), esbarrão a ≤32 px emite `player_bumped`; guarda `in_combat` impede dois combates simultâneos.
- Encontro solo: `_build_wild_encounter` — 30% de chance de 1d6 cópias, vida máx. dividida pela quantidade.
- Tecla **C** (`debug_combat`): combate de teste Slime vs Lobo (só solo).
- Tecla **Espaço** (`toggle_bag`): abre/fecha a bolsa.

## 6. Combate

Ver [combat-system.md](./combat-system.md) para as regras completas. Arquiteturalmente:

- `combat.gd` (`CanvasLayer`) contém **tudo**: geração de arena/terreno, UI/HUD, câmera, input, resolução de regras, efeitos, IA e ponte de rede.
- `CombatUnit` (`RefCounted`) guarda o estado efêmero por unidade (posição, iniciativa, esquivas, modificadores, guardas, efeito negativo, veneno/regeneração, fúria).
- `IsoCellButton` restringe clique/hover ao losango da célula e repassa eventos crus para distinguir toque, arrasto da unidade e arrasto de câmera.
- Toda ação termina em `_end_action()` → ticks de fim de turno → `_start_next_turn()` → `_check_victory()`.

## 7. Multiplayer (MVP, "Fase 0/1")

- **Conexão:** host cria servidor ENet (porta 8910, `MAX_PEERS=1`), mostra IPs de LAN; cliente digita IP. Sem descoberta automática.
- **Overworld:** um avatar por peer (`Player<id>`, nome determinístico para o roteamento de RPC por NodePath). Posição via `rpc_receive_position` *unreliable* a cada frame. Só o host simula monstros, cenário e spawns; replica com `rpc_spawn_wild_monster` / `rpc_spawn_scenery` (envia caminho do `.tres`, nunca o Resource).
- **Combate coop:** host-autoritativo. Cliente envia intenções (`rpc_request_action` com `kind`: move, undo_move, basic_attack, attack, area_attack, ability, defend, flee, pass); host valida dono/turno, executa pelas mesmas funções do solo e transmite `rpc_apply_state` (posições, HP, vivo, nome, turno, log, fim de jogo) a cada `_refresh_grid_ui()`.
- **Simplificações documentadas no código:** arena sempre retangular 8×6, sem terreno, criaturas fixas (Slime + Lobo) em vez do time domado, bolsa desabilitada, efeitos ativos não sincronizados (só o resultado), tocha do outro jogador sempre acesa.

## 8. Iluminação (addon Lit)

- Overworld: a luz por período fica só no `scenes/common/map_light.gd` (ambiente, luz do aluno e lanterna acesa; virada de 1,5 s). A luz (`LitPointLight2D`, com sombras) só existe se o jogador tiver a Lanterna (id `tocha`) nos itens-chave. O avatar não recebe o Lit (o tom do período vai no sprite), e o especular fica desligado nos mapas. Placas e balões ficam num filho sem o material do Lit (`map_overlay.gd`).
- Combate: `LitCanvasModulate` próprio `(0.42, 0.40, 0.50)`. Como o Lit é **global** (ignora `CanvasLayer`), as tochas do overworld são desligadas ao entrar em combate, e `_restore_overworld_ambient()` reaplica a cor do overworld ao sair.
- Polígonos de cor sólida usam um único `ShaderMaterial` compartilhado (`LitReceiver.shared_material()`).

## 9. Persistência

Desde a Story 4.1 o save é JSON por id em `user://saves/slot_{1..3}.json` = `{save_version, saved_at, player, overworld_position}`. O autoload `SaveManager` repassa para o `SaveService` (`systems/save/`): grava num `.tmp`, guarda o anterior em `.bak` e mostra o slot ilegível como "Página rasgada" (com "Usar o backup" quando o `.bak` é bom). O `SaveSerializer` converte o `PlayerData` (conteúdo só por id; criatura refeita pela espécie no nível) e o `SaveMigrator` leva saves velhos à versão atual. Os `slot_{0..2}.tres` do protótipo são importados uma vez (viram `.tres.old`). O resumo do slot mostra a criatura líder, nível e data/hora. Opções (volume/tela cheia) **não** são persistidas.

## 10. Testes, build e deploy

- **Testes:** nenhum (sem GUT/gdUnit, sem `*_test.gd`).
- **CI/CD:** nenhum (sem `.github/workflows`).
- **Export:** sem `export_presets.cfg`; `/android/` está no `.gitignore`, sugerindo intenção futura de Android.
- **Localização:** nenhuma; textos fixos em português sem acento.

## 11. Riscos e dívida técnica observados

Estes pontos foram identificados na leitura do código; não foram testados em execução.

1. **`combat.gd` monolítico (3.384 linhas).** Regras, UI, câmera, IA e rede no mesmo arquivo. Candidatos naturais a extração: resolução de dano/defesas, efeitos do catálogo, IA/pathfinding, ponte de rede, HUD.
2. **Efeitos que alteram o `CreatureData` persistente.** Camuflagem (`max_dodges`), Aceleração/Lentidão (`movement`) e Sobremana/Sobrevigor (máximo de stat) mudam a criatura em si e só são revertidos na expiração. Se o combate terminar antes, a alteração fica permanente na criatura domada — e vai para o save.
3. **Criatura líder derrotada.** O combate solo sempre põe `tamed_creatures[0]` em campo, mesmo com vida 0; nesse caso a luta termina em derrota imediata.
4. **Dois sistemas de efeito coexistindo.** `EffectData` (7 tipos, usado por itens e habilidades sem `has_catalog_reference`) e `EffectCatalog` (64 tipos). O código mantém os dois de propósito para não quebrar `.tres` existentes.
5. **`_is_valid_cell` usa a caixa da arena, não `valid_cells`.** O tronco de uma árvore caída pode ser marcado numa célula-buraco (sem efeito prático hoje, já que buracos já bloqueiam movimento).
6. **Constantes duplicadas.** Grid do overworld em `IsoGrid` e nos `@export` de `main.gd`; listas de criaturas selvagens duplicadas como `preload` e como caminhos (`WILD_CREATURE_PATHS`) — precisam ficar em sincronia manualmente.
7. **Decisões de regra marcadas como provisórias no código:** prioridade de conflitos na matriz arcana (Anula > Resiste > Fraqueza > Igualdade), "Fraqueza" arcana com o mesmo efeito de "Resiste", faixas de `EffectLevelScaling` e a mecânica interpretada de cada Guarda.
8. **`CreatureType.MATRIX` sem uso em dano.** Mantida só como classificação; a referência `guia_tipagens_criaturas_rpg.md` não está no repositório.
