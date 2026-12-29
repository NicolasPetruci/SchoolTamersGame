---
baseline_commit: 0d1fc11
---

# Story 10.1: Semana 1 — embarque, ovo e primeira aula

Status: done

## Story

As a jogador,
I want viver a minha primeira semana na ilha,
so that eu me apegue à escola desde o começo.

## Acceptance Criteria

1. Um executor de cenas no motor toca passos em dados: fala, escolha de resposta, mover e virar personagem, câmera, espera, som, música, escurecer e ilustração (FR64). As stories 10.2 a 10.5 usam o mesmo.
2. Toda cena pode ser pulada (segurar) ou acelerada, por teclado, controle e mouse. Pular aplica os mesmos efeitos que ver.
3. Beat 1, embarque: depois da criação, a despedida dos pais e o discurso do Diretor Montclair, com ilustração.
4. Beat 2, ovo inicial: a Madre Tessália apresenta os 4 ovos, e a escolha que já existe acontece dentro da cena.
5. Beat 3, provocação: Cássio, Liriel e Nyx zombam do aluno, e o Guto o defende.
6. Beat 4, primeira aula: um professor cansado e o peso da cota da semana.
7. Beat 5, nascimento: quando o ovo inicial choca, a cena com ilustração toca em volta do nome da criatura.
8. Beats 3 e 4 tocam em data fixa pelo `StoryDirector`; cada cena toca uma vez, mesmo salvando, carregando ou trocando de tela. Saves antigos continuam abrindo, sem tocar o embarque de novo.
9. O beat de demonstração sai do jogo.
10. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Executor de cenas** (AC: 1, 2)
- [x] **T2. Embarque e ovo** (AC: 3, 4)
- [x] **T3. Provocação e primeira aula** (AC: 5, 6, 8)
- [x] **T4. Nascimento** (AC: 7)
- [x] **T5. Saves, beat de demonstração, testes e fechamento** (AC: 8, 9, 10)

## Dev Notes

- Texto e tom: `narrative-design.md` (Story Beats, Dialogue Framework, Key Conversations). As falas são primeira versão; Nicolas revisa.
- [ASSUMPTION] Datas: provocação no Dia 2 à tarde; primeira aula no Dia 3 de manhã. As aulas sorteadas não caem em cima delas, e a cena da primeira aula não conta na cota.
- [ASSUMPTION] O nascimento segue o ovo, não o calendário: um adorno pode adiantar, e o jogador pode atrasar. Se no Dia 6 o ovo inicial ainda não estiver na incubadora, a Madre Tessália lembra.
- Liriel e Nyx ainda não têm desenho: seguir `docs/guia-de-arte.md`, com as cores e o brasão das casas.
- Cenas curtas: até cerca de 1 minuto cada.

### Teste manual

1. Começar um jogo novo e jogar até o nascimento.
2. Pular uma cena e ver outra inteira.

### References

- [Source: epics.md#Story 10.1]; [Source: narrative-design.md]; [Source: game-architecture.md] (StoryDirector e cutscenes)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2660 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Falas para revisão de Nicolas em `10-1-falas.md`.
- Desvio: o ovo inicial nasce na hora da escolha (decisão da 3.1), e não em 5 dias como no documento de narrativa. A cena de nascimento toca no primeiro ovo da incubadora. Pergunta feita a Nicolas.
- A primeira aula é com o Prof. Dabih; a resposta na provocação não dá pontos de amizade.
- Não testado: jogo novo à mão do começo ao fim, controle físico, som ouvido.

### File List

- _bmad-output/implementation-artifacts/10-1-falas.md
- _bmad-output/implementation-artifacts/10-1-semana-1-embarque-ovo-e-primeira-aula.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/art/illustrations/embarque.png
- assets/art/illustrations/embarque.png.import
- assets/art/illustrations/nascimento.png
- assets/art/illustrations/nascimento.png.import
- assets/art/npcs/aurelio_montclair_walk.png
- assets/art/npcs/aurelio_montclair_walk.png.import
- assets/art/npcs/cassio_valmont_walk.png
- assets/art/npcs/cassio_valmont_walk.png.import
- assets/art/npcs/dabih_walk.png
- assets/art/npcs/dabih_walk.png.import
- assets/art/npcs/guto_pedreira_walk.png
- assets/art/npcs/guto_pedreira_walk.png.import
- assets/art/npcs/liriel_idle.png
- assets/art/npcs/liriel_idle.png.import
- assets/art/npcs/liriel_walk.png
- assets/art/npcs/liriel_walk.png.import
- assets/art/npcs/mae_idle.png
- assets/art/npcs/mae_idle.png.import
- assets/art/npcs/mae_walk.png
- assets/art/npcs/mae_walk.png.import
- assets/art/npcs/nyx_idle.png
- assets/art/npcs/nyx_idle.png.import
- assets/art/npcs/nyx_walk.png
- assets/art/npcs/nyx_walk.png.import
- assets/art/npcs/pai_idle.png
- assets/art/npcs/pai_idle.png.import
- assets/art/npcs/tessalia_ceres_walk.png
- assets/art/npcs/tessalia_ceres_walk.png.import
- common/content_db.gd
- common/controls.gd
- common/game_state.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/story/beats/demo_primeiro_aviso.tres
- data/story/beats/lembrete_ovo.tres
- data/story/beats/primeira_aula.tres
- data/story/beats/provocacao.tres
- data/story/characters/liriel.tres
- data/story/characters/mae.tres
- data/story/characters/nyx.tres
- data/story/characters/pai.tres
- data/story/cutscenes/embarque.tres
- data/story/cutscenes/lembrete_ovo.tres
- data/story/cutscenes/nascimento.tres
- data/story/cutscenes/nascimento_boas_vindas.tres
- data/story/cutscenes/ovo_inicial.tres
- data/story/cutscenes/primeira_aula.tres
- data/story/cutscenes/provocacao.tres
- project.godot
- resources/story/cutscene_data.gd
- resources/story/cutscene_data.gd.uid
- resources/story/cutscene_rules.gd
- resources/story/cutscene_rules.gd.uid
- resources/story/story_beat_data.gd
- scenes/character_creation/character_creation.gd
- scenes/cutscene/cutscene_actor.gd
- scenes/cutscene/cutscene_actor.gd.uid
- scenes/cutscene/cutscene_box.gd
- scenes/cutscene/cutscene_box.gd.uid
- scenes/cutscene/cutscene_player.gd
- scenes/cutscene/cutscene_player.gd.uid
- scenes/cutscene/cutscene_stage.gd
- scenes/cutscene/cutscene_stage.gd.uid
- scenes/incubator/incubator_ui.gd
- scenes/player/player.gd
- scenes/school/school_hub.gd
- scenes/ui/hold_button.gd
- systems/story/story_director.gd
- systems/story/story_rules.gd
- tests/common/test_art_library.gd
- tests/common/test_content_db.gd
- tests/scenes/test_calendar_page.gd
- tests/scenes/test_cutscene.gd
- tests/scenes/test_cutscene.gd.uid
- tests/scenes/test_lesson_flow.gd
- tests/scenes/test_new_game_starter.gd
- tests/scenes/test_notebook_maps.gd
- tests/scenes/test_school_hub_flow.gd
- tests/scenes/test_school_hub_warnings.gd
- tests/systems/story/test_story_director.gd
- tools/art/build_illustrations.gd
- tools/art/build_illustrations.gd.uid
- tools/art/build_npcs.gd
- tools/art/npc_drawings.gd

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
