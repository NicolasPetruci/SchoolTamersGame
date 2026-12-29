class_name BuildFlags
extends RefCounted
## O que só existe durante o desenvolvimento (Story 10.10): teclas de teste (N, P,
## G, H, C e F3), "aprender tudo" e a partida local sem Steam. Fica num lugar só
## para a build de venda desligar tudo junto, e para os testes, que rodam em debug,
## conseguirem conferir o lado "de venda".

static var debug_tools := OS.is_debug_build()