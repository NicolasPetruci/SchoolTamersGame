---
baseline_commit: 701bab9
---

# Story 4.10: A carta dos pais

Status: done

## Story

As a jogador,
I want receber cartas dos meus pais,
so that eu sinta de onde vim.

## Acceptance Criteria

1. **Embarque.** No jogo novo solo, ao chegar ao hub pela primeira vez, abre o bilhete de despedida e o jogador recebe 3 Pães caseiros, uma vez só. Save antigo, load e volta de viagem não entregam de novo.
2. **Carta mensal.** Quando o mês M vira (dias 29, 57...), chega a carta do mês M com 25% da mesada (`parents_letter_percent`) e a mensagem de saudade. As moedas entram uma vez, na virada. Vale também quando o mês vira na volta da região.
3. **Pedido.** A carta de mês par (2, 4...) deixa escolher 1 item grátis: Pão caseiro, Torta da mamãe, Chá de ervas da vó, Adorno entalhado ou Ninho de palha trançada; ou "Não preciso de nada". Adorno e ninho pedem o tipo de criatura. Cancelar no meio não perde a escolha.
4. **Entrega.** O item pedido chega junto com a carta seguinte, uma vez, e a carta diz o que veio.
5. **Fila do hub.** A carta não lida abre na fila, depois da mesada e antes dos beats. Várias cartas abrem em ordem. Carta não lida sobrevive ao save.
6. **Biblioteca.** A aba Biblioteca do Caderno lista o bilhete e as cartas, da mais nova para a mais antiga; a página direita mostra o texto da escolhida. Vazia, mostra o estado vazio.
7. **Itens.** Pão caseiro (Vida 1d6), Torta da mamãe (Vida 1d20), Chá de ervas da vó (Vigor 1d12). Adorno entalhado: +1 em Resistência no nascimento. Ninho: choca 1 dia antes. Um por tipo de criatura das espécies com ovo. Não são vendidos na loja.
8. **Save.** Chave opcional, sem subir a versão; dados ruins não quebram.
9. Telas pela `ModalScreen`, com o guia de foco, teclado, controle e mouse; cabem em 640×360 e 1152×648.
10. Testes gdUnit4. Suíte verde e fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.

## Tasks / Subtasks

- [x] **T1. Itens dos pais** (AC: 7)
- [x] **T2. Correio: estado, regra e save** (AC: 1, 2, 3, 4, 8)
- [x] **T3. Tela da carta e fila do hub** (AC: 1, 3, 5, 9)
- [x] **T4. Aba Biblioteca** (AC: 6, 9)
- [x] **T5. Fechamento** (AC: 10)

## Dev Notes

### Decisões e suposições

- A cena do embarque é da 10.1. Até lá, o bilhete abre na primeira chegada ao hub do jogo novo.
- Conflito nos documentos: a tabela de lore do narrative-design põe o primeiro pedido na carta do mês 1; o epics e o GDD dizem "meses pares". Vale o epics.
- "Tipo à escolha" oferece só os tipos das espécies que têm ovo.
- Os pais escrevem com voz própria: simples, carinhosa, sem dinheiro sobrando. O rio e o sonho do cavaleiro vêm do narrative-design.

### Teste manual (fim do Epic 4)

1. Jogo novo: ler o bilhete e achar 3 Pães caseiros na Bolsa.
2. Virar o mês 1 (carta com 50 moedas) e o mês 2 (pedido de item).
3. Virar o mês 3 e receber o item pedido.
4. Reler tudo na aba Biblioteca.

### References

- [Source: epics.md#Story 4.10]; FR53; [Source: gdd.md#Economy and Resources]; [Source: narrative-design.md#Os pais]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1684 casos, 0 falhas, 0 órfãos (eram 1645). Fumaças OK com o hash. Carta e Biblioteca capturadas em janela real em 1152×648 e 640×360; mouse e controle físicos ficam para o teste manual.
- O bilhete é entregue no ramo de jogo novo do `player.gd`, só com aluno criado, e depois dos itens iniciais (os pães são cura e impediriam a poção inicial).
- A entrega olha só a carta do mês anterior. Um pedido respondido depois de outra virada de mês se perderia; a fila do hub abre a carta antes disso.
- Ícones dos itens novos são provisórios.
- Entraram os `.uid` de três testes da 4.9 que tinham ficado de fora.

### File List

- common/game_events.gd
- data/adornments/adorno_entalhado_bestas.tres
- data/adornments/adorno_entalhado_celestiais.tres
- data/adornments/adorno_entalhado_draconicos.tres
- data/adornments/adorno_entalhado_elementais.tres
- data/adornments/adorno_entalhado_espirituais.tres
- data/adornments/adorno_entalhado_golens.tres
- data/adornments/adorno_entalhado_mortos_vivos.tres
- data/adornments/ninho_trancado_bestas.tres
- data/adornments/ninho_trancado_celestiais.tres
- data/adornments/ninho_trancado_draconicos.tres
- data/adornments/ninho_trancado_elementais.tres
- data/adornments/ninho_trancado_espirituais.tres
- data/adornments/ninho_trancado_golens.tres
- data/adornments/ninho_trancado_mortos_vivos.tres
- data/balance/balance.tres
- data/items/cha_de_ervas.tres
- data/items/pao_caseiro.tres
- data/items/torta_da_mamae.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/balance/balance_config.gd
- resources/mail/letter_state.gd
- resources/mail/letter_state.gd.uid
- resources/mail/mail_state.gd
- resources/mail/mail_state.gd.uid
- resources/player/player.gd
- scenes/mail/letter_text.gd
- scenes/mail/letter_text.gd.uid
- scenes/mail/letter_ui.gd
- scenes/mail/letter_ui.gd.uid
- scenes/notebook/library_page.gd
- scenes/notebook/library_page.gd.uid
- scenes/notebook/notebook_ui.gd
- scenes/player/player.gd
- scenes/school/school_hub.gd
- systems/calendar/calendar.gd
- systems/economy/parents_mail.gd
- systems/economy/parents_mail.gd.uid
- systems/save/save_serializer.gd
- tests/common/test_content_db.gd
- tests/scenes/test_letter_ui.gd
- tests/scenes/test_letter_ui.gd.uid
- tests/scenes/test_library_page.gd
- tests/scenes/test_library_page.gd.uid
- tests/scenes/test_new_game_farewell.gd
- tests/scenes/test_new_game_farewell.gd.uid
- tests/scenes/test_school_hub_letters.gd
- tests/scenes/test_school_hub_letters.gd.uid
- tests/scenes/test_shop_ui.gd.uid
- tests/systems/economy/test_economy.gd
- tests/systems/economy/test_economy.gd.uid
- tests/systems/economy/test_parents_mail.gd
- tests/systems/economy/test_parents_mail.gd.uid
- tests/systems/economy/test_shop.gd.uid
- tests/systems/save/test_mail_save.gd
- tests/systems/save/test_mail_save.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T5 concluídas. Status → done.
