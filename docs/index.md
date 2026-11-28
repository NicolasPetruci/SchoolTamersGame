# School Tamers — Índice da Documentação

**Tipo:** monólito (1 parte) — jogo
**Linguagem principal:** GDScript (Godot 4.7)
**Arquitetura:** cenas Godot + Resources de dados + autoloads; combate tático por turnos em grid isométrico
**Última atualização:** 2026-11-28 (scan exaustivo)

## Visão geral

RPG 2D isométrico de domar criaturas: overworld com monstros selvagens, combate tático por turnos com as regras do sistema próprio "Son of History" (atributos, d20, 25 tipos de dano, 64 efeitos), evolução de criaturas, save em 3 slots e multiplayer LAN coop (MVP). Protótipo com arte gerada por código e iluminação dinâmica do addon Lit.

## Referência rápida

- **Stack:** Godot 4.7 · GDScript · addon Lit 1.1.2 · ENet · ResourceSaver
- **Ponto de entrada:** `scenes/main_menu/main_menu.tscn`; autoloads `GameState`, `SaveManager`, `NetworkManager`, `LitManager`
- **Núcleo:** `scenes/combat/combat.gd` (combate), `scenes/main/main.gd` (overworld), `resources/creature/creature.gd` (criatura)
- **Banco de dados:** nenhum — Resources `.tres` em `user://saves`
- **Deploy:** nenhum preset de export nem CI

## Documentação gerada

- [Visão Geral do Projeto](./project-overview.md) — resumo, funcionalidades e stack
- [Arquitetura](./architecture.md) — camadas, fluxo de cenas, estado, multiplayer, iluminação, riscos técnicos
- [Sistema de Combate](./combat-system.md) — regras completas como implementadas (acerto, dano, tipos, efeitos, IA, XP)
- [Modelos de Dados](./data-models.md) — todas as classes Resource, tabelas e conteúdo de exemplo
- [Inventário de Componentes](./component-inventory.md) — autoloads, cenas, UI, sinais, RPCs, inputs
- [Inventário de Assets](./asset-inventory.md) — ícones, arte procedural, addon Lit
- [Árvore de Código](./source-tree-analysis.md) — estrutura anotada e pontos de entrada
- [Guia de Desenvolvimento](./development-guide.md) — setup, execução, multiplayer local, tarefas comuns, convenções

## Documentação existente

Nenhum README ou documento de design no repositório. As fontes de regras citadas no código ficam fora dele: a página "Danos & Efeitos" do sistema "Son of History" (Notion) e `guia_tipagens_criaturas_rpg.md`. `addons/lit/README.md` documenta o addon de terceiros.

## Primeiros passos

1. Instale o Godot 4.7 e importe `project.godot`.
2. Confirme o plugin **Lit** habilitado.
3. **F5** → Novo Jogo. Setas para andar, Espaço para a bolsa, **C** para um combate de teste.

Para planejar features novas (GDD/PRD/arquitetura em modo brownfield), use este `index.md` como entrada.
