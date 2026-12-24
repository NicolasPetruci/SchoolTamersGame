---
baseline_commit: a83d076
---

# Story 6.3: Níveis e missões de grau

Status: done

## Story

As a jogador,
I want subir de nível com cada NPC,
so that eu ganhe o que ele oferece.

## Acceptance Criteria

1. **Limiares** 4/6/8/10/12/14 no `BalanceConfig`. Ao chegar ao limiar os pontos travam: não sobem nem descem até a missão de grau ser feita (FR47).
2. **Missão de grau (FR49)** por nível e NPC, como dado, de 4 tipos: presente (entregar itens), pegar algo (buscar um objeto num ponto do mapa), lutar (vencer o NPC) e passar tempo juntos (gasta 1 período).
3. **Subida.** Feita a missão, o nível sobe 1, o saldo zera, `friendship_level_changed` sai e o NPC libera o que o novo nível dá: itens, habilidade do aluno ou serviço.
4. **Serviços** reais: `incubator_loan` (incubadora de graça) e `shop_discount` (desconto na loja do Teo).
5. **Pontos negativos nunca derrubam um nível**; a aversão de raça some no nível 5.
6. **Aba Amizades** do Caderno: rostos dos NPCs conhecidos, nível de 1 a 7, progresso até o limiar, missão de grau pendente e o que já foi liberado.
7. **Save** guarda a missão em andamento; save antigo e dados estragados abrem com o padrão.
8. **Validador** cobre missões e recompensas. Teo Malaquias tem as missões 1→2 e 2→3.
9. Teclado, controle e mouse, em 640×360 e 1152×648. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Limiares, trava e subida** (AC: 1, 3, 5)
- [x] **T2. Dados das missões de grau e recompensas, com validador** (AC: 2, 3, 8)
- [x] **T3. Fluxo com o NPC no mapa, os 4 tipos** (AC: 2)
- [x] **T4. Serviços** (AC: 4)
- [x] **T5. Aba Amizades** (AC: 6)
- [x] **T6. Save e fechamento** (AC: 7, 9)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Nível sem missão escrita: os pontos travam no limiar e a aba diz que essa amizade continua depois. A v1.0 vai até o nível 3.
- [ASSUMPTION] Perder a luta de grau não tem punição além do resultado normal de um treino; tenta-se de novo no dia seguinte.
- [ASSUMPTION] Desconto do Teo: 10% (narrativa: "Mapa da Allegria, dez moedas. Pra bolsista, nove").
- [ASSUMPTION] A missão de grau não gasta o limite de conversas do dia.
- [ASSUMPTION] Só aparece na aba quem o aluno já conheceu.

### Teste manual (fim do Epic 6)

1. Levar o Teo ao limiar, fazer a missão, ver o nível subir e o desconto na loja.
2. Ver a aba Amizades antes, com missão pendente e depois.
3. Salvar com a missão em andamento e carregar.

### References

- [Source: epics.md#Story 6.3]; FR46, FR47, FR49; [Source: gdd.md] (Amizade); [Source: EXPERIENCE.md] (Amizades)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2072 casos, 0 falhas. Fumaças com o mesmo hash.
- Recompensa que não cabe fica guardada e é entregue numa conversa seguinte.
- A missão de passar tempo só pode ser feita antes do toque de recolher.
- Lutar e pegar algo só foram testados com dados de teste; o conteúdo vem nas 6.5 a 6.7.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/6-3-niveis-e-missoes-de-grau.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- common/game_events.gd
- data/balance/balance.tres
- data/dialogue/npcs/teo_malaquias.dialogue
- data/localization/dialogue.csv
- data/localization/dialogue.pt_BR.translation
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/npcs/teo_malaquias.tres
- resources/balance/balance_config.gd
- resources/npc/friendship_reward_data.gd
- resources/npc/friendship_reward_data.gd.uid
- resources/npc/grade_mission_data.gd
- resources/npc/grade_mission_data.gd.uid
- resources/npc/npc_data.gd
- resources/school/school_layout.gd
- resources/school/school_layout.gd.uid
- resources/social/npc_friendship_state.gd
- scenes/common/mission_object.gd
- scenes/common/mission_object.gd.uid
- scenes/common/npc_actor.gd
- scenes/common/npc_talk_flow.gd
- scenes/common/npc_talk_flow.gd.uid
- scenes/common/training_fight.gd
- scenes/common/training_fight.gd.uid
- scenes/incubator/incubator_ui.gd
- scenes/notebook/friends_page.gd
- scenes/notebook/friends_page.gd.uid
- scenes/notebook/notebook_ui.gd
- scenes/region/region.gd
- scenes/school/lesson_flow.gd
- scenes/school/school_hub.gd
- scenes/shop/shop_ui.gd
- systems/economy/shop.gd
- systems/eggs/hatchery.gd
- systems/save/save_serializer.gd
- systems/social/dialogue_catalog.gd
- systems/social/friendship.gd
- systems/social/friendship_rules.gd
- tests/common/test_content_grade.gd
- tests/common/test_content_grade.gd.uid
- tests/scenes/test_friends_page.gd
- tests/scenes/test_friends_page.gd.uid
- tests/scenes/test_npc_talk_flow.gd
- tests/scenes/test_npc_talk_flow.gd.uid
- tests/systems/social/test_friendship_grade.gd
- tests/systems/social/test_friendship_grade.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
