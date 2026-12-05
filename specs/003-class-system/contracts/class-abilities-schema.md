# Contrato: Classes e Habilidades

**Escopo**: `data/character/classes.json` — 8 classes especializadas + Andarilho (fallback), passivas, 3 ativas + ultimate e primitivas de efeito (FR-003/006/007/010/014/015).
**Formato**: JSON UTF-8 validado por `CharacterPlanCatalog.validate()` (V19/V20).

## Schema

```jsonc
{
  "classes": [
    {
      "id": "barbaro",
      "name": "Bárbaro",
      "requirements": { "vigor": 5, "forca": 5 },
      "passive": {
        "name": "Fúria Indomável",
        "description": "Cada 10% de Vida perdida aumenta o Dano Físico em 4% e reduz o dano sofrido em 2%.",
        "trigger": "health_lost", "params": { "step": 0.10, "damage_mult": 1.04, "damage_taken_mult": 0.98 }
      },
      "skills": [
        {
          "slot": 1,
          "id": "golpe_sismico",
          "name": "Golpe Sísmico",
          "description": "Dano físico em cone e atordoamento de 1,5s.",
          "cooldown_sec": 8,
          "cost_stamina": 25,
          "cost_mana": 0,
          "primitives": [
            { "type": "damage_area", "params": { "shape": "cone", "radius": 3.2, "angle": 90, "damage": 35, "element": "physical" } },
            { "type": "status", "params": { "status": "stun", "duration": 1.5, "shape": "cone", "radius": 3.2, "angle": 90 } }
          ]
        }
      ],
      "ultimate": {
        "slot": "ultimate",
        "id": "avatar_destruicao",
        "name": "Avatar da Destruição",
        "description": "12s imune a controle, +30% Vida temporária e ondas de choque nos ataques.",
        "cooldown_sec": 60,
        "cost_stamina": 40,
        "cost_mana": 20,
        "primitives": [
          { "type": "buff", "params": { "duration": 12, "control_immune": true, "max_health_mult": 1.3 } }
        ]
      }
    }
  ]
}
```

## Catálogo de primitivas (v1)

| Primitiva | Parâmetros |
|-----------|------------|
| `damage_area` | `shape` (cone/circle/line), `radius`, `angle` (cone), `damage`, `element`, `knockback`? |
| `projectile` | `count`, `speed`, `damage`, `element`, `pierce`, `homing`?, `lifetime` |
| `status` | `status`, `duration`, `shape`/`radius`/`angle`? (área) ou `target` (single) |
| `dash` | `distance`, `speed`, `damage`?, `element`? |
| `teleport` | `distance`, `leave_illusion`? |
| `shield` | `amount`, `stat_source`? (ex.: max_health/max_vigor), `duration` |
| `heal` | `amount` ou `percent_max`, `radius`? |
| `buff` | `duration`, `stat`/`mult`/`add`, `control_immune`? |
| `taunt` | `radius`, `duration` |
| `summon` | `creature`, `count`, `duration`, `health`, `damage` |
| `zone` | `radius`, `duration`, `tick_interval`, `damage`, `element`, `status`? |
| `mark` | `duration`, `damage_taken_mult` |
| `invisibility` | `duration`, `move_speed_mult`? |
| `trap` | `radius`, `root_duration`, `bleed_duration` |

**Status suportados**: `stun`, `freeze`, `slow`, `fear`, `poison`, `bleed`, `mark`, `taunt`.
**Elementos**: `physical`, `sagrado`, `magico`, `fogo`, `raio`, `gelo`, `sombra`, `sangramento`.

## Regras

- Exatamente 8 classes especializadas com os ids do spec; `requirements` soma 10 (V19); `andarilho` é a classe de fallback (`is_default_fallback: true`, `requirements: {}`), atribuída quando nenhuma especializada é satisfeita.
- Passiva obrigatória; exatamente 3 `skills` (slots 1–3) e 1 `ultimate`; `cooldown_sec` > 0; custos ≥ 0.
- Toda primitiva pertence ao catálogo; parâmetros obrigatórios presentes (V20).
- `character_skills.json` (raiz) é a fonte editorial; o arquivo de dados final preserva ids/valores.
- Habilidades são executadas por `AbilityExecutor` (dados → primitivas); nenhum comportamento hardcoded por classe.
