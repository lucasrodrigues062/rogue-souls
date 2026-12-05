# Data Model: Plano de Personagem — atributos, desbloqueios e classes

**Date**: 2026-12-04 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md) | **Research**: [research.md](research.md)

Entidades, relações e regras de validação (V11–V17, continuando V1–V10 da feature 001).

## Diagrama de entidades

```text
CharacterPlanCatalog
 ├── Attribute (1..5) ──* Threshold (2/4/6/8/10)
 │                            ├──* weapons[]   → WeaponCatalog
 │                            ├──* branches[]  → SkillCatalog.BRANCHES
 │                            └──* effects[]   → pipeline de efeitos
 └── ClassDef (0..N)
        ├── requires: {attribute_id: min}    (todos satisfeitos = elegível)
        └── grants: {weapons[], branches[], effects[]}

CharacterPlan (por tentativa)
 ├── points: {attribute_id: int}
 ├── pool_size: int            (= BASE_POOL + progress.attribute_points_bonus)
 ├── confirmed: bool
 ├── class_id: String          (derivada; "aventureiro" se nenhuma)
 └── derived: unlocked_weapons[], available_branches[], run_effects[]
```

## Entidades

### Attribute (Atributo)

- **Campos**: `id` (string única, ex.: `forca`), `name`, `description`, `thresholds[]` (≥1).
- **Regras**: ids no conjunto fixo do catálogo (`forca`, `destreza`, `fe`, `inteligencia`, `vigor`); nomes únicos.

### Threshold (Limiar)

- **Campos**: `min` (int ≥ 1), `weapons[]` (ids de `WeaponCatalog`), `branches[]` (ids de `SkillCatalog.BRANCHES`), `effects[]` (descritores do pipeline existente).
- **Regras**: `min` estritamente crescente dentro do atributo; listas podem ser vazias, mas ≥1 item no total; todo id referenciado existe (V12); um item (arma/ramo) não pode aparecer em dois limiares do **mesmo** atributo (evita duplicidade); efeitos usam `SkillCatalog.EFFECT_TYPES`.

### ClassDef (Classe)

- **Campos**: `id`, `name`, `description`, `requires: {attribute_id: min}`, `grants: {weapons[], branches[], effects[]}`.
- **Regras**: `requires` não vazio e apenas atributos conhecidos; `grants` pode ser vazio; ids únicos; nenhuma classe pode exigir mais pontos do que o pool máximo alcançável (V13).

### CharacterPlan (Plano de Personagem — estado por tentativa)

- **Campos**: `points: Dictionary` (attribute_id → int ≥ 0), `pool_size: int`, `confirmed: bool`, `class_id: String`.
- **Derivados (recalculados, não persistidos)**: `unlocked_weapons[]`, `available_branches[]`, `run_effects[]` (limiares + grants da classe), `derived_class` (R3).
- **Transições**:
  - `novo` → distribuição livre enquanto `confirmed == false`;
  - `confirmado` → travado até o fim da tentativa;
  - nova tentativa ⇒ `novo` (o preset do último plano é carregado como ponto de partida editável);
  - retomada de save ⇒ `confirmado` a partir do snapshot.
- **Operações**: `add(attr)`, `remove(attr)`, `reset_from_preset()`, `can_confirm()` (soma ≤ pool; sem negativos; pontos sobrando exigem confirmação explícita), `confirm()`.

### RunModifiers (Modificadores de tentativa)

- **Campos**: `effects[]` (efeitos de limiares + classe, no formato do pipeline), `weapons[]` (desbloqueios extras, ex.: arma inicial da classe), `branches[]` (ramos disponíveis).
- **Relação**: consumidos por `WeaponSelect` (filtro), `SkillAllocator.available_branches` (gating) e `apply_build` (aplicação de efeitos).

### ProgressPermanente (extensão do save v2)

- **Campos novos**: `attribute_points_bonus: int` (default 0; +1 por vitória), `last_character_plan: Dictionary` (preset: points + class_id; default vazio).
- **Invariantes**: `attribute_points_bonus ≥ 0`; `last_character_plan.points` válido segundo V14 quando presente.

## Regras de validação (V11–V17)

| ID | Regra | Verificado por |
|----|-------|----------------|
| V11 | Catálogo: ≥5 atributos com ids únicos; cada atributo tem ≥1 limiar com `min` estritamente crescente | T11 |
| V12 | Toda referência de limiar (armas/ramos) existe nos catálogos de armas/skills; efeitos usam tipos válidos; sem item duplicado no mesmo atributo | T11 |
| V13 | Classes: ids únicos; `requires` não vazio, só atributos conhecidos, `min ≥ 1`; soma dos mínimos ≤ pool máximo alcançável | T11 |
| V14 | Plano: `0 ≤ points[attr] ≤ pool_size`; `sum(points) ≤ pool_size`; `pool_size = BASE_POOL + attribute_points_bonus` | T12 |
| V15 | Resolução de classe determinística: uma única classe resultante (maior soma de requisitos; empate por ordem de dados); pontos iguais ⇒ mesma classe sempre | T13 |
| V16 | Save v2: campos do progresso com defaults após migração v1→v2; `active_run.character_plan` consistente com V14 quando presente; nunca descarta progresso | T15 |
| V17 | Gating coerente: toda arma exibida como selecionável tem requisito satisfeito (ou é `default`/grant de classe); nó de ramo indisponível não aplica efeito na build | T14, T17 |

## Persistência (extensão do schema)

```jsonc
// progress (v2) — adições
"attribute_points_bonus": 2,
"last_character_plan": { "points": { "forca": 3, "fe": 3, "destreza": 4 }, "class_id": "paladino" }

// active_run (v2) — adição
"character_plan": { "points": { "forca": 3, "fe": 3, "destreza": 4 }, "class_id": "paladino" }
```

Detalhes de contrato: [contracts/save-format-v2.md](contracts/save-format-v2.md) e [contracts/character-plan-schema.md](contracts/character-plan-schema.md).
