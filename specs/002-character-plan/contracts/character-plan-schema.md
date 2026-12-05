# Contrato: Schema do Plano de Personagem

**Escopo**: Conteúdo declarativo (`data/character/character_plan.json`), regras de desbloqueio, resolução de classe e invariantes de validação — FR-007..015.
**Formato**: JSON UTF-8 carregado por `CharacterPlanCatalog` (novo), validado em `validate()`.

## Schema do arquivo

```jsonc
{
  "attributes": [
    {
      "id": "forca",
      "name": "Força",
      "description": "Poder físico e armas pesadas.",
      "thresholds": [
        { "min": 2, "branches": ["guerreiro"] },
        { "min": 4, "weapons": ["war_axe"] },
        { "min": 6, "effects": [ { "type": "modify_stat", "params": { "stat": "damage", "mult": 1.05 } } ] }
      ]
    }
  ],
  "classes": [
    {
      "id": "paladino",
      "name": "Paladino",
      "description": "Fé e aço: resistência sagrada ao bloquear.",
      "requires": { "forca": 3, "fe": 3 },
      "grants": {
        "weapons": ["sword_long"],
        "branches": ["paladino"],
        "effects": [
          { "type": "defense", "params": { "mode": "holy_shield", "value": 0.06 } },
          { "type": "modify_stat", "params": { "stat": "max_health", "add": 10 } }
        ]
      }
    }
  ]
}
```

### Campos

| Campo | Tipo | Obrigatório | Regra |
|-------|------|-------------|-------|
| `attributes[].id` | string | sim | único; no conjunto `forca, destreza, fe, inteligencia, vigor` |
| `attributes[].thresholds[].min` | int | sim | ≥1; estritamente crescente no atributo |
| `attributes[].thresholds[].weapons[]` | string[] | não | ids existentes em `WeaponCatalog`; sem duplicata no mesmo atributo |
| `attributes[].thresholds[].branches[]` | string[] | não | ids de `SkillCatalog.BRANCHES`; sem duplicata no mesmo atributo |
| `attributes[].thresholds[].effects[]` | objeto[] | não | `type` ∈ `SkillCatalog.EFFECT_TYPES` |
| `classes[].id` | string | sim | único; `aventureiro` é reservado (implícito, sem bônus) |
| `classes[].requires` | {string:int} | sim | não vazio; só atributos conhecidos; `min ≥ 1` |
| `classes[].grants.weapons[]` | string[] | não | ids existentes em `WeaponCatalog` |
| `classes[].grants.branches[]` | string[] | não | ids de `SkillCatalog.BRANCHES` |
| `classes[].grants.effects[]` | objeto[] | não | `type` ∈ `SkillCatalog.EFFECT_TYPES` |

## Regras de resolução

1. **Itens desbloqueados**: arma/ramo `X` em um limiar `min = N` do atributo `A` está desbloqueado se `plan.points[A] ≥ N`. `sword_long` é sempre desbloqueada (armas `default`).
2. **Ramos disponíveis**: união dos `branches` de todos os limiares atingidos + `grants.branches` da classe derivada. Sem plano (retomada v1), todos os ramos permanecem como hoje (modo compatível).
3. **Classe derivada**:
   - `elegíveis = [c ∈ classes | ∀ attr, plan.points[attr] ≥ c.requires[attr]]`
   - vencedora = `argmax(Σ c.requires.values())`; empate ⇒ menor índice na ordem do arquivo.
   - `elegíveis` vazio ⇒ `class_id = "aventureiro"` (sem grants).
4. **Prévia = resultado**: a tela e a aplicação usam as mesmas funções puras (`CharacterPlan.derived_class()`, `unlocked_weapons()`, `available_branches()`, `run_effects()`), garantindo SC-004.

## Invariantes (V11–V13, V15)

- V11: ≥5 atributos, ids únicos, limiares crescentes.
- V12: nenhuma referência órfã (armas/ramos/efeitos); sem duplicatas no mesmo atributo.
- V13: classes com `requires` válido e soma de requisitos ≤ pool máximo alcançável.
- V15: resolução determinística (mesmo plano ⇒ mesma classe sempre).

## Erros de validação

`CharacterPlanCatalog.validate()` retorna `Array[String]` com mensagens (`"forca: threshold min must be > previous"`, `"paladino: unknown weapon 'x'"`, …). O carregamento usa os mesmos padrões de `WeaponCatalog.validate()`; qualquer erro falha o gate T11.
