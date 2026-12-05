# RogueSouls

Roguelike **JRPG por turnos** em 2D com projeção isométrica, feito em **Godot 4.7.2**.
Cada mapa é um novo conjunto de desafios: **3 batalhas + 1 chefe**. O herói é solo,
com classe derivada da distribuição de atributos e habilidades Q/W/E/R.

## Destaques

- **Combate JRPG clássico**: ordem de turnos por Destreza, menu de **Atacar**,
  **Habilidades**, **Item** e **Defender**, alvos, status (atordoamento, congelamento,
  medo, lentidão, sangramento, marca) e buffs/escudos.
- **Campanha por mapas**: 3 mapas (Catacumbas, Coliseu, Cripta Profunda), cada um com
  3 desafios + chefe; vencer o chefe libera o próximo mapa.
- **Classes e atributos**: 7 atributos e 8 classes especializadas + Andarilho
  (fallback), com requisitos exatos de 10 pontos.
- **Habilidades de classe**: passiva + 3 ativas + ultimate por classe, com custos de
  stamina/mana, recargas por turno e execução declarativa.
- **Árvore de habilidades**: 6 ramos, 60+ nós, respec gratuito e pipeline de efeitos.
- **Construtor de personagem**: distribuição de 10 pontos com classe revelada apenas
  ao confirmar.
- **Visual**: personagens pintados (estilo Hades), menus de pedra/dourado e arena
  isométrica procedural.

## Requisitos

- [Godot 4.7.2](https://godotengine.org/) (renderer mobile/D3D12 no Windows)
- Addon [GUT 9.7.1](https://github.com/bitwes/Gut) já incluído em `addons/gut`

## Como rodar

```bash
# Abrir no editor
godot --path .

# Rodar o jogo direto
godot --path . --quit-after 0

# Preview de arte (personagens/chão)
godot --path . res://scenes/dev/sprites_preview.tscn
```

## Controles

| Ação | Teclado/Mouse | Gamepad |
|------|---------------|---------|
| Batalha por turnos | Clique nos botões | D-pad + A |
| Atacar / Habilidades | 1 / 2 | A / X |
| Item / Defender | 3 / 4 | Y / B |
| Habilidades da classe | Q / W / E / R | Botões na tela |
| Escolher alvo | 1–3 ou clique | D-pad + A |
| Árvore de habilidades | T | Select |
| Tutorial de controles | F1 / Esc | D-pad ↑ |

## Testes

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit
```

Estado atual: **123/123 testes, 2106 asserts**. Veja
`specs/` para spec, plano, contratos e tarefas (Spec Kit).

## Estrutura

```text
scripts/    lógica (combate JRPG, campanha, skills, save, character, ui)
scenes/     cenas Godot (battle, ui, player/enemies legados)
data/       conteúdo declarativo (mapas, classes, inimigos, habilidades, personagem)
assets/     sprites, UI e chão
tests/unit  testes GUT
specs/      Spec Kit (spec/plano/tarefas por feature)
```

## Créditos

Sprites de personagem baseados no **Liberated Pixel Cup (LPC)** (CC-BY-SA 3.0 /
GPL 3.0) — Johannes Sjölund (wulax) e contribuidores. Detalhes em
[CREDITS.md](CREDITS.md).

## Status

Em desenvolvimento ativo. Próximos passos: balanceamento das batalhas JRPG,
mais mapas/inimigos e arte dedicada para os inimigos comuns.
