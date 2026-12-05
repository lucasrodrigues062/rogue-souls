# Implementation Plan: RogueSouls — Roguelike Souls-like com Árvore de Habilidades

**Branch**: `001-roguelike-souls-combat` | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-roguelike-souls-combat/spec.md`

## Summary

Construir a fundação jogável completa de um roguelike souls-like (referência: Hades 2) num projeto Godot 4.7.2 nascente: combate difícil com stamina/esquiva/bloqueio e telegrafia, loop de tentativas com salas procedurais por seed, árvore de habilidades de 60+ nós em 6 ramos (necromante, elemental, guerreiro, arqueiro, bruxo, paladino) com respec, 8+ armas com sinergias e meta-progressão persistente. Abordagem técnica (research.md): **2D com projeção isométrica 2:1** (simulação em plano lógico top-down + camada visual projetada, estilo Hades 2); combate por máquina de estados + componentes + hitbox/hurtbox (`Area2D`); IA por estados com fases de telegrafia; mapa como DAG de templates por seed; árvore e armas como dados declarativos com pipeline de efeitos tipado; save JSON versionado e atômico por sala; testes GUT 9.7.1 sobre lógica pura + playtest manual.

## Technical Context

**Language/Version**: GDScript / Godot 4.7.2 (`config/features 4.7`, renderer mobile, D3D12)

**Primary Dependencies**: Godot 4.7.2 padrão, física 2D nativa (GodotPhysics2D), addon GUT 9.7.1 (branch `godot_4_7`) para testes

**Storage**: Save em JSON versionado (`user://save.json` + `.bak`, gravação atômica por sala); conteúdo de jogo (armas, nós, inimigos, templates de sala) como dados autoráveis (resources/JSON)

**Testing**: GUT 9.7.1 (unit tests headless de lógica pura: dano/stamina, pré-requisitos, save round-trip, determinismo por seed, integridade de catálogo) + playtest manual guiado (`quickstart.md`)

**Target Platform**: PC Windows (desktop); teclado/mouse + gamepad; offline single-player

**Project Type**: Game (desktop-app), single-player roguelike souls-like

**Performance Goals**: 60 fps estáveis com ≥8 inimigos ativos (SC-008); nova tentativa em <10s (SC-004); tentativa completa 20-45 min (SC-001)

**Constraints**: Salvamento somente entre salas (não em combate); morte preserva apenas progressão permanente; conteúdo v1: 2 áreas + chefe final, 10+ inimigos, 8 armas, 60+ nós; arte greybox aceita

**Scale/Scope**: 24 FRs, 9 SCs; 2 áreas/biomas; 10+ tipos de inimigo; 8 armas em 4 categorias; 60+ nós em 6+ ramos; ~8-14 salas por tentativa

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

`.specify/memory/constitution.md` contém apenas placeholders de template não preenchidos (`[PRINCIPLE_1_NAME]`, …) — nenhum princípio foi ratificado, portanto **nenhum gate constitucional executável existe** nesta fase. Avaliação usando padrões de engenharia default:

| Gate | Status | Notas |
|------|--------|-------|
| Princípios ratificados existentes | ⚠️ N/A | Constituição é template vazio — recomenda-se `/speckit.constitution` antes da implementação (anotado em research.md) |
| Escopo rastreável ao spec | ✅ | Cada decisão técnica mapeada a FR/SC (ex.: save atômico → FR-017/SC-009) |
| Requisitos testáveis | ✅ | 10 cenários automatizados (T1-T10) + 12 manuais (P1-P12) cobrem FRs/SCs |
| Simplicidade/YAGNI | ✅ | BT/GOAP, ECS, geração procedural geométrica, cloud rejeitados com justificativa em research.md |
| Gate pós-design (Phase 1) | ✅ | data-model/contracts/quickstart mantêm traçabilidade; nenhum novo requisito introduzido |

**Resultado**: PASS (sem violações a justificar; pendência de governança registrada, não bloqueante).

## Project Structure

### Documentation (this feature)

```text
specs/001-roguelike-souls-combat/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output — 9 decisões R1-R9
├── data-model.md        # Phase 1 output — entidades, estados, V1-V10
├── quickstart.md        # Phase 1 output — T1-T10, P1-P12, métricas SC
├── contracts/           # Phase 1 output
│   ├── save-format.md       # schema JSON versionado do save
│   ├── skill-node-schema.md # nó + descritores de efeito tipados
│   └── input-map.md         # ações de entrada kb/mouse + gamepad
├── checklists/
│   └── requirements.md  # quality checklist do spec (aprovado)
└── tasks.md             # Phase 2 output (/speckit.tasks — NOT created here)
```

### Source Code (repository root)

```text
addons/
└── gut/                      # GUT 9.7.1 (test runner)

scenes/
├── main/                     # bootstrap, troca de telas (hub ↔ run ↔ game over)
├── player/                   # jogador + componentes (health/stamina/dodge/block)
├── enemies/                  # inimigos + chefes (máquina de IA, telegrafia)
├── rooms/                    # templates de sala e variantes de spawn
├── combat/                   # hitbox/hurtbox, projéteis, invocações
├── ui/                       # HUD, árvore de habilidades, menus, seleção de arma
└── effects/                  # VFX de status/dano elemental

scripts/
├── combat/                   # máquinas de estado, stamina/dano, movesets
├── ai/                       # estados de inimigo, fases de chefe
├── run/                      # tentativa, grafo de salas (seed), recompensas
├── skills/                   # catálogo da árvore, pipeline de efeitos, respec
├── weapons/                  # catálogo de armas, sinergias
├── save/                     # save atômico versionado, migração/reset seguro
└── ui/                       # telas e bindings de input

data/
├── skills/                   # nós da árvore (60+) e ramos
├── weapons/                  # armas (8+) e movesets
├── enemies/                  # inimigos, chefes, golpes telegrafados
└── rooms/                    # templates de sala e pesos de geração

tests/
└── unit/                     # GUT: T1-T10 (lógica pura, headless)
```

**Structure Decision**: Layout padrão de projeto Godot (sem `src/`): `scenes/` para composição, `scripts/` para lógica (separada de cena para ser testável sem engine — pré-requisito dos testes GUT), `data/` para conteúdo declarativo (FR-013/FR-018), `tests/unit/` para o runner. `addons/gut/` é dependência de teste, não código do jogo.

## Complexity Tracking

Sem violações de constituição a justificar (tabela acima: todos os gates N/A ou PASS).
