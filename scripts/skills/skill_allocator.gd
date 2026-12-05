class_name SkillAllocator
extends RefCounted
## Point allocation with prereq gating + free respec — FR-014/FR-016, V3/V4.

signal points_changed(available: int, spent: int)
signal node_unlocked(id: String)

var catalog: SkillCatalog
var available_points: int = 0
var spent_points: int = 0
var unlocked: Dictionary = {} # id -> true
var available_branches: Array = [] # vazio = todos os ramos (sem plano)


func _init(p_catalog: SkillCatalog = null) -> void:
	catalog = p_catalog if p_catalog != null else SkillCatalog.load_default()


## T019: restringe os ramos liberados na tentativa (plano de personagem).
func set_available_branches(branches: Array) -> void:
	available_branches = branches.duplicate()


func branch_available(branch: String) -> bool:
	return available_branches.is_empty() or available_branches.has(branch)


func is_unlocked(id: String) -> bool:
	return unlocked.has(id)


func can_unlock(id: String) -> bool:
	if catalog == null or not catalog.has_node(id):
		return false
	if unlocked.has(id):
		return false
	if not branch_available(str(catalog.nodes[id].get("branch", ""))):
		return false
	var cost := int(catalog.nodes[id].get("cost", 0))
	if cost > available_points:
		return false
	return catalog.prereqs_met(id, unlocked)


func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false # FR-014: negado sem pré-req ou sem pontos (V3)
	var cost := int(catalog.nodes[id].get("cost", 0))
	available_points -= cost
	spent_points += cost
	unlocked[id] = true
	points_changed.emit(available_points, spent_points)
	node_unlocked.emit(id)
	return true


## FR-016: respec gratuito entre tentativas — 100% devolvido (V4).
func respec() -> void:
	available_points += spent_points # refund 100%
	spent_points = 0
	unlocked = {}
	points_changed.emit(available_points, spent_points)


func grant_points(amount: int) -> void:
	available_points += amount
	points_changed.emit(available_points, spent_points)
