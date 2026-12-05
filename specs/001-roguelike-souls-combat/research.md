# Research: RogueSouls — Roguelike Souls-like com Árvore de Habilidades

**Date**: 2026-12-03 | **Branch**: `001-roguelike-souls-combat`

Decision format: **Decision** / **Rationale** / **Alternatives considered**.

## R1 — Perspectiva e renderização: 2D com projeção isométrica

**Decision**: Jogo em **2D** (Node2D, CharacterBody2D, Area2D, física 2D) com apresentação em **projeção isométrica 2:1** (estilo Hades 2): a simulação roda num plano lógico top-down e uma camada visual projeta posições com `iso(x, y) = (x − y, (x + y) / 2)`; a câmera `Camera2D` segue o jogador projetado.

**Rationale**: Preferência explícita do usuário (correção de escopo em 2026-12-04 — a versão anterior deste registro assumia 3D como "informed guess", o que estava errado). Física/lógica permanecem num espaço euclidiano simples (testes GUT e balance intactos) e a projeção é puramente visual, evitando shear em corpos físicos (não suportado pela física 2D).

**Alternatives considered**: 3D com câmera isométrica (abandonado — o usuário pediu 2D); rodar a física dentro do transform isométrico (rejeitado — transformações não-ortogonais quebram corpos físicos 2D); 2D top-down puro sem projeção (rejeitado — não entrega o visual isométrico pedido).

## R2 — Arquitetura de combate: máquina de estados + componentes + hitbox/hurtbox

**Decision**: Combate baseado em (a) máquina de estados explícita por ator (jogador e inimigos: `idle`, `move`, `attack`, `dodge`, `block`, `hit`, `stagger`, `dead`), (b) padrão hitbox/hurtbox com `Area2D` (hitbox ativa apenas durante a janela de ativação do golpe, via `set_deferred`), (c) componentes reutilizáveis: `HealthComponent`, `StaminaComponent`, `DamageComponent`. Animações (`AnimationPlayer`) controlam timing de startup/hitbox/recovery (FR-004).

**Rationale**: Padrão consagrado em Godot 4 (GDQuest, docs da comunidade), separa "quem causa dano" de "quem recebe", e o timing por animação garante frames legíveis de telegrafia (FR-005). Componentes permitem reuso entre jogador, inimigos e chefes.

**Alternatives considered**: Todo em script único acoplado à animação (rejeitado: não testável sem cena); ECS completo (rejeitado: complexidade desnecessária para ~8 inimigos simultâneos); máquinas de comportamento (behavior trees) desde o v1 (rejeitado: ver R3).

## R3 — IA de inimigos: máquina de estados simples com fases telegrafadas

**Decision**: IA por inimigo como máquina de estados: `idle → chase → windup (telegraph) → attack → recover → back to chase`, com `stagger` interrompendo por dano forte e `dead`. Padrões de ataque definidos como dados (lista de golpes com dano, alcance, janela de telegrafia, recuperação). Chefes = mesma máquina + fases (troca de conjunto de golpes por faixa de vida).

**Rationale**: Cumpre FR-005/FR-007 com o mínimo de complexidade; telegrafia legível é determinística e testável (janela de windup em ms). 8 inimigos simultâneos numa máquina de estados leve roda a 60 fps sem problema.

**Alternatives considered**: Behavior Trees/GOAP (rejeitado: complexidade e debugging altos para o escopo v1); utility AI (rejeitado: não adiciona valor ao combate telegrafado souls-like); flocking/grupos (fora de escopo v1).

## R4 — Geração do mapa de salas: grafo direcional (DAG) de templates de sala

**Decision**: Cada tentativa gera um DAG de salas (≈8-14 salas por área) a partir de templates de sala pré-autorados: nós raiz (entrada) → caminhos com 2-3 escolhas por estágio → sala de chefe (úxima, sem alternativa). Tipos de sala (combate, recompensa, elite, chefe) atribuídos por pesos + seed da tentativa; geometria/variação vem de variantes de template, não de geração geométrica procedural.

**Rationale**: É o padrão de Hades (runs legíveis e balanceáveis), garante SC-003 (layout diferente a cada tentativa via seed), e mantém authoring sob controle (FR-009/FR-010). Seed permite teste determinístico no GUT.

**Alternatives considered**: Geração procedural completa de geometria (rejeitado: impossível balancear e testar no prazo do v1); layout linear aleatório (rejeitado: não atende escolha de rota FR-009); rooms handcrafted fixas (rejeitado: FR-010 exige variação).

## R5 — Árvore de habilidades: dados declarativos + pipeline de efeitos

**Decision**: Cada nó é um registro de dado: `id`, `ramo`, `custo`, `pré-requisitos[]`, `efeitos[]`. `efeitos[]` usa descritores tipados (ex.: `add_damage_type`, `modify_stat`, `on_hit: apply_status`, `summon_ally`, `projectile_mod`) resolvidos por um pipeline de efeitos que aplica modificadores ao jogador/ataques. Respec = zerar alocação e redistribuir (FR-016). 60+ nós / 6 ramos (FR-013) autorados como arquivos de dados, não código.

**Rationale**: Dados + pipeline tipado escala para 60+ nós sem código por nó, é validável em teste unitário (pré-requisitos, custos, referências íntegras) e permite sinergias arma×ramo (FR-020) via modificadores compostos.

**Alternatives considered**: Nó = script dedicado (rejeitado: 60+ scripts ingovernáveis); efeitos como strings avaliadas (rejeitado: frágil e não testável); árvore fixa em código (rejeitado: imutável sem recompilar).

## R6 — Save: JSON versionado em `user://`, gravado por conclusão de sala

**Decision**: Arquivo JSON único de save com `schema_version`, escrito de forma atômica (arquivo temporário + rename), contendo: progressão permanente (nós desbloqueados, armas, moeda, pontos) + estado da tentativa em andamento (seed, sala atual concluída, atributos da run). Gravação somente ao concluir sala (FR-017); backup `.bak` mantido. Mismatch de versão → aviso + reinício seguro sem crash (edge case do spec).

**Rationale**: Cumpre FR-017, SC-009 e o edge case de save corrompido; JSON é legível/debuggável; escrita atômica evita corrupção por fechar o jogo no meio da gravação.

**Alternatives considered**: Recursos serializados do engine (rejeitado: acoplamento a formato binário do engine, difícil de versionar); SQLite (rejeitado: overkill para um save); cloud (fora de escopo).

## R7 — Testes automatizados: GUT 9.7.1 (compatível com Godot 4.7.x)

**Decision**: Framework **GUT** (branch `godot_4_7`, v9.7.1) como addon, testando a lógica pura sem cena: cálculo de dano/stamina, janelas de i-frame, pré-requisitos e custos da árvore, round-trip do save, determinismo do grafo por seed, sinergias de build. Playtests manuais cobrem o que depende de "feel" (SC-002, SC-007) via checklist no `quickstart.md`.

**Rationale**: GUT é o runner mais usado em Godot, escreve testes na mesma linguagem do jogo (GDScript puro do projeto) e tem release validado para 4.7.x. Lógica de jogo extraída em classes sem dependência de cena é testável em milissegundos.

**Alternatives considered**: gdUnit4 6.2.3 (válido, mas escolhe-se um runner único; GUT é suficiente); sem testes automatizados (rejeitado: save, árvore e geração de grafo são regras de alto risco sem teste); testes de integração por simulação de input no v1 (adiado — coberto por playtest manual).

## R8 — Armas e animações: movesets declarativos dirigidos por animação

**Decision**: Cada arma define moveset declarativo (combo de golpes: dano, stamina, alcance/raio de hitbox, janelas de animação) referenciando animações próprias. `AnimationPlayer` habilita a hitbox exatamente na janela ativa do golpe. Categoria da arma (rápida/pesada/arco/mágica) define multiplicadores e sinergias com ramos (FR-018/019/020).

**Rationale**: 8+ armas sem código por golpe; timing visual = timing de hitbox (FR-004); sinergias viram dados compostos.

**Alternatives considered**: Golpes 100% em código (rejeitado: escala mal); sistemas de combo procedural (rejeitado: perde legibilidade de animação souls-like).

## R9 — Performance e escopo de conteúdo v1

**Decision**: Metas: 60 fps estáveis com ≥8 inimigos ativos (SC-008); inimigos fora de alcance pausam IA (LOD simples); conteúdo v1: 2 áreas + chefe final, 10+ tipos de inimigo, 8 armas, 60+ nós. Arte greybox aceita (Assumptions do spec).

**Rationale**: Define limites verificáveis para o plano e as tasks; LOD por distância é a alavanca de performance de baixo custo.

**Alternatives considered**: Otimizações avançadas (occlusão, navmesh complexa) — desnecessárias no escopo atual.

## Pendências de governança

- **Constituição**: `.specify/memory/constitution.md` é um template não preenchido (placeholders). Nenhum princípio ratificado → nenhum gate executável. Recomendação: rodar `/speckit.constitution` antes da implementação para fixar princípios (ex.: test-first, simplicidade).
