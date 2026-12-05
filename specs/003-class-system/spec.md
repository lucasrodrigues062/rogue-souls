# Feature Specification: Sistema de Classes e Atributos (v2)

**Feature Branch**: `003-class-system`

**Created**: 2026-12-05

**Status**: Draft

**Input**: User description: "Foco 100% no desenvolvimento das classes. Atributos: Vigor: + Vida + Mana; Força: + Dano Físico; Resistência: + Stamina + Esquiva; Fé: + Dano Sagrado; Inteligência: + Dano Mágico; Destreza: + Vel. Atk; Sorte: + % Crítico. Classes: Bárbaro (Vigor+Força), Caçador (Resistência+Destreza), Mago (Inteligência+Destreza), Bruxo (Int+Fé+Força), Necromante (Int+Fé+Força+Destreza), Paladino (Força+Fé), Assassino (Destreza+Força+Int), Bardo (Int+Sorte). Distribuições exatas (soma 10): Bárbaro Vigor5+Força5; Caçador Res5+Des5; Mago Int6+Des4; Paladino For5+Fé5; Bardo Int5+Sor5; Bruxo Int4+Fé4+For2 (não libera Paladino); Assassino Des4+For3+Int3 (não libera Mago); Necromante Int3+Fé3+For2+Des2 (não libera Bruxo, Paladino nem Assassino)." Detalhes de kits por classe (passiva + 3 ativas + ultimate, custos e recargas) em `character_skills.json`, adicionado pelo usuário e fonte de verdade desta feature.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Atributos que moldam o personagem (Priority: P1)

No construtor de personagem, cada ponto investido em um atributo aplica imediatamente um efeito nos stats do personagem, e a prévia mostra os valores resultantes. Os sete atributos são: **Vigor** (+ Vida, + Mana), **Força** (+ Dano Físico), **Resistência** (+ Stamina, + Esquiva), **Fé** (+ Dano Sagrado), **Inteligência** (+ Dano Mágico), **Destreza** (+ Velocidade de Ataque) e **Sorte** (+ % Crítico).

**Why this priority**: Sem o efeito real dos atributos, as classes seriam apenas nomes; é a base mecânica de toda a proposta.

**Independent Test**: Criar planos com 5 pontos em cada atributo isoladamente e observar o stat correspondente mudar na prévia e no combate.

**Acceptance Scenarios**:

1. **Given** um plano com 5 pontos em Vigor, **When** o construtor é visualizado, **Then** vida máxima e mana máxima aumentam proporcionalmente e a prévia exibe os novos valores.
2. **Given** 5 pontos em cada atributo isolado, **When** o plano é confirmado, **Then** o efeito correspondente (dano físico, dano sagrado, dano mágico, velocidade de ataque, crítico ou stamina/esquiva) está ativo no personagem.
3. **Given** uma redistribuição antes de confirmar, **When** pontos saem de um atributo, **Then** os stats e a prévia voltam ao valor correspondente.

---

### User Story 2 - Classes com requisitos exatos (Priority: P2)

As oito classes especializadas são derivadas automaticamente da distribuição de pontos, com requisitos exatos em atributos; quando nenhuma é satisfeita, o personagem recebe o **Andarilho** (classe de fallback). Cada distribuição de 10 pontos da especificação resulta na classe indicada — e não em outra.

**Why this priority**: É o coração do pedido: identidades de classe claras, com builds de 10 pontos que se distinguem por combinação.

**Independent Test**: Executar a tabela de oito distribuições e verificar a classe derivada em cada uma, incluindo as negações ("não libera X").

**Acceptance Scenarios**:

1. **Given** Vigor 5 + Força 5, **When** o plano é lido, **Then** a classe é **Bárbaro**.
2. **Given** Resistência 5 + Destreza 5, **Then** **Caçador**; **Given** Inteligência 6 + Destreza 4, **Then** **Mago**; **Given** Força 5 + Fé 5, **Then** **Paladino**; **Given** Inteligência 5 + Sorte 5, **Then** **Bardo**.
3. **Given** Int 4 + Fé 4 + Força 2, **Then** **Bruxo** (e **não** Paladino, pois Paladino exige Força 5 e Fé 5).
4. **Given** Des 4 + For 3 + Int 3, **Then** **Assassino** (e **não** Mago, pois Mago exige Int 6).
5. **Given** Int 3 + Fé 3 + For 2 + Des 2, **Then** **Necromante** (e **não** Bruxo, Paladino nem Assassino).
6. **Given** qualquer distribuição de 10 pontos, **Then** no máximo uma classe é satisfeita; sem classe satisfeita, o personagem é **Aventureiro**.

---

### User Story 3 - Identidade mecânica de cada classe (Priority: P3)

Cada classe tem um kit de identidade definido em `character_skills.json`: uma **passiva** única, **três habilidades ativas** (slots 1–3, com custo de stamina e/ou mana e recarga) e uma **ultimate** (recarga longa). O construtor exibe nome, requisitos e identidade da classe; o HUD mostra as habilidades e seus estados durante a tentativa. A classe é sempre derivada da distribuição, sem escolha manual.

**Why this priority**: Torna as classes jogáveis e distintas, não apenas rótulos; depende dos atributos (P1) e da derivação (P2).

**Independent Test**: Iniciar uma tentativa com cada classe e verificar que passiva, 3 ativas e ultimate estão disponíveis, com custos/recargas corretos e feedback no HUD.

**Acceptance Scenarios**:

1. **Given** uma classe derivada, **When** a tentativa começa, **Then** a passiva está ativa e as 3 ativas + ultimate estão disponíveis com custos e recargas do arquivo.
2. **Given** o construtor de personagem, **When** uma classe é prevista, **Then** nome, requisitos e identidade (passiva + habilidades) são exibidos antes da confirmação.
3. **Given** uma habilidade usada, **When** o custo é pago, **Then** o efeito do kit acontece e o HUD mostra a recarga; sem recurso suficiente, a habilidade é negada com feedback.
4. **Given** uma redistribuição que troca a classe, **When** o plano é atualizado, **Then** o kit exibido muda imediatamente e a confirmação aplica o novo kit.

---

### Edge Cases

- Pool maior que 10 (meta-progressão): mais de uma classe pode ser satisfeita — regra determinística definida em requisitos.
- Distribuição com soma menor que o pool e confirmação explícita: continua válida (comportamento atual).
- Saves antigos com atributos/classes da versão anterior do sistema: nunca descartar progresso; plano incompatível inicia vazio/Aventureiro.
- Redistribuição que troca a classe: o kit precisa acompanhar sem reiniciar a tentativa antes da confirmação.
- Mana zerada: habilidades de classe que custam mana não podem ser usadas (se a mana for adotada).
- Atributo com pontos acima do pool: impossível pelo construtor e validado no save.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O sistema MUST ter exatamente sete atributos com os efeitos por ponto especificados: `vigor` (Vida, Mana), `forca` (Dano Físico), `resistencia` (Stamina, Esquiva), `fe` (Dano Sagrado), `inteligencia` (Dano Mágico), `destreza` (Velocidade de Ataque), `sorte` (Crítico).
- **FR-002**: Pontos investidos MUST aplicar os efeitos imediatamente nos stats do personagem (prévia e combate), com valores declarados em dados.
- **FR-003**: O sistema MUST ter oito classes especializadas com requisitos exatos: `barbaro` (Vigor5+Força5), `cacador` (Resistência5+Destreza5), `mago` (Int6+Des4), `paladino` (Força5+Fé5), `bardo` (Int5+Sorte5), `bruxo` (Int4+Fé4+Força2), `assassino` (Des4+For3+Int3), `necromante` (Int3+Fé3+For2+Des2); e a classe de fallback **`andarilho`** (`is_default_fallback: true`, sem requisitos), com passiva e kit próprios (versatilidade: escala com todos os atributos; +15% de recursos/experiência).
- **FR-004**: A classe MUST ser derivada automaticamente da distribuição (sem escolha manual); sem classe especializada satisfeita ⇒ `andarilho`.
- **FR-005**: Nesta fase o pool de pontos é sempre **10** (crescimento por meta-progressão fica pausado); o cenário de múltiplas classes simultâneas (pool > 10) fica fora do escopo desta fase, mantendo-se uma resolução determinística como salvaguarda (vence a classe com mais atributos exigidos; empate pela ordem de dados).
- **FR-006**: Cada classe MUST conceder o kit completo de `character_skills.json`: **passiva** + **3 habilidades ativas** + **1 ultimate**, com descrições e efeitos daquele arquivo.
- **FR-007**: Habilidades ativas e ultimate MUST ter custo de stamina e/ou mana conforme o arquivo, recarga própria (ultimate com recarga longa) e feedback no HUD; sem custo disponível, o uso é negado com aviso.
- **FR-008**: O HUD MUST exibir os recursos afetados pelos atributos (vida, stamina, mana) e as habilidades de classe (3 slots + ultimate) com estado de recarga.
- **FR-009**: O construtor MUST exibir, em tempo real, os stats resultantes por atributo, a classe derivada (nome + requisitos) e o kit da classe (passiva + habilidades).
- **FR-010**: Atributos, efeitos por ponto, classes, requisitos e habilidades MUST ser conteúdo declarativo (dados), sem exigir mudança de código para balanceamento.
- **FR-011**: Os limiares existentes (armas e ramos de habilidade) MUST ser remapeados aos novos atributos, mantendo o mecanismo de desbloqueio por limiar.
- **FR-012**: Saves anteriores MUST ser carregados sem perda; planos com atributos/classes do sistema anterior MUST iniciar de forma segura (vazio/Aventureiro) e a próxima gravação usar o novo schema se necessário.
- **FR-013**: **Mana** MUST existir como recurso novo (barra no HUD), aumentada por Vigor; habilidades de classe consomem mana e/ou stamina conforme `character_skills.json`.
- **FR-014**: Efeitos de controle e estado necessários aos kits MUST ser suportados: atordoamento, congelamento, medo, lentidão, veneno/sangramento, **provocar (aggro)**, escudo temporário e invisibilidade/inalvejável.
- **FR-015**: Sistemas de suporte exigidos pelos kits MUST ser suportados: projéteis, dano em área/cone, invocações (aliados temporários) e deslocamento (dash/teleporte/investida).
- **FR-016**: A passiva de cada classe MUST funcionar como descrita no arquivo e ser rastreável no HUD (ícone/estado), incluindo acúmulos (ex.: Sobrecarga do Mago, Almas do Necromante, Fúria do Bárbaro).

### Key Entities *(include if feature involves data)*

- **Atributo**: id, nome, efeito por ponto (stat e valor) e limiares de desbloqueio.
- **Classe**: id, nome, requisitos exatos por atributo, passiva e kit (3 ativas + ultimate) conforme `character_skills.json`.
- **Habilidade de Classe**: id/slot, nome, descrição, custo de stamina, custo de mana, recarga e efeito (ativa ou ultimate).
- **Passiva de Classe**: nome, descrição e gatilho (acúmulos/estado).
- **Plano de Personagem**: distribuição de pontos (existente), classe derivada e stats resultantes.
- **Recursos e Stats**: vida, stamina, mana, esquiva, crítico, dano físico/sagrado/mágico, velocidade de ataque.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: As 8 distribuições de referência (10 pontos) produzem exatamente as classes indicadas — teste de mesa 8/8 e automatizado; distribuições que não atendem nenhuma classe resultam em `andarilho` (fallback).
- **SC-002**: Cada um dos 7 atributos produz um efeito mensurável e observável nos stats (100% cobertos por teste automatizado).
- **SC-003**: Ao menos 80% dos jogadores identificam a classe em uso pela mecânica após uma sala de combate.
- **SC-004**: Ao menos 3 classes distintas se mostram viáveis até o chefe em playtest.
- **SC-005**: A prévia do construtor coincide com o resultado aplicado em 100% dos planos testados (stats e classe).
- **SC-006**: Nenhuma distribuição válida inicia a tentativa sem o kit da classe aplicado (ou Aventureiro explícito).
- **SC-007**: 8/8 classes especializadas com passiva + 3 ativas + ultimate implementadas e cobertas por teste (custos, recargas e efeitos base), além do kit de fallback do Andarilho.
- **SC-008**: Cada classe consegue concluir a primeira sala de combate usando seu kit (sem depender de armas específicas).

## Assumptions

- O pool base é **10 pontos** e permanece fixo nesta fase (o crescimento por meta-progressão fica pausado; o cenário multi-classe será tratado depois).
- Cada classe usa exatamente 10 pontos e nenhuma combinação de 10 satisfaz duas classes (propriedade desejada do design).
- Valores numéricos por ponto de atributo serão definidos no plano técnico (tabela inicial) e ajustados em playtest; a direção do efeito é fixa nesta especificação.
- `character_skills.json` é a fonte de verdade dos kits (passiva, 3 ativas, ultimate, custos e recargas); descrições de efeito podem ser implementadas em versão fiel ao comportamento descrito, com números ajustáveis.
- Classes não restringem o uso de armas; concedem identidade mecânica e stats.
- A identidade visual pode ser simples nesta fase (ícones/texto no HUD), sem exigir arte nova.
- Este sistema **substitui** os atributos e classes da feature 002; o construtor, limiares e persistência continuam como mecanismos.
- A árvore de habilidades existente (6 ramos) permanece; o mapeamento dos ramos aos sete atributos será refinado no plano.
- Efeitos avançados dos kits (provocar, invocações, teleporte, invisibilidade) são requisitos desta feature, mas podem ser entregues em incrementos dentro do plano/tarefas, sem reduzir o escopo final.

## Dependencies

- Construtor de personagem e derivação de classe (feature 002).
- Pipeline de efeitos/estatísticas (`PlayerStats`/`EffectPipeline`) e componentes de combate (stamina, vida, crítico).
- HUD existente (barras e feedback).
- Save versionado (migração segura).

## Out of Scope

- Novas classes além das oito listadas.
- Multiclasse simultânea.
- Arte dedicada por classe (sprites exclusivos) nesta fase.
