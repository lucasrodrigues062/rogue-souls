# Contrato: Schema de Nó de Habilidade e Descritores de Efeito

**Escopo**: Árvore de habilidades e pipeline de efeitos (FR-013..016, FR-020) — research R5.
**Formato**: arquivos de dados por nó (recurso/JSON autorável), validados por teste de integridade (V8).

## Nó

```jsonc
{
  "id": "necro_03",                  // único, prefixo do ramo
  "branch": "necromante",            // ramo existente
  "name": "Legião de Ossos",
  "cost": 3,                         // > 0
  "requires": ["necro_01", "necro_02"],  // ids existentes; sem ciclos
  "effects": [
    { "type": "summon_ally", "params": { "creature": "skeleton_warrior", "count": 1, "duration_s": 12 } },
    { "type": "modify_stat", "params": { "stat": "max_health", "add": 5 } }
  ]
}
```

## Descritores de efeito tipados (tipo fechado)

| type | params principais | Efeito observável (FR-015) |
|------|-------------------|----------------------------|
| `modify_stat` | `stat`, `add` \| `mult` | atributo do jogador muda |
| `add_damage_type` | `element` (`fogo|gelo|raio|sangramento|sagrado|sombra`), `amount` | ataques causam dano elemental |
| `on_hit` | `status`, `chance`, `duration_s` | aplica status ao acertar |
| `projectile_mod` | `pierce` \| `bounce` \| `explosive`, `value` | projéteis alterados |
| `summon_ally` | `creature`, `count`, `duration_s` | invocação viva (necromante) |
| `defense` | `mode` (`block_plus` \| `thorns` \| `holy_shield`), `value` | defesa passiva/ativa |

- `summon_ally`: invocação morre com a morte do jogador na tentativa (edge case do spec).
- Empilhamento: dano do mesmo tipo soma; controle de dano limitado a 1 aplicação/vez (edge case do spec).

## Regras de validação

- Todo `id` único; `requires` sem ciclos e apontando para nós existentes (V8).
- `branch` ∈ ramos declarados (≥6: necromante, elemental, guerreiro, arqueiro, bruxo, paladino) (FR-013).
- ≥60 nós no catálogo total; custo ≥ 1 (V4).
- Cada nó produz ao menos um efeito de efeito observável em combate (FR-015).
- Teste automatizado (GUT) valida integridade do catálogo completo.
