# Feature Specification: Plano de Personagem — atributos, desbloqueios e classes

**Feature Branch**: `002-character-plan`

**Created**: 2026-12-04

**Status**: Draft

**Input**: User description: "Então vamos lá. Primeiro, o jogo tem que começar com um character plan. No início do jogo ele tem x pontos para distribuir entre os atributos. A cada x pontos gastos em cada atributo, pode liberar novas habilidades, novas armas para serem usadas, e dependendo dos atributos selecionados, novas classes podem ser geradas — por exemplo, se ele botar x pontos em Força e x pontos em Fé, ele desbloqueia o Paladino."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Distribuir pontos no início da tentativa (Priority: P1)

No início de cada tentativa, antes de entrar na primeira sala, o jogador recebe um conjunto de pontos de atributo e um painel de "plano de personagem". Ele distribui os pontos livremente entre os atributos, vê em tempo real o que cada escolha habilita (armas, habilidades e classes) e confirma o plano para começar a tentativa.

**Why this priority**: É o primeiro contato do jogador com a build da tentativa e a base para todos os demais desbloqueios; sem esse fluxo, história 2 e 3 não existem.

**Independent Test**: Iniciar uma tentativa, alocar pontos em pelo menos dois atributos, confirmar e verificar que a tentativa começa com o plano aplicado e travado.

**Acceptance Scenarios**:

1. **Given** uma nova tentativa aguardando início, **When** o painel do plano abre, **Then** o jogador vê o saldo de pontos, todos os atributos e a lista de desbloqueios/classes previstos para a distribuição atual.
2. **Given** pontos disponíveis, **When** o jogador adiciona ou remove pontos de um atributo, **Then** o saldo restante, os desbloqueios e as classes elegíveis atualizam imediatamente, sem atraso perceptível.
3. **Given** uma distribuição válida confirmada, **When** a tentativa começa, **Then** o plano fica travado (sem redistribuição durante a tentativa) e seus efeitos estão ativos desde a primeira sala.

---

### User Story 2 - Desbloqueios por limiar de atributo (Priority: P2)

Conforme o jogador concentra pontos em um atributo, ele atinge limiares que liberam novas armas e novas habilidades para aquela tentativa. Itens ainda bloqueados aparecem com o requisito visível.

**Why this priority**: Dá sentido ao planejamento e cria o trade-off central do sistema (amplitude vs. profundidade), conectando o plano ao combate real.

**Independent Test**: Criar dois planos — um concentrado em um atributo e outro distribuído — e verificar que o primeiro habilita itens de limiar alto e o segundo não.

**Acceptance Scenarios**:

1. **Given** uma distribuição que atinge um limiar documentado de um atributo, **When** o plano é visualizado, **Then** a arma e a habilidade listadas para aquele limiar aparecem como disponíveis.
2. **Given** um limiar não atingido, **When** o item é exibido, **Then** ele aparece bloqueado, com o requisito de atributo legível.
3. **Given** uma redistribuição antes de confirmar, **When** pontos saem de um atributo abaixo de um limiar, **Then** os itens daquele limiar voltam a ficar bloqueados.

---

### User Story 3 - Classes derivadas da combinação de atributos (Priority: P3)

Combinações de atributos determinam a classe do personagem. Por exemplo: Força ≥ X **e** Fé ≥ X definem o Paladino. A classe é sempre consequência da distribuição — não há escolha manual: o painel mostra a classe resultante (e por que ela foi definida) e, se nenhuma regra for satisfeita, o personagem inicia como "Aventureiro".

**Why this priority**: É a identidade de build e o "momento uau" do sistema; depende de P1 (pontos) e conversa com P2 (itens iniciais), mas pode ser entregue depois deles.

**Independent Test**: Alocar a combinação exata do Paladino e verificar que o painel identifica o Paladino e que a tentativa começa com o bônus inicial dele.

**Acceptance Scenarios**:

1. **Given** uma distribuição que satisfaz a regra do Paladino, **When** o plano é visualizado, **Then** a classe resultante é exibida como Paladino, com requisitos e bônus inicial descritos.
2. **Given** uma classe determinada, **When** a tentativa começa, **Then** o bônus inicial da classe (arma/habilidade/atributo) está ativo e o resumo da tentativa identifica a classe.
3. **Given** uma redistribuição que muda a combinação, **When** o plano é atualizado, **Then** a classe resultante muda imediatamente e a prévia reflete a nova classe.
4. **Given** nenhuma regra de classe satisfeita, **When** a tentativa começa, **Then** o personagem inicia como "Aventureiro", sem bônus de classe.

---

### Edge Cases

- Todos os pontos em um único atributo: o plano deve continuar válido e refletir todos os limiares atingidos.
- Pontos sobrando ao confirmar: o sistema deve exigir confirmação explícita (não pode iniciar por engano com saldo).
- Duas ou mais regras de classe satisfeitas: a classe resultante é a de maior exigência total (desempate determinístico por ordem de dados) e o painel explica a escolha.
- Empate exato no limiar (pontos = limiar) conta como atingido.
- Redistribuição que troca a classe: a prévia e a confirmação refletem imediatamente a nova classe.
- Jogador sem plano salvo (primeiro acesso ou save antigo): o plano abre com distribuição zerada e preset vazio.
- Tetos: não há limite por atributo além do pool total na v1.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O sistema MUST apresentar o plano de personagem no início de cada tentativa, antes da primeira sala; o plano é recriado a cada tentativa e o último plano confirmado é oferecido como preset editável.
- **FR-002**: O sistema MUST fornecer um pool de pontos de atributo cujo tamanho é definido pela meta-progressão permanente do jogador (base inicial + ganhos), sempre visível no painel.
- **FR-003**: O jogador MUST poder adicionar e remover pontos por atributo, respeitando saldo ≥ 0 e total gasto ≤ pool.
- **FR-004**: O sistema MUST atualizar em tempo real a prévia de desbloqueios e da classe resultante a cada alteração do plano.
- **FR-005**: O jogador MUST confirmar o plano explicitamente; com pontos sobrando, a confirmação deve exigir ação adicional de confirmação.
- **FR-006**: Após a confirmação, o plano MUST ficar travado durante toda a tentativa.
- **FR-007**: Cada atributo MUST possuir limiares documentados; atingir um limiar MUST liberar exatamente os itens (armas e habilidades) associados a ele.
- **FR-008**: Armas liberadas MUST ficar selecionáveis na escolha de arma do início da tentativa; armas não liberadas MUST permanecer indisponíveis com o requisito visível.
- **FR-009**: Habilidades/ramos liberados por atributo MUST ficar disponíveis e os não liberados MUST permanecer bloqueados com o requisito visível.
- **FR-010**: O sistema MUST derivar a classe do personagem automaticamente a partir de regras declarativas de atributo mínimo (ex.: Força ≥ X e Fé ≥ X → Paladino), sem escolha manual pelo jogador.
- **FR-011**: Quando mais de uma regra de classe for satisfeita, o sistema MUST resolver deterministicamente pela maior exigência total (desempate por ordem de dados) e explicar o resultado no painel.
- **FR-012**: A classe ativa MUST conceder um bônus inicial claramente descrito (arma inicial, habilidade ou modificador de atributo) aplicado no início da tentativa; sem classe satisfeita, o personagem inicia como "Aventureiro" sem bônus.
- **FR-013**: O sistema MUST exibir, para itens bloqueados, o requisito de atributo necessário para liberá-los.
- **FR-014**: O sistema MUST oferecer o último plano confirmado como preset editável na tentativa seguinte.
- **FR-015**: Atributos, limiares, itens liberados e regras de classe MUST ser conteúdo editável por dados, sem exigir mudança de código para ajustes de balanceamento.
- **FR-016**: O plano confirmado e a classe ativa MUST ser consultáveis durante a tentativa (resumo/pausa).

### Key Entities *(include if feature involves data)*

- **Plano de Personagem**: distribuição de pontos por atributo em uma tentativa; estados "em edição" e "confirmado"; guarda a classe resultante da distribuição.
- **Atributo**: nome, descrição, valor investido no plano e lista de limiares.
- **Limiar de Atributo**: valor mínimo de pontos e itens liberados (armas e habilidades).
- **Classe**: nome, requisitos de atributo (mínimos), bônus inicial e descrição; derivada do plano.
- **Item Desbloqueável**: arma ou habilidade com requisito de atributo associado.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Um jogador novo consegue criar um plano válido e iniciar a tentativa em menos de 60 segundos, sem ajuda externa.
- **SC-002**: 100% dos limiares documentados produzem exatamente os desbloqueios previstos em teste de mesa completo (nenhum item órfão ou duplicado).
- **SC-003**: Com o pool padrão, ao menos 6 classes distintas são alcançáveis e ao menos 3 delas resultam em estilos iniciais perceptivelmente diferentes na primeira sala.
- **SC-004**: A prévia exibida antes da confirmação coincide com o resultado aplicado na tentativa em 100% dos casos testados.
- **SC-005**: Nenhuma tentativa inicia com plano inválido (saldo negativo, gasto acima do pool ou classe inválida).
- **SC-006**: Em teste com jogadores, ao menos 80% entendem por que um item está bloqueado e o que falta para liberá-lo.

## Assumptions

- Cinco atributos na v1: **Força, Destreza, Fé, Inteligência e Vigor** (nomes e quantidades ajustáveis por dados).
- Pool com base de **10 pontos** na v1, acrescido de ganhos desbloqueados pela meta-progressão permanente; o total atual é sempre exibido no plano.
- Limiares a cada **2 pontos** (2/4/6/8/10), com pelo menos um item por limiar em cada atributo.
- As 8 armas atuais e os ramos da árvore de habilidades existente serão mapeados aos atributos e limiares.
- As classes usam as fantasias já sugeridas pelo jogo (Guerreiro, Arqueiro, Bruxo, Necromante, Elemental, Paladino) e são **derivadas automaticamente** da distribuição, sem escolha manual.
- O plano é exibido antes da seleção de arma existente; o fluxo de início de tentativa é reaproveitado.
- Persistência: o último plano confirmado é salvo como preset; o plano da tentativa em andamento precisa sobreviver à troca de salas.
- Interface atual (teclado e gamepad) é suficiente; sem novos dispositivos.

## Dependencies

- Fluxo existente de início de tentativa e seleção de arma.
- Árvore de habilidades existente (ramificação por atributo).
- Sistema de salvamento de progresso permanente (tamanho do pool e preset do último plano).
- Balanceamento de armas e habilidades (os requisitos de atributo precisam ser compatíveis com o conteúdo atual).

## Out of Scope

- Classes secretas ou desbloqueadas por conquistas.
- Bônus de múltiplas classes simultâneos (a classe é única e automática).
- Re-especialização durante a tentativa.
