# Contrato: Schema de Atributos

**Escopo**: `data/character/attributes.json` — 7 atributos, efeitos por ponto e limiares (FR-001/002/011).
**Formato**: JSON UTF-8 validado por `CharacterPlanCatalog.validate()` (V18).

## Schema

```jsonc
{
  "attributes": [
    {
      "id": "vigor",
      "name": "Vigor",
      "description": "Vitalidade e reserva arcana.",
      "effects": [
        { "stat": "max_health", "add": 8 },
        { "stat": "max_mana", "add": 5 }
      ],
      "thresholds": [
        { "min": 2, "branches": ["necromante"] },
        { "min": 4, "effects": [ { "type": "modify_stat", "params": { "stat": "max_health", "add": 12 } } ] }
      ]
    }
  ]
}
```

## Tabela inicial por ponto (editável)

| id | Nome | Efeito por ponto | Stats |
|----|------|------------------|-------|
| `vigor` | Vigor | +8 Vida, +5 Mana | `max_health`, `max_mana` |
| `forca` | Força | +2 Dano Físico | `damage_physical` |
| `resistencia` | Resistência | +4 Stamina, +0,5% janela de esquiva | `stamina`, `iframe_bonus` |
| `fe` | Fé | +2 Dano Sagrado | `damage_holy` |
| `inteligencia` | Inteligência | +2 Dano Mágico | `damage_magic` |
| `destreza` | Destreza | +1,5% Vel. de Ataque | `attack_speed` |
| `sorte` | Sorte | +1% Crítico | `crit_chance` |

**Stats conhecidos**: `max_health`, `max_mana`, `stamina`, `move_speed`, `attack_speed`, `crit_chance`, `damage`, `damage_physical`, `damage_holy`, `damage_magic`, `iframe_bonus`.

## Regras

- Exatamente 7 atributos com os ids acima (V18); efeitos usam stats conhecidos, `add` numérico ≥ 0 (ou `mult` > 0).
- Limiares `min` estritamente crescentes; armas/ramos existentes (feature 002).
- O construtor calcula `base + Σ(pontos × efeito)` e exibe o resultado na prévia (FR-009).
- Pool fixo de 10 pontos nesta fase (FR-005).
