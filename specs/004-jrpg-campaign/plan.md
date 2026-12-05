# Plano: Campanha JRPG por Turnos (v1)

**Data**: 2026-12-05
**Decisão do usuário**: trocar o combate em tempo real por **JRPG clássico por turnos**,
com **herói solo**, e cada mapa como um **set de desafios: 3 batalhas + 1 chefe**.

## Objetivo

Reduzir a complexidade de animação/gameplay em tempo real sem perder a identidade de
classes, atributos, habilidades e progressão. O jogador escolhe comandos em menus;
a ordem dos turnos vem da Destreza; as habilidades Q/W/E/R usam custos e recargas.

## Estrutura

- **3 mapas**: Catacumbas, Coliseu e Cripta Profunda (`data/maps/maps.json`).
- Cada mapa tem **3 desafios normais + 1 chefe** (4 batalhas).
- Vencer o chefe libera o próximo mapa; vencer o último chefe encerra a campanha em vitória.
- O save guarda `map_index`, `encounter_index`, plano, pontos e moeda da campanha.
- Entre batalhas, a tela de vitória oferece **Habilidades (T)** para gastar pontos na
  árvore antes de continuar.

## Combate

- **Turnos**: ordem por velocidade (Destreza), recalculada a cada rodada.
- **Comandos**: Atacar (1), Habilidades (2), Item (3), Defender (4).
- **Habilidades**: Q/W/E/R (3 ativas + ultimate) com custo de stamina/mana e recarga
  em turnos; alvo único, todos os inimigos ou self (`battle_target`).
- **Status**: atordoamento, congelamento, raiz, medo, lentidão, sangramento/veneno,
  marca e queimadura; buffs de dano/evasão/crítico e escudo.
- **Inimigos**: ataque básico e golpe forte aleatório; chefes usam a mesma IA com
  mais vida e chance de golpe forte. Vida de chefe reduzida a 70% para ritmo de JRPG.
- **Derrota**: fim da campanha, game over, progressão permanente preservada.

## Arquivos

```text
data/maps/maps.json                  # 3 mapas × (3 desafios + chefe)
scripts/battle/map_catalog.gd        # carregamento/validação dos mapas
scripts/battle/battle_unit.gd        # stats, recursos, status, buffs, escudo
scripts/battle/battle_factory.gd     # herói/inimigos a partir dos dados
scripts/battle/battle_engine.gd      # turnos, ações, dano, vitória/derrota
scripts/battle/battle_ability.gd     # primitivas → efeitos por turno
scripts/battle/battle_screen.gd      # UI, comandos, alvos, log, overlay
scripts/battle/battle_actor.gd       # atores pintados/LPC + animação de golpe
scripts/battle/battle_backdrop.gd    # piso isométrico tingido pelo mapa
scripts/run/campaign.gd              # progressão mapa/desafio + save
scenes/battle/battle.tscn
scripts/ui/game_flow.gd              # fluxo: plano → batalhas → próximos mapas
```

## Testes

- `test_maps_catalog`: 3 mapas, 3 desafios + chefe, inimigos válidos.
- `test_campaign`: transições, chefe, campanha completa, save/restore, morte.
- `test_battle_engine`: ataque, habilidades, custos/recargas, alvos, status,
  defesa, marca, frasco, vitória/derrota, fábrica de inimigos.
- `test_character_plan_flow`: plano → herói da batalha com a classe correta.
- `test_run_loop`: boot, avanço de desafio, chefe, vitória final, morte/restart.
- Total: **123/123 testes (2106 asserts)**.

## Capturas

- `assets/characters/_extract/jrpg_battle_ui2.png` (batalha com comandos)
- `jrpg_skills.png` (painel de habilidades)
- `jrpg_target.png` (seleção de alvo)
- `jrpg_victory.png` (vitória + botão de habilidades)
- `jrpg_boss.png` (chefe)

## Fora de escopo nesta versão

- Party de múltiplos personagens.
- Grid tático / movimentação no mapa.
- Exploração livre entre batalhas.
- Novas artes de inimigos comuns (ghoul/hound/brute ainda usam folhas LPC antigas).
