# Feature Specification: RogueSouls — Roguelike Souls-like com Árvore de Habilidades

**Feature Branch**: `001-roguelike-souls-combat`

**Created**: 2026-12-03

**Status**: Draft

**Input**: User description: "Nesse projeto, tem o inicio de um jogo usando godot 4.7.2 quero criar um jogo roguelike estilo hades 2, mas com combate e mecanicas de souls like, aonde o combate seja dificil, e tenha uma extensa arvore de habilidades, permitindo criar varias builds, e armas, necromante, magos elementais, guerreiros, arqueiros, bruxos, paladinos, etc..."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Combate souls-like difícil e responsivo (Priority: P1)

O jogador entra em uma arena e enfrenta inimigos usando um combate de stamina: ataques leves em combo, ataques pesados, esquiva com janela de invencibilidade e bloqueio. Inimigos atacam com telegrafia clara (wind-ups legíveis), o dano é alto e as curas são limitadas por tentativa. O jogador morre, aprende o padrão do inimigo e tenta de novo.

**Why this priority**: Sem um núcleo de combate divertido, difícil e responsivo, nada mais do jogo importa. É a base sobre a qual runs, habilidades e armas se apoiam.

**Independent Test**: Pode ser testado sozinho em uma arena com 2-3 tipos de inimigo: o jogador consegue atacar, esquivar, bloquear, morrer e reiniciar, sentindo o peso souls-like do combate.

**Acceptance Scenarios**:

1. **Given** o jogador com barra de stamina cheia, **When** executa um ataque leve, **Then** o ataque consome stamina, causa dano no inimigo e encadeia em um combo de 3 golpes.
2. **Given** o jogador com stamina baixa, **When** tenta atacar ou esquivar, **Then** a ação é negada/recusada até a stamina regenerar, punindo o uso excessivo.
3. **Given** um inimigo iniciando um ataque telegrafado, **When** o jogador esquiva dentro da janela de invencibilidade, **Then** o ataque passa sem causar dano.
4. **Given** o jogador bloqueando com arma com escudo, **When** um inimigo ataca de frente, **Then** parte do dano é reduzida pelo bloqueio, mas a stamina é consumida; se a stamina zerar durante o bloqueio, o jogador fica vulnerável.
5. **Given** o jogador enfrentando um inimigo padrão, **When** recebe 3-4 golpes bem-sucedidos, **Then** morre, encerrando a tentativa atual.
6. **Given** o jogador derrotado, **When** a tela de derrota aparece, **Then** ele pode reiniciar uma nova tentativa em menos de 10 segundos.

---

### User Story 2 - Laço roguelike de tentativas estilo Hades 2 (Priority: P2)

O jogador inicia uma tentativa (run), percorre salas ligadas por caminhos, escolhe entre rotas com recompensas diferentes, derrota inimigos e chefes de área e avança até o chefe final da tentativa. Ao morrer, a tentativa termina e ele volta ao início, mantendo o que acumulou permanentemente. Cada tentativa apresenta uma sequência e layout de salas diferente.

**Why this priority**: É o loop central de rejugabilidade do roguelike: sem runs procedurais e consequência de morte, não há jogabilidade repetível.

**Independent Test**: Pode ser testado completando 3 tentativas seguidas e verificando que o layout/sequência de salas muda, que a morte encerra a tentativa e que a progressão permanente é preservada.

**Acceptance Scenarios**:

1. **Given** uma nova tentativa iniciada, **When** o jogador avança pelas salas, **Then** o caminho apresenta escolhas de rota com recompensas distintas (habilidade, moeda, aumento de atributo).
2. **Given** duas tentativas consecutivas, **When** o jogador inicia a segunda, **Then** a sequência e o layout das salas são diferentes da primeira.
3. **Given** o jogador morto no meio de uma tentativa, **When** ele confirma o reinício, **Then** a tentativa atual é perdida e uma nova começa do zero em menos de 10 segundos, com a progressão permanente intacta.
4. **Given** o jogador completando todas as salas de uma área, **When** alcança o portão do chefe, **Then** enfrenta um chefe com múltiplas fases e padrões aprendíveis.
5. **Given** o jogo encerrado no meio de uma tentativa (entre salas), **When** o jogador volta ao jogo, **Then** sua posição e progresso são restaurados.

---

### User Story 3 - Árvore de habilidades extensa e criação de builds (Priority: P3)

O jogador acumula pontos de habilidade ao derrotar inimigos e completar salas. Com esses pontos, desbloqueia nós numa árvore de habilidades ampla, organizada em ramos temáticos (necromante, magos elementais, guerreiro, arqueiro, bruxo, paladino, entre outros). Cada nó modifica o gameplay de forma concreta (invocar mortos-vivos, encantar arma com fogo, escudo sagrado, flechas explosivas...). Ao final de cada tentativa — ou entre tentativas — o jogador pode reorganizar os pontos para experimentar builds diferentes.

**Why this priority**: A extensa árvore de habilidades é o diferencial pedido pelo usuário para criar várias builds e dar longevidade ao jogo.

**Independent Test**: Pode ser testando desbloqueando nós em ramos diferentes e verificando efeitos distintos no combate, além de refazer o investimento (respec) e montar uma build alternativa funcional.

**Acceptance Scenarios**:

1. **Given** pontos de habilidade disponíveis, **When** o jogador desbloqueia um nó com pré-requisito não atendido, **Then** o desbloqueio é negado e a interface mostra o caminho necessário.
2. **Given** um nó do ramo "necromante" desbloqueado, **When** o jogador entra em combate, **Then** o efeito da habilidade (ex.: invocação de aliado morto-vivo) está ativo e visível.
3. **Given** uma build investida em um ramo, **When** o jogador refaz o investimento entre tentativas, **Then** todos os pontos são devolvidos integralmente e podem ser realocados sem custo.
4. **Given** a árvore completa, **When** o jogador percorre-a, **Then** existem ao menos 60 nós distribuídos em ao menos 6 ramos temáticos jogáveis.
5. **Given** duas builds diferentes (ex.: arqueiro explosivo vs. paladino tanque), **When** ambas enfrentam a mesma área, **Then** o estilo de jogo resultante é claramente distinto e ambas são viáveis para progredir.

---

### User Story 4 - Variedade de armas e estilos de combate (Priority: P4)

O jogador escolhe uma arma antes de iniciar a tentativa. Existem várias armas em diferentes categorias — corpo a corpo rápida, corpo a corpo pesada, à distância (arco) e mágica (cajado/foco) — cada uma com moveset, velocidade, alcance e custos próprios. A escolha de arma define o estilo de combate e influencia quais ramos da árvore de habilidades entram em sinergia.

**Why this priority**: Armas diversificadas multiplicam a jogabilidade e são o segundo pilar de build variety, depois da árvore de habilidades.

**Independent Test**: Pode ser testado jogando a mesma área com armas de categorias diferentes e verificando movesets, alcance e balanceamento distintos, e a sinergia com ramos da árvore.

**Acceptance Scenarios**:

1. **Given** a tela de seleção antes da tentativa, **When** o jogador escolhe uma arma, **Then** ela define os ataques leves/pesados, alcance, velocidade e consumo de stamina próprios.
2. **Given** armas de categorias distintas, **When** comparadas na mesma área, **Then** cada uma exige uma abordagem tática diferente (ex.: espada longa mantém distância; machado pesado abre janelas de golpe; arco mantém o inimigo à distância; cajado gasta recursos mágicos).
3. **Given** o arsenal completo, **When** o jogador revisa as opções, **Then** existem ao menos 8 armas em ao menos 4 categorias.
4. **Given** uma arma escolhida, **When** o jogador investe em um ramo da árvore em sinergia com ela, **Then** os bônus combinam de forma proporcionalmente vantajosa frente a um ramo sem sinergia.

---

### User Story 5 - Meta-progressão e persistência entre sessões (Priority: P5)

O que o jogador desbloqueia permanentemente (nós de árvore, armas, melhorias) persiste entre sessões. Ao voltar ao jogo dias depois, sua build, moeda permanente e desbloqueios estão intactos, e ele retoma rapidamente onde parou.

**Why this priority**: Sem persistência, a sensação de progresso do roguelike se perde; é essencial para a experiência completa, mas depende dos sistemas anteriores.

**Independent Test**: Pode ser testando jogando, fechando o jogo, reabrindo e verificando que tudo foi preservado.

**Acceptance Scenarios**:

1. **Given** desbloqueios e moeda obtidos, **When** o jogador fecha e reabre o jogo, **Then** todos os desbloqueios, pontos e moeda permanecem exatamente como estavam.
2. **Given** uma tentativa em andamento entre salas, **When** o jogador fecha o jogo e volta, **Then** ele retoma na última sala concluída.
3. **Given** o jogo jogado com controle de teclado/mouse ou gamepad, **When** o jogador troca de dispositivo de entrada, **Then** ambos funcionam em todas as telas do jogo.

---

### Edge Cases

- O jogador fecha o jogo no meio de uma sala de combate: o que é preservado? (Resposta esperada: o combate em andamento é perdido; a salvação ocorre ao concluir a sala — ver FR-017.)
- O jogador tem todos os nós da árvore desbloqueados: para onde vão os pontos excedentes? (Resposta esperada: pontos excedentes podem ser acumulados ou convertidos em uma moeda de prestígio — ver FR-012.)
- O jogador zerar a tentativa (derrotar o chefe final) com vida mínima: a recompensa é concedida integralmente?
- Stamina zerada exatamente no momento de um ataque de chefe: o jogador fica travado em animação e leva o golpe (punição clássica souls-like)?
- Dois efeitos de habilidade tentam aplicar o mesmo status no inimigo: qual prevalece? (Regra: efeitos do mesmo tipo empilham dano, mas o controle de dano (stagger/interrupção) se limita a uma aplicação por vez — ver FR-013.)
- O jogador morre instantaneamente por dano de área após invocar um aliado necromante: a invocação é perdida com a morte ou persiste na tentativa?
- O save está corrompido ou incompatível com uma versão anterior: o jogo deve avisar e permitir recomeçar sem travar.
- O jogador tenta iniciar uma tentativa sem nenhuma arma desbloqueada: uma arma padrão inicial é sempre disponível.

## Requirements *(mandatory)*

### Functional Requirements

**Combate souls-like (base)**

- **FR-001**: O combate DEVE ser governado por uma barra de stamina que consome ações (ataques leves/pesados, esquiva, bloqueio em movimento) e regenera quando o jogador para de agir.
- **FR-002**: O jogador DEVE ter uma esquiva (rolamento) com janela de invencibilidade temporária, com custo de stamina e recuperação (recovery) que impede uso infinito.
- **FR-003**: Armas com escudo DEVEM permitir bloqueio frontal que reduz dano em troca de stamina; zerar a stamina durante o bloqueio DEVE deixar o jogador vulnerável (guard break).
- **FR-004**: Todo ataque do jogador DEVE ter animação com fases claras (startup, hitbox ativa, recovery), permitindo punição quando usado de forma imprudente.
- **FR-005**: Inimigos DEVEM atacar com telegrafia legível (wind-up perceptível) antes de causar dano, tornando o aprendizado de padrões viável.
- **FR-006**: O equilíbrio DEVE ser difícil no estilo souls-like: inimigos padrão matam o jogador em poucos golpes bem-sucedidos e as curas são limitadas por tentativa (ex.: 3 usos de frasco).
- **FR-007**: Os chefes DEVEM ter múltiplas fases e padrões de ataque aprendíveis, com dificuldade superior aos inimigos comuns.
- **FR-008**: O combate DEVE suportar feedback claro de dano: indicação visual/sonora de acerto, dano recebido pelo jogador e dano causado ao inimigo (barra de vida).

**Laço roguelike**

- **FR-009**: Cada tentativa DEVE ser composta por salas ligadas em mapa com escolha de caminho, sendo algumas salas de combate e outras de recompensa.
- **FR-010**: A sequência e o layout de salas DEVE mudar a cada tentativa (geração procedural), garantindo replayabilidade.
- **FR-011**: A morte do jogador DEVE encerrar a tentativa imediatamente, preservando apenas a progressão permanente, e permitir reiniciar nova tentativa em menos de 10 segundos.

**Árvore de habilidades e builds**

- **FR-012**: O sistema DEVE conceder pontos de habilidade por atividade em combate (derrotar inimigos, completar salas, derrotar chefes) que persistem entre tentativas e sessões; pontos excedentes ao limite da árvore DEVEM ser acumuláveis ou convertíveis em moeda de prestígio.
- **FR-013**: A árvore de habilidades DEVE conter ao menos 60 nós distribuídos em ao menos 6 ramos temáticos jogáveis: necromante, mago elemental, guerreiro, arqueiro, bruxo e paladino (podendo incluir outros).
- **FR-014**: Nós da árvore DEVEM ter pré-requisitos encadeados, e o desbloqueio DEVE ser negado enquanto os pré-requisitos não estiverem atendidos.
- **FR-015**: Cada nó desbloqueado DEVE alterar o gameplay de forma concreta e observável em combate (dano elemental, invocação, projéteis, defesa sagrada, etc.), não apenas números abstratos de menu.
- **FR-016**: O jogador DEVE poder refazer o investimento (respec) da árvore entre tentativas, recebendo 100% dos pontos de volta, para experimentar builds diferentes.
- **FR-017**: O progresso DEVE ser salvo automaticamente ao concluir cada sala; fechar o jogo entre salas DEVE permitir retomar na última sala concluída.

**Armas**

- **FR-018**: O jogador DEVE escolher uma arma antes de iniciar a tentativa, dentre ao menos 8 armas em ao menos 4 categorias (corpo a corpo rápida, corpo a corpo pesada, à distância, mágica).
- **FR-019**: Cada arma DEVE ter moveset, velocidade, alcance, dano e custo de stamina próprios, exigindo abordagem tática distinta.
- **FR-020**: Armas e ramos da árvore DEVEM ter sinergias explícitas (ex.: arco com ramo arqueiro, cajado com ramo elemental, escudo com ramo paladino), premiando combinações coerentes de build.

**Interface e controles**

- **FR-021**: A interface DEVE exibir de forma permanente e legível: vida, stamina, recursos da arma/magia e itens de cura disponíveis.
- **FR-022**: A árvore de habilidades DEVE ser navegável com visualização clara de pré-requisitos, efeitos de cada nó e pontos disponíveis.
- **FR-023**: O jogo DEVE suportar teclado/mouse e gamepad em todas as telas, incluindo combate e menus.
- **FR-024**: O jogo DEVE oferecer opções básicas de configuração (volume, sensibilidade/controles) persistidas entre sessões.

### Key Entities

- **Jogador/Build**: O herói da tentativa; combina atributos, arma equipada e nós de habilidade desbloqueados. Atributos: vida, stamina, recursos mágicos, moeda permanente, pontos disponíveis.
- **Tentativa (Run)**: Uma partida iniciada do zero até a morte ou vitória; contém o mapa de salas, o progresso dentro dela e as recompensas obtidas. Encerrada por morte ou conclusão.
- **Sala**: Unidade do mapa da tentativa; pode ser de combate, recompensa ou chefe; concluída libera a salvação e a escolha de rota seguinte.
- **Inimigo/Chefe**: Adversário com padrões de ataque telegrafados, vida e dano próprios; chefes têm múltiplas fases. Pertencem a áreas/biomas da tentativa.
- **Arma**: Item escolhido antes da tentativa; define moveset, categoria, estatísticas e sinergias com ramos da árvore.
- **Nó de Habilidade**: Elemento da árvore permanente; possui ramo temático, pré-requisito, custo em pontos e efeito observável em combate.
- **Ramo temático**: Linha da árvore (necromante, elemental, guerreiro, arqueiro, bruxo, paladino...) que define o estilo de build.
- **Progressão permanente**: Saldo persistente entre tentativas e sessões: pontos investidos, nós desbloqueados, armas desbloqueadas, moeda permanente.
- **Estado salvo (Save)**: Registro persistente do progresso permanente e da última sala concluída.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Jogadores conseguem completar uma tentativa inteira (início até o chefe final) em 20-45 minutos, mantendo a tensão de dificuldade alta.
- **SC-002**: Em teste de jogabilidade, novatos derrotam o primeiro chefe em até 10 tentativas, demonstrando dificuldade com curva de aprendizado justa (não frustrante ao ponto de abandono).
- **SC-003**: 100% das tentativas apresentam sequência/layout de salas diferente das anteriores, verificado em amostra de 50 tentativas consecutivas.
- **SC-004**: A morte leva a uma nova tentativa em menos de 10 segundos, sem menus intermediários demorados.
- **SC-005**: Em teste com 20 jogadores, ao menos 10 builds distintas (combinações únicas de arma + ramo principal da árvore) são criadas espontaneamente, e pelo menos 6 delas conseguem chegar ao chefe final.
- **SC-006**: 100% dos nós da árvore de habilidades são usados por ao menos um jogador em teste, ou possuem justificativa documentada de exclusão (viés de balanceamento).
- **SC-007**: Ao menos 90% dos jogadores em pesquisa pós-sessão classificam o controle do combate como "responsivo" (ações respondem imediatamente aos inputs).
- **SC-008**: O jogo permanece estável e jogável durante combates com ao menos 8 inimigos simultâneos na tela, sem travamentos nem perda perceptível de fluidez.
- **SC-009**: 100% do progresso (build, desbloqueios, armas) sobrevive a fechar e reabrir o jogo, verificado em teste de 10 ciclos de sessão.

## Assumptions

- **Visão geral**: O projeto atual está em estágio inicial; este escopo descreve a fundação jogável completa do jogo (vertical slice evoluindo para produto), não um sistema isolado.
- **Perspectiva**: Jogo **2D** (Node2D/física 2D) com **câmera e projeção isométrica 2:1** estilo Hades 2, com mecânicas souls-like adaptadas a essa perspectiva (esquiva, stamina, bloqueio, telegrafia).
- **Jogador único**: Multijogador (cooperativo ou competitivo) está fora de escopo para esta fase.
- **Plataforma**: PC (Windows) como plataforma alvo inicial, com suporte a teclado/mouse e gamepad; consoles e mobile fora de escopo.
- **Escopo de conteúdo v1**: Ao menos 2 áreas/biomas com chefe cada, chefe final da tentativa, ao menos 10 tipos de inimigo, 8 armas, árvore com 60+ nós — quantidades podem crescer sem alterar a especificação.
- **Profundidade narrativa**: História/lore apenas como enfeite atmosférico; sem campanha narrativa ramificada nesta fase.
- **Arte e áudio**: Assets provisórios (bloco de forma/greybox) são aceitáveis para validação do gameplay; polimento artístico é escopo separado.
- **Idioma**: Interface e textos em português brasileiro nesta fase.
- **Save por sala**: A granularidade de salvamento é por sala concluída (não durante combate), equilibrando conveniência e integridade do loop de morte.
- **Respec gratuito**: Refazer o investimento da árvore é gratuito entre tentativas, priorizando experimentação de builds sobre punição de escolha.
