# Deferred Work

Achados reais que já existiam antes da mudança que os revelou. Cada item cita a origem.

## Da revisão de `spec-efeitos-combatunit.md` (2026-11-28)

- **Unidade atordoada não conta o tempo das guardas nem do efeito negativo.** O ramo de atordoamento em `_start_next_turn` (`scenes/combat/combat.gd`, `consume_stun`) só chama `tick_end_of_turn()` e pula `tick_guards_end_of_turn`/`tick_negative_effect_end_of_turn`. Guardas e negativos de uma unidade atordoada ficam "congelados" durante o atordoamento.
- ~~**Troca de criatura herda estado da anterior.**~~ **Resolvido (2026-11-28):** a troca chama `CombatUnit.reset_battle_state()`, que também limpa `regen_turns`/`regen_amount` e `_modifiers`. A Sessão 1 deve usar o mesmo método na troca obrigatória. `movement_used_this_turn` ficou de fora de propósito: é o orçamento de movimento do turno (vive em `combat.gd`, não na criatura), e zerá-lo permitiria andar, trocar e andar de novo no mesmo turno.
- **Purificação só limpa o marcador.** Ela zera `active_negative_effect`, mas `stunned_turns`, `poison_turns` e modificadores de atributo criados pelo efeito continuam (Atordoamento purificado ainda tira turnos; Sangramento purificado ainda causa dano).
- **Cliente em coop calcula movimento/reserva sem as guardas do host.** `rpc_apply_state` não sincroniza `active_guards`/`active_negative_effect`, então destaque de movimento e botão de custo no cliente podem divergir do host (o host valida e recusa em silêncio). Já existia antes com `creature.movement`.
- **Guarda consumida para resistir não tira a defesa temporária.** Resistência Física/Mágica/Arcana consumida por "qualquer Guarda" (`_consume_any_guard_to_resist`) sai de `active_guards`, mas a entrada correspondente em `temp_defenses` fica até o fim da luta.
