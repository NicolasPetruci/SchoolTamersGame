# School Tamers — Guia de Desenvolvimento

**Data:** 2026-11-28

## Pré-requisitos

- **Godot 4.7** (versão padrão, não .NET — não há C#). Uma versão anterior pode recusar o projeto por causa da feature tag `4.7` e dos `.gd.uid`.
- Windows: o driver configurado é **D3D12**. Se a GPU não suportar, troque `rendering/rendering_device/driver.windows` para `vulkan` nas Configurações do Projeto.
- Nenhum gerenciador de pacotes: o addon Lit já está versionado em `addons/lit/`.

## Setup

1. Clone o repositório.
2. Abra o Godot e importe `project.godot` (a primeira abertura gera `.godot/`, que está no `.gitignore`).
3. Confirme em *Projeto → Configurações → Plugins* que **Lit** está habilitado.

## Rodar

- **F5** no editor (cena principal: `scenes/main_menu/main_menu.tscn`), ou por linha de comando:

```bash
godot --path .
```

- Para abrir direto no overworld: abra `scenes/main/main.tscn` e use **F6**.

### Controles

| Contexto | Comando |
|---|---|
| Overworld | setas: andar · Espaço: bolsa · C: combate de debug · clique no curandeiro (de perto): curar |
| Combate | arrastar a própria unidade: mover · clique: mirar/inspecionar · arrastar no vazio ou setas: câmera · roda: zoom |

### Testar multiplayer localmente

1. Rode duas instâncias (no editor: *Depurar → Personalizar Instâncias de Execução → 2*, ou dois processos `godot --path .`).
2. Instância A: Multiplayer → **Hospedar**.
3. Instância B: Multiplayer → digite `127.0.0.1` → **Entrar**.
4. Ambas vão para o overworld; esbarrar num monstro inicia o combate coop.

Porta: **8910/UDP** (liberar no firewall para testar entre máquinas).

## Saves

Ficam em `user://saves/slot_1.json` … `slot_3.json` (Story 4.1), com o save anterior em `.bak`. No Windows: `%APPDATA%\Godot\app_userdata\School Tamers\saves\`. São JSON indentado — dá para ler ou editar à mão; um arquivo estragado aparece como "Página rasgada". Os `slot_N.tres` do protótipo são importados uma vez e viram `.tres.old`. Apague a pasta para zerar.

## Tarefas comuns

### Criar uma criatura nova
1. No FileSystem, *Novo Recurso → CreatureData* em `resources/creature/`.
2. Preencha atributos, `vida`/`vigor` (Stat), `energia`, ataques (`AttackData`), habilidade e, se quiser, `evolution_line`.
3. Para aparecer no mapa, adicione-a **nas duas listas** de `scenes/main/main.gd`: `wild_creature_pool` (preload) e `WILD_CREATURE_PATHS` (mesmo índice).

### Criar um ataque com efeito
Em `AttackData`, marque `has_damage_type` e escolha o tipo; marque `has_bonus_effect` e escolha um `EffectCatalog.Kind`. Os campos de texto só leitura (`damage_category_reference`, `bonus_effect_description`) mostram a regra no Inspector (o script é `@tool`).

### Mudar regras de dano/efeito
- Tabelas: `resources/damage_type/damage_type.gd`, `resources/effect_catalog/effect_catalog.gd`, `resources/growth/effect_level_scaling.gd`.
- Mecânica: `scenes/combat/combat.gd` — `_apply_attack_type_modifiers`, `_apply_guard`, `_apply_group_control`, `_apply_instant_group_control`, `_apply_special_effect`, `_deal_damage`.

### Adicionar um efeito novo ao catálogo
Acrescente o valor **no fim** do enum `EffectCatalog.Kind` (nunca no meio — `.tres` e saves guardam o número), a entrada em `DATA` e o `match` correspondente em `combat.gd`.

## Convenções de código

- GDScript com tipagem estática; `class_name` para classes reutilizáveis.
- Indentação com tab; UTF-8; fim de linha LF (`.editorconfig`, `.gitattributes`).
- Identificadores em inglês; enums, textos de jogo e comentários em português **sem acento**.
- Comentários `##` explicam o *porquê* (decisões, bugs corrigidos, simplificações) — mantenha o padrão.
- UI construída por código em `_build_ui()`.
- Referências ao Lit e ao `LitReceiver` via `preload()`.
- Mensagens de commit em português, no imperativo ("Adiciona…", "Corrige…").

## Testes

Não há framework de teste nem testes automatizados. A verificação hoje é manual (tecla C para combate rápido). Opções para adotar: **GUT** ou **gdUnit4**. Bons primeiros alvos, por serem lógica pura sem cena: `CreatureData.add_xp`, `Stat`, `DamageType.get_arcane_relation`, `EffectLevelScaling`, `InventoryData.add_item`.

## Build / Export

Não há `export_presets.cfg` nem CI. Para gerar um executável: *Projeto → Exportar*, adicionar o preset da plataforma e instalar os export templates do Godot 4.7.
