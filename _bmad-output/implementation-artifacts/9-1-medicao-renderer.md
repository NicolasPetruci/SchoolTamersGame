# Story 9.1: medição do renderer (2026-12-24)

## Decisão

**Forward+.** A regra da AC é usar Compatibility se o Lit funcionar nele. Não funciona: os shaders do Lit não compilam e o mundo iluminado não aparece. O `project.godot` continua em Forward+.

## Máquina e método

- NVIDIA GeForce RTX 2060 (driver 610.88), Godot 4.7.2, Windows 11. Forward+ rodou em D3D12; Compatibility em OpenGL 3.
- Janela real sem borda de 1920×1080 num monitor de 1366×768, vsync desligado, sem limite de quadros.
- Cenas reais: escola à noite com a tocha e o combate de depuração (semente 777). Cada uma aquece e mede por 10 s.
- Cada renderer usa um `APPDATA` isolado. "Primeira abertura" é com o `APPDATA` vazio, até o pré-compilador do Lit terminar. O cache de shaders do driver da NVIDIA fica fora do `APPDATA` e não foi limpo.
- Nada aqui vale para a GTX 660: não temos essa placa.

## Forward+

| Cena | Quadros em 10 s | Médio | p99 | Pior | Abertura até medir | Erros de shader |
|---|---|---|---|---|---|---|
| Escola à noite, sem cache | 11118 | 0,899 ms | 1,466 ms | 1,974 ms | 38,4 s | 0 |
| Combate, com cache | 13709 | 0,729 ms | 0,877 ms | 1,319 ms | 4,3 s | 0 |
| Escola à noite, com cache | 11275 | 0,887 ms | 1,069 ms | 1,756 ms | 4,2 s | 0 |

A primeira abertura sem cache levou 37 a 38 s em duas execuções, mais que os 20 s que se supunha.

## Compatibility

- Erro repetido: `error C1503: undefined variable "screen_uv_to_sdf"` seguido de `CanvasShaderGLES3: Fragment shader compilation failed`.
- A escola e a grade do combate não são desenhadas: sobram o fundo e o HUD. Por isso os tempos de quadro dele não se comparam com os do Forward+ e ficaram fora da tabela.
- Sem cache, não terminou de abrir em 300 s. O combate levou 156 s para abrir. Com cache, 4,1 s.
- O README do Lit 1.1.2 já avisa: exige Forward+ (Mobile e Compatibility não são suportados).