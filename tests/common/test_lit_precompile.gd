extends GdUnitTestSuite
## Story 10.8: a lista de shaders do Lit que o jogo compila no início
## (res://lit_precompile.cfg). Sem ela o primeiro início compila 64 variantes.

const Precompiler := preload("res://addons/lit/runtime/lit_shader_precompiler.gd")


func test_the_list_covers_the_map_receiver_with_and_without_the_lantern() -> void:
	var work: Variant = Precompiler.config_work_list()
	assert_object(Precompiler).is_not_null()
	assert_array(work).contains([
			"res://addons/lit/shaders/receiver/lit_receiver_fast.gdshader",
			"res://addons/lit/shaders/sdf/lit_world_sdf_encode.gdshader",
			0, LitShaderLibrary.F_CONE])
	## Um nome errado no arquivo é ignorado pelo Lit: aqui a lista encurtaria.
	assert_int((work as Array).size()).is_equal(4)