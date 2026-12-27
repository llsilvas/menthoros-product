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

### Requirement: Pendência de cadastro visível
O sistema SHALL marcar na carteira o atleta sem objetivo ou dias, listando o que falta.

#### Scenario: Pendência some
- **WHEN** o treinador preenche o último campo faltante
- **THEN** a carteira deixa de marcar o atleta

### Requirement: Geração bloqueada com cadastro pendente
O sistema SHALL recusar a geração do plano semanal de atleta pendente listando todos os campos faltantes.

#### Scenario: Dois campos faltando
- **WHEN** o treinador gera plano para um atleta só com nome e e-mail
- **THEN** a recusa cita objetivo e dias disponíveis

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
