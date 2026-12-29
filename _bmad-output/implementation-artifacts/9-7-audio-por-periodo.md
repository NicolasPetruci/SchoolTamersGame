---
baseline_commit: f13073a
---

# Story 9.7: Áudio por período

Status: done

## Story

As a jogador,
I want músicas que mudem com o dia e com a luta,
so that o clima acompanhe o momento.

## Acceptance Criteria

1. Existem os barramentos Master, Música, SFX e UI, e todo som passa pelo barramento certo.
2. O `MusicDirector` faz crossfade entre manhã, tarde, noite, combate, Provação e PvP quando o período ou o contexto muda (NFR12), sem cortes, sem duas músicas presas e sem reiniciar a mesma faixa.
3. No diálogo toca no máximo um som curto do personagem por fala, sem dublagem (NFR10).
4. Há sons para as ações principais: menu, dado, acerto, erro, crítico, falha crítica (grave), cura, Vida baixa, criatura caída, nascimento do ovo, evolução, vitória, derrota, compra e virada de período.
5. A aba Opções do Caderno tem o volume de cada barramento, salvo em `user://settings.cfg`.
6. Faltando um arquivo de áudio, o jogo segue em silêncio, sem erro.
7. Cada som é um arquivo separado, trocável pelo nome, com guia para isso.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Barramentos, volume e `settings.cfg`** (AC: 1, 5)
- [x] **T2. MusicDirector** (AC: 2, 6)
- [x] **T3. Faixas provisórias** (AC: 2, 7)
- [x] **T4. Efeitos e voz do diálogo** (AC: 3, 4, 6)
- [x] **T5. Guia, testes e fechamento** (AC: 7, 8)

## Dev Notes

### Decisões e suposições

- Nicolas ainda não tem música. As faixas são originais, geradas por script, provisórias, e no espírito de "orquestra leve" do GDD. Nada é baixado.
- Nomes da arquitetura: `mus_<contexto>.ogg` e `sfx_<evento>.wav`, em `assets/audio/`.
- [ASSUMPTION] `settings.cfg` nasce aqui com a seção de áudio; a 9.8 e a 9.9 acrescentam as suas.
- [ASSUMPTION] Volumes iniciais moderados (Música abaixo dos efeitos).
- Os sons não mudam o ritmo da luta nem o RNG das regras.

### Teste manual (fim do Epic 9)

1. Passar por manhã, tarde e noite e entrar numa luta: ouvir a troca de música.
2. Baixar cada volume, fechar o jogo e abrir de novo.
3. Dizer quais sons incomodam.

### References

- [Source: epics.md#Story 9.7]; [Source: gdd.md#Audio and Music]; [Source: game-architecture.md] (D11, nomes de áudio); [Source: EXPERIENCE.md]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2540 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- 6 músicas e 21 arquivos de efeito e voz originais, gerados por tools/audio, 5,6 MB. Nada baixado.
- Volume igualado (-20 LUFS), sem clipping, laço conferido por amostra.
- Volumes em user://settings.cfg; arquivo estragado cai no padrão.
- NINGUÉM OUVIU: melodias, equilíbrio e laço dependem do teste de Nicolas.

### File List

- _bmad-output/implementation-artifacts/9-7-audio-por-periodo.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/audio/music/mus_combate.ogg
- assets/audio/music/mus_combate.ogg.import
- assets/audio/music/mus_manha.ogg
- assets/audio/music/mus_manha.ogg.import
- assets/audio/music/mus_noite.ogg
- assets/audio/music/mus_noite.ogg.import
- assets/audio/music/mus_provacao.ogg
- assets/audio/music/mus_provacao.ogg.import
- assets/audio/music/mus_pvp.ogg
- assets/audio/music/mus_pvp.ogg.import
- assets/audio/music/mus_tarde.ogg
- assets/audio/music/mus_tarde.ogg.import
- assets/audio/sfx/sfx_acerto.wav
- assets/audio/sfx/sfx_acerto.wav.import
- assets/audio/sfx/sfx_compra.wav
- assets/audio/sfx/sfx_compra.wav.import
- assets/audio/sfx/sfx_criatura_caida.wav
- assets/audio/sfx/sfx_criatura_caida.wav.import
- assets/audio/sfx/sfx_critico.wav
- assets/audio/sfx/sfx_critico.wav.import
- assets/audio/sfx/sfx_cura.wav
- assets/audio/sfx/sfx_cura.wav.import
- assets/audio/sfx/sfx_dado.wav
- assets/audio/sfx/sfx_dado.wav.import
- assets/audio/sfx/sfx_derrota.wav
- assets/audio/sfx/sfx_derrota.wav.import
- assets/audio/sfx/sfx_erro.wav
- assets/audio/sfx/sfx_erro.wav.import
- assets/audio/sfx/sfx_evolucao.wav
- assets/audio/sfx/sfx_evolucao.wav.import
- assets/audio/sfx/sfx_falha_critica.wav
- assets/audio/sfx/sfx_falha_critica.wav.import
- assets/audio/sfx/sfx_nascimento.wav
- assets/audio/sfx/sfx_nascimento.wav.import
- assets/audio/sfx/sfx_nivel.wav
- assets/audio/sfx/sfx_nivel.wav.import
- assets/audio/sfx/sfx_periodo.wav
- assets/audio/sfx/sfx_periodo.wav.import
- assets/audio/sfx/sfx_vida_baixa.wav
- assets/audio/sfx/sfx_vida_baixa.wav.import
- assets/audio/sfx/sfx_vitoria.wav
- assets/audio/sfx/sfx_vitoria.wav.import
- assets/audio/sfx/sfx_voz_1.wav
- assets/audio/sfx/sfx_voz_1.wav.import
- assets/audio/sfx/sfx_voz_2.wav
- assets/audio/sfx/sfx_voz_2.wav.import
- assets/audio/sfx/sfx_voz_3.wav
- assets/audio/sfx/sfx_voz_3.wav.import
- assets/audio/sfx/sfx_voz_4.wav
- assets/audio/sfx/sfx_voz_4.wav.import
- assets/audio/sfx/sfx_voz_5.wav
- assets/audio/sfx/sfx_voz_5.wav.import
- assets/audio/ui/sfx_amostra.wav
- assets/audio/ui/sfx_amostra.wav.import
- assets/audio/ui/sfx_menu.wav
- assets/audio/ui/sfx_menu.wav.import
- common/music_director.gd
- common/music_director.gd.uid
- common/settings.gd
- common/settings.gd.uid
- common/sfx.gd
- common/sfx.gd.uid
- common/sound_catalog.gd
- common/sound_catalog.gd.uid
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- default_bus_layout.tres
- docs/guia-de-audio.md
- project.godot
- scenes/combat/combat.gd
- scenes/combat/combat_sounds.gd
- scenes/combat/combat_sounds.gd.uid
- scenes/combat/dice_popup.gd
- scenes/combat/level_up_banner.gd
- scenes/dialogue/dialogue_box.gd
- scenes/incubator/incubator_ui.gd
- scenes/main/main.gd
- scenes/main_menu/main_menu.gd
- scenes/main_menu/options_menu.gd
- scenes/notebook/bag_page.gd
- scenes/notebook/notebook_ui.gd
- scenes/notebook/options_page.gd
- scenes/notebook/options_page.gd.uid
- scenes/school/school_hub.gd
- scenes/shop/shop_ui.gd
- scenes/trials/trial_shop_ui.gd
- scenes/ui/audio_options.gd
- scenes/ui/audio_options.gd.uid
- tests/common/test_audio.gd
- tests/common/test_audio.gd.uid
- tests/common/test_music_director.gd
- tests/common/test_music_director.gd.uid
- tests/scenes/combat/test_combat_sounds.gd
- tests/scenes/combat/test_combat_sounds.gd.uid
- tests/scenes/test_audio_options.gd
- tests/scenes/test_audio_options.gd.uid
- tools/audio/build_audio.py
- tools/audio/songs.py
- tools/audio/sounds.py
- tools/audio/synth.py

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
