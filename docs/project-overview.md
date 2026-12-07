# School Tamers — Visão Geral do Projeto

**Data:** 2026-11-28
**Tipo:** Jogo (Godot 4.7, GDScript) — monólito, 1 parte
**Arquitetura:** Cenas Godot + Resources de dados + autoloads (singletons); combate tático em turnos num grid isométrico

## Resumo executivo

School Tamers é um RPG de "domar criaturas" em 2D isométrico. O jogador anda por um overworld pequeno (grid 12×12), esbarra em monstros selvagens que vagueiam pelo mapa e entra num **combate tático por turnos** num tabuleiro isométrico gerado proceduralmente (arena de 7–20 × 5–20 células com cantos cortados, buracos, pedras que dão altura e árvores destrutíveis).

As regras de combate vêm de um sistema de RPG de mesa próprio, chamado no código de **"Son of History"** (página "Danos & Efeitos" do Notion do autor): 8 atributos de −10 a +5, rolagens 1d20, Classe de Esquiva, 25 tipos de dano em 3 categorias (Físico / Mágico / Arcano), uma matriz arcana "pedra-papel-tesoura", 5 tipos de Defesa e um catálogo de 64 efeitos (20 Guardas, 26 Controles de Grupo, 18 Efeitos Especiais) — todos com mecânica implementada.

Estado atual: **protótipo funcional / vertical slice inicial**. Toda a arte é desenhada por código (elipses e polígonos via `_draw()`); os únicos assets de imagem são ícones de itens. Não há áudio, testes automatizados, CI nem localização.

## Funcionalidades implementadas

| Área | O que existe |
|---|---|
| Menus | Menu principal (Novo Jogo / Continuar / Multiplayer / Opções / Sair), Opções (volume master e tela cheia, sem persistir) |
| Overworld | Mapa isométrico 12×12 com chão em ruído Perlin, pedras/árvores aleatórias com colisão e oclusão de luz, NPC curandeiro, até 6 monstros selvagens vagando (1 novo a cada 60 s) |
| Iluminação | Addon **Lit 1.1.2** (Fading Lantern Games): ambiente escurecido, tocha do jogador com sombras, ambiente próprio do combate |
| Criaturas | Até 3 domadas; nível 1–30, XP (nível N exige N×100), crescimento por nível, pontos de atributo nos níveis 5/10/15/20/25/30, linhas evolutivas com passivas |
| Combate | Iniciativa 1d20+Sentidos, movimento por arrastar, ataque básico, técnicas/magias com custo, ataques em área com pré-visualização, habilidade especial, defender, fugir, bolsa (itens/troca de criatura, 3 ações bônus), altura, árvores, visão por tocha, câmera com zoom/pan, IA |
| Encontros | 30% de chance de "ninhada" (1d6 da mesma espécie, vida dividida) |
| Inventário | Bolsa em abas (Criaturas / Cura / Gerais / Chave), detalhe da criatura e distribuição de pontos |
| Save/Load | 3 slots em `user://saves/slot_N.json`, JSON versionado com `.bak` (`systems/save/`) |
| Multiplayer | LAN por IP (ENet, porta 8910, 1v1): overworld sincronizado e combate coop host-autoritativo (MVP com simplificações) |

## Stack tecnológica

| Categoria | Tecnologia | Versão / Nota |
|---|---|---|
| Engine | Godot | 4.7 (feature tag em `project.godot`), renderer Forward Plus |
| Linguagem | GDScript | tipagem estática usada amplamente |
| Física | Jolt Physics (3D) | configurado; o jogo é 2D e usa física 2D padrão |
| Driver gráfico (Windows) | Direct3D 12 | `rendering_device/driver.windows="d3d12"` |
| Iluminação 2D | Addon Lit | 1.1.2, plugin de editor + autoload `LitManager` + ~28 shader globals |
| Rede | `ENetMultiplayerPeer` + `@rpc` | API de multiplayer nativa do Godot |
| Persistência | JSON (`SaveService`) | `.json` em `user://saves` |
| Licença | MIT | `MIT License.txt` |

## Classificação da arquitetura

- **Repositório:** monólito (um único projeto Godot na raiz).
- **Padrão:** orientado a cenas. Dados de jogo são `Resource` (`resources/`), lógica de cena em `scenes/`, utilitários e singletons em `common/`.
- **Estado global:** 3 autoloads próprios (`GameState`, `SaveManager`, `NetworkManager`) + `LitManager` do addon.
- **UI:** construída 100% por código (os `.tscn` são praticamente só um nó raiz com script).

## Documentação detalhada

- [Arquitetura](./architecture.md)
- [Sistema de Combate](./combat-system.md)
- [Modelos de Dados (Resources)](./data-models.md)
- [Inventário de Componentes](./component-inventory.md)
- [Inventário de Assets](./asset-inventory.md)
- [Árvore de Código](./source-tree-analysis.md)
- [Guia de Desenvolvimento](./development-guide.md)
