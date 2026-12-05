class_name AbilitySystem
extends Node
## Slots Q/W/E/R do kit da classe derivada: custos, recargas e execução
## declarativa (feature 003). Nenhuma habilidade é hardcoded por classe.

signal ability_cast(slot: Variant, ability: Dictionary)
signal ability_denied(slot: Variant, reason: String)
signal cooldowns_changed()

const SLOT_ACTIONS := {
	1: "class_skill_1",
	2: "class_skill_2",
	3: "class_skill_3",
	"ultimate": "class_ultimate",
}
const SLOT_KEYS := {1: "Q", 2: "W", 3: "E", "ultimate": "R"}

var class_id: String = ""
var kit: Dictionary = {}
var cooldowns: Dictionary = {} # slot -> segundos restantes
var player: Node2D = null
var stamina: StaminaComponent = null
var mana: ManaComponent = null
var executor: AbilityExecutor = null

static var _catalog: ClassKitCatalog = null


static func catalog() -> ClassKitCatalog:
	if _catalog == null:
		_catalog = ClassKitCatalog.load_default()
	return _catalog


func configure(p_player: Node2D, p_stamina: StaminaComponent, p_mana: ManaComponent) -> void:
	player = p_player
	stamina = p_stamina
	mana = p_mana
	executor = AbilityExecutor.new(p_player)


func set_class(p_class_id: String) -> void:
	class_id = p_class_id
	cooldowns.clear()
	kit = catalog().kit_for(p_class_id)
	for skill in kit.get("skills", []):
		cooldowns[int((skill as Dictionary).get("slot", 0))] = 0.0
	cooldowns["ultimate"] = 0.0
	cooldowns_changed.emit()


func ability(slot: Variant) -> Dictionary:
	if kit.is_empty():
		return {}
	if slot is int or (slot is String and str(slot).is_valid_int()):
		for skill in kit.get("skills", []):
			if int((skill as Dictionary).get("slot", -1)) == int(slot):
				return skill
		return {}
	return kit.get("ultimate", {})


func is_ready(slot: Variant) -> bool:
	if ability(slot).is_empty():
		return false
	return float(cooldowns.get(slot, 0.0)) <= 0.0


func cooldown_left(slot: Variant) -> float:
	return maxf(float(cooldowns.get(slot, 0.0)), 0.0)


func cooldown_ratio(slot: Variant) -> float:
	var skill := ability(slot)
	if skill.is_empty():
		return 0.0
	var total := maxf(float(skill.get("cooldown_sec", 1.0)), 0.001)
	return clampf(cooldown_left(slot) / total, 0.0, 1.0)


## Tenta conjurar o slot. Retorna false (com motivo) sem consumir recursos
## quando em recarga ou sem stamina/mana suficiente.
func try_cast(slot: Variant, aim: Vector2 = Vector2.ZERO,
		direction: Vector2 = Vector2.ZERO) -> bool:
	var skill := ability(slot)
	if skill.is_empty():
		ability_denied.emit(slot, "sem_habilidade")
		return false
	if float(cooldowns.get(slot, 0.0)) > 0.0:
		ability_denied.emit(slot, "recarga")
		return false
	var cost_stamina := float(skill.get("cost_stamina", 0.0))
	var cost_mana := float(skill.get("cost_mana", 0.0))
	if stamina != null and not stamina.can_spend(cost_stamina):
		ability_denied.emit(slot, "stamina")
		return false
	if mana != null and not mana.can_spend(cost_mana):
		ability_denied.emit(slot, "mana")
		return false
	if stamina != null and cost_stamina > 0.0:
		stamina.spend(cost_stamina)
	if mana != null and cost_mana > 0.0:
		mana.spend(cost_mana)
	cooldowns[slot] = float(skill.get("cooldown_sec", 0.0))
	if executor != null:
		executor.execute(skill, aim, direction)
	ability_cast.emit(slot, skill)
	cooldowns_changed.emit()
	return true


func _process(delta: float) -> void:
	if cooldowns.is_empty():
		return
	var changed := false
	for slot in cooldowns:
		var left := float(cooldowns[slot])
		if left > 0.0:
			left = maxf(left - delta, 0.0)
			cooldowns[slot] = left
			changed = true
	if changed:
		cooldowns_changed.emit()
