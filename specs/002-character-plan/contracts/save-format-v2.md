# Contrato: Formato do Save — Schema v2

**Escopo**: Persistência do plano de personagem e do crescimento do pool (FR-001/002/014) sobre o save existente ([001 save-format](../001-roguelike-souls-combat/contracts/save-format.md)).
**Formato**: JSON UTF-8 em `user://save.json` (+ `.bak`), gravação atômica (inalterada).

## Regras de contrato

1. Gravação **atômica** permanece: `save.json.tmp` → rotate atual para `.bak` → rename (regra 1 da v1).
2. Gravação ocorre na conclusão de sala (V9) e **ao confirmar o plano** (transição segura na sala de entrada — nenhum combate em andamento).
3. `schema_version` obrigatório e igual a **2** na escrita.
4. **Migração v1 → v2** (nunca descarta dados): ao ler um save v1 válido, preencher defaults e seguir; a próxima gravação persiste v2.
5. Versão desconhecida (≠1 e ≠2) mantém a política de reset seguro com aviso (sem crash).
6. Corrupção de JSON ⇒ tentar `.bak`; se ambos falharem ⇒ aviso + reinício seguro (inalterado).

## Schema v2

```jsonc
{
  "schema_version": 2,
  "timestamp": "2026-12-04T00:00:00Z",
  "progress": {
    "unlocked_skill_nodes": ["necro_01"],
    "spent_points": 12,
    "available_points": 3,
    "unlocked_weapons": ["sword_long", "war_axe"],
    "permanent_currency": 140,
    "flask_upgrades": 1,
    "tutorial_seen": true,
    "settings": { "master_volume": 0.8, "input_scheme": "auto" },

    // --- v2 ---
    "attribute_points_bonus": 2,                                  // +1 por vitória
    "last_character_plan": {                                      // preset editável
      "points": { "forca": 3, "fe": 3, "destreza": 4 },
      "class_id": "paladino"
    }
  },
  "active_run": {
    "seed": 918273645,
    "area_id": "area_catacombs",
    "completed_room_index": 4,
    "run_currency": 55,
    "run_attributes": { "damage_bonus": 0.1 },
    "state": "in_progress",

    // --- v2 ---
    "character_plan": {                                           // plano confirmado da tentativa
      "points": { "forca": 3, "fe": 3, "destreza": 4 },
      "class_id": "paladino"
    }
  }
}
```

## Migração v1 → v2

| Campo | Valor ao migrar |
|-------|-----------------|
| `progress.attribute_points_bonus` | `0` |
| `progress.last_character_plan` | `{}` |
| `active_run.character_plan` | ausente ⇒ tentativa retomada joga como `aventureiro` (sem restrição de ramos — modo compatível) |

- Nenhuma chave existente é removida ou renomeada.
- Um save v1 com `active_run` em andamento continua retomável; o plano só passa a valer na **próxima** tentativa (ou no primeiro plano confirmado).

## Invariantes (V14, V16)

- `progress.attribute_points_bonus ≥ 0`.
- Quando `last_character_plan`/`active_run.character_plan` estão presentes: `0 ≤ points[attr] ≤ pool_size` e `Σ points ≤ pool_size`, com `pool_size = 10 + attribute_points_bonus`.
- `character_plan.class_id` ∈ classes do catálogo ∪ `{"aventureiro"}`.
- Toda arma em `unlocked_weapons` existe no catálogo (regra V8 existente).
