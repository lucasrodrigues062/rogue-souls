# Tasks: Plano de Personagem — atributos, desbloqueios e classes

**Input**: Design documents from `/specs/002-character-plan/`

**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/

**Tests**: TDD habilitado — este projeto exige testes antes da implementação (gates T11–T17 do quickstart). Testes que devem falhar primeiro estão marcados com ⚠️.

**Organization**: Tarefas agrupadas por user story para implementação e teste independentes.

## Format: `[ID] [P?] [Story] Descrição`

- **[P]**: pode rodar em paralelo (arquivos diferentes, sem dependências pendentes)
- **[Story]**: US1 (distribuir pontos), US2 (desbloqueios por limiar), US3 (classes automáticas)
- Caminhos de arquivo exatos em cada tarefa

## Path Conventions

Projeto Godot (single project): `scripts/`, `scenes/`, `data/`, `tests/unit/` na raiz. Lógica pura em `scripts/character/` (testável headless); UI em `scenes/ui/` + `scripts/ui/`; conteúdo em `data/character/`.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Conteúdo de dados e esqueleto dos novos módulos.

- [X] T001 [P] Autorar `data/character/character_plan.json` conforme `contracts/character-plan-schema.md`: 5 atributos (`forca`, `destreza`, `fe`, `inteligencia`, `vigor`), limiares 2/4/6/8/10 com armas de `data/weapons/weapons.json` e ramos de `SkillCatalog.BRANCHES`, e 6 classes (`guerreiro`, `arqueiro`, `bruxo`, `necromante`, `elemental`, `paladino`) com `requires`/`grants`
- [X] T002 [P] Criar esqueleto de `scripts/character/character_plan_catalog.gd` e `scripts/character/character_plan.gd` (só `class_name`, cabeçalho de contrato e assinaturas públicas: `load_default()`, `validate()`, `add()`, `remove()`, `derived_class()`, `unlocked_weapons()`, `available_branches()`, `run_effects()`, `to_dict()`, `from_dict()`)

**Checkpoint**: conteúdo e assinaturas existem; nenhuma lógica ainda.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Catálogo, modelo do plano, resolução de classe, save v2 e snapshot — base para todas as histórias.

**⚠️ CRITICAL**: nenhuma user story começa antes desta fase.

- [X] T003 [P] ⚠️ Escrever testes que FALHAM para o catálogo (gate T11; V11–V13) em `tests/unit/test_character_plan_catalog.gd`: ≥5 atributos, limiares estritamente crescentes, referências válidas a armas/ramos, efeitos em `SkillCatalog.EFFECT_TYPES`, ids únicos, ≥6 classes, sem duplicata de item no mesmo atributo
- [X] T004 Implementar `CharacterPlanCatalog` (`load_default()` via `CatalogLoader`, lookups e `validate()` retornando `Array[String]`) em `scripts/character/character_plan_catalog.gd` até T003 ficar verde
- [X] T005 [P] ⚠️ Escrever testes que FALHAM para validação do plano (gate T12; V14) em `tests/unit/test_character_plan.gd`: sem negativos, `sum(points) ≤ pool_size`, `pool_size = 10 + attribute_points_bonus`, confirmação com sobra exige ação explícita
- [X] T006 Implementar `CharacterPlan` núcleo (`points`, `pool_size`, `add`/`remove` com limites, `can_confirm()`, `confirm()`, `to_dict()`/`from_dict()`) em `scripts/character/character_plan.gd` até T005 ficar verde
- [X] T007 [P] ⚠️ Escrever testes que FALHAM para resolução de classe (gate T13; V15) em `tests/unit/test_class_resolution.gd`: Força 3 + Fé 3 ⇒ `paladino` (combinação vence mono), empate ⇒ menor índice de dados, nenhuma ⇒ `aventureiro`, mesmo plano ⇒ mesma classe
- [X] T008 Implementar dados derivados em `scripts/character/character_plan.gd`: `derived_class()`, `unlocked_weapons()`, `available_branches()` e `run_effects()` conforme R3/R4/R5, até T007 ficar verde
- [X] T009 [P] ⚠️ Escrever testes que FALHAM para save v2 (gate T15; V16) em `tests/unit/test_character_plan_save.gd`: round-trip com `progress.last_character_plan` e `active_run.character_plan`; migração v1→v2 preenche `attribute_points_bonus=0` e `last_character_plan={}` sem descartar progresso; versão desconhecida ⇒ reset seguro
- [X] T010 Implementar `SCHEMA_VERSION = 2` + migração v1→v2 em `scripts/save/save_manager.gd` (`default_progress` com novos campos; `load_game()` migra em memória) até T009 ficar verde
- [X] T011 Incluir `character_plan` no snapshot da tentativa em `scripts/run/run_manager.gd` (`to_save_dict()` e `restore_from_save()`), preservando a regra V9 (save só entre salas)

**Checkpoint**: catálogo válido, plano derivável, save v2 com migração e snapshot prontos.

---

## Phase 3: User Story 1 - Distribuir pontos no início da tentativa (Priority: P1) 🎯 MVP

**Goal**: Tela do plano no início de cada tentativa com distribuição de pontos, prévia em tempo real e confirmação que trava o plano.

**Independent Test**: Iniciar uma nova tentativa, distribuir pontos, confirmar e verificar que a tentativa começa com o plano aplicado; retomada de save pula a tela.

### Tests for User Story 1

> **NOTE: escrever primeiro e garantir que FALHAM**

- [X] T012 [P] [US1] ⚠️ Escrever teste de fluxo que FALHA (gate T16) em `tests/unit/test_character_plan_flow.gd`: nova tentativa abre o plano antes da seleção de arma; sem confirmação a seleção/entrada não acontece; retomada de save não abre o plano

### Implementation for User Story 1

- [X] T013 [P] [US1] Criar `scenes/ui/character_plan.tscn` (CanvasLayer `layer = 17`): saldo de pontos, linha por atributo com botões −/+, área de prévia, botão "Confirmar"
- [X] T014 [US1] Implementar `scripts/ui/character_plan_screen.gd`: `open(preset, pool_size)`/`close()`, +/− por atributo, prévia ao vivo via `CharacterPlan`, confirmação explícita com pontos sobrando, sinal `plan_confirmed(points, class_id)`
- [X] T015 [US1] Integrar em `scripts/ui/game_flow.gd`: `pool_size = 10 + progress.attribute_points_bonus`; abrir o plano em nova tentativa com o mundo pausado (`_set_gameplay_paused`), antes de `weapon_select.open()`; ao confirmar, gravar preset em `progress.last_character_plan`, despausar e abrir a seleção de arma; em retomada, pular o plano (plano do snapshot)
- [X] T016 [US1] Carregar `progress.last_character_plan` como ponto de partida editável em `scripts/ui/character_plan_screen.gd` (preset vazio no primeiro acesso)

**Checkpoint**: MVP jogável — plano válido ⇒ seleção de arma; gates T12/T16 verdes; playtest P13/P15.

---

## Phase 4: User Story 2 - Desbloqueios por limiar de atributo (Priority: P2)

**Goal**: Limiares liberam exatamente as armas e os ramos de habilidade; itens bloqueados mostram o requisito.

**Independent Test**: Concentrar 6 pontos em Força e verificar armas/ramo liberados; redistribuir abaixo do limiar e verificar o bloqueio de volta.

### Tests for User Story 2

- [X] T017 [US2] ⚠️ Estender `tests/unit/test_character_plan.gd` com o mapeamento de desbloqueios (gate T14; V12/V17): limiar atingido ⇒ exatamente as armas/ramos listados; abaixo ⇒ bloqueado; redistribuição desfaz; `sword_long` sempre disponível

### Implementation for User Story 2

- [X] T018 [P] [US2] Filtrar armas por desbloqueio em `scripts/ui/weapon_select.gd`: armas bloqueadas visíveis com requisito (atributo + limiar), `sword_long` sempre selecionável; expor `open(unlocked_weapons)`
- [X] T019 [P] [US2] Adicionar `available_branches` (run-scoped, default = todos) a `scripts/skills/skill_allocator.gd`, negando `can_unlock()` para ramos indisponíveis
- [X] T020 [US2] Exibir ramos bloqueados com requisito e negar alocação em `scripts/ui/skill_tree_ui.gd` (usa `allocator.available_branches`)
- [X] T021 [US2] Integrar em `scripts/ui/game_flow.gd`: após confirmar o plano, aplicar `unlocked_weapons()` em `WeaponSelect` e `available_branches()` no `SkillAllocator`; sem plano (retomada v1) ⇒ comportamento atual (tudo liberado)

**Checkpoint**: T11/T14 verdes; playtest P14 (primeira metade).

---

## Phase 5: User Story 3 - Classes derivadas da combinação (Priority: P3)

**Goal**: A classe é determinada automaticamente pelos pontos, exibida com requisitos e bônus inicial, e aplicada na build da tentativa.

**Independent Test**: Alocar Força 3 + Fé 3 e verificar Paladino derivado, bônus descrito e ativo na primeira sala.

### Tests for User Story 3

- [X] T022 [US3] ⚠️ Estender `tests/unit/test_character_plan_flow.gd` com aplicação de build (gate T17; V17): `run_effects` de limiares + classe entram na build; nós de ramo indisponível não aplicam efeito

### Implementation for User Story 3

- [X] T023 [P] [US3] Exibir classe derivada, motivo (requisitos) e `grants` na prévia de `scripts/ui/character_plan_screen.gd`
- [X] T024 [US3] Aplicar `run_effects` e filtrar a build pelos ramos disponíveis em `scripts/combat/player_controller.gd` (`apply_build`) e `scripts/ui/game_flow.gd` (`apply_plan_to_player`)
- [X] T025 [US3] Conceder +1 `progress.attribute_points_bonus` na vitória e exibir a composição do pool ("10 base + N de vitórias") em `scripts/ui/game_flow.gd`/`scripts/ui/character_plan_screen.gd`

**Checkpoint**: T13/T17 verdes; playtest P14/P16.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Balanceamento, regressão e validação de ponta a ponta.

- [X] T026 [P] Balance/content pass em `data/character/character_plan.json`: ≥6 classes alcançáveis com o pool base, nenhum item órfão/duplicado, limiares coerentes com as 8 armas e 6 ramos (mantém T11 verde)
- [X] T027 [P] Atualizar testes existentes afetados pelo novo início de tentativa (ex.: `tests/unit/test_run_loop.gd`) para confirmar o plano programaticamente e não quebrar o fluxo
- [X] T028 Rodar a suíte completa GUT (37 antigos + novos) + boot headless (`--quit-after 240`) e corrigir regressões até exit 0 (comandos em `specs/002-character-plan/quickstart.md`)
- [ ] T029 Executar playtest P13–P16 e registrar resultados das métricas SC-001/SC-003/SC-006 em `specs/002-character-plan/quickstart.md`
- [X] T030 (follow-up pós-feedback) Retomada de tentativa **sem plano** no save abre o construtor antes de continuar (`game_flow.start_run`); título/instruções do construtor + resumo de limiares por atributo ("Libera → 2: ramo · 4: arma") em `scenes/ui/character_plan.tscn`/`scripts/ui/character_plan_screen.gd`; teste `resume_without_plan_opens_builder` em `tests/unit/test_character_plan_flow.gd`
  - Causa raiz do relato "primeira coisa é escolher a classe": save com `active_run` sem `character_plan` (sala de entrada auto-concluída antes da confirmação) fazia o jogo retomar e pular o construtor, indo direto à seleção de arma. Suíte final: 61/61 testes, 1449 asserts.

---

## Execution Notes (2026-12-04)

- **Gates**: suíte completa **60/60 testes, 1446 asserts, exit 0** (37 antigos + 23 novos); boot headless exit 0; `--import` exit 0.
- **T027**: não foi necessário alterar `test_run_loop.gd` — o fluxo pausado na sala de entrada mantém o auto-clear e a escolha de rota funcionando (suíte antiga passou intacta).
- **Correções durante a execução**: (1) teste de redistribuição confundia o limiar do ramo (2) com o da arma (4); (2) `_on_plan_confirmed` passou a fechar a tela (o fluxo por botão já fechava, mas o caminho programático não).
- **Extras**: `scripts/dev/capture_main.gd` (captura offscreen da cena principal para verificação visual; flags `--wipe` e `--no-tutorial`).
- **T029 pendente**: playtest humano P13–P16 + métricas SC-001/003/006 (registrar no `quickstart.md`).

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: sem dependências
- **Foundational (Phase 2)**: depende do Setup — **bloqueia todas as histórias**
- **US1 (Phase 3)**: depende da Foundational
- **US2 (Phase 4)**: depende da Foundational (reusa `unlocked_weapons`/`available_branches` do T008)
- **US3 (Phase 5)**: depende da Foundational (reusa `derived_class`/`run_effects` do T008); integra com US1 (tela) e US2 (gating)
- **Polish (Phase 6)**: depende de todas as histórias

### Within Each User Story

- Testes primeiro e falhando (T003/T005/T007/T009/T012/T017/T022) ⚠️
- Modelo/catálogo antes de UI; UI antes da integração no `game_flow`
- Lógica pura (`scripts/character/`) sem dependência de cena (testável headless)

### Parallel Opportunities

- Setup: T001 ∥ T002
- Foundational: T003 ∥ T005 ∥ T007 ∥ T009 (testes em arquivos distintos)
- US1: T013 ∥ T012 (cena e teste em arquivos distintos)
- US2: T018 ∥ T019 (weapon_select vs skill_allocator)
- US3: T023 ∥ T024 (tela vs aplicação de build) após T022

---

## Parallel Example: Foundational

```text
T003 testes do catálogo (tests/unit/test_character_plan_catalog.gd)
T005 testes do plano    (tests/unit/test_character_plan.gd)
T007 testes de classe   (tests/unit/test_class_resolution.gd)
T009 testes de save v2  (tests/unit/test_character_plan_save.gd)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Phase 1 (T001–T002) → Phase 2 (T003–T011)
2. Phase 3 (T012–T016) → **PARAR e VALIDAR** com P13/P15 e gates T12/T16
3. MVP: plano funcional com prévia e confirmação, sem gating/classes ainda (prévia completa vem com T008/T023)

### Incremental Delivery

1. Setup + Foundational ⇒ base pronta
2. US1 ⇒ plano + confirmação (MVP)
3. US2 ⇒ armas/ramos gateados (builds por atributo)
4. US3 ⇒ classes automáticas + bônus + pool crescente
5. Polish ⇒ balanceamento, regressão zero, playtests

---

## Notes

- [P] = arquivos diferentes, sem dependências pendentes
- Gate vermelho bloqueia avanço (T11–T17)
- Save só entre salas (V9); confirmar o plano é transição segura na sala de entrada
- Nunca descartar progresso: migração v1→v2 explícita (nunca reset silencioso)
- Constituição segue template vazio (pendência de governança registrada no plano)
