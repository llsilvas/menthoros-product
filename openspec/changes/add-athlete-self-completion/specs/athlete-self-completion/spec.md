## ADDED Requirements

### Requirement: Cadastro mínimo de atleta
O sistema SHALL aceitar a criação de atleta com nome e e-mail como únicos dados pessoais obrigatórios, e
SHALL NOT gravar valor para objetivo ou dias que não tenha sido informado. O nível não informado SHALL ser
Iniciante.

#### Scenario: Criação só com nome e e-mail
- **WHEN** o treinador cria um atleta informando nome e e-mail
- **THEN** o atleta é criado sem objetivo nem dias, com nível iniciante

#### Scenario: Edição não apaga o que o atleta informou
- **WHEN** um formulário aberto antes da conclusão é salvo com esses campos vazios
- **THEN** os valores gravados pelo atleta permanecem

### Requirement: Pendência de cadastro visível
O sistema SHALL marcar como pendente o atleta sem objetivo ou dias, listando o que falta, e SHALL
remover a marca quando os dois existirem, independentemente de quem os informou.

#### Scenario: Pendência some
- **WHEN** o treinador ou o atleta preenche o último campo faltante
- **THEN** a carteira deixa de marcar o atleta como pendente

### Requirement: Geração de plano bloqueada com cadastro pendente
O sistema SHALL recusar a geração de plano de atleta pendente com uma mensagem que lista todos os campos
faltantes.

#### Scenario: Dois campos faltando
- **WHEN** o treinador gera plano para um atleta só com nome e e-mail
- **THEN** a recusa cita objetivo e dias disponíveis

### Requirement: Atleta completa o próprio cadastro
O sistema SHALL levar o atleta pendente a completar o cadastro antes de ver o plano, e a conclusão SHALL
exigir objetivo, dias, relógio, data de nascimento e dia do treino longo, sem sobrescrever dado existente com vazio.

#### Scenario: Primeiro acesso
- **WHEN** um atleta pendente aceita o convite e entra
- **THEN** é levado ao onboarding, preenchido com o que o treinador já informou

#### Scenario: Conclusão incompleta
- **WHEN** a conclusão chega sem objetivo
- **THEN** é recusada e o atleta permanece inalterado

### Requirement: Conflito entre treinador e atleta é informado
O sistema SHALL recusar a conclusão quando um dado que ela gravaria difere do que era conhecido no primeiro
salvamento do rascunho e quem conclui ainda não viu o valor atual, preservando o rascunho.

#### Scenario: Edição entre dois passos
- **WHEN** o treinador muda o objetivo depois do primeiro passo e o atleta salva mais passos e conclui
- **THEN** recebe o conflito com o valor atual, e nada é sobrescrito

#### Scenario: Rascunho retomado
- **WHEN** o treinador muda o objetivo depois do primeiro salvamento e o atleta retoma o rascunho e conclui
- **THEN** recebe o conflito

#### Scenario: Rascunho começado pelo treinador
- **WHEN** o treinador salva o rascunho como proxy, depois muda o objetivo do atleta, e o atleta conclui
- **THEN** recebe o conflito

### Requirement: Onboarding concluído não se refaz
O sistema SHALL recusar rascunho e conclusão do próprio atleta quando o onboarding já está concluído e não há
pendência.

#### Scenario: Atleta reabre o onboarding
- **WHEN** um atleta com onboarding concluído tenta salvar ou concluir
- **THEN** recebe 409 `ONBOARDING_ALREADY_COMPLETED` e nada é gravado

### Requirement: Nível definido só pelo treinador
O sistema SHALL mostrar e permitir definir o nível apenas ao treinador, e SHALL mostrar a ele o maior
treino recente informado pelo atleta.

#### Scenario: Onboarding do atleta
- **WHEN** o atleta preenche e conclui o onboarding
- **THEN** não vê nem informa nível, e o nível gravado não muda

### Requirement: Divergência visível ao treinador
Quando o atleta concluir com objetivo ou dias diferentes de um valor já gravado, o sistema SHALL aplicar os do
atleta e mostrar a divergência até o treinador revisá-la.

#### Scenario: Edição que não revisa os campos
- **WHEN** há divergência e o treinador salva só o nome
- **THEN** o aviso permanece

#### Scenario: Revisão de um dos campos
- **WHEN** há divergência de objetivo e de dias e o treinador muda só o objetivo
- **THEN** o aviso dos dias permanece

### Requirement: Estado do convite na pendência
O sistema SHALL mostrar na carteira, para cada atleta pendente, se não foi convidado, se o aceite está
pendente, se o convite expirou ou se falta o preenchimento.

#### Scenario: Convite expirado
- **WHEN** o convite aberto de um atleta pendente passou da validade
- **THEN** a carteira o mostra como expirado

### Requirement: Dados ausentes são legíveis
As telas e cálculos SHALL funcionar com atleta sem os dados opcionais, exibindo a ausência.

#### Scenario: Atleta mínimo
- **WHEN** carteira e perfil de um atleta só com nome e e-mail são abertos
- **THEN** os campos vazios aparecem como não informados e nada falha
