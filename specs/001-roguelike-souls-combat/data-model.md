# Data Model: RogueSouls — Roguelike Souls-like com Árvore de Habilidades

**Date**: 2026-12-03 | **Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md)

Entidades extraídas das Key Entities do spec. "Campos" são lógicos (formato/serialização definido em `contracts/`).

## Visão geral das relações

```
SaveGame 1──* Tentativa(atual) ──* Sala ──1 Área
SaveGame 1──1 ProgressãoPermanente ──* NóDesbloqueado → NóHabilidade → Ramo
NóHabilidade *──* Efeito
Tentativa 1──1 Arma (escolhida ao iniciar)
Jogador 1──1 Arma · 1──* ModificadorDeBuild (derivados de nós + arma)
Sala ──* Inimigo/Chefe (grupo de spawn definido por template)
```

## Entidades

### Jogador
Herói da tentativa (FR-001..004).
- **Campos**: vida_atual, vida_máxima, stamina_atual, stamina_máxima, recursos_mágicos, frascos_de_cura (restantes), arma_equipada, modificadores_ativos[], posição/sala atual.
- **Regras**: vida ≤ 0 → estado `dead` (FR-006); ações consomem stamina e são negadas sem stamina (FR-001, edge case "stamina zerada"); esquiva concede janela de invencibilidade (FR-002); bloqueio consome stamina e causa guard break ao zerar (FR-003).
- **Transições de estado**: `idle ⇄ move`, `move/idle → attack → recovery → idle`, `→ dodge (i-frames) → recovery`, `→ block`, `→ hit/stagger`, `→ dead` (fim de tentativa).

### Tentativa (Run)
Uma partida do zero até morte/vitória (FR-009..011).
- **Campos**: seed, área_atual, índice_da_sala, mapa (grafo de salas), salas_concluídas[], recompensas_da_run[], atributos_da_run (moeda de run, pontos ganhos), estado (`em_andamento | morte | vitória`).
- **Regras**: seed gera mapa distinto por tentativa (FR-010/SC-003); morte encerra preservando só progressão permanente (FR-011); conclusão de sala grava save (FR-017).
- **Transições**: `início → em_andamento → (morte | vitória) → encerrada`; reinício cria nova Tentativa com nova seed em <10s (SC-004).

### Sala
Unidade do mapa; fonte de gravação do save (FR-017).
- **Campos**: id_no_grafo, tipo (`combate | recompensa | elite | chefe | entrada`), template_usado, variantes_de_spawn[], estado (`pendente | em_combate | concluída`), saídas[] (escolhas de rota), recompensa.
- **Regras**: saída liberada apenas após conclusão; conclusão dispara save + escolha de rota (FR-009); sala de chefe é única e final do grafo (FR-007).

### Área/Bioma
Região da tentativa com identidade visual e pool de inimigos.
- **Campos**: id, nome, pool_de_inimigos[], template_de_salas[], chefe_final.
- **Regra**: v1 = ≥2 áreas + chefe final (Assumptions).

### Inimigo / Chefe
Adversário telegrafado (FR-005..008).
- **Campos**: vida, dano_por_golpe, alcance, golpes[] (dano, telegrafia_ms, recuperação, área), estado_de_IA, recompensa_ao_morrer.
- **Boss**: campos extras — fases[] (conjunto de golpes por faixa de vida).
- **Transições de IA**: `idle → chase → windup → attack → recover → chase`; `→ stagger` (dano forte), `→ dead`.
- **Regras**: windup sempre perceptível antes do dano (FR-005); golpe bem-sucedido derruba 3-4 hits do jogador (FR-006).

### Arma
Escolhida antes da tentativa (FR-018..020).
- **Campos**: id, nome, categoria (`corpo_a_corpo_rápida | corpo_a_corpo_pesada | distância | mágica`), moveset[] (golpe: dano, stamina, janelas_de_animação, raio/alcance_de_hitbox), alcance, velocidade, recursos (munição/magia), sinergias[ramo_ids].
- **Regras**: ≥8 armas / ≥4 categorias (FR-018); moveset distinto por categoria (FR-019); sinergias declaradas com ramos (FR-020); ≥1 arma padrão sempre disponível (edge case).

### NóHabilidade / Ramo
Árvore permanente (FR-012..016).
- **Nó**: id, ramo_id, nome, custo_em_pontos, pré_requisitos[nó_ids], efeitos[descritores].
- **Ramo**: id, tema (`necromante | elemental | guerreiro | arqueiro | bruxo | paladino | …`), cor.
- **Regras**: ≥60 nós em ≥6 ramos (FR-013); desbloqueio negado sem pré-requisitos (FR-014); efeito observável em combate (FR-015); respec devolve 100% dos pontos (FR-016); pontos excedentes acumuláveis/conversíveis (FR-012); referências íntegras validadas em teste (nó órfão = falha de teste).

### ModificadorDeBuild
Resultado composto de nós + arma aplicado ao jogador (pipeline de efeitos, research R5).
- **Campos**: origem (nó_id | arma_id), tipo (`stat | damage_type | on_hit | projectile | summon | defense`), valor/parâmetros, empilhamento.
- **Regra**: efeitos do mesmo tipo empilham dano; controle de dano limitado a 1 aplicação por vez (edge case do spec).

### ProgressãoPermanente
Saldo persistente entre tentativas/sessões (FR-012, SC-009).
- **Campos**: nós_desbloqueados[], pontos_disponíveis, pontos_investidos, armas_desbloqueadas[], moeda_permanente, melhorias_de_frasco, configurações.
- **Regra**: persiste ao fechar/reabrir (SC-009); nunca é afetada por morte (FR-011).

### SaveGame
Envelope de persistência (FR-017, research R6).
- **Campos**: schema_version, progressão_permanente, tentativa_em_andamento (seed, sala_concluída, estado_da_run), timestamp.
- **Regras**: gravação atômica ao concluir sala; `.bak` anterior; versão desconhecida → aviso + reset seguro (edge case).

## Regras de validação consolidadas

| # | Regra | Origem |
|---|-------|--------|
| V1 | `vida ≤ 0` ⇒ morte e fim da tentativa | FR-006, FR-011 |
| V2 | Ação de combate exige stamina ≥ custo | FR-001 |
| V3 | Desbloqueio de nó exige todos os pré-requisitos desbloqueados | FR-014 |
| V4 | Pontos investidos ≤ pontos ganhos; respec devolve 100% | FR-012, FR-016 |
| V5 | Grafo de sala: DAG, 1 entrada, 1 sala de chefe final, 2-3 escolhas por estágio | FR-009, research R4 |
| V6 | Seed determinística: mesma seed ⇒ mesmo mapa; seeds distintas ⇒ sequências distintas (SC-003) | FR-010 |
| V7 | `schema_version` ausente/incompatível ⇒ tratamento de erro seguro | edge case save |
| V8 | Todo nó/arma/efeito referenciado existe (integridade referencial) | FR-015 |
| V9 | Salva somente em transição para `sala.concluída` | FR-017 |
| V10 | Inventário inicial sempre contém ≥1 arma padrão | edge case armas |
