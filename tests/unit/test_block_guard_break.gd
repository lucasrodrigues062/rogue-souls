extends GutTest
## Gate T3 (quickstart.md): block + guard break — FR-003.
## Bloqueio reduz dano consumindo stamina; zerar stamina durante o bloqueio
## deixa o jogador vulnerável (guard break).


func _make_block() -> BlockComponent:
	var block: BlockComponent = BlockComponent.new()
	add_child_autofree(block)
	block.stamina = StaminaComponent.new()
	add_child_autofree(block.stamina)
	block.stamina.setup(100.0)
	return block


func test_block_reduces_damage_and_costs_stamina() -> void:
	var block := _make_block()
	block.start_block()
	var through: float = block.absorb_damage(50.0)
	assert_eq(through, 12.5, "75% of incoming damage blocked (FR-003)")
	assert_eq(block.stamina.stamina, 50.0, "stamina consumed 1:1 by blocked hit")
	assert_true(block.is_blocking)


var _broke_flag: bool = false


func _on_guard_broke() -> void:
	_broke_flag = true


func test_guard_break_when_stamina_depleted_while_blocking() -> void:
	var block := _make_block()
	block.start_block()
	_broke_flag = false
	block.guard_broken.connect(_on_guard_broke)
	block.absorb_damage(50.0) # drains stamina 100 -> 50
	assert_eq(block.stamina.stamina, 50.0, "blocked hit consumed stamina")
	var through: float = block.absorb_damage(60.0) # 50 < 60: cannot pay
	assert_eq(through, 60.0, "insufficient stamina: full damage passes (guard break)")
	assert_true(_broke_flag, "guard_broken emitted")
	assert_false(block.is_blocking, "player no longer blocking = vulnerable (FR-003)")

	var full: float = block.absorb_damage(30.0)
	assert_eq(full, 30.0, "after guard break every hit is full damage")


func test_unblocked_damage_passes_untouched() -> void:
	var block := _make_block()
	assert_eq(block.absorb_damage(40.0), 40.0, "no block = full damage")
