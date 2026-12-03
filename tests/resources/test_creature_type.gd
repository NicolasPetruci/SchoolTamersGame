extends GdUnitTestSuite
## Matriz 11×11 de tipos de criatura aplicada ao golpe (Story 1.3).
## Valores conferidos em CreatureType.MATRIX (linha = atacante, coluna = defensor).

const C := CreatureType.Type


func test_no_types_is_neutral() -> void:
	assert_float(CreatureType.attack_multiplier([], [C.HUMANOIDES])).is_equal(1.0)
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [])).is_equal(1.0)


func test_single_types() -> void:
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [C.HUMANOIDES])).is_equal(1.5)
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [C.CELESTIAIS])).is_equal(0.5)
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [C.BESTAS])).is_equal(1.0)
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [C.ESPIRITUAIS])).is_equal(0.0)


func test_two_defender_types_multiply() -> void:
	# Bestas: vantagem contra Humanoides e contra Fadas -> 1,5 × 1,5
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [C.HUMANOIDES, C.FADAS])).is_equal(2.25)
	# vantagem × resistência
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [C.HUMANOIDES, C.CELESTIAIS])).is_equal(0.75)


func test_attacker_uses_best_of_two_types() -> void:
	# Bestas é imune a Espirituais (0), Mortos-Vivos é normal (1): usa 1
	assert_float(CreatureType.attack_multiplier([C.BESTAS, C.MORTOS_VIVOS], [C.ESPIRITUAIS])).is_equal(1.0)
	# Bestas e Humanoides são ambos imunes contra Espirituais
	assert_float(CreatureType.attack_multiplier([C.BESTAS, C.HUMANOIDES], [C.ESPIRITUAIS])).is_equal(0.0)


func test_any_immune_defender_type_zeroes() -> void:
	assert_float(CreatureType.attack_multiplier([C.BESTAS], [C.HUMANOIDES, C.ESPIRITUAIS])).is_equal(0.0)


func test_two_by_two_types() -> void:
	# Bestas contra [Humanoides, Celestiais] = 1,5 × 0,5 = 0,75
	# Humanoides contra [Humanoides, Celestiais] = 1 × 1 = 1  -> vale o maior
	assert_float(CreatureType.attack_multiplier([C.BESTAS, C.HUMANOIDES], [C.HUMANOIDES, C.CELESTIAIS])).is_equal(1.0)
