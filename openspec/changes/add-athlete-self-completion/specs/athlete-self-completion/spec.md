## ADDED Requirements

### Requirement: Atleta completa o próprio cadastro
O sistema SHALL levar o atleta pendente ao onboarding, exibir o que já está gravado e exigir o cadastro completo
para concluir.

#### Scenario: Primeiro acesso
- **WHEN** um atleta pendente entra
- **THEN** é levado ao onboarding com os valores do treinador

#### Scenario: Campo não respondido
- **WHEN** o treinador altera um campo que o atleta não respondeu e o atleta conclui
- **THEN** vale o valor do treinador

#### Scenario: Atleta anterior à regra
- **WHEN** um atleta sem pendência conclui sem os campos novos
- **THEN** a conclusão é aceita

#### Scenario: Atleta sem lesão
- **WHEN** um atleta novo abre a etapa de saúde
- **THEN** nenhuma resposta vem marcada

#### Scenario: Maior treino recente
- **WHEN** o treinador abre o perfil
- **THEN** vê o maior treino informado ou "não informado"

#### Scenario: Limites
- **WHEN** o atleta informa nascimento futuro ou peso fora do limite
- **THEN** é recusado

### Requirement: Conclusão única
O sistema SHALL recusar salvar e concluir um onboarding já concluído.

#### Scenario: Atleta reabre
- **WHEN** ele tenta concluir de novo
- **THEN** recebe `ONBOARDING_ALREADY_COMPLETED`

### Requirement: Resposta do atleta prevalece e a divergência fica visível
O sistema SHALL aplicar objetivo e dias respondidos pelo atleta e mostrar a divergência até o treinador revisar.

#### Scenario: Revisão de um campo
- **WHEN** há duas divergências e o treinador altera só o objetivo
- **THEN** a dos dias permanece

#### Scenario: Confirmação do treinador
- **WHEN** o treinador confirma que viu
- **THEN** os avisos somem

### Requirement: Estado do convite e exclusão
O sistema SHALL mostrar o estado do convite do pendente e SHALL apagar os dados pessoais do rascunho na exclusão.

#### Scenario: Exclusão
- **WHEN** o atleta é excluído
- **THEN** o rascunho fica sem nascimento, medidas e divergências e não aceita novas escritas
