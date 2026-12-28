## ADDED Requirements

### Requirement: Atleta completa o próprio cadastro
O sistema SHALL levar o atleta pendente ao onboarding, exibir o que já está gravado e exigir o cadastro completo
para concluir.

#### Scenario: Primeiro acesso
- **WHEN** um atleta pendente entra
- **THEN** é levado ao onboarding com os valores do treinador

#### Scenario: Campo não tocado
- **WHEN** o treinador altera um campo que o atleta não tocou e o atleta conclui
- **THEN** vale o valor do treinador

### Requirement: Rascunho sem perda entre duas pessoas
O sistema SHALL recusar o salvamento de um rascunho alterado por outra pessoa desde a leitura.

#### Scenario: Salvamento simultâneo
- **WHEN** treinador e atleta salvam a partir da mesma leitura
- **THEN** o segundo recebe `DRAFT_CHANGED` e o primeiro permanece

### Requirement: Conclusão única pelo atleta
O sistema SHALL recusar rascunho e conclusão do próprio atleta quando o onboarding está concluído e não há
pendência.

#### Scenario: Atleta reabre
- **WHEN** ele tenta concluir de novo
- **THEN** recebe `ONBOARDING_ALREADY_COMPLETED`

### Requirement: Divergência visível ao treinador
O sistema SHALL aplicar objetivo e dias do atleta e mostrar a divergência até o treinador revisar.

#### Scenario: Revisão de um campo
- **WHEN** há duas divergências e o treinador altera só o objetivo
- **THEN** a dos dias permanece

### Requirement: Nível só do treinador
O sistema SHALL NOT mostrar nem aceitar nível do atleta.

#### Scenario: Onboarding do atleta
- **WHEN** o atleta preenche e conclui
- **THEN** o nível gravado não muda

### Requirement: Estado do convite e exclusão
O sistema SHALL mostrar o estado do convite do pendente e SHALL apagar os dados pessoais do rascunho na exclusão.

#### Scenario: Exclusão
- **WHEN** o atleta é excluído
- **THEN** o rascunho fica sem nascimento, medidas e divergências
