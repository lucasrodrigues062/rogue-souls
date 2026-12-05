# Contrato: Ações de Entrada (Input Map) do Combate

**Escopo**: FR-023 (teclado/mouse e gamepad em todas as telas) e leitura de inputs do combate.
**Formato**: ações nomeadas mapeadas em `project.godot` + leitura unificada via wrapper de input.

| Ação | Teclado/Mouse | Gamepad | Uso |
|------|---------------|---------|-----|
| `move_to` | RMB (segurar) | — | movimento por clique, estilo LoL |
| `move` (direcional: `move_left`/`move_right`/`move_up`/`move_down`) | WASD | Left Stick | movimento alternativo (FR-001) |
| `attack_light` | LMB / J | X | ataque básico / combo leve (FR-004) |
| `attack_heavy` | Shift+K | Y | ataque pesado |
| `dodge` | Space / L | B | esquiva i-frames (FR-002) |
| `block` | X (segurar) | LB (segurar) | bloqueio (FR-003) |
| `class_skill_1` | Q | RB | habilidade de classe 1 |
| `class_skill_2` | W | D-pad left | habilidade de classe 2 |
| `class_skill_3` | E | D-pad right | habilidade de classe 3 |
| `class_ultimate` | R | Left Stick click | ultimate da classe |
| `interact` | F | A | portões, recompensas (FR-009) |
| `use_flask` | 1 | D-pad down | cura limitada (FR-006) |
| `pause` | Esc | Start | menus |
| `skill_tree` | T | Select | árvore (FR-022) |
| `tutorial` | F1 | D-pad up | mini menu de controles (abre/fecha; Esc fecha também) |

## Regras

- Todas as ações existem e funcionam em **ambos** os esquemas em **todas** as telas (FR-023).
- Troca de dispositivo ativa o esquema correspondente sem reiniciar (SC-assumptions).
- Nenhuma ação de combate pode exigir mouse exclusivo (gamepad deve ser completo).
- Teste GUT verifica presença das ações; playtest manual verifica usabilidade real.
