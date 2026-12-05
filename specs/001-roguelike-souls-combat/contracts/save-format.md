# Contrato: Formato do Arquivo de Save

**Escopo**: Persistência entre sessões (FR-017, SC-009) — research R6.
**Formato**: JSON UTF-8 em `user://save.json` (+ `user://save.json.bak`).

## Regras de contrato

1. Gravação **atômica**: escrever `save.json.tmp` → renomear para `save.json` → anterior vira `.bak`.
2. Gravação ocorre **somente** na transição `sala → concluída` (V9) e ao encerrar tentativa.
3. `schema_version` é obrigatório. Versão desconhecida/menor ⇒ avisar ao jogador e iniciar progressão nova sem travar (edge case do spec).
4. Corrupção detectada (JSON inválido) ⇒ tentar `.bak`; se ambos falharem ⇒ aviso + reinício seguro.

## Schema (v1)

```jsonc
{
  "schema_version": 1,
  "timestamp": "2026-12-03T00:00:00Z",
  "progress": {                      // ProgressãoPermanente — nunca afetada por morte
    "unlocked_skill_nodes": ["warrior_01", "warrior_02"],
    "spent_points": 12,
    "available_points": 3,
    "unlocked_weapons": ["sword_long", "staff_flame"],
    "permanent_currency": 140,
    "flask_upgrades": 1,
    "tutorial_seen": true,           // tutorial de controles já mostrado
    "settings": { "master_volume": 0.8, "input_scheme": "auto" }
  },
  "active_run": {                    // null quando não há tentativa em andamento
    "seed": 918273645,
    "area_id": "area_catacombs",
    "completed_room_index": 4,       // última sala concluída (retomada aqui)
    "run_currency": 55,
    "run_attributes": { "damage_bonus": 0.1 },
    "state": "in_progress"           // in_progress | dead | victory
  }
}
```

## Invariantes

- `spent_points + available_points` = total de pontos ganhos (V4).
- Todo id em `unlocked_skill_nodes` existe no catálogo da árvore (V8).
- Todo id em `unlocked_weapons` existe no catálogo de armas (V8).
- `active_run.completed_room_index` aponta para sala concluída do grafo da seed (V5, V9).
