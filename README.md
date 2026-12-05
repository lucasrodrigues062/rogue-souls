# RogueSouls

Roguelike **souls-like** 2D com projeção isométrica, feito em **Godot 4.7.2**.
Referência de sensação: *Hades 2* — combate difícil e responsivo, salas por seed,
builds por tentativa e meta-progressão persistente.

## Destaques

- **Combate souls-like**: stamina, esquiva com i-frames, bloqueio com guard break,
  telegrafia legível, chefe multi-fase e game feel (hitstop, tremor de câmera,
  flash de acerto, afterimages).
- **Loop roguelike**: mapa em DAG por seed, escolha de rota, recompensas, moeda de
  run e progressão permanente.
- **Árvore de habilidades**: 6 ramos (necromante, elemental, guerreiro, arqueiro,
  bruxo, paladino), 60+ nós, respec gratuito e pipeline de efeitos tipado.
- **8 armas** com movesets próprios, sinergias arma × ramo e categorias.
- **Construtor de personagem**: 5 atributos (Força, Destreza, Fé, Inteligência,
  Vigor), limiares 2/4/6/8/10 que liberam armas e ramos de habilidade, e classes
  derivadas automaticamente da combinação (ex.: Força + Fé ⇒ **Paladino**).
- **Visual**: sprites pixel art (LPC) com chão texturizado, atmosfera (vinheta e
  luz) e câmera enquadrada para ação.

## Requisitos

- [Godot 4.7.2](https://godotengine.org/) (renderer mobile/D3D12 no Windows)
- Addon [GUT 9.7.1](https://github.com/bitwes/Gut) já incluído em `addons/gut`

## Como rodar

```bash
# Abrir no editor
godot --path .

# Rodar o jogo direto
godot --path . --quit-after 0

# Rodar a arena de teste (combate imediato)
godot --path . res://scenes/rooms/arena_test.tscn

# Preview de arte (personagens/chão)
godot --path . res://scenes/dev/sprites_preview.tscn
```

## Controles

| Ação | Teclado/Mouse | Gamepad |
|------|---------------|---------|
| Mover | Clique direito (segurar) / WASD | Analógico esquerdo |
| Ataque básico | Clique esquerdo / J | X |
| Ataque pesado | Shift + K | Y |
| Esquiva (i-frames) | Espaço / L | B |
| Bloquear | X (segurar) | LB (segurar) |
| Habilidades 1–3 | Q / W / E | RB / D-pad ← → |
| Ultimate | R | Clique do analógico esq. |
| Frasco de cura | 1 | D-pad ↓ |
| Interagir (saída) | F | A |
| Árvore de habilidades | T | Select |
| Tutorial de controles | F1 / Esc | D-pad ↑ |

## Testes

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit
```

Estado atual: **100/100 testes, 1976 asserts** (gates T1–T26). Veja
`specs/` para spec, plano, contratos e tarefas (Spec Kit).

## Estrutura

```text
scripts/    lógica (combate, IA, run, skills, weapons, save, character, ui)
scenes/     cenas Godot (player, enemies, rooms, ui)
data/       conteúdo declarativo (armas, inimigos, habilidades, salas, personagem)
assets/     sprites e chão (LPC + assets)
tests/unit  testes GUT
specs/      Spec Kit (spec/plano/tarefas por feature)
```

## Créditos

Sprites de personagem baseados no **Liberated Pixel Cup (LPC)** (CC-BY-SA 3.0 /
GPL 3.0) — Johannes Sjölund (wulax) e contribuidores. Detalhes em
[CREDITS.md](CREDITS.md).

## Status

Em desenvolvimento ativo. Próximos passos: playtests de balanceamento, mais
conteúdo de salas/inimigos e polimento de UI.
