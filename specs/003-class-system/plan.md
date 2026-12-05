# Implementation Plan: Sistema de Classes e Atributos (v2)

**Branch**: `003-class-system` | **Date**: 2026-12-05 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/003-class-system/spec.md` (+ `character_skills.json` na raiz)

## Summary

Reestruturar a progressão de personagem para o design do usuário: **7 atributos** com efeitos diretos por ponto (Vigor→Vida+Mana, Força→Dano Físico, Resistência→Stamina+Esquiva, Fé→Dano Sagrado, Inteligência→Dano Mágico, Destreza→Vel. Ataque, Sorte→Crítico) e **8 classes especializadas + Andarilho (fallback)** com requisitos exatos de 10 pontos, cada uma com **passiva + 3 habilidades ativas + ultimate** (custos/recargas de `character_skills.json`). Inclui **Mana** como recurso novo e a camada de combate que os kits exigem: primitivas de habilidade (dano em área/cone/linha, projéteis, status, dash/teleporte, escudos, buffs, provocar, invocações, zonas, marcas, invisibilidade), HUD de habilidades e barra de mana.

A simulação continua 2D lógica com apresentação isométrica; a camada visual usa placeholders neutros (não pixel-art) até a mudança de arte (feature futura 004 — ver seção "Nota de arte").

## Technical Context

**Language/Version**: GDScript / Godot 4.7.2

**Primary Dependencies**: Godot 4.7.2 (física 2D), GUT 9.7.1 — sem dependências novas de runtime

**Storage**: Conteúdo declarativo em `data/character/` (`attributes.json` + `classes.json` adaptados de `character_skills.json`); save JSON **schema v2 mantido** (dados derivados; planos antigos carregam com atributos novos em zero)

**Testing**: GUT 9.7.1 — gates **T18–T26** (atributos, tabela de classes, mana, habilidades/cooldowns, status, projéteis/áreas, invocações, escudo/taunt/invisibilidade, HUD/compatibilidade) + playtests **P17–P22**

**Target Platform**: PC Windows (desktop); teclado/mouse + gamepad

**Project Type**: Game (desktop-app), single-player roguelike souls-like

**Performance Goals**: 60 fps com ≥8 inimigos + invocações/projéteis ativos; custo de execução de habilidade < 1 ms; HUD atualizando sem alocação por frame

**Constraints**: pool **fixo em 10** nesta fase; multi-classe (pool > 10) fora de escopo (resolução determinística como salvaguarda); kits fiéis a `character_skills.json`; sem arte nova nesta feature (VFX placeholder); simulação 2D e hitboxes existentes preservadas

**Scale/Scope**: 7 atributos; 8 classes especializadas + Andarilho fallback; 32 habilidades de classe (8×4) + 8 passivas + kit do Andarilho; ~14 primitivas de efeito; 1 recurso novo (Mana); 1 sistema de status; HUD de habilidades; ~20 arquivos novos/alterados

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

`.specify/memory/constitution.md` continua sendo template sem princípios ratificados — **nenhum gate constitucional executável** (mesma pendência das features 001/002). Avaliação por padrões default:

| Gate | Status | Notas |
|------|--------|-------|
| Princípios ratificados | ⚠️ N/A | Recomenda-se `/speckit.constitution` (não bloqueante) |
| Escopo rastreável ao spec | ✅ | Cada decisão mapeada a FR/SC (ex.: Mana → FR-013; primitivas → FR-014/015) |
| Requisitos testáveis | ✅ | Gates T18–T26 + P17–P22 cobrem FRs/SCs; V18–V24 no data-model |
| Simplicidade/YAGNI | ✅ | Primitivas reutilizáveis (não 32 scripts ad-hoc); dados declarativos; sem engine nova |
| Compatibilidade | ✅ | Save v2 mantido; planos antigos seguros (atributos novos = 0) |
| Gate pós-design | ✅ | data-model/contracts/quickstart mantêm rastreabilidade; nenhum requisito novo |

**Resultado**: PASS (pendência de governança registrada).

## Project Structure

### Documentation (this feature)

```text
specs/003-class-system/
├── plan.md                  # este arquivo
├── research.md              # decisões R1-R10
├── data-model.md            # entidades, regras V18-V24
├── quickstart.md            # gates T18-T26, playtests P17-P22
├── contracts/
│   ├── attributes-schema.md # 7 atributos + efeitos por ponto + stats
│   └── class-abilities-schema.md # classes, passivas, habilidades e primitivas
├── checklists/requirements.md
└── tasks.md                 # gerado por /speckit.tasks
```

### Source Code (repository root)

```text
data/character/
├── attributes.json          # NOVO: 7 atributos + efeitos por ponto + limiares (remapeados)
├── classes.json             # NOVO: 8 classes (requires, passive, skills[3], ultimate) de character_skills.json
└── character_plan.json      # ALTERADO: passa a referenciar attributes.json/classes.json (ou é absorvido)

scripts/character/
├── character_plan.gd        # ALTERADO: 7 atributos, requisitos exatos, pool fixo 10
├── character_plan_catalog.gd # ALTERADO: carrega attributes/classes dos novos arquivos
└── class_kit.gd             # NOVO: kit resolvido da classe (passiva + habilidades + custos)

scripts/combat/
├── mana_component.gd        # NOVO: mana máxima/regen/gasto
├── ability_system.gd        # NOVO: slots 1-3 + ultimate, cooldowns, custos, inputs
├── ability_executor.gd      # NOVO: executa primitivas declarativas
├── status_effects.gd        # NOVO: stun/freeze/slow/fear/poison/mark/taunt
├── shield_component.gd      # NOVO: escudo absorvível
├── projectile.gd            # NOVO: projétil (pierce/homing/count)
├── summon.gd                # NOVO: aliado temporário com IA simples
├── zone.gd                  # NOVO: área de dano contínuo
├── player_controller.gd     # ALTERADO: stats do plano, esquiva, crítico, mana, kit
├── attack_system.gd         # ALTERADO: velocidade de ataque, crítico, tipos de dano
└── hitbox.gd                # ALTERADO: crítico por alvo, elemento/tipo

scripts/ai/
└── enemy_ai.gd              # ALTERADO: respeita status (stun/freeze/fear/slow/taunt/mark)

scripts/ui/
├── hud.gd                   # ALTERADO: barra de mana + classe
├── ability_bar.gd           # NOVO: 4 slots com cooldown/custo
└── character_plan_screen.gd # ALTERADO: prévia de stats + kit da classe

scenes/combat/
├── projectile.tscn          # NOVO
├── summon.tscn              # NOVO
└── zone.tscn                # NOVO

scenes/ui/
├── hud.tscn                 # ALTERADO: ManaBar + AbilityBar
└── character_plan.tscn      # ALTERADO: preview de stats/kit

project.godot                # ALTERADO: ações class_skill_1..3, class_ultimate

tests/unit/
├── test_attributes.gd       # T18
├── test_class_table.gd      # T19
├── test_mana.gd             # T20
├── test_ability_system.gd   # T21
├── test_status_effects.gd   # T22
├── test_projectiles_zones.gd# T23
├── test_summons.gd          # T24
├── test_shields_taunt.gd    # T25
└── test_hud_compat.gd       # T26
```

**Structure Decision**: Mantém o padrão do projeto (lógica pura testável em `scripts/`, cenas em `scenes/`, dados em `data/`). Habilidades são **dados declarativos + primitivas reutilizáveis** (um executor), não 32 scripts; status/projéteis/invocações são componentes pequenos e testáveis em isolamento.

## Complexity Tracking

| Adição | Por que é necessária | Alternativa simples rejeitada |
|--------|----------------------|-------------------------------|
| Sistema de primitivas de habilidade | 32 habilidades com comportamentos distintos | 32 scripts ad-hoc (duplicação, balanceamento difícil) |
| Status effects em inimigos | Stun/congelar/medo/lentidão/veneno/marca/provocar fazem parte dos kits | Simular com dano apenas (perde identidade das classes) |
| Projéteis/zonas/invocações | Caçador/Mago/Bardo/Bruxo/Necromante dependem disso | Habilidades só corpo-a-corpo (não atende o design) |
| Mana | Exigido por Vigor e pelos custos do arquivo | Usar só stamina (contradiz o design aprovado) |

Sem violações constitucionais executáveis.

## Post-Design Re-Evaluation (Phase 1)

- Cobertura: `data-model.md` (V18–V24) + `contracts/attributes-schema.md` + `contracts/class-abilities-schema.md` cobrem FR-001..016; `quickstart.md` mapeia SC-001..008 para T18–T26/P17–P22.
- Nenhum requisito novo introduzido; números por ponto definidos como tabela inicial ajustável (research R1).
- Riscos residuais: (a) volume de primitivas — mitigado por catálogo fechado e testes por primitiva; (b) legibilidade/balanceamento das 32 habilidades — mitigado por playtest e dados; (c) arte pixel transitória — placeholders neutros até a feature 004.
- **Resultado**: PASS mantido.

---

## Nota de arte (mudança de direção: sair do pixel art)

Fora do escopo desta feature, mas registrada aqui porque afeta como as habilidades serão apresentadas: o usuário pediu **estilo desenhado tipo Hades** (pintado, com luz/rim light e VFX expressivos). Direção recomendada e por quê:

1. **Paper-doll + animação esquelética com arte pintada** (recomendado para o nosso caso 2D): partes do corpo (tronco, cabeça, braços, pernas, arma) pintadas em alta resolução, montadas e animadas com `Skeleton2D`/bones; visual "desenhado" real com liberdade de animação. As partes podem ser geradas por IA (consistência controlada por style guide) ou desenhadas.
2. **3D + shader toon/pintado** (mais próximo de Hades, que é 3D): modelos low-poly com texturas pintadas, câmera isométrica ortográfica, outline e rim light. Maior fidelidade, porém exige pipeline 3D (modelagem/rig) — reverter a decisão 2D do projeto.
3. **Folhas de sprite pintadas geradas por IA**: mais rápido para um "look" pintado, mas consistência entre quadros é o gargalo (animação limitada).
4. **Híbrido pragmático**: paper-doll esquelético (1) + fundos pintados + VFX por partículas/shader + pós-processamento (bloom/vinheta). Entrega ~80% da sensação de Hades mantendo a arquitetura 2D atual.

Plano de transição sugerido: criar a feature **004-art-style** com style guide (paleta, traço, iluminação), 1 classe piloto em paper-doll, pipeline de assets (IA/desenho), shaders (rim light/outline), e só então substituir `ActorVisual`/sprites. Até lá, esta feature usa VFX neutros (formas/partículas), evitando novos assets em pixel art.

### Piloto executado (2026-12-05) — Bárbaro

O usuário forneceu folhas pintadas por IA em `characters_animations_raw/` (8 classes + tileset). Piloto validado:

- **Pipeline**: `tools/extract_sheet.ps1` + `tools/pipelines/barbaro.json` — recorta caixas por frame, remove o fundo (alfa suave), normaliza em canvas com âncora nos pés e gera `data/characters/barbaro.json` (fps/loop/frames/escala).
- **Assets**: `assets/characters/barbaro/` (idle 3f, run 3f, attack 2f, skill_slam 2f, skill_roar 1f, skill_charge 2f, ultimate 3f).
- **Motor**: `ActorVisual.configure_painted(spec)` — modo pintado com filtro linear, escala por `units_per_px`, flip por facing, estados mapeados (idle/run/attack) e `play_painted()` para skills; mantém tint/flash/i-frames/barra de vida/afterimage. `PaintedSpecs` carrega os manifests.
- **Fluxo**: `player_controller.apply_class_kit(class_id)` — quando a classe derivada tem folha pintada (Bárbaro), o jogador usa o novo visual; caso contrário mantém o sprite atual.
- **Preview**: `scenes/dev/painted_preview.tscn` cicla as 7 animações extraídas.
- **Validação**: 63/63 testes GUT (1473 asserts); capturas em `assets/characters/_extract/` (ignoradas no git).

Próximo passo natural: repetir a extração para as outras 7 classes (configs em `tools/pipelines/`), integrar o tileset (`terreno.jpeg`) ao `IsoRoomVisual` e, quando o sistema de habilidades (T18–T26) estiver pronto, disparar `play_painted()` por skill.

### Extração das 8 classes (2026-12-05)

Todas as classes foram extraídas com o pipeline evoluído (`rows` + detecção de centroides por segmento + `frame_w`):

| Classe | Animações extraídas |
|--------|---------------------|
| Bárbaro | idle, run, attack, skill_slam, skill_roar, skill_charge, ultimate |
| Assassino | idle, run, attack, skill_teleport, skill_blades, skill_smoke, ultimate |
| Bardo | idle, run, attack, skill_song, skill_dance, ultimate |
| Bruxo | idle, run, attack, skill_curse, skill_chains, ultimate |
| Caçador | idle, run, attack, skill_trap, skill_dodge, ultimate |
| Mago | idle, run, attack, skill_nova, skill_teleport, ultimate |
| Necromante | idle, run, attack, skill_summon, skill_sweep, skill_explode, ultimate |
| Paladino | idle, run, attack, skill_consecrate, skill_shield, ultimate |

- Manifests em `data/characters/*.json`; frames em `assets/characters/<classe>/`; configs em `tools/pipelines/*.json`.
- `PaintedSpecs` registra as 8 classes; `player_controller.apply_class_kit(class_id)` ativa o visual pintado quando houver manifest (as classes novas passam a valer quando a feature 003 for implementada; hoje bruxo/necromante/paladino do plano antigo já usam a arte nova).
- Testes: 63/63 (1506 asserts), incluindo carregamento dos 8 manifests.
- **Limitações conhecidas**: alguns frames de efeito (ultimate/run) podem conter partes cortadas ou vizinhos; folhas com grade fina (bardo/paladino/necromante) deixam linhas residuais em alguns frames. Refinamento manual por frame (ou regeração em grade limpa) fica como próximo passo de arte.

### Polimento de frames + piso do terreno (2026-12-05)

- Pipeline: suporte a `step` (espaçamento fixo) além de centroides; `frame_w` por animação; remoção de linhas de grade (linhas/colunas com muitos pixels cinza) e inset vertical. Corridas do Bardo/Mago e várias skills ficaram com frame único (sem vizinhos); resquícios em alguns frames de efeito permanecem.
- **Piso**: `assets/sprites/floor_tile.png` substituído por um recorte 64×64 do `terreno.jpeg` (pedra roxa), integrado ao `IsoRoomVisual` existente — piso do jogo agora usa a arte do tileset (ver `assets/characters/_extract/floor_ingame.jpg`).
- **Props do tileset**: integrados via `tools/extract_props.ps1` + `room_props.gd` (ver seção abaixo).
- Testes: 63/63 (1506 asserts).

### Props do tileset + ultimates refinados (2026-12-05)

- `tools/extract_props.ps1` + `tools/pipelines/props.json` extraem 8 props do `terreno.jpeg` com alfa para `assets/props/` (coluna alta/baixa, braseiro, braseiro pequeno, entulho de parede, ossos, planta, coluna quebrada).
- `scripts/render/room_props.gd` posiciona os props no espaço lógico com projeção iso, âncora nos pés e `z_index = (x+y)*4` (mesma chave dos atores); instanciado em `room.tscn`, `arena_test.tscn` e `sprites_preview.tscn`.
- Ultimates do **Mago** e **Paladino** re-extraídos com caixas manuais (sem frames vizinhos; meteor do Mago mantém o frame largo).
- Captura: `assets/characters/_extract/room_props.jpg` (piso + props).
- Testes: 63/63 (1506 asserts).

### Props por tipo de sala + brilho + frames finais (2026-12-05)

- `room_props.gd` agora tem **conjuntos por tipo de sala** (`entrada`, `combate`, `elite`, `chefe`, `recompensa`, `_default`) com jitter determinístico por variante; `room.gd` chama `Props.setup(room_type, room_variant)`.
- **Braseiros com brilho**: glow aditivo radial (gerado em código) tremulando, abaixo do sprite do braseiro e acima do piso.
- Frames finais: ultimates do **Assassino** (4 frames limpos), **Bruxo** (5) e **Necromante** (2) com caixas manuais; idle/run do Bruxo e run do Assassino estreitados para eliminar vizinhos.
- Captura: `assets/characters/_extract/room_props2.jpg` (braseiros acesos + props). Testes: 63/63 (1506 asserts).

### Ajuste das pendências (2026-12-05)

- Pipeline: **remoção de lascas de borda** (`RemoveEdgeSlivers`) — componentes pequenos encostados nas bordas esquerda/direita (restos de frames vizinhos) são zerados após o keying; o bbox é recalculado antes do trim.
- Resultado: idle do **Bruxo** com uma figura por frame; ultimates do **Assassino** (4 frames) e **Bruxo** (5) limpos; corridas sem duplicatas completas (restam poeira/arcos próprios).
- Limitação remanescente (inerente à folha): arcos/explosões que cruzam a divisa entre frames ficam truncados na borda do recorte — resolver exige redesenho/regeneração pontual, não é artefato do pipeline.
- Testes: 63/63 (1506 asserts).

### Inimigo da primeira fase: Cavaleiro Vazio + arena sombria (2026-12-05)

- `tools/pipelines/cavaleiro_vazio.json` extrai o kit do `enemies_raw/cavaleiro_vazio.jpeg`: **idle, run (2 poses), attack (windup/slash/overhead), skill_slam, hurt, death (joelhado → caído)**; manifesto em `data/characters/cavaleiro_vazio.json` (`units_per_px 0.014` para funcionar como chefe com `size_mult 1.8`).
- **Motor**: `EnemyAI` usa `PaintedSpecs` quando o `enemy_id` tem manifesto (visual pintado); `ActorVisual` mapeia `hurt`/`death` para animações dedicadas, toca one-shots de frame único por tempo e congela a morte no último frame.
- **Dados**: `data/enemies/enemies.json` adiciona `cavaleiro_vazio` (380 PV, 2 fases em 50%: telegraph ×0,75, velocidade ×1,35, dano ×1,15, recompensa 50); `data/rooms/rooms.json` aponta a sala de chefe para ele (`boss: cavaleiro_vazio`), lido por `room.gd`.
- **Arena sombria**: `atmosphere.gd.set_darkness()`; salas de chefe ficam mais escuras (0,42/0,40/0,52) que as demais (0,62/0,60/0,72).
- **Altura**: o manifesto do Cavaleiro declara `height_units: 8.3` + `source_height_px: 325`; `ActorVisual` usa a altura declarada (independente do `size_mult` de hitbox) → **3 m** contra ~1,7 m do protagonista (≈1,8×). Preview com `--compare` mostra os dois lado a lado (`assets/characters/_extract/compare_idle.jpg`).
- Testes: 64/64 (1520 asserts).

### Andarilho (classe fallback) + ícones de classe/skill (2026-12-05)

- **Andarilho** adicionado ao `character_skills.json` (`is_default_fallback: true`, `requirements: {}`) com passiva/3 ativas/ultimate do design; passa a ser a classe padrão quando nenhuma das 8 especializadas é satisfeita (substitui o rótulo "Aventureiro" na spec/contratos).
- **Ícones**: `tools/extract_icons.ps1` + `tools/pipelines/icons.json` fatiaram as folhas `icon_skill_classe_pt1/2.jpg` em **48 ícones** (8 classes × crest + passiva + 3 skills + ultimate) com alfa, em `assets/icons/{classes,skills}/`, com manifesto `data/characters/icons.json`.
- **UI**: `IconCatalog` (crest/skill_icon); o construtor exibe o brasão + kit da classe derivada; o HUD mostra o brasão da classe (via `player.class_id` + sinal `class_changed`).
- **Correção**: na retomada de tentativa, a build/classe agora é reaplicada ao jogador depois de restaurar o plano (antes o jogador ficava sem classe visual/stats).
- Andarilho ainda não possui ícones próprios (catálogo retorna `null` e a UI esconde) — arte pendente.
- Testes: 66/66 (1570 asserts).

### Andarilho completo: ícones + animações + fallback real (2026-12-05)

- **Ícones**: `tools/pipelines/andarilho_icons_*.json` extraem crest + passiva/s1/s2/s3/ultimate de `andarilho_icons.jpg` para `assets/icons/` (caixas obtidas por detecção de componentes); `data/characters/icons.json` inclui a classe.
- **Animações**: `tools/pipelines/andarilho.json` extrai idle (3), run (3), attack (3), skill_cast, skill_fire, skill_dash, skill_ward, skill_aura e ultimate de `andarilho.jpg` (caixas por componentes) para `assets/characters/andarilho/` + manifesto; `PaintedSpecs` registra a classe (visual pintado no jogo).
- **Fallback real**: `data/character/character_plan.json` ganha a classe `andarilho` (`is_default_fallback`, `requires {}`, `grants {}`); `CharacterPlan.derived_class()` passa a devolver `andarilho` quando nenhuma especializada é satisfeita (antes `aventureiro`); validação do catálogo permite `requires` vazio só no fallback.
- Capturas: `assets/characters/_extract/plan_andarilho.jpg` (construtor com Andarilho + ícones) e `andarilho_attack.jpg` (visual pintado).
- Testes: 66/66 (1586 asserts).

### Morte em alma + X de dano universais (2026-12-05)

- **Morte**: `ActorVisual.set_state("death")` dispara `_start_death_fx()` em qualquer ator (jogador, inimigos, chefe): o corpo desvanece (`_body_fade` no sprite, sombra some junto) e uma **chama branca** procedural (textura gerada em código, 64×160) sobe do centro do corpo com halo aditivo, tremulação lateral e clarão inicial; a chama cresce, sobe e dissipa em ~1,2 s. Vale para classes sem frames de morte (a pose congela) e para o chefe (que toca `death` por baixo).
- **Dano**: `flash_hit()` marca um **X** branco-quente com contorno escuro no ponto de impacto (deslocado na direção do atacante), com pop de escala, leve subida e fade (~0,5 s); independe dos frames de dano das folhas.
- **Game over**: a tela de morte entra com fade (overlay escurece após 0,85 s) e ignora input por 0,9 s para a alma subir antes do "Você Morreu".
- **Pipeline**: `extract_sheet.ps1` aceita `erase` por animação (retângulos em coordenadas da folha) para apagar restos de poses vizinhas dentro da caixa — usado para remover a ponta de espada que aparecia aos pés do Andarilho no idle.
- **Testes**: 69/69 (1600 asserts) — o novo `test_actor_visual_fx.gd` cobre geração das texturas e os nós de FX.
- Capturas: `assets/characters/_extract/death26.jpg` (chama da alma) e `hit9.jpg` (X de dano).

### Menu inicial + fonte medieval (2026-12-05)

- **Cena**: `scenes/ui/main_menu.tscn` passa a ser a cena principal (`project.godot`); fundo `menus_assets/background_menu.jpg` + logo/botões extraídos de `menus_assets/estilo_botoes.jpg`.
- **Pipeline de UI**: `tools/extract_menu.ps1` + `tools/pipelines/menu.json` — remove o fundo por **flood fill a partir das bordas** (preserva o interior escuro dos botões) e mantém a caixa sem trim (frames inteiros para escalar); gera `assets/ui/menu/{logo,btn_default,btn_hover,btn_pressed,btn_disabled}.png` (disabled = default dessaturado/escurecido).
- **Tema**: `resources/ui/menu_theme.tres` com os três frames + foco dourado, texto claro com contorno e painel escuro para os modais.
- **Fontes**: `assets/fonts/PirataOne-Regular.ttf` (blackletter/OFL) para botões e títulos; `assets/fonts/CrimsonText-Regular.ttf` (serifa de livro/OFL) para textos corridos. Títulos de plano, game over, tutorial, rota, arma e árvore também usam Pirata One.
- **Fluxo**: **Novo Jogo** limpa só `active_run` (progressão permanente fica) e carrega `main.tscn`; **Continuar** só habilita com tentativa em andamento e retoma; **Como Jogar** abre painel de controles; **Sair** encerra; confirmação antes de descartar tentativa ativa; foco inicial e navegação por teclado/gamepad; fade de entrada.
- **Validação**: fluxo Novo Jogo → construtor capturado em `assets/characters/_extract/menu_flow_plan.jpg`; capturas do menu/ajuda/confirmação em `menu.jpg`, `menu_help.jpg`, `menu_confirm.jpg`.
- **Testes**: `test_main_menu.gd` (continuar habilitado/desabilitado, limpeza de `active_run` preservando progresso, modais); 73/73 (1609 asserts).

### HUD + distribuição de pontos com as folhas de UI (2026-12-05)

- **Extração**: `tools/extract_menu.ps1` + `tools/pipelines/ui_hud.json` geram `assets/ui/hud/` (retrato com furo transparente, barras de vida/mana/stamina + versões "vazias" escurecidas, barra de habilidades, barra do chefe) e `tools/pipelines/ui_plan.json` gera `assets/ui/plan/` (7 ícones de atributo, +/−, barra de 10 slots, **painel completo**, **placa de pedra completa** e banner). O script ganhou `hole_from` (furo interno por flood fill) e as variantes dessaturadas.
- **HUD**: `scenes/ui/hud.tscn` + `hud.gd` usam o retrato (crest da classe), 3 `TextureProgressBar` (vida/mana/stamina), a barra de habilidades com os ícones do kit, frasco e a **barra do chefe** (nó no grupo `boss`, some na morte). Fluxo real validado com `--play` no `capture_main`.
- **Mana**: novo `ManaComponent` (base 50, regen 4/s, `spend/depleted/refill`) no jogador + barra no HUD; as habilidades da feature 003 passam a consumir quando T20 for implementado.
- **Distribuição de pontos**: `character_plan.tscn` agora usa o **painel de atributos** (filete/ornamentos da folha; interior escurecido para receber as linhas dinâmicas) e a **placa de pedra** com o retrato da classe, requisitos, descrição e kit; banner da folha virou o botão "Confirmar". 7 atributos (Vigor, Força, Resistência, Fé, Inteligência, Destreza, Sorte) com barra de 10 pips e +/−. **Corrigido o +/−**: a folha traz o `+` à esquerda e o `−` à direita; os recortes estavam invertidos (agora `+` soma e `−` subtrai, com teste de comportamento). Também corrigido o fluxo de confirmação com sobra de pontos.
- **Arte de classe**: `IconCatalog` mapeia os IDs do protótipo (`guerreiro/arqueiro/elemental`) para a arte equivalente (`barbaro/cacador/mago`) enquanto os IDs do design não migram; o retrato/kit do HUD e do construtor funcionam para todas as classes atuais.
- **Dados**: o `character_plan.json` tem os **7 atributos**; as classes-protótipo foram **migradas para as 8 do design + Andarilho** (ver seção “Classes do design com 10 pontos exatos”).
- **Testes**: 78/78 (1639 asserts) — barra do chefe, alias de arte, sobra de pontos e comportamento +/−; capturas em `assets/characters/_extract/hud.jpg` e `plan_panel.jpg`.

### Seleção de arma desativada (2026-12-05)

- A escolha de arma antes da run foi **cancelada por enquanto**: `main.tscn` não instancia mais `WeaponSelect` e o `GameFlow` não abre a tela. Ao confirmar o plano (ou retomar), `_apply_weapon_to_player()` aplica a **arma padrão** (`WeaponCatalog.DEFAULT_WEAPON`, Espada Longa).
- `scenes/ui/weapon_select.tscn` + script + `WeaponCatalog` continuam no repositório para uma reativação futura; o construtor segue mostrando as armas liberadas como informação.
- Teste atualizado: nova tentativa abre o construtor, confirma e o jogador entra com a arma padrão, sem menu intermediário. Captura: `assets/characters/_extract/no_weapon_select.jpg`.
- Testes: 78/78 (1637 asserts).

### Modo arena única: coliseu (2026-12-05)

- **Fluxo**: `RunManager.SINGLE_ARENA` gera um grafo de **uma sala** (`RoomGraph.single_arena`, tipo `arena`, sem saídas); `complete_room` nessa sala encerra a tentativa em **vitória**. Sem escolha de rota/entrada/recompensa até a gameplay evoluir.
- **Coliseu**: `room.gd` monta a arena — **um único inimigo, o Cavaleiro Vazio** (sem ondas nem adds), anunciado com o nome ao começar, cerca elíptica invisível (28 segmentos) e atmosfera quente. O chefe só entra quando o mundo despausa (depois do construtor); derrotá-lo encerra em vitória. `ColiseumVisual` desenha areia, arquibancadas, multidão, anéis e emblema central em código; `room_props` ganhou o set `arena` (colunas/braseiros/entulho).
- **HUD**: a barra do chefe fica entre o jogador e a barra de habilidades e é ligada no spawn (`bind_boss_to`).
- **Visual da classe**: `apply_class_kit` resolve o alias de arte (`guerreiro→barbaro`, `arqueiro→cacador`, `elemental→mago`) também no sprite pintado, não só nos ícones.
- **Câmera/jogador**: no coliseu o jogador começa no centro (0,2), enquadrando a arena.
- **Testes**: 79/79 (1642 asserts) — coliseu com um único chefe, barra do chefe e vitória ao matá-lo; captura em `assets/characters/_extract/coliseum_final.jpg`.
- **Limitações**: inimigos comuns ainda usam os sprites antigos (LPC); o coliseu é arte procedural provisória até uma folha dedicada.

### Menus in-game + painel de atributos limpo (2026-12-05)

- **Controles**: `tutorial.tscn` agora usa o `menu_theme` — o botão **“? Controles (F1)”** ganhou o frame compacto dos botões de menu, e o popup usa painel de pedra/dourado, título em Pirata One, corpo em Crimson e o banner ornamentado no **Fechar**. O menu de controles segue o design do jogo.
- **Distribuição de pontos**: `tools/clean_panel_rows.ps1` apaga as 6 linhas pintadas do painel (preenche a pedra com cor amostrada + gradiente/ruído/rachaduras, com transição suave nas bordas). A cena passou a usar `assets/ui/plan/panel_clean.png` e não tem mais o `PanelShade`; as **7 linhas dinâmicas** ficam direto na pedra, com um trilho escuro discreto, sem duplicar os ícones da arte.
- Capturas: `assets/characters/_extract/plan_mystery.jpg` e `plan_reveal.jpg` (painel/revelação), `tutorial_style.jpg` (controles) e `coliseum_final.jpg` (arena com o botão de controles novo).
- **Game over e árvore**: `game_over.tscn` usa o `menu_theme` (painel de pedra/dourado, título Pirata, dica Crimson). `skill_tree.tscn` usa o novo `resources/ui/game_ui_theme.tres` — painel de pedra, abas/nós em botões de pedra compactos, nomes de ramo sem emoji, “Requer: …”, botões **Respec** e **Fechar**. O botão “? Controles (F1)” some automaticamente quando plano/árvore/game over estão abertos.
- Capturas: `gameover_style.jpg`, `skilltree_style.jpg`.
- Testes: 79/79 (1642 asserts).

### Mistério da classe + revelação (2026-12-05)

- **Sem spoiler**: durante a distribuição a classe não aparece. A placa mostra **“?”**, “Classe desconhecida” e a dica de que a classe será revelada ao confirmar; o kit e o brasão ficam escondidos. O preview “Armas/Ramos” foi removido e os tooltips dos atributos mostram apenas “ramo/arma/bônus” sem nomes.
- **Revelação**: ao confirmar (e aceitar sobra de pontos, se houver), o construtor some e abre o painel **“O destino escolheu”** com o brasão, nome da classe, requisitos (nomes dos atributos), descrição e kit; o botão **“Iniciar batalha”** (banner) segue para o combate JRPG.
- **Brasão no círculo**: o crest do HUD preenche o buraco redondo do retrato (76 px no HUD compacto; 41 na barra de habilidades).
- Capturas: `plan_mystery.jpg`, `plan_reveal.jpg`, `reveal_andarilho.jpg` e `hud_crest.jpg`.
- Testes: 79/79 (1645 asserts).

### HUD compacto (2026-12-05)

- **Retrato/barras**: moldura do jogador de 500×200 → **360×150**; retrato 110×130 (crest 76), barras de vida/mana/stamina em 240×42 / 230×41 / 212×43.
- **Barra de habilidades**: 700×197 → **500×140**, com ícones 33/48/30 e crest 41.
- **Barra do chefe**: 560×110 → **480×94**, mantida entre o jogador e a barra de habilidades.
- **Frascos** em 16px e botão **“? Controles (F1)”** em 188×40 (fonte 13).
- Captura: `assets/characters/_extract/hud_small.jpg`. Testes: 79/79 (1645 asserts).

### Classes do design com 10 pontos exatos (2026-12-05)

- **Causa do bug**: 10 Força virava "Guerreiro" porque o `character_plan.json` ainda tinha as 6 classes-protótipo (Guerreiro = Força 4 etc.).
- **Dados**: substituídas pelas **8 classes do design + Andarilho**, com requisitos exatos (soma 10):
  - **Bárbaro** 5 Vigor + 5 Força · **Caçador** 5 Resistência + 5 Destreza · **Mago** 6 Inteligência + 4 Destreza · **Bruxo** 4 Inteligência + 4 Fé + 2 Força · **Necromante** 3 Inteligência + 3 Fé + 2 Força + 2 Destreza · **Paladino** 5 Força + 5 Fé · **Assassino** 4 Destreza + 3 Força + 3 Inteligência · **Bardo** 5 Inteligência + 5 Sorte.
  - Grants de armas/ramos/efeitos por classe; **Andarilho** é o fallback (`requires {}`) e `derived_class()` devolve `andarilho` quando ninguém é satisfeito.
- **Resultado**: 10 em um único atributo **não** forma classe especializada → **Andarilho**. "Guerreiro" agora é apenas um **ramo** da árvore, não uma classe.
- Capturas: `reveal_andarilho.jpg` (10 Força) e `plan_reveal.jpg` (5 Força + 5 Fé = Paladino).
- Testes: 80/80 (1664 asserts).

### Controles PC estilo LoL + habilidades QWER (2026-12-05)

- **Movimento**: botão direito do mouse vira `move_to` (segurar persegue o cursor; soltar mantém o destino até chegar). WASD/analógico continuam funcionando e cancelam o destino de clique.
- **Ataque**: botão esquerdo é o ataque básico (J/gamepad X continuam); o golpe mira no cursor e a hitbox avança na direção da mira (alcance da arma). Ataque pesado segue em Shift+K.
- **Habilidades**: `Q/W/E/R` executam as 3 ativas + ultimate do kit da classe derivada (`class_skill_1..3`/`class_ultimate`). No gamepad: RB, D-pad ←/→ e clique do analógico esquerdo.
- **Dados**: novo `data/character/classes.json` (adaptado de `character_skills.json`) com passiva, 3 ativas e ultimate por classe, custos, recargas e **primitivas declarativas** (dano em área/cone, projétil, status, dash, teleporte, escudo, cura, buff, provocar, invocação, zona, marca, invisibilidade, armadilha).
- **Execução**: `ClassKitCatalog` valida os kits; `AbilitySystem` controla slots/recargas/custos; `AbilityExecutor` aplica as primitivas; projéteis/zonas/invocações e FX são procedurais no espaço isométrico. O HUD mostra teclas Q/W/E/R e o tempo de recarga sobre os ícones.
- **Status**: inimigos aceitam atordoamento, congelamento, medo, lentidão, raiz, sangramento/veneno (DoT), marca (dano recebido) e provocação; o Cavaleiro Vazio respeita os efeitos.
- **Escudo**: dano é absorvido pelo escudo antes da vida (Hurtbox pergunta ao ator); invisibilidade tira o jogador do alvo da IA.
- **Testes**: `test_input_actions`, `test_class_kit`, `test_ability_system`, `test_ability_execution` e `test_pc_controls`; **100/100 testes (1976 asserts)**.
- **Teclas atualizadas**: tutorial, README e contrato `001/input-map.md`.

### Pivô para JRPG por turnos (2026-12-05)

- O combate em tempo real foi substituído por **batalhas JRPG por turnos** (herói solo, 3 desafios + chefe por mapa). O sistema de classes/atributos e os kits Q/W/E/R foram reaproveitados na camada de batalha.
- Detalhes de implementação, arquivos e testes: **`specs/004-jrpg-campaign/plan.md`**.
- Capturas: `jrpg_battle_ui2.png`, `jrpg_skills.png`, `jrpg_target.png`, `jrpg_victory.png`, `jrpg_boss.png`.
