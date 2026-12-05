# Research: Plano de Personagem — atributos, desbloqueios e classes

**Date**: 2026-12-04 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

Resolve os pontos técnicos do plano no contexto do código existente (feature 001): fluxo `GameFlow`, catálogos data-driven, `SkillAllocator`/`SkillTree`, `WeaponCatalog`/`WeaponSelect`, pipeline de efeitos, `RunManager` e save JSON v1.

---

## R1 — Onde o plano entra no fluxo da tentativa

**Decision**: O `GameFlow.start_run()` abre a tela do plano **após criar/retomar a tentativa e carregar a sala de entrada**, antes de abrir a seleção de arma existente. Nova tentativa ⇒ plano aberto com o mundo pausado (`world.process_mode = DISABLED`, mesmo mecanismo do tutorial). Tentativa retomada de save ⇒ plano **não** abre (vem do snapshot). Confirmar o plano despausa e abre `WeaponSelect`; cancelar/sair da tela não é permitido sem confirmar (só "confirmar" existe, com aviso se sobrarem pontos).

**Rationale**: Reaproveita o fluxo atual em que a sala de entrada é segura e a escolha de arma ocorre sobreposta (`weapon_select.open()`), sem criar uma nova cena de bootstrap ou estado global. Pausar o mundo evita que o jogador ande/caia enquanto decide (mesmo padrão validado do tutorial).

**Alternatives considered**:
- Cena separada de criação de personagem antes do `main.tscn` — rejeitada: duplica o bootstrap e quebra a retomada de tentativa.
- Plano permanente fora da tentativa — rejeitada pelo usuário (plano por tentativa).
- Abrir o plano só na primeira vez do save — rejeitada: impede builds variadas por tentativa (SC-003).

---

## R2 — Modelo de conteúdo: um catálogo data-driven

**Decision**: Um único arquivo `data/character/character_plan.json` com três blocos: `attributes[]` (id, nome, descrição, `thresholds[]`), `classes[]` (id, nome, `requires`, `grants`, descrição). Carregado por `CharacterPlanCatalog` (novo, espelhando `WeaponCatalog`/`SkillCatalog`: `load_default()`, lookups, `validate()` retornando lista de erros). Referências cruzadas validadas contra `WeaponCatalog` e `SkillCatalog.BRANCHES`.

**Rationale**: Mantém o padrão do projeto (conteúdo declarativo em `data/`, catálogo com validação e teste de integridade — T8/T11). Um arquivo único facilita balancear limiares × classes × armas juntos.

**Alternatives considered**:
- Arquivo por atributo/por classe — rejeitada: fragmentação e validação cruzada difícil.
- Recursos `.tres` no editor — rejeitada: o projeto padronizou JSON + loader (`CatalogLoader`).

---

## R3 — Resolução automática de classe (determinística)

**Decision**: Classe elegível = todas as exigências de atributo satisfeitas (`requires: {attr: min}`). Quando várias forem elegíveis, vence a de **maior soma dos mínimos exigidos** (classes de combinação vencem classes de atributo único); empate ⇒ a primeira na ordem do arquivo. Sem classe elegível ⇒ `aventureiro` (implícito, sem bônus). Regra implementada em `CharacterPlan.derived_class()` a partir do catálogo, sem estado extra.

**Rationale**: Atende FR-010/FR-011 e a decisão do usuário ("a classe sempre será determinada pelos pontos"). A soma dos requisitos favorece naturalmente combinações (ex.: Força 3 + Fé 3 → Paladino, soma 6, vence Guerreiro soma 4), que é o exemplo do pedido. Determinismo garante prévia = resultado (SC-004) e teste de mesa (T13).

**Alternatives considered**:
- Escolha manual do jogador — rejeitada pelo usuário.
- Classe de maior atributo único — rejeitada: premia mono-atributo e não gera o Paladino como no exemplo.
- Ordem de declaração pura — rejeitada: combinações perderiam para mono-classes declaradas antes.

---

## R4 — Gating de armas

**Decision**: Os desbloqueios de armas são declarados **nos limiares** (`thresholds[].weapons[]`) no `character_plan.json`, não em `weapons.json`. `WeaponSelect` recebe do `GameFlow` a lista de armas desbloqueadas pelo plano confirmado e marca as demais como bloqueadas com o requisito exibido (atributo + limiar). `sword_long` é sempre desbloqueada (arma padrão, `default` no catálogo) para garantir o caso de borda V10 existente.

**Rationale**: Fonte única de balanceamento por atributo (FR-015) e evita duplicar requisitos em dois arquivos. A seleção de arma já é data-driven e lista `catalog.weapons` — a mudança é só de filtro/estado visual.

**Alternatives considered**:
- Campo `requires` em cada arma (`weapons.json`) — rejeitada: espalha o balanceamento e exige migração de dados de armas.
- Bloquear a arma no catálogo (remover da lista) — rejeitada: o jogador precisa ver o requisito (FR-013).

---

## R5 — Gating de habilidades/ramos

**Decision**: Adicionar `available_branches: Array` (run-scoped, default = todos) ao `SkillAllocator`. O plano confirmado define os ramos disponíveis a partir dos limiares (`thresholds[].branches[]`); `can_unlock()` nega nós de ramos indisponíveis; o `SkillTree` exibe esses ramos bloqueados com o requisito de atributo. Na aplicação da build, `PlayerController.apply_build` recebe apenas os nós desbloqueados **cujos ramos estão disponíveis na tentativa**.

**Rationale**: Cumpre FR-009 (liberados disponíveis / não liberados bloqueados) com o menor delta nos sistemas existentes: o allocator já centraliza o gating de pré-requisitos e a aplicação de build já é filtrada por `unlocked`. A regra "nó só aplica se o ramo está disponível" mantém a progressão permanente (pontos gastos continuam válidos), mas a build efetiva varia por tentativa — coerente com o plano por tentativa.

**Alternatives considered**:
- Conceder habilidades run-scoped automáticas (sem UI de árvore) — rejeitada: não atende FR-009 (itens não liberados permanecem bloqueados/visíveis) e cria dois sistemas de skill.
- Remover nós permanentemente desbloqueados quando o ramo está fechado — rejeitada: perda de progressão e confusão.

---

## R6 — Crescimento do pool via meta-progressão

**Decision**: Novo campo permanente `progress.attribute_points_bonus` (default 0). Pool da tentativa = `BASE_POOL` (10) + `attribute_points_bonus`. Ganho: **+1 por vitória** (derrotar o chefe final), aplicado em `bank_run_results()`/fluxo de vitória. A tela do plano exibe a composição ("10 base + N de vitórias"). Compra de pontos com `permanent_currency` fica para fase futura (registrado em Out of Scope do spec).

**Rationale**: Crescimento real de meta-progressão sem nova tela/economia; reaproveita o evento de vitória já existente (`run.completed_room()` de sala `chefe` ⇒ `state = victory`). Mantém o pool previsível para balanceamento e testes.

**Alternatives considered**:
- Comprar pontos com moeda permanente — adiada: exigiria UI de loja e balanceamento econômico próprio.
- +1 ponto por sala concluída — rejeitada: infla o pool rapidamente e quebra o teto de 10 da v1.

---

## R7 — Persistência: save v2 + migração

**Decision**: `SaveManager.SCHEMA_VERSION = 2`. `load_game()` aceita v1 e **migra em memória** para v2 (nunca descarta): `progress.attribute_points_bonus = 0`, `progress.last_character_plan = {}`, e `active_run.character_plan` ausente ⇒ plano vazio (tentativa retomada joga como "Aventureiro"). Versões desconhecidas (>2 ou <1) mantêm o reset seguro atual. Novos dados: `progress.last_character_plan` (preset) e `active_run.character_plan` (`points` + `class_id`). Gravação do plano ao confirmar (transição segura, antes de qualquer combate).

**Rationale**: Mantém a política de atomicidade/backup existente (R6 do plano 001) e a regra "save só entre salas" — confirmar o plano acontece na sala de entrada segura. A migração evita punir jogadores com saves v1.

**Alternatives considered**:
- Subir versão com reset seguro (comportamento atual para versão ≠ atual) — rejeitada: perda de progressão inaceitável.
- Arquivo separado para o plano — rejeitada: quebra a atomicidade única do save.

---

## R8 — Efeitos de limiares e de classe

**Decision**: Reutilizar os tipos de efeito do pipeline existente (`modify_stat`, `add_damage_type`, `defense`, `on_hit`, …) declarados em `thresholds[].effects[]` e `classes[].grants.effects[]`. O `GameFlow` monta uma lista `run_modifiers` (efeitos do plano confirmado + classe) e passa ao jogador; `apply_build`/`PlayerStats` aplicam esses efeitos **depois** dos nós da árvore, como modificadores de run.

**Rationale**: Zero engine novo; efeitos já são tipados e validados (`SkillCatalog.EFFECT_TYPES`). Mantém a promessa do spec de que atributos "liberam habilidades" sem inflar escopo com stats por ponto.

**Alternatives considered**:
- Stats diretos por ponto (ex.: +2% dano/ponto) — rejeitada na v1: complica balanceamento e não foi pedida explicitamente.
- Nova engine de efeitos — rejeitada: duplicação.

---

## R9 — Estratégia de testes e gates

**Decision**: Novos testes GUT em `tests/unit/` cobrindo: integridade do catálogo (T11), validação do plano/saldo (T12), resolução de classe e determinismo (T13), mapeamento de desbloqueios (T14), save v2 + migração v1→v2 (T15), fluxo (T16) e aplicação de modificadores/gating de ramos (T17). Testes existentes não devem regredir (37/37 atuais). Playtest manual P13–P16 valida clareza e "feel" do fluxo.

**Rationale**: Mesmo padrão da feature 001 (lógica pura headless + playtest). O gate T15 protege o ponto mais arriscado (migração de save); T13 protege o determinismo exigido pelo spec.

**Alternatives considered**:
- Testes de UI por automação de input — rejeitada: o projeto valida UI por playtest manual (P1–P12), mantendo GUT para lógica.

---

## Pendências de governança

- `.specify/memory/constitution.md` permanece template vazio (mesma pendência do plano 001): recomenda-se `/speckit.constitution` antes da implementação; não bloqueante.
