# School Tamers — Inventário de Assets

**Data:** 2026-11-28

## Resumo

| Categoria | Local | Qtde | Tamanho | Uso no código |
|---|---|---|---|---|
| Ícones de itens (PNG) | `tiles/` | 64 | ~552 KB | ícones de itens e fallbacks da bolsa |
| Spritesheet | `tilemap/RPG_Fantasy_Starter_Pack.png` | 1 | ~52 KB | **não referenciado** |
| Ícone do projeto | `icon.svg` | 1 | 1 KB | `config/icon` |
| Addon de iluminação | `addons/lit/` | 224 arquivos | ~929 KB | shaders, LUTs, nós, ícones de editor |
| Áudio | — | 0 | — | nenhum |
| Fontes | — | 0 | — | fonte padrão do Godot |
| Sprites de personagem/monstro | — | 0 | — | desenhados por código em `_draw()` |

## Arte procedural (sem assets)

Tudo o que se move ou compõe o mapa é desenhado por código:

| Elemento | Script | Forma |
|---|---|---|
| Jogador | `player.gd:_draw` | sombra + corpo azul + cabeça + "nariz" vermelho na direção do movimento, balanço ao andar |
| Monstro selvagem | `wild_monster.gd:_draw` | sombra + corpo e cabeça vermelhos (igual para todas as espécies) |
| Curandeiro | `healer_npc.gd:_draw` | sombra + corpo e cabeça azuis |
| Pedra / árvore | `scenery_prop.gd:_draw` | elipses cinza / tronco + copa verde |
| Chão | `main.gd:_build_ground` | 144 losangos com verde em ruído Perlin |
| Tabuleiro de combate | `combat.gd` | losangos cinza alternados, marcadores quadrado/triângulo/círculo |

## Ícones referenciados

| Asset | Usado por |
|---|---|
| `tiles/pouch_LVL_01.png` | fallback de ícone de item (bolsa) |
| `tiles/eyeball_01.png` | fallback de retrato de criatura (bolsa) |
| Outros via `.tres` | `icon` da Poção de Cura, Tocha, Chave Antiga e Pedra Brilhante |

Os demais ícones (armas, comidas, poções, moedas, ferramentas, livros etc.) estão disponíveis para itens futuros.

## Addon Lit (terceiro)

- **Lit 1.1.2** — "Drop-in 2D lighting for Godot 4 – with no light limit", Fading Lantern Games. Licença em `addons/lit/LICENSE`.
- Subpastas: `nodes/` (incl. `post/`), `runtime/` (incl. `registry/`), `shaders/` (`receiver/`, `post/`, `sdf/`), `luts/`, `editor/`, `icons/`, `branding/`.
- Exige os ~28 `shader_globals` `lit_*` em `project.godot` — não remova esses blocos ao editar o arquivo.
