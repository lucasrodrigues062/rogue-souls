# Contrato: Ações de Entrada (Input Map) do Combate

**Escopo**: FR-023 (teclado/mouse e gamepad em todas as telas) e leitura de inputs do combate.
**Formato**: ações nomeadas mapeadas em `project.godot` + leitura unificada via wrapper de input.

| Ação | Teclado/Mouse | Gamepad | Uso |
|------|---------------|---------|-----|
| `move` (direcional: `move_left`/`move_right`/`move_up`/`move_down`) | WASD | Left Stick | movimento (FR-001) |
| `attack_light` | LMB / J | X | combo leve (FR-004) |
| `attack_heavy` | Shift+LMB / K | Y | ataque pesado |
| `dodge` | Space / L | B | esquiva i-frames (FR-002) |
| `block` | RMB (segurar) | LB (segurar) | bloqueio (FR-003) |
| `interact` | E | A | portões, recompensas (FR-009) |
| `use_flask` | R | D-pad down | cura limitada (FR-006) |
| `cast_weapon` | Q / MMB | RB | recurso da arma mágica/distância |
| `pause` | Esc | Start | menus |
| `skill_tree` | T | Select | árvore (FR-022) |
| `tutorial` | F1 | D-pad up | mini menu de controles (abre/fecha; Esc fecha também) |

## Regras

- Todas as ações existem e funcionam em **ambos** os esquemas em **todas** as telas (FR-023).
- Troca de dispositivo ativa o esquema correspondente sem reiniciar (SC-assumptions).
- Nenhuma ação de combate pode exigir mouse exclusivo (gamepad deve ser completo).
- Teste GUT verifica presença das ações; playtest manual verifica usabilidade real.
