# Research: Sistema de Classes e Atributos (v2)

**Date**: 2026-12-05 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

## R1 — Atributos, escala por ponto e stats

**Decision**: 7 atributos com efeito **flat por ponto** (tabela inicial, ajustável por dados):

| Atributo | Efeito por ponto | Stat interno |
|----------|------------------|--------------|
| Vigor | +8 Vida máxima, +5 Mana máxima | `max_health`, `max_mana` |
| Força | +2 Dano Físico | `damage_physical` |
| Resistência | +4 Stamina máxima, +0,5% janela de esquiva | `stamina`, `iframe_bonus` |
| Fé | +2 Dano Sagrado | `damage_holy` |
| Inteligência | +2 Dano Mágico | `damage_magic` |
| Destreza | +1,5% Velocidade de Ataque | `attack_speed` |
| Sorte | +1% Crítico (base 5%) | `crit_chance` |

**Rationale**: Valores simples de testar e ajustar; um build de 10 pontos gera identidade clara sem quebrar os números atuais (100 PV/100 stamina). Flat para dano facilita leitura no construtor.

**Alternatives**: percentuais por ponto (menos legível na prévia); retornos decrescentes (complexidade sem necessidade na v1).

---

## R2 — Modelo de dano, tipos e crítico

**Decision**: O dano por golpe = `base do moveset` + bônus flat do tipo do hitbox (`physical|sagrado|magico|fogo|raio|gelo|sombra|sangramento`), aplicado no `AttackSystem`/`Hitbox`. Crítico é rolado **no momento do acerto** por alvo usando `crit_chance` e multiplicador 1,5; passiva do Assassino adiciona +25% de dano crítico em ataques pelas costas. `Destreza` escala as fases do ataque (startup/active/recovery divididas por `attack_speed`).

**Rationale**: Reaproveita `element` do hitbox (já existe) e o pipeline de stats; crítico por alvo evita hitbox com dano pré-rolado. Novo elemento `magico` (arcano) para Inteligência.

**Alternatives**: multiplicadores por tipo (mais tuning, menos previsível); crítico global por golpe (não distingue alvos).

---

## R3 — Mana como recurso novo

**Decision**: `ManaComponent` (base 50 + 5×Vigor; regen 4/s com 0,8 s de atraso após gasto), barra no HUD. Habilidades consomem stamina e/ou mana conforme `character_skills.json`; sem recurso, uso negado com feedback (som/aviso + slot piscando). Mana não regenera durante status de silêncio (se existir) — v1 sem silêncio.

**Rationale**: Exigida pelo design (Vigor dá mana; custos variados por classe). Mantém stamina como recurso marcial e mana como recurso de habilidade.

**Alternatives**: só stamina (contradiz o design); mana por classe mágica (usuário escolheu mana global).

---

## R4 — Arquitetura de habilidades: primitivas declarativas

**Decision**: Dados definem habilidades como lista ordenada de **primitivas** com parâmetros; `AbilitySystem` (componente do jogador) controla slots 1–3 + ultimate, cooldowns, custos e inputs; `AbilityExecutor` interpreta as primitivas. Catálogo fechado (v1):

`damage_area` (cone/círculo/linha), `projectile`, `status`, `dash`, `teleport`, `shield`, `heal`, `buff`, `taunt`, `summon`, `zone`, `mark`, `invisibility`, `trap`.

**Rationale**: 32 habilidades distintas sem 32 scripts; balanceamento por dados; cada primitiva testável isoladamente; composição cobre todos os kits do arquivo.

**Alternatives**: script por habilidade (duplicação/erros); engine de habilidades externa (overkill).

---

## R5 — Status effects

**Decision**: `StatusEffects` (componente em inimigos e jogador) com dicionário status → `{left, params}`. Tipos: `stun`, `freeze`, `slow`, `fear`, `poison`/`bleed`, `mark`, `taunt`. IA do inimigo consulta: stun/freeze ⇒ não age; fear ⇒ foge; slow ⇒ multiplicador de velocidade; mark ⇒ dano recebido ×(1+valor); taunt ⇒ alvo forçado. Chefe: resistência a controle (duração ×0,35; stun vira stagger) para justiça.

**Rationale**: Necessário para 5 das 8 classes; separar do AI facilita testes e balanceamento.

**Alternatives**: embutir no `EnemyAI` (acoplamento); sem resistência no chefe (quebra de dificuldade).

---

## R6 — Projéteis, zonas e invocações

**Decision**: cenas/scripts próprios reutilizando hitbox/hurtbox: `Projectile` (Area2D: velocidade, perfuração, elemento, tempo de vida, opcional teleguiado/quantidade); `Zone` (Area2D com tick de dano/status); `Summon` (aliado do jogador com IA simples: alvo mais próximo, ataque básico, tempo de vida, pool de vida própria).

**Rationale**: Caçador/Mago/Bardo dependem de projéteis; Bruxo/Necromante de áreas e invocações; reuso do combate existente.

**Alternatives**: hitscan (perde leitura visual); invocações como buffs (perde identidade).

---

## R7 — Escudos, provocar e invisibilidade

**Decision**: `ShieldComponent` (pool absorvível com expiração) aplicado antes da vida; `taunt` força o alvo dos inimigos no raio por duração; `invisibility` limpa o alvo e impede novos ataques por duração (dano recebido ainda possível em área).

**Rationale**: Cobre Bárbaro (Grito de Guerra), Paladino (Escudo da Fé) e Assassino (Cortina de Fumaça).

**Alternatives**: aproximações por status (não cumprem as descrições).

---

## R8 — Inputs e HUD

**Decision**: novas ações — `class_skill_1` (Q / RB), `class_skill_2` (F / LT), `class_skill_3` (C / RT), `class_ultimate` (V / D-pad ↑). O tutorial passa a usar **D-pad ←** no gamepad (F1/Esc mantidos). HUD: `ManaBar` + `AbilityBar` (4 slots com custo, cooldown e estado negado) e nome da classe.

**Rationale**: 4 slots exigem 4 bindings sem conflitar com ataque/esquiva/bloqueio/frasco; D-pad ← libera o D-pad ↑ para a ultimate.

**Alternatives**: combos de botões (pior descoberta); menu radial (mais UI).

---

## R9 — Dados e compatibilidade de save

**Decision**: adaptar `character_skills.json` (raiz) para `data/character/attributes.json` + `data/character/classes.json`, preservando ids, requisitos, custos e recargas; `CharacterPlanCatalog` passa a carregar os dois (e mantém `character_plan.json` apenas para limiares/armas/ramos). Save **schema v2 mantido**: planos antigos carregam com atributos novos em zero; a classe é recomputada (o `class_id` salvo é informativo). Sem migração destrutiva.

**Rationale**: Layout padrão do projeto; o desenho já é 100% data-driven; evita bump de schema e risco de perda.

**Alternatives**: schema v3 (desnecessário); manter arquivo na raiz (fora do padrão `data/`).

---

## R10 — Testes e gates

**Decision**: gates T18–T26 em GUT (atributos, tabela de classes, mana, habilidades/cooldowns, status, projéteis/zonas, invocações, escudo/taunt/invisibilidade, HUD/compatibilidade) e playtests P17–P22. RNG de crítico/testes determinístico (seed). Fixtures de dados em teste.

**Rationale**: Mesmo padrão das features 001/002; cobre o maior risco (primitivas e status).

**Alternatives**: testes de UI automatizados (projeto valida UI por playtest).

---

## Pendências de governança

- Constituição segue template vazio (recomenda-se `/speckit.constitution`); não bloqueante.
- Arte pixel será substituída (feature 004) — esta feature usa placeholders neutros.
