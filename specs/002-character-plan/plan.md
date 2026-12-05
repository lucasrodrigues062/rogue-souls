# Implementation Plan: Plano de Personagem — atributos, desbloqueios e classes

**Branch**: `002-character-plan` | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/002-character-plan/spec.md`

## Summary

Adicionar um **plano de personagem** no início de cada tentativa: o jogador distribui um pool de pontos (10 base + ganhos permanentes) entre 5 atributos (Força, Destreza, Fé, Inteligência, Vigor); limiares liberam armas e ramos da árvore de habilidades; combinações de atributos derivam **automaticamente** uma classe (ex.: Força ≥ 3 + Fé ≥ 3 → Paladino). Abordagem técnica (research.md):

- **Conteúdo data-driven** em `data/character/character_plan.json` (atributos, limiares, classes) validado por um catálogo dedicado, seguindo o padrão dos catálogos existentes (armas/habilidades).
- **Estado por tentativa** (`CharacterPlan` em `RunManager`): distribuição, classe derivada e trava após confirmação; persistido no `active_run` (save schema v2 com migração de v1).
- **Integração de gating**: seleção de arma filtra por desbloqueios do plano; árvore de habilidades recebe `available_branches` run-scoped; efeitos de limiares/classe entram como modificadores de run no pipeline de efeitos existente.
- **Meta-progressão**: pool cresce +1 por vitória (`progress.attribute_points_bonus`), sem UI nova de compra na v1.
- **Fluxo**: `GameFlow.start_run()` abre o plano (mundo pausado) antes da seleção de arma; retomada de tentativa existente pula o plano. Testes GUT cobrem catálogo, validação, resolução de classe, gating, save/migração e fluxo (gates T11–T17).

Sem bônus diretos por ponto de atributo na v1: atributos **apenas desbloqueiam** itens e definem a classe; bônus vêm de limiares (efeitos declarados) e da classe (pipeline de efeitos existente).

## Technical Context

**Language/Version**: GDScript / Godot 4.7.2 (`config/features 4.7`, renderer mobile, D3D12)

**Primary Dependencies**: Godot 4.7.2 padrão (física 2D nativa), addon GUT 9.7.1 (`addons/gut`) para testes headless

**Storage**: Save JSON versionado atômico (`user://save.json` + `.bak`) — schema **v2** com migração de v1; conteúdo do plano em `data/character/character_plan.json`; armas/ramos existentes referenciados por id

**Testing**: GUT 9.7.1 — gates **T11–T17** (catálogo, validação de plano, resolução de classe, gating de itens/ramos, save+migração, fluxo de início) + playtest manual **P13–P16** (`quickstart.md`)

**Target Platform**: PC Windows (desktop); teclado/mouse + gamepad; offline single-player

**Project Type**: Game (desktop-app), single-player roguelike souls-like

**Performance Goals**: prévia do plano (desbloqueios/classe) recalculada em < 100 ms por alteração; sem impacto nos 60 fps de combate; início de tentativa < 10 s mantido (SC-004 da feature 001)

**Constraints**: plano recriado a cada tentativa e travado ao confirmar; gravação apenas entre salas (regra V9 existente) + no confirmar do plano; sem escala de stats por ponto bruto na v1; nenhum item pode ficar órfão/duplicado entre limiares; conteúdo balanceável sem código

**Scale/Scope**: 5 atributos × limiares 2/4/6/8/10; 6 classes; 8 armas mapeadas; 6 ramos de habilidade gateados; 1 tela nova; ~10 arquivos novos/alterados

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

`.specify/memory/constitution.md` contém apenas placeholders de template não preenchidos — nenhum princípio ratificado, portanto **nenhum gate constitucional executável** existe (mesma situação registrada no plano 001). Avaliação com padrões de engenharia default:

| Gate | Status | Notas |
|------|--------|-------|
| Princípios ratificados existentes | ⚠️ N/A | Constituição é template vazio — recomenda-se `/speckit.constitution` (não bloqueante) |
| Escopo rastreável ao spec | ✅ | Cada decisão mapeada a FR/SC (ex.: classe automática → FR-010/011; migração → FR-002/assunções) |
| Requisitos testáveis | ✅ | Gates T11–T17 + P13–P16 cobrem FRs/SCs; regras de validação V11–V17 no data-model |
| Simplicidade/YAGNI | ✅ | Sem UI de compra de pontos, sem multilayer de classes, sem engine de efeitos nova — reusa catálogos, pipeline e save existentes |
| Compatibilidade retroativa | ✅ | Save v1 migra para v2 sem perda (nunca wipe); tentativa em andamento sem plano segue como "Aventureiro" |
| Gate pós-design (Phase 1) | ✅ | data-model/contracts/quickstart mantêm traçabilidade; nenhum requisito novo introduzido |

**Resultado**: PASS (sem violações a justificar; pendência de governança registrada).

## Project Structure

### Documentation (this feature)

```text
specs/002-character-plan/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output — decisões R1-R9
├── data-model.md        # Phase 1 output — entidades, estados, V11-V17
├── quickstart.md        # Phase 1 output — T11-T17, P13-P16, métricas SC
├── contracts/
│   ├── character-plan-schema.md  # schema do conteúdo + regras de resolução/gating
│   └── save-format-v2.md         # schema v2 do save + migração v1→v2
├── checklists/
│   └── requirements.md  # quality checklist do spec (aprovado)
└── tasks.md             # Phase 2 output (/speckit.tasks — NOT created here)
```

### Source Code (repository root)

```text
data/
└── character/
    └── character_plan.json      # NOVO: atributos, limiares, classes (FR-015)

scripts/
├── character/                   # NOVO
│   ├── character_plan_catalog.gd  # loader + validação (V11-V13)
│   └── character_plan.gd          # estado run-scoped: pontos, validação, classe (V14-V15)
├── ui/
│   ├── character_plan_screen.gd   # NOVO: tela do plano (CanvasLayer 17)
│   ├── game_flow.gd               # ALTERADO: abre plano antes da arma; bônus de vitória
│   └── weapon_select.gd           # ALTERADO: filtra armas pelo plano
├── run/run_manager.gd             # ALTERADO: guarda CharacterPlan no snapshot
├── save/save_manager.gd           # ALTERADO: SCHEMA_VERSION=2 + migração v1→v2
├── skills/
│   ├── skill_allocator.gd         # ALTERADO: available_branches (run-scoped)
│   └── ../ui/skill_tree_ui.gd     # ALTERADO: ramos bloqueados + requisito exibido
└── combat/player_controller.gd    # ALTERADO: aplica modificadores de run (classe/limiares)

scenes/
└── ui/character_plan.tscn         # NOVO: tela (CanvasLayer 17)

tests/unit/
├── test_character_plan_catalog.gd # T11
├── test_character_plan.gd         # T12, T14
├── test_class_resolution.gd       # T13
├── test_character_plan_save.gd    # T15
└── test_character_plan_flow.gd    # T16, T17
```

**Structure Decision**: Mantém o layout do projeto 001 (sem `src/`): lógica pura testável em `scripts/character/` (sem dependência de cena), tela em `scenes/ui/` + script em `scripts/ui/`, conteúdo em `data/character/`. Alterações concentradas nos pontos de integração já existentes (fluxo, seleção de arma, árvore, save, aplicação de build).

## Complexity Tracking

Sem violações de constituição a justificar (tabela acima: todos os gates N/A ou PASS).

## Post-Design Re-Evaluation (Phase 1)

- **Rastreabilidade**: `data-model.md` (V11–V17) e `contracts/character-plan-schema.md` cobrem FR-001..016; `contracts/save-format-v2.md` cobre persistência/migração; `quickstart.md` mapeia SC-001..006 para T11–T17/P13–P16.
- **Sem novos requisitos**: os artefatos de design apenas detalham o spec (nenhum FR/SC adicionado).
- **Riscos residuais**: (a) gating de ramos por tentativa interage com nós desbloqueados permanentemente — mitigado pela regra "nó aplica somente se o ramo estiver disponível nesta tentativa" (R5); (b) migração de save — mitigada por migração explícita v1→v2 testada em T15.
- **Resultado**: PASS mantido após o design.
