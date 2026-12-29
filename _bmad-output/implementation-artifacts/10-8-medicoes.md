# Story 10.8: medições de desempenho (2026-12-29)

## Máquina

AMD Ryzen 7 5700X, NVIDIA GeForce RTX 2060 (driver 32.0.16.1088), 24 GB, Windows 11. Godot 4.7.2, d3d12, Forward+, janela 1360×768.

**A meta na máquina de referência (Core 2 Quad 2,7 GHz, 4 GB, GTX 660) não foi verificada.** Outro agente usava o mesmo PC; as medições foram repetidas e alternadas (antes, depois, antes, depois).

## Como repetir

```
APPDATA=<pasta vazia> godot --audio-driver Dummy --resolution 1360x768 --path . -s tools/perf/perf.gd -- [seconds=4] [warmup=2] [shots=<prefixo>] [only=patio,combate,litoral]
```

Sem vsync nem limite de quadros. Uma rodada leva cerca de 1 minuto. A ferramenta espera os shaders do Lit antes de medir. "Primeiro início" = APPDATA vazio (o cache de shader do driver da placa pode continuar valendo).

## Tempo de quadro (ms, mediana / p95)

| Cenário | Antes | Depois | GPU (mediana) | Draws |
|---|---|---|---|---|
| Pátio, dia | 0,71–1,15 / 1,15–1,39 | 0,70–0,72 / 0,96–1,16 | 0,23 | 176 |
| Pátio, noite com lanterna | 0,74–0,75 / 1,00–1,04 | 0,74 / 1,00 | 0,35 | 176 |
| Combate 20×20, 5 unidades | 1,29 / 1,62–1,66 | 1,30 / 1,74–1,87 | 0,43 | 589 |
| Litoral, dia | 0,72–0,73 / 1,07–1,20 | 0,72 / 1,01–1,05 | 0,24 | 175 |
| Litoral, noite com lanterna | 0,76 / 1,07–1,09 | 0,76–0,77 / 1,09–1,23 | 0,38 | 175 |

Em regime, o quadro já estava muito abaixo de 16,6 ms neste PC e não mudou (as diferenças são ruído). Pior quadro entre 1,7 e 10,4 ms. CPU do viewport de 0,25 a 0,62 ms (mediana). O combate não tem luz pontual do Lit, só o ambiente; o cenário de combate usa a luz da luta, por isso não há versão dia e noite.

## O que era caro, antes e depois

| Item | Antes | Depois |
|---|---|---|
| Primeiro início até o menu responder | 47,0 s (os shaders sozinhos: 44 a 64 s) | 7,3 a 7,5 s |
| Inícios seguintes até o menu | 5,6 s | 4,0 a 5,4 s |
| Shaders do Lit compilados no início | 64 | 4 |
| Memória estática no pátio / no combate | 233 / 247 MB | 146 / 160 MB |
| `_refresh_grid_ui` numa arena 20×20 (mediana, 200 chamadas, 3 rodadas) | 7,01 a 7,18 ms | 4,44 a 4,53 ms |
| Montar o combate 20×20 | 164 a 187 ms | 147 a 152 ms |
| Erro `GDScript::fit` numa suíte | 117 | 0 |
| Erro `GDScript::reveal_focus` numa suíte (mesma causa) | 80 | 0 |

- **Primeiro início:** o Lit compilava todas as variantes com o jogo parado. O `lit_precompile.cfg` (recurso do próprio addon) lista as duas que o jogo usa (chão com e sem a lanterna), o shader de entrada e o da SDF. O plugin do Lit já leva o arquivo para o export. Variante fora da lista compila na hora do uso e gera o aviso `compiled outside the precompiled work list` em build de debug.
- **Grade do combate:** quem ocupa cada célula é montado uma vez por redesenho, e a célula sem terreno sai cedo do desenho do cenário. O custo acontece por ação, não por quadro.

## Registros no `Log` (INFO), neste PC

| Registro | Valor | Meta |
|---|---|---|
| `[ui] Jogo pronto` | 4,0 a 7,5 s | 20 s |
| `[save] Slot N carregado` | 93 ms (save de jogo novo) | 20 s |
| `[content] Entrada em region` | 1,18 s (1 s é a transição) | 20 s |

"Jogo pronto" conta desde o início do motor, não desde o duplo clique.

## Teste manual na máquina de referência

1. Num build de debug, apagar `%APPDATA%\Godot\app_userdata\School Tamers` (guardar os saves antes), abrir o jogo e anotar a linha `Jogo pronto` de `logs\game\latest.log`. Fechar, abrir de novo e anotar outra vez.
2. Carregar um save avançado e anotar a linha `Slot N carregado`.
3. Ir ao litoral e voltar; anotar as linhas `Entrada em`.
4. Apertar F3 no pátio e no litoral, de dia e de noite, andando: anotar o quadro médio e o pior.
5. Numa luta em arena grande, com F3, fazer mover, atacar e passar turnos: anotar o pior quadro (é onde o redesenho da grade aparece).
6. Passa se o quadro ficar em até 16,6 ms e os três tempos em até 20 s.

## Não feito (opções)

- Uma ação seguida do próximo turno redesenha a grade duas ou mais vezes no mesmo quadro (na fumaça de ataque, 28 chamadas em 9 quadros). Juntar num redesenho só pouparia cerca de 4,5 ms por chamada a mais neste PC, mas adia o redesenho e muda o que os testes veem logo depois da ação.
- Montar a dica (tooltip) só quando o mouse passa pouparia até cerca de 1,5 ms por redesenho.

## Visual

Capturas `perf_antes_*.png` e `perf_depois_*.png` (pátio, litoral, combate), olhadas lado a lado. Comparadas pixel a pixel: pátio e litoral de dia idênticos; pátio à noite e combate diferem em no máximo 1/255; o litoral à noite saiu idêntico (0 pixel) numa das três repetições, e nas outras a diferença é o quadro da animação do mar.