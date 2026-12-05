# Quickstart: Validação — Sistema de Classes e Atributos (v2)

**Date**: 2026-12-05 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

## Pré-requisitos

- Godot 4.7.2 + addon GUT (já no projeto).
- `character_skills.json` (raiz) como fonte editorial dos kits.

## Comandos

```bash
# Suíte completa
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit

# Só classes/atributos
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gselect=test_attribute
```

## Cenários de validação

### A. Testes automatizados

| # | Cenário | Comprova | Contrato |
|---|---------|----------|----------|
| T18 | 7 atributos aplicam os efeitos esperados nos stats (tabela por ponto); prévia = resultado | FR-001/002, V18 | attributes-schema.md |
| T19 | Tabela 8/8 de classes + negações ("não libera X") + Aventureiro + soma 10 | FR-003/004, V19/V21, SC-001 | class-abilities-schema.md |
| T20 | Mana: max = 50+5×Vigor, gasto/negação, regen com atraso | FR-013, V22 | data-model.md |
| T21 | AbilitySystem: cooldown, custos, negação sem recurso, ultimate separada, 4 inputs | FR-006/007, V20 | class-abilities-schema.md |
| T22 | Status: stun/freeze param a IA; slow altera velocidade; fear foge; poison tick; mark aumenta dano; taunt troca alvo; chefe resiste | FR-014, V23 | data-model.md |
| T23 | Projéteis (perfuração/quantidade) e zonas (tick) causam dano correto e respeitam hitbox/hurtbox | FR-015 | research R6 |
| T24 | Invocações: surgem, atacam o inimigo mais próximo e expiram | FR-015 | research R6 |
| T25 | Escudo absorve antes da vida e expira; invisibilidade limpa alvo | FR-014 | research R7 |
| T26 | HUD: mana e 4 slots refletem custo/cooldown/negação; save antigo carrega plano e recomputa classe | FR-008/012, V24 | data-model.md |

**Resultado esperado**: T18–T26 verdes + suíte existente sem regressão (61 testes atuais).

### B. Playtest manual

| # | Passos | Resultado esperado | Ref. |
|---|--------|--------------------|------|
| P17 | Criar plano Bárbaro (Vig5+For5) e lutar uma sala | Passiva de Fúria perceptível; 3 ativas + ultimate usáveis com custos/recargas | US3, SC-007 |
| P18 | Jogar com Mago vs Assassino vs Necromante | Estilos claramente distintos (projétil/área vs mobilidade/crit vs invocações) | SC-003/004 |
| P19 | Usar habilidade sem mana/stamina | Negação clara (slot pisca, aviso), sem travar o combate | FR-007 |
| P20 | Testar status: congelar, temer, provocar | Inimigos param/fogem/miram o jogador conforme o status | FR-014 |
| P21 | Testar HUD durante combate | Mana e cooldowns legíveis, sem poluir a tela | FR-008 |
| P22 | Confirmar plano e reabrir o jogo | Stats/classe mantidos; plano antigo carrega com segurança | FR-012, SC-006 |

### C. Métricas do spec

- SC-001: tabela 8/8 conferida (T19).
- SC-002: 7/7 atributos com efeito mensurável (T18).
- SC-003/004: playtests P17/P18 com ≥80% de identificação e ≥3 classes viáveis.
- SC-005: prévia do construtor = resultado (T18/T19).
- SC-007: 8/8 classes com kit completo (T21 + P17/P18).
- SC-008: cada classe limpa a 1ª sala (P17/P18).

## Fluxo mínimo recomendado

1. T18–T19 (base de dados/classes) → 2. T20–T21 (mana/habilidades) → 3. T22–T25 (efeitos) → 4. T26 (HUD/compat) → 5. P17–P22.
