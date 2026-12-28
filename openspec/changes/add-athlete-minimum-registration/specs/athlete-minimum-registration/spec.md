## ADDED Requirements

### Requirement: Cadastro mínimo de atleta
O sistema SHALL criar atleta com nome e e-mail como únicos dados pessoais obrigatórios, SHALL NOT inventar
objetivo nem dias, e SHALL gravar o nível Iniciante quando não informado.

#### Scenario: Criação só com nome e e-mail
- **WHEN** o treinador cria um atleta informando nome e e-mail
- **THEN** o atleta é criado sem objetivo nem dias, com nível iniciante

#### Scenario: Criação sem e-mail
- **WHEN** a criação chega sem e-mail
- **THEN** é recusada

### Requirement: Cadastro pendente não recebe treino
O sistema SHALL NOT gerar plano semanal para atleta criado sob esta regra enquanto faltar objetivo, dias,
nascimento, sexo, peso, altura, dia do treino longo ou a conclusão do onboarding, e SHALL informar o que falta.

#### Scenario: Geração em lote
- **WHEN** o lote inclui atletas pendentes e completos
- **THEN** cada pendente recebe o motivo com o que falta e os completos são gerados

#### Scenario: Onboarding concluído pelo treinador
- **WHEN** os campos estão preenchidos e o treinador conclui o onboarding no lugar do atleta
- **THEN** o atleta pode receber plano

#### Scenario: Atleta anterior à regra
- **WHEN** um atleta já existente está com o cadastro incompleto
- **THEN** recebe o aviso na carteira e a geração funciona como antes

### Requirement: Dados ausentes são legíveis
As telas e o cálculo de carga SHALL funcionar com atleta sem os dados opcionais.

#### Scenario: Atleta mínimo
- **WHEN** carteira e perfil de um atleta só com nome e e-mail são abertos
- **THEN** os campos vazios aparecem como não informados e nada falha

### Requirement: Conclusão de onboarding não apaga
A conclusão do onboarding SHALL NOT substituir objetivo, nível, dias ou volume gravados por vazio.

#### Scenario: Rascunho sem objetivo
- **WHEN** a conclusão chega com o rascunho sem objetivo
- **THEN** o objetivo gravado permanece
