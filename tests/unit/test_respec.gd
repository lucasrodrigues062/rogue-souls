extends GutTest
## Gate T5 (quickstart.md): respec invariants — FR-016, V4.


func _unlock_some(catalog: SkillCatalog, allocator: SkillAllocator) -> void:
	if allocator.available_points == 0 and allocator.spent_points == 0:
		allocator.available_points = 9999 # only top up a fresh allocator
	var changed := true
	var guard := 0
	while changed and guard < 12:
		changed = false
		guard += 1
		for id in catalog.nodes:
			if allocator.is_unlocked(str(id)):
				continue
			if allocator.can_unlock(str(id)):
				allocator.unlock(str(id))
				changed = true


func test_respec_refunds_100_percent() -> void:
	var catalog := SkillCatalog.load_default()
	var allocator := SkillAllocator.new(catalog)
	_unlock_some(catalog, allocator)
	assert_gt(allocator.spent_points, 0, "some points spent before respec")
	var spent_before: int = allocator.spent_points
	var available_before: int = allocator.available_points
	allocator.respec()
	assert_eq(allocator.spent_points, 0, "respec clears spent (FR-016)")
	assert_eq(allocator.available_points, available_before + spent_before, "100% pontos devolvidos (V4)")
	assert_eq(allocator.unlocked.size(), 0, "no nodes remain unlocked")


func test_spent_plus_available_constant_across_operations() -> void:
	var catalog := SkillCatalog.load_default()
	var allocator := SkillAllocator.new(catalog)
	allocator.available_points = 100
	var total: int = allocator.spent_points + allocator.available_points
	_unlock_some(catalog, allocator)
	assert_eq(allocator.spent_points + allocator.available_points, total, "total conserved while spending (V4)")
	allocator.respec()
	assert_eq(allocator.spent_points + allocator.available_points, total, "total conserved after respec (V4)")
