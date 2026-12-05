# Quickstart: Validação de Ponta a Ponta — Plano de Personagem

**Date**: 2026-12-04 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

Guia de execução e validação. Sem código de implementação — detalhes ficam em `tasks.md`/implementação.

## Pré-requisitos

- Godot 4.7.2 com o projeto (`godot --path .`).
- Addon GUT 9.7.1 em `addons/gut`.
- Save existente **v1** (ou cópia) para validar migração sem perda.

## Comandos

```bash
# Abrir o projeto
godot -e --path .

# Rodar todos os testes (GUT) — deve sair com código 0
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit

# Rodar só os testes desta feature
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gselect=test_character_plan
```

## Cenários de validação

### A. Testes automatizados (regras de lógica)

| # | Cenário | Comprova | Contrato/referência |
|---|---------|----------|---------------------|
| T11 | Integridade do catálogo: ≥5 atributos, limiares crescentes, referências válidas (armas/ramos/efeitos), ≥6 classes, ids únicos | FR-015, V11–V13 | character-plan-schema.md |
| T12 | Validação do plano: sem negativos, sem gasto acima do pool, confirmação com sobra exige ação explícita; pool = base + bônus | FR-002/003/005, V14 | data-model.md |
| T13 | Resolução de classe: Força 3 + Fé 3 ⇒ Paladino (combinação vence mono); empate determinístico; nenhuma ⇒ Aventureiro; mesmo plano ⇒ mesma classe | FR-010/011, V15, SC-004 | character-plan-schema.md |
| T14 | Desbloqueios: limiar atingido libera exatamente as armas/ramos listados; abaixo do limiar permanece bloqueado; redistribuição desfaz | FR-007/008/013, V12/V17 | data-model.md |
| T15 | Save v2: round-trip com plano; migração v1→v2 preenche defaults sem perder progresso; versão desconhecida ⇒ reset seguro | FR-001/014, V16 | save-format-v2.md |
| T16 | Fluxo: nova tentativa abre o plano antes da seleção de arma e não inicia com plano não confirmado; retomada pula o plano; arma bloqueada não selecionável | FR-001/006, US1 | plan.md (R1/R4) |
| T17 | Aplicação: efeitos de limiares + classe entram na build; nó de ramo indisponível não aplica efeito; disponível aplica | FR-009/012, V17 | research.md (R5/R8) |

**Resultado esperado**: T11..T17 verdes e os 37 testes existentes sem regressão; qualquer vermelho bloqueia avanço.

### B. Playtest manual (fluxo e clareza)

**Setup**: `godot --path .` → iniciar o jogo. Sala de entrada é segura.

| # | Passos | Resultado esperado | Ref. |
|---|--------|--------------------|------|
| P13 | Iniciar tentativa e distribuir pontos em segundos | Saldo, desbloqueios e classe atualizam instantaneamente; confirmação leva à seleção de arma | FR-003/004, US1, SC-001 |
| P14 | Concentrar 6 pontos em Força e comparar com 3 Força + 3 Fé | Primeiro caso: itens/ramo de Força liberados; segundo: Paladino derivado com bônus descrito | FR-007/010/012, US2/US3 |
| P15 | Tentar confirmar com pontos sobrando; tentar redistribuir após confirmar | Sobra exige confirmação explícita; após confirmar, plano travado na tentativa | FR-005/006, edge cases |
| P16 | Vencer a tentativa, abrir novo plano; reabrir o jogo no meio da tentativa | Pool aumentou +1 (base + bônus de vitória); retomada mantém plano e classe | FR-002/014, SC-009 herança |

### C. Critérios de aceitação mensuráveis (spec)

- SC-001: cronometrar do início da tentativa até a confirmação do plano → < 60 s.
- SC-002: planilha de limiares × itens conferida 100% (T11/T14 dão suporte).
- SC-003: com o pool padrão, ≥6 classes alcançáveis; ≥3 estilos iniciais distintos na 1ª sala.
- SC-004: prévia (tela) = resultado aplicado em todos os planos testados (T13).
- SC-005: nenhuma tentativa inicia com plano inválido (T12/T16).
- SC-006: pesquisa rápida pós-sessão → ≥80% entendem requisitos de itens bloqueados.

## Fluxo mínimo recomendado de validação

1. `T11..T17` verdes (sem regressão dos 37 existentes) → 2. `P13..P14` (fluxo + classes) → 3. `P15..P16` (trava + persistência/migração) → 4. coletar métricas C (SC-001/003/006).
