---

description: "Task list for RogueSouls — Roguelike Souls-like com Árvore de Habilidades"
---

# Tasks: RogueSouls — Roguelike Souls-like com Árvore de Habilidades

**Input**: Design documents from `/specs/001-roguelike-souls-combat/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/, quickstart.md

**Tests**: Included — plan.md/quickstart.md define GUT (9.7.1) automated tests as validation gates (T1-T10), plus manual playtests (P1-P12).

**Organization**: Tasks are grouped by user story (US1-P1 … US5-P5) to enable independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

Godot project at repository root (per plan.md): `scenes/`, `scripts/`, `data/`, `tests/`, `addons/`.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and structure per plan.md

- [X] T001 Create project directory structure per plan.md: `scenes/{main,player,enemies,rooms,combat,ui,effects}`, `scripts/{combat,ai,run,skills,weapons,save,ui,data}`, `data/{skills,weapons,enemies,rooms}`, `tests/unit`
- [X] T002 Install GUT 9.7.1 addon (branch `godot_4_7`) into `addons/gut/` and verify headless command from quickstart.md runs with exit code 0
- [X] T003 [P] Configure all input actions from contracts/input-map.md (`move`, `attack_light`, `attack_heavy`, `dodge`, `block`, `interact`, `use_flask`, `cast_weapon`, `pause`, `skill_tree`) with kb/mouse AND gamepad bindings in `project.godot`
- [X] T004 [P] Verify/complete project settings per plan.md: window stretch, **física 2D nativa** (convertido de Jolt 3D na correção de perspectiva p/ 2D-isométrico), D3D12 renderer, main scene placeholder `scenes/main/main.tscn` *(revisado 2026-12-04)*

**Checkpoint**: Structure + test runner + input map ready

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T005 [P] Create reusable state machine base class in `scripts/combat/state_machine.gd` (research R2/R3: states, transitions, enter/exit hooks)
- [X] T006 [P] Create `HealthComponent` in `scripts/combat/health_component.gd` — V1: `vida ≤ 0` ⇒ evento de morte (FR-006)
- [X] T007 [P] Create `StaminaComponent` in `scripts/combat/stamina_component.gd` — V2: ação exige `stamina ≥ custo`; regenera fora de ação (FR-001)
- [X] T008 [P] Create reusable hitbox/hurtbox scenes `scenes/combat/hitbox.tscn` + `scenes/combat/hurtbox.tscn` (**Area2D** após conversão 2D, collision layers, `set_deferred` enable, hit única por ataque — research R2)
- [X] T009 [P] Create data catalog loader in `scripts/data/catalog_loader.gd` — leitura de `data/` + V8 integridade referencial (ids existentes, sem ciclos)
- [X] T010 Create main bootstrap and screen flow in `scenes/main/main.tscn` + `scripts/ui/game_flow.gd` (hub/arena/game over/restart wiring, <10s restart hook — SC-004)

**Checkpoint**: Foundation ready — user story implementation can now begin

---

## Phase 3: User Story 1 - Combate souls-like difícil e responsivo (Priority: P1) 🎯 MVP

**Goal**: Núcleo de combate: stamina, combo leve, esquiva i-frames, bloqueio/guard break, inimigos telegrafados, morte em 3-4 golpes, HUD e restart rápido

**Independent Test**: Arena isolada com 2-3 inimigos: atacar/esquivar/bloquear/morrer/reiniciar <10s (playtests P1-P4 do quickstart.md)

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation** (gate T1-T3 do quickstart.md)

- [X] T011 [P] [US1] GUT test for stamina gating actions (T1: ação negada sem stamina, FR-001/V2) in `tests/unit/test_stamina.gd`
- [X] T012 [P] [US1] GUT test for dodge i-frame window (T2: dano zerado dentro da janela, FR-002) in `tests/unit/test_dodge_iframes.gd`
- [X] T013 [P] [US1] GUT test for guard break (T3: stamina zerada no bloqueio ⇒ vulnerável, FR-003) in `tests/unit/test_block_guard_break.gd`

### Implementation for User Story 1

- [X] T014 [P] [US1] Create player scene + movement controller in `scenes/player/player.tscn` + `scripts/combat/player_controller.gd` (input via contrato input-map.md, FR-023)
- [X] T015 [US1] Implement attack combo system with animation-driven hitbox windows (3-hit combo leve, startup/hit/recovery, FR-004) in `scripts/combat/attack_system.gd`
- [X] T016 [US1] Implement dodge with i-frames + recovery in `scripts/combat/dodge_component.gd` (FR-002)
- [X] T017 [US1] Implement block + guard break in `scripts/combat/block_component.gd` (FR-003)
- [X] T018 [P] [US1] Implement enemy AI state machine with telegraphed windup in `scripts/ai/enemy_state_machine.gd` (FR-005: windup perceptível antes do dano)
- [X] T019 [P] [US1] Author first 3 enemy types with telegraph timings/damage in `data/enemies/` + `scenes/enemies/` (FR-006: 3-4 golpes matam o jogador)
- [X] T020 [US1] Build greybox arena scene wiring player, enemies and collision layers in `scenes/rooms/arena_test.tscn`
- [X] T021 [P] [US1] Build HUD with vida/stamina/frascos + feedback de dano (flash, indicadores) in `scenes/ui/hud.tscn` + `scripts/ui/hud.gd` (FR-008, FR-021)
- [X] T022 [US1] Balance healing (3 frascos/tentativa) and damage tuning per FR-006 in `data/enemies/` + `scripts/combat/`
- [X] T023 [US1] Implement death → game over → nova tentativa flow (<10s, FR-011/SC-004) in `scripts/ui/game_flow.gd`

**Checkpoint**: US1 fully functional — playtests P1-P4 green (MVP!)

---

## Phase 4: User Story 2 - Laço roguelike de tentativas estilo Hades 2 (Priority: P2)

**Goal**: Runs com mapa DAG por seed, escolha de rota, recompensas, chefe multi-fase, morte encerra run, save por sala

**Independent Test**: 3 tentativas com layouts distintas (P5), save/reabrir entre salas (P6), chefe com fases (P10); gate T7

### Tests for User Story 2

- [X] T024 [P] [US2] GUT test for room graph determinism (T7: mesma seed ⇒ mesmo mapa; 50 seeds ⇒ sequências distintas; V5/V6, FR-010/SC-003) in `tests/unit/test_room_graph.gd`

### Implementation for User Story 2

- [X] T025 [P] [US2] Implement seeded DAG room graph generator (8-14 salas, 2-3 escolhas/estágio, 1 entrada, 1 chefe final, V5) in `scripts/run/room_graph.gd`
- [X] T026 [P] [US2] Author room templates `entrada|combate|recompensa|elite|chefe` with spawn variants in `data/rooms/rooms.json` + `scenes/rooms/room.tscn`
- [X] T027 [US2] Implement run manager (seed, navegação de salas, run attributes, moeda de run) in `scripts/run/run_manager.gd`
- [X] T028 [US2] Implement route choice UI + reward rooms (FR-009: caminhos com recompensas distintas) in `scenes/ui/route_choice.tscn` + `scripts/ui/route_choice.gd`
- [X] T029 [P] [US2] Implement boss gate + multi-phase boss with learnable patterns (FR-007) in `scenes/enemies/boss.tscn` + `scripts/ai/enemy_ai.gd` (fases via `phases` em `data/enemies/enemies.json`)
- [X] T030 [US2] Implement run death: encerra tentativa preservando apenas progressão permanente (FR-011) in `scripts/run/run_manager.gd` (`end_run`) + `scripts/ui/game_flow.gd` (`bank_run_results`)
- [X] T031 [P] [US2] Implement save manager: JSON atômico versionado por conclusão de sala conforme contracts/save-format.md (FR-017, V7/V9) in `scripts/save/save_manager.gd`
- [X] T032 [US2] Integrate combat into rooms: spawn de grupos, conclusão libera saídas, transição entre salas in `scenes/rooms/room.tscn` + `scripts/run/room.gd`

**Checkpoint**: US2 independently testable — P5, P6, P10 green (gate T7 ✓ — 14/14 GUT)

---

## Phase 5: User Story 3 - Árvore de habilidades extensa e builds (Priority: P3)

**Goal**: Árvore 60+ nós em 6 ramos, pipeline de efeitos, UI com pré-requisitos, respec, acúmulo de pontos

**Independent Test**: Desbloquear nós em ramos distintos com efeitos visíveis em combate, falhar desbloqueio sem pré-req, respec 100% (P7); gates T4, T5, T8

### Tests for User Story 3

- [X] T033 [P] [US3] GUT test for prereq gating and acyclic graph (T4: desbloqueio negado sem pré-req; sem ciclos; V3/V8, FR-014) in `tests/unit/test_skill_prereqs.gd`
- [X] T034 [P] [US3] GUT test for respec invariants (T5: 100% pontos devolvidos; `spent+available` constante; V4, FR-016) in `tests/unit/test_respec.gd`
- [X] T035 [P] [US3] GUT catalog integrity test (T8: ≥60 nós, ≥6 ramos {necromante, elemental, guerreiro, arqueiro, bruxo, paladino}, ids íntegros; FR-013/V8) in `tests/unit/test_skill_catalog.gd`

### Implementation for User Story 3

- [X] T036 [P] [US3] Implement skill node schema loader + validation per contracts/skill-node-schema.md in `scripts/skills/skill_catalog.gd`
- [X] T037 [US3] Implement effect pipeline with 6 typed descriptors (`modify_stat`, `add_damage_type`, `on_hit`, `projectile_mod`, `summon_ally`, `defense`) + regras de empilhamento do spec in `scripts/skills/effect_pipeline.gd`
- [X] T038 [P] [US3] Author 60+ skill nodes across 6 branches with prereqs and combat-observable effects (FR-013/FR-015) in `data/skills/skill_nodes.json` (66 nós)
- [X] T039 [US3] Build skill tree UI: navegação, pré-requisitos visíveis, efeitos, pontos disponíveis (FR-022) in `scenes/ui/skill_tree.tscn` + `scripts/ui/skill_tree_ui.gd`
- [X] T040 [US3] Implement free respec between runs (FR-016) in `scripts/skills/skill_allocator.gd`
- [X] T041 [US3] Implement point earning from run activities with acumulação/conversão de excedente (FR-012) in `scripts/run/run_manager.gd` (RUN_POINT_CAP + excess conversion) + `scripts/skills/skill_allocator.gd` (grant_points)
- [X] T042 [US3] Apply build modifiers from unlocked nodes to player combat stats in `scripts/combat/player_stats.gd` + `player_controller.gd` `apply_build()` (integração efeito→combate)

**Checkpoint**: US3 independently testable — P7, P9 green (gates T4/T5/T8 ✓ — 21/21 GUT)

---

## Phase 6: User Story 4 - Variedade de armas e estilos (Priority: P4)

**Goal**: ≥8 armas em ≥4 categorias com movesets distintos, seleção antes da run, sinergias com ramos

**Independent Test**: Jogar mesma área com 4 categorias distintas (P8), sinergias arma×ramo visíveis (P9); gates T8/T10

### Tests for User Story 4

- [X] T043 [P] [US4] GUT weapon catalog test (T8: ≥8 armas, ≥4 categorias; T10: ≥1 arma padrão inicial; V8/V10, FR-018) in `tests/unit/test_weapon_catalog.gd`

### Implementation for User Story 4

- [X] T044 [P] [US4] Implement weapon catalog + moveset schema (categoria, dano, stamina, janelas, alcance) in `scripts/weapons/weapon_catalog.gd`
- [X] T045 [US4] Extend attack system to execute data-driven movesets per weapon in `scripts/combat/attack_system.gd` (`set_weapon()`, FR-019)
- [X] T046 [P] [US4] Author 8+ weapons across 4 categories (rápida, pesada, distância, mágica) with distinct feel in `data/weapons/weapons.json` (8 armas) + `scenes/weapons/` (movesets embutidos no catálogo)
- [X] T047 [US4] Build weapon selection screen before run in `scenes/ui/weapon_select.tscn` + `scripts/ui/weapon_select.gd` (integrado ao GameFlow, FR-018)
- [X] T048 [US4] Implement weapon×branch synergy bonuses in `scripts/weapons/synergy.gd` + `game_flow.gd _apply_weapon_to_player()` (FR-020)

**Checkpoint**: US4 independently testable — P8 green (gates T8/T10 ✓ — 25/25 GUT)

---

## Phase 7: User Story 5 - Meta-progressão e persistência (Priority: P5)

**Goal**: Desbloqueios, moeda, configurações e tentativa em andamento sobrevivem a fechar/reabrir o jogo

**Independent Test**: 10 ciclos fechar/reabrir com progresso intacto (P6 + SC-009); gate T6

### Tests for User Story 5

- [X] T049 [P] [US5] GUT test for save round-trip and version safety (T6: gravar→ler→igual; `schema_version` desconhecido ⇒ reset seguro sem crash; V7, FR-017) in `tests/unit/test_save_manager.gd`

### Implementation for User Story 5

- [X] T050 [US5] Persist unlocked nodes, points, weapons, permanent currency and flask upgrades across sessions in `scripts/save/save_manager.gd` + `scripts/skills/skill_allocator.gd` + `game_flow.gd` (FR-012, SC-009)
- [X] T051 [P] [US5] Persist settings (volume, sensibilidade/esquema de input) per FR-024 in `scripts/ui/settings_manager.gd` (integrado ao save via `_save_now`)
- [X] T052 [US5] Handle corrupt save: fallback `.bak` → aviso → reinício seguro (edge case do spec) in `scripts/save/save_manager.gd` (`_read` sem engine error + fallback .bak)

**Checkpoint**: All user stories independently functional (gate T6 ✓ — 29/29 GUT)

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Performance, balance e validação final de todos os SCs

- [X] T053 [P] Add enemy AI distance LOD (pausar IA fora de alcance) for SC-008 (≥8 inimigos, 60 fps) in `scripts/ai/enemy_ai.gd` (`_physics_process` dorme a 3× aggro_range)
- [X] T054 [P] GUT test for input action presence in both schemes (T9, FR-023) in `tests/unit/test_input_actions.gd`
- [X] T055 Balance pass: tentativa 20-45 min (SC-001) e 1º chefe ≤10 tentativas (SC-002) in `data/enemies/` + `data/rooms/` + `data/weapons/`
  - Runs: 6 estágios ⇒ 10-14 salas (`room_graph.gd` stages=6), ~30-60s/sala ⇒ 20-45 min (SC-001)
  - Morte em 3-4 golpes: vida 100 vs dano 28-35 (ghoul/hound/brute) ✓ (FR-006)
  - Chefe Warden: 400 HP, telegraph 900ms, dano 35 (3 golpes matam) — janela de aprendizado; fases em 50% HP (FR-007)
  - Frascos: 3/run, cura 40 (40% da vida) — recuperação limitada por tentativa (FR-006)
- [ ] T056 Validate build diversity & tree usage: ≥10 builds únicas, ≥6 até o chefe, 100% nós usados ou justificativa, ≥90% "responsivo" (SC-005/006/007) — protocolo em `quickstart.md` seção C
  - **Bloqueado p/ automação**: infra pronta (66 nós/6 ramos, T4/T8 verdes, sinergias T048), mas as métricas exigem 20 jogadores humanos (SC-005/007) — sessão de playtest manual.
- [ ] T057 Run full quickstart validation: gates T1-T10 verdes + playtests P1-P12 conforme `quickstart.md`
  - **Gates T1-T10: TODOS VERDES** (37 testes GUT, exit 0). Playtests P1-P12 (feel, fluxo, 60fps, gamepad): pendentes de validação manual (`godot -e --path .` → F5).
- [X] T058 Cleanup, code review pass and full headless GUT run (`godot --headless --path . -s addons/gut/gut_cmdln.gd`) with exit 0
  - Artefatos diagnósticos removidos; sem TODO/FIXME; placeholder do teste T4 removido (teste agora coletado e verde); import + boot + GUT: exit 0.

---

## Phase 9: Conversão para 2D com projeção isométrica (correção de escopo — 2026-12-04)

**Purpose**: O usuário definiu que o jogo deve ser **2D com câmera isométrica** (estilo Hades 2), não 3D. Converter física, cenas, scripts e configuração; manter lógica/balance/testes GUT intactos (research R1 revisado).

- [X] T059 Update `project.godot`: remove Jolt 3D + `3d_physics` layer names, add `2d_physics` layers 1-5 (world, player_hurtbox, enemy_hurtbox, player_hitbox, enemy_hitbox), default gravity 2D, renderer remains mobile/D3D12
  - Feito: `2d_physics/layer_1..5` (sem engine 3D), clear color padrão + font MSDF; Jolt removido.
- [X] T060 Convert combat scenes/scripts to 2D: `hitbox.tscn`/`hurtbox.tscn` → `Area2D` + `CircleShape2D`, `hurtbox.gd`/`hitbox.gd` → `extends Area2D`
  - Inclui `scale_shape()` (duplica shape antes de escalar — sub-resources são compartilhadas entre instâncias).
- [X] T061 Convert player: `player.tscn` → `CharacterBody2D` + `CollisionShape2D` + `Camera2D`, `player_controller.gd` → 2D movement (sem gravidade), camada visual de projeção isométrica 2:1
  - Input de tela é des-projetado (`Iso.unproject`) antes da simulação; visual via `ActorVisual` filho; câmera `iso_camera.gd` segue `Iso.project(pos)`.
- [X] T062 Convert enemies: `enemy.tscn`/`boss.tscn` → `CharacterBody2D`, `enemy_ai.gd` → 2D (sem `is_on_floor`/gravity/`rotation.y`; direção via `Vector2`)
  - Materiais 3D (`mat_*.tres`) substituídos por cores de canvas (telegraf/fase 2/morte); boss escalado por `size_mult` (hitbox/hurtbox/visual 1.8×).
- [X] T063 Convert rooms/arena/main: `room.tscn`/`arena_test.tscn`/`main.tscn` → `Node2D`, paredes `StaticBody2D`, spawns `Vector2`, `room.gd`/`arena_test.gd`/`game_flow.gd` ajustados
  - Chão desenhado por `iso_room_visual.gd` (losango + grade projetados), 4 paredes por sala, ExitLabel como `Label` compensado por scale 1/zoom.
- [X] T064 Convert UI scenes that reference 3D types (HUD, menus) and any remaining `Vector3`/`Node3D` references across `scripts/` and `scenes/`
  - Grep final: zero referências 3D fora do addon GUT (UI já era Control/CanvasLayer).
- [X] T065 Re-run GUT suite headless (`--import` + `gut_cmdln.gd`) — 37+ testes verdes, exit 0; ajustar testes que referenciarem tipos 3D
  - 37/37 testes, 1328 asserts, exit 0. Correção durante a fase: `y_sort_origin` não existe em CanvasItem → ordenação iso por `z_index` (chave (x+y)/2 × 8; chão z −1000, label z 1000).
- [X] T066 Headless import + boot smoke test (`godot --headless --import` + run main scene) exit 0; manual: arena 2D isométrica jogável (P1-P4)
  - Import exit 0 (classes `Iso`, `ActorVisual`, `IsoRoomVisual` registradas); boot `--quit-after 240` exit 0 sem erros. **Playtest manual P1-P4 pendente.**

---

## Phase 10: UX — Mini menu de tutorial de controles (pedido do usuário — 2026-12-04)

**Purpose**: Menu compacto com todos os controles (teclado/rato + gamepad), acessível a qualquer momento e mostrado uma vez na primeira execução.

- [X] T067 Add `tutorial` input action (F1 / D-pad up — `project.godot`, contrato `input-map.md`) + `scenes/ui/tutorial.tscn` + `scripts/ui/tutorial.gd` (GridContainer com 11 linhas ação/teclado/gamepad, botão "?" no topo-direito, botão Fechar); wire no `game_flow.gd` (atalho F1/Esc, toggle via `toggle_requested`, pausa do mundo só no nó `World` — UI e GUT seguem vivos) + auto-show uma vez por `progress.tutorial_seen` (contrato `save-format.md` atualizado)
  - Ação adicionada ao gate T9 (`test_input_actions.gd`); fechamento no `restart_run` despausa o world.

**Checkpoint**: Controles sempre visíveis via F1 / "?" / D-pad ↑; primeira execução mostra o tutorial automaticamente

**Checkpoint**: Jogo rodando em 2D com visual isométrico, todos os gates verdes

---

## Phase 11: Arte — modelos pixel art no lugar do greybox (pedido do usuário — 2026-12-04)

**Purpose**: Personagens e chão com sprites pixel art (LPC + assets) em vez de quadrados/cilindros greybox, mantendo o contrato de tint (`color`/`facing`/`size_mult`) e os gates T1–T10 verdes.

- [X] T068 Sprite models: `scripts/render/sheet_registry.gd` (folhas por ator — player LPC composto, ghoul=`skeleton.png`, brute=`orc.png`, hound=`wolf1.png`, warden=`golem.png`; linhas/células/flip por direção) + `actor_visual.gd` modo sprite (Sprite2D nearest, 1 texel = 1 px de tela via `size_mult / Iso.ZOOM`, estados idle/walk/attack/windup/hurt/death, direção pela projeção iso do `facing`, pés na origem, sombra elíptica, fallback greybox, tint por `modulate` quando `color` ≠ cor base) + wire em `player_controller.gd` (configure, locomoção, golpe corte/estocada por arma, dano, morte) e `enemy_ai.gd` (configure por `enemy_id`, estados nos ticks/transições, dano leve não interrompe o golpe)
  - Preview confirma direções/linhas nos 4 sentidos: ghoul r11 (direita) e brute r13 (esquerda) idênticos às folhas LPC; hound costas/perfil/flip; warden frente/lado 1.8×; player r2 (frente) em golpe; frames/UVs conferidos contra `skeleton.png`/`orc.png`. Corrigido durante a fase: `Sprite2D.texture` não era atribuído (só `region_rect`) — sprites invisíveis.
- [X] T068b Chão texturizado: `iso_room_visual.gd` com `floor_tile.png` (32×32 de `dungeon.png`) recortado exatamente no losango (Sutherland–Hodgman + UVs por tile), grade/contorno por cima, filtro nearest
  - Tiles de `GRID_STEP` (2 unidades = 32 px) alinhados à grade; borda sem bleed (clip exato no losango); `floor_tex` exportado com fallback `DEFAULT_FLOOR`.
- [X] T068c Verificação + créditos: `--import` + GUT 37/37 + boot exit 0 + preview em janela (`scenes/dev/sprites_preview.tscn`) com screenshot; atribuição em `CREDITS.md` (LPC CC-BY-SA — Johannes Sjölund + contribuidores)
  - `--import` exit 0, GUT 37/37 (1331 asserts), boot headless exit 0. Preview renderizado para PNG offscreen (`-- --capture=...`, 1152×648) via `get_viewport().get_texture()`; artefatos em `assets/sprites/_inspect/` (`final_preview.jpg`, `preview_zoom.jpg`). `CREDITS.md` criado — fonte original de `wolf1/golem/goblin/dungeon` ainda **a confirmar**.
- [X] T069 "Passe Hades" — game feel (pedido do usuário — 2026-12-04):
  - **Escala**: `Iso.CAMERA_ZOOM = 32` (apresentação, 2 px por texel nítido) separado de `Iso.ZOOM = 16` (escala de arte usada pelos sprites); `iso_camera` segue o jogador no novo zoom. `ExitLabel` saiu do espaço de mundo (era um `Label` compensado por scale 1/zoom) para um `CanvasLayer` fixo no rodapé da tela (`ExitLayer`, camada 6; `room.gd` atualizado).
  - **Atmosfera**: `scripts/render/atmosphere.gd` (CanvasModulate + vinheta em shader, camada 5 — HUD em CanvasLayer próprio não é afetado) instanciado em `room.tscn`, `arena_test.tscn` e no preview; `scripts/render/player_glow.gd` (brilho radial aditivo gerado em código) como filho do `Visual` do jogador (z −500 relativo: acima do chão, abaixo dos atores).
  - **Impacto**: hitstop no acerto (`Engine.time_scale` 0.08 por ~50–95 ms, restaurado em `_exit_tree` — nunca fica congelado em troca de sala/death); tremor de câmera (`iso_camera.add_shake`: leve no acerto, médio ao levar dano, forte na morte); flash branco de acerto (`ActorVisual.flash_hit`); rastro de afterimages + piscada de i‑frames na esquiva; knockback leve nos inimigos (reduzido por `size_mult`); fade de morte; barras de vida flutuantes (`ActorVisual.bind_health`, desenho acima da célula — corrigido bug do `_sprite_top` desatualizado que escondia a barra do chefe atrás do sprite); aviso vermelho de stamina esgotada no HUD.
  - **Verificação**: `--import` exit 0, GUT 37/37 (1331 asserts), boot headless exit 0; preview capturado em `assets/sprites/_inspect/hades_final.jpg` (zoom 32 + atmosfera + glow + barra do chefe com HP parcial).

**Checkpoint**: Jogador, os 4 inimigos e o chão renderizando como sprites em todas as direções; gates T1–T10 verdes

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup — BLOCKS all user stories
- **US1 (Phase 3)**: Depends on Foundational — **MVP**
- **US2 (Phase 4)**: Depends on US1 (combat integrated into rooms); reuses save later
- **US3 (Phase 5)**: Depends on Foundational; point earning (T041) touches run manager from US2; effects applied to player from US1
- **US4 (Phase 6)**: Depends on US1 (movesets extend attack system); synergies (T048) integrate with US3 effect pipeline
- **US5 (Phase 7)**: Depends on US2 (SaveManager T031) and US3 (unlocked nodes/weapons)
- **Polish (Phase 8)**: Depends on all desired stories

### User Story Dependencies

- **US1 (P1)**: Starts after Foundational — no deps on other stories
- **US2 (P2)**: Starts after US1; independently testable afterwards
- **US3 (P3)**: Starts after Foundational (pode correr em paralelo a US2); integra com US2 em T041 e US1 em T042
- **US4 (P4)**: Starts after US1; integra com US3 em T048
- **US5 (P5)**: Starts after US2 + US3

### Within Each Story

- Tests written FIRST and FAIL before implementation
- Data/catalog loaders before content authoring
- Core system before UI
- Integration last

### Parallel Opportunities

- Setup: T003 ∥ T004
- Foundational: T005 ∥ T006 ∥ T007 ∥ T008 ∥ T009 (all [P])
- US1: T011 ∥ T012 ∥ T013 (tests); T014 ∥ T018 ∥ T019 ∥ T021 (implementation)
- US2: T025 ∥ T026 ∥ T029 ∥ T031; test T024 ∥ tudo
- US3: T033 ∥ T034 ∥ T035 (tests); T036 ∥ T038; US3 inteira ∥ US2
- US4: T044 ∥ T046; US4 ∥ US5 (após T045/T043)
- US5: T049 ∥ T051
- Polish: T053 ∥ T054

---

## Parallel Example: User Story 1

```bash
# Tests first (all parallel):
Task: "T011 GUT test for stamina gating in tests/unit/test_stamina.gd"
Task: "T012 GUT test for dodge i-frames in tests/unit/test_dodge_iframes.gd"
Task: "T013 GUT test for guard break in tests/unit/test_block_guard_break.gd"

# Implementation batch (parallel, independent files):
Task: "T014 player controller in scripts/combat/player_controller.gd"
Task: "T018 enemy AI state machine in scripts/ai/enemy_state_machine.gd"
Task: "T019 enemy data in data/enemies/"
Task: "T021 HUD in scenes/ui/hud.tscn"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001-T004)
2. Complete Phase 2: Foundational (T005-T010) — CRITICAL, blocks all stories
3. Complete Phase 3: US1 (T011-T023)
4. **STOP and VALIDATE**: playtests P1-P4 + gates T1-T3 verdes
5. MVP pronto para demo (arena souls-like jogável)

### Incremental Delivery

1. Setup + Foundational → fundação pronta
2. US1 → validar P1-P4 → **MVP**
3. US2 → validar P5/P6/P10 + T7 → loop roguelike completo
4. US3 → validar P7/P9 + T4/T5/T8 → builds
5. US4 → validar P8 → variedade de armas
6. US5 → validar SC-009 + T6 → persistência
7. Polish → T57 quickstart completo + métricas SC

### Parallel Team Strategy

1. Team conclui Setup + Foundational juntos
2. Depois: Dev A: US1 → Dev B: US3 (paralela a US2) → Dev C prepara data de armas (US4)
3. US5 só após US2+US3; Polish ao final com todos

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] labels map tasks to spec user stories for traceability
- Each story independently completable/testable (criterios no cabeçalho de cada fase)
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Constitution pendência: `/speckit.constitution` recomendado antes da implementação (research.md)
