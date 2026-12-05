# Data Model: Sistema de Classes e Atributos (v2)

**Date**: 2026-12-05 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md) | **Research**: [research.md](research.md)

## Diagrama

```text
AttributeCatalog (7 atributos)
 └── AttributeDef ── efeitos por ponto (stat, valor) + limiares (armas/ramos)

ClassCatalog (8 especializadas + Andarilho fallback)
 └── ClassDef
      ├── requirements: {attribute_id: int}   (soma = 10)
      ├── passive: {name, description, effects/triggers}
      ├── skills[3]: AbilityDef {slot, name, description, cooldown, cost_stamina, cost_mana, primitives[]}
      └── ultimate: AbilityDef

CharacterPlan (por tentativa)
 ├── points: {attribute_id: int} (pool fixo 10)
 ├── derived_class -> ClassDef
 └── stats: stats base + efeitos dos pontos

Runtime de combate
 ├── ManaComponent (max, atual, regen)
 ├── AbilitySystem (cooldowns, slots, inputs)
 ├── AbilityExecutor -> primitivas
 ├── StatusEffects (stun/freeze/slow/fear/poison/mark/taunt)
 ├── ShieldComponent
 ├── Projectile / Zone / Summon
 └── HUD: ManaBar + AbilityBar (classe)
```

## Entidades

### AttributeDef
- **Campos**: `id` (um de vigor, forca, resistencia, fe, inteligencia, destreza, sorte), `name`, `effects[]` (`{stat, add|mult}`), `thresholds[]` (armas/ramos, mecanismo da feature 002).
- **Regras**: exatamente 7 atributos; `stat` pertence ao conjunto conhecido (V18).

### ClassDef
- **Campos**: `id`, `name`, `requirements: {attr: int}`, `passive`, `skills[3]` (slots 1–3) e `ultimate`.
- **Regras**: 8 classes especializadas + `andarilho` (fallback, sem requisitos); soma de `requirements` = 10 nas especializadas; atributos conhecidos; passiva + exatamente 3 skills + ultimate; custos ≥ 0; recargas > 0 (V19).

### AbilityDef
- **Campos**: `slot` (1–3 ou "ultimate"), `id`, `name`, `description`, `cooldown_sec`, `cost_stamina`, `cost_mana`, `primitives[]`.
- **Regras**: primitivas do catálogo; parâmetros tipados; alvo (self/target/area) definido pela primitiva (V20).

### PrimitiveEffect
- **Tipos**: `damage_area`, `projectile`, `status`, `dash`, `teleport`, `shield`, `heal`, `buff`, `taunt`, `summon`, `zone`, `mark`, `invisibility`, `trap`.
- **Parâmetros**: por tipo (ver `contracts/class-abilities-schema.md`).

### CharacterPlan (extensão da feature 002)
- **Campos**: `points` com 7 chaves; `pool_size = 10` (fixo nesta fase); `confirmed`.
- **Derivação**: classe = única especializada com `points[attr] ≥ requirements[attr]` para todos os atributos exigidos (com soma 10 ⇒ distribuição exata); sem classe ⇒ `andarilho`.
- **Stats resultantes**: base + Σ efeitos por ponto.

### ManaComponent
- **Campos**: `max_mana`, `mana`, `regen_per_second`, `regen_delay`, `_delay_left`.
- **Operações**: `setup(max)`, `spend(cost) -> bool`, `regen(delta)`, `refill()`.
- **Regras**: `max_mana = base(50) + 5×Vigor`; sem mana ⇒ uso negado (V22).

### AbilitySystem
- **Campos**: `kit: ClassKit`, `cooldowns: {ability_id: left}`, `inputs` (4 ações).
- **Operações**: `try_cast(slot) -> bool` (valida cooldown + custos, executa, consome), `update(delta)`.
- **Regras**: cooldown só inicia após cast bem-sucedido; ultimate separada.

### StatusEffects
- **Campos**: `active: {status: {left, params}}`.
- **Tipos**: `stun`, `freeze`, `slow` (mult), `fear`, `poison`/`bleed` (dps), `mark` (dano recebido), `taunt` (alvo forçado).
- **Regras**: duração > 0; no chefe, controle ×0,35 (stun→stagger) (V23).

### ShieldComponent
- **Campos**: `amount`, `expires_in`.
- **Regras**: absorve dano antes da vida; expira; não acumula além do maior valor.

### Projectile / Zone / Summon
- **Projectile**: velocidade, dano, elemento, perfuração, vida útil, opcional homing/quantidade.
- **Zone**: raio, duração, tick (dano/status), elemento.
- **Summon**: vida, dano, duração, alvo (inimigo mais próximo), dono.

### HUD
- **Campos**: `ManaBar` (max/atual), `AbilityBar` (4 slots: nome/ícone, custo, cooldown restante, estado negado), `ClassName`.

## Regras de validação (V18–V24)

| ID | Regra | Gate |
|----|-------|------|
| V18 | Exatamente 7 atributos com ids únicos; efeitos referenciam stats conhecidos | T18 |
| V19 | 8 classes especializadas + fallback `andarilho`; requirements com soma 10 e atributos conhecidos; passiva + 3 skills + ultimate; custos ≥0; cooldowns >0 | T19 |
| V20 | Toda habilidade usa primitivas do catálogo com parâmetros válidos; elemento conhecido | T21 |
| V21 | Plano: pool fixo 10; sem negativos; classe derivada única (distribuição exata); Aventureiro quando nada qualifica | T19 |
| V22 | Mana: max = 50 + 5×Vigor; gasto nunca negativo; regen respeita atraso; cast negado sem recurso | T20 |
| V23 | Status: duração >0; aplicação respeita resistência do chefe; taunt tem alvo válido | T22 |
| V24 | Save v2 compatível: plano antigo carrega (atributos novos = 0), classe recomputada, nenhum dado perdido | T26 |

## Persistência

- `active_run.character_plan.points` passa a ter 7 chaves; `class_id` continua informativo.
- Nenhum campo novo obrigatório no save; cooldowns/mana são runtime.
- Dados de classe/atributos em `data/character/` (fonte: `character_skills.json`).
