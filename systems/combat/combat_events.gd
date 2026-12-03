class_name CombatEvents
extends RefCounted
## Eventos de um combate (uma instância por luta, não é autoload).
##
## O controlador emite; a cena (log, grade, HUD) e, no Epic 4, o
## ReactionSystem do aluno escutam. `ctx` é um Dictionary para poder crescer
## sem mudar a assinatura (ver Dev Notes da Story 1.4 para as chaves).

## Começo de uma rodada, inclusive a 1ª: {round}. A ação do aluno já foi
## renovada quando ele chega (Story 2.3: a gema acende).
signal round_started(ctx: Dictionary)
## Começo do turno de uma unidade: {unit, round}.
signal turn_started(ctx: Dictionary)
## Golpe que errou: {attacker, target, natural, kind} (kind: basic, technique, area).
signal attack_missed(ctx: Dictionary)
## Golpe que acertou: {attacker, target, damage, critical, kind} (kind: basic,
## counter, technique, area, tree_fall).
signal hit_landed(ctx: Dictionary)
## Técnica, Magia ou área usada: {attacker, attack, targets}.
signal technique_used(ctx: Dictionary)
## Unidade cuja vida chegou a 0: {unit, by} (by = quem causou; null para veneno,
## árvore e efeitos).
signal unit_fell(ctx: Dictionary)

## O aluno agiu pelo Intervir (Story 2.4): {side, action, skill_id, target}
## (action: &"attack", &"skill", &"item"; target = CombatUnit ou null). A ação
## da rodada já foi gasta quando ele chega. O ReactionSystem (2.5) escuta.
signal student_acted(ctx: Dictionary)

## Linha de log pedida pelo controlador (o texto é o mesmo do protótipo; a
## chave de tradução vem depois). A cena escreve no painel de log.
signal message_logged(text: String)
## O estado mudou no meio de uma resolução: a cena redesenha a grade.
signal state_changed
## Um comando terminou de ser resolvido.
signal command_resolved(command: Dictionary)
## Item usado na bolsa: a cena tira a pilha vazia do inventário (o sistema de
## combate não mexe no GameState).
signal item_consumed(stack: ItemStackData)
## Rolagem de d20 relevante (acerto, teste oposto, iniciativa, fuga), em dados
## para a cena montar o texto por chave (Story 1.6). Chaves:
## kind (&"hit", &"opposed", &"initiative", &"flee"), actor, target, natural,
## terms [{label, value}], total, against ({label, value} ou, no oposto,
## {label: &"defense", actor, natural, terms, total}; vazio na iniciativa),
## actor_name (só quando o ator não é CombatUnit: o aluno, Story 2.4) e
## outcome (&"hit", &"miss", &"critical", &"fumble", &"no_dodges",
## &"auto_hit", &"perfect_block", &"defense_fumble", &"fled", &"flee_failed",
## &"initiative").
signal roll_made(roll: Dictionary)
