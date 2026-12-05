# Quickstart: Validação de Ponta a Ponta — RogueSouls

**Date**: 2026-12-03 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

Guia de execução e validação. Sem código de implementação — detalhes ficam em `tasks.md`/implementação.

## Pré-requisitos

- Godot 4.7.2 instalado (o projeto usa `config/features 4.7` + física 2D nativa — conversão 2D-isométrico de 2026-12-04).
- Addon GUT 9.7.1 (branch `godot_4_7`) em `addons/gut` — setup via config do projeto.
- Hardware: PC Windows com suporte a D3D12; gamepad opcional mas recomendado para validar FR-023.

## Comandos

```bash
# Abrir o projeto
godot -e --path .

# Rodar todos os testes unitários (GUT) — deve sair com código 0
godot --headless --path . -s addons/gut/gut_cmdln.gd

# Rodar um subconjunto (ex.: save e árvore)
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs
```

## Cenários de validação

### A. Testes automatizados (cobrem regras de lógica)

| # | Cenário | Comprova | Contrato/referência |
|---|---------|----------|---------------------|
| T1 | Custo de stamina nega ação com stamina insuficiente | FR-001, V2 | data-model.md |
| T2 | Janela de i-frame da esquiva bloqueia dano no intervalo correto | FR-002 | data-model.md |
| T3 | Guard break ao zerar stamina durante bloqueio | FR-003 | data-model.md |
| T4 | Desbloqueio negado sem pré-requisitos; grafo da árvore sem ciclos | FR-014, V3, V8 | skill-node-schema.md |
| T5 | Respec devolve 100% dos pontos; `spent+available` constante | FR-016, V4 | save-format.md |
| T6 | Round-trip do save: gravar → ler → igual; versão desconhecida ⇒ reset seguro | FR-017, V7 | save-format.md |
| T7 | Mesma seed ⇒ mesmo mapa; 50 seeds ⇒ sequências distintas | FR-010, V5, V6, SC-003 | data-model.md |
| T8 | Integridade do catálogo: ≥60 nós, ≥6 ramos, ≥8 armas, ≥4 categorias, ids íntegros | FR-013, FR-018, V8 | skill-node-schema.md |
| T9 | Presença das ações de entrada em ambos os esquemas | FR-023 | input-map.md |
| T10 | Inventário inicial contém ≥1 arma padrão | V10 (edge case) | data-model.md |

**Resultado esperado**: todos verdes; qualquer vermelho bloqueia avanço.

### B. Playtest manual (cobre "feel" e fluxo)

**Setup**: `godot -e --path .` → F5 (rodar jogo). Greybox aceitável (Assumptions).

| # | Passos | Resultado esperado | Ref. |
|---|--------|--------------------|------|
| P1 | Iniciar, equipar arma, atacar inimigo | combo de 3 golpes, stamina drena e regenera, feedback de dano visível/sonoro | FR-001/004/008, US1 |
| P2 | Esquivar no windup do inimigo; depois esquivar tarde | 1º caso: sem dano; 2º caso: leva dano | FR-002/005 |
| P3 | Segurar bloqueio até a stamina zerar | dano reduzido antes; guard break depois | FR-003 |
| P4 | Deixar inimigos acertarem | morre em 3-4 golpes; tela de derrota → nova tentativa <10s | FR-006, SC-004 |
| P5 | Jogar 3 tentativas | rota/layout de salas diferentes; escolhas de caminho com recompensas | FR-009/010, SC-003 |
| P6 | Concluir uma sala, fechar o jogo, reabrir | retoma na última sala concluída com tudo intacto | FR-017, SC-009 |
| P7 | Abrir árvore, falhar desbloqueio sem pré-req, respec | pré-req visível e negação clara; 100% dos pontos devolvidos | FR-014/016, US3 |
| P8 | Jogar mesma área com espada rápida vs. machado pesado vs. arco vs. cajado | movesets/alcance/ritmos claramente distintos | FR-019, US4 |
| P9 | Build necromante vs. paladino no mesmo trecho | estilos distintos e ambos viáveis até o chefe | FR-015/020, SC-005 |
| P10 | Enfrentar chefe | múltiplas fases, padrões aprendíveis, telegrafia legível | FR-007, US2 |
| P11 | Combate com ≥8 inimigos na tela | 60 fps estáveis, sem travamento | SC-008 |
| P12 | Alternar teclado/mouse ↔ gamepad durante jogo | todas as telas respondem nos dois esquemas | FR-023 |

### C. Critérios de aceitação mensuráveis (spec)

- SC-001: cronometrar uma tentativa completa → 20-45 min.
- SC-002: novo no jogo derrotar o 1º chefe em ≤10 tentativas (registrar nº de tentativas).
- SC-005: teste com 20 jogadores → ≥10 builds únicas; ≥6 chegam ao chefe final.
- SC-007: pesquisa pós-sessão → ≥90% "responsivo".

## Fluxo mínimo recomendado de validação

1. `T1..T10` verdes → 2. `P1..P6` (núcleo + persistência) → 3. `P7..P10` (builds + chefes) → 4. `P11..P12` (performance + input) → 5. coletar métricas C (SC-001/002/005/007).
