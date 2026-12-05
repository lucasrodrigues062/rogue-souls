# Contrato: Ações de Entrada (Input Map)

**Escopo**: fluxo principal JRPG por turnos + ações legadas do protótipo de ação.
**Formato**: ações nomeadas em `project.godot` e atalhos de teclado tratados pela
`BattleScreen`.

## Fluxo principal (JRPG por turnos)

| Ação | Teclado/Mouse | Gamepad | Uso |
|------|---------------|---------|-----|
| Atacar | 1 ou clique | D-pad + A | comando de batalha |
| Habilidades | 2 ou clique | D-pad + A | abre o painel Q/W/E/R |
| Item | 3 ou clique | D-pad + A | frasco de cura |
| Defender | 4 ou clique | D-pad + A | reduz dano no próximo turno |
| Habilidades da classe | Q / W / E / R | botões na tela | atalhos das 3 ativas + ultimate |
| Escolher alvo | 1–3 ou clique | D-pad + A | seleção de inimigo |
| `skill_tree` | T | Select | árvore entre batalhas |
| `tutorial` | F1 | D-pad up | mini menu de controles |
| `pause` | Esc | Start | menus |

## Ações legadas (protótipo de ação em tempo real)

Continuam registradas em `project.godot` para os testes e cenas de protótipo:
`move_left/right/up/down`, `move_to`, `attack_light`, `attack_heavy`, `dodge`,
`block`, `interact`, `use_flask`, `class_skill_1..3`, `class_ultimate`.

## Regras

- O fluxo JRPG funciona só com mouse/toque **e** só com gamepad (foco + A).
- Os atalhos Q/W/E/R e 1–4 são interceptados pela `BattleScreen` apenas durante a
  batalha e quando é o turno do herói.
- Nenhum atalho de combate deve depender de movimento/posição em tempo real.
- Teste GUT verifica as ações registradas; playtest manual verifica a usabilidade.
