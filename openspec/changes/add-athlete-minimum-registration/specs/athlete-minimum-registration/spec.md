## ADDED Requirements

### Requirement: Cadastro mínimo de atleta
O sistema SHALL aceitar a criação de atleta com nome e e-mail como únicos dados pessoais obrigatórios, e
SHALL NOT gravar valor para objetivo, nível ou dias que não tenha sido informado.

#### Scenario: Criação só com nome e e-mail
- **WHEN** o treinador cria um atleta informando nome e e-mail
- **THEN** o atleta é criado sem objetivo, nível ou dias

#### Scenario: Edição não apaga o que o atleta informou
- **WHEN** um formulário aberto antes da conclusão é salvo com esses campos vazios
- **THEN** os valores gravados pelo atleta permanecem

### Requirement: Pendência de cadastro visível
O sistema SHALL marcar como pendente o atleta sem objetivo, nível ou dias, listando o que falta, e SHALL
remover a marca quando os três existirem, independentemente de quem os informou.

#### Scenario: Pendência some
- **WHEN** o treinador ou o atleta preenche o último campo faltante
- **THEN** a carteira deixa de marcar o atleta como pendente

### Requirement: Geração de plano bloqueada com cadastro pendente
O sistema SHALL recusar a geração de plano de atleta pendente com uma mensagem que lista todos os campos
faltantes.

#### Scenario: Três campos faltando
- **WHEN** o treinador gera plano para um atleta só com nome e e-mail
- **THEN** a recusa cita objetivo, nível e dias disponíveis

### Requirement: Atleta completa o próprio cadastro
O sistema SHALL levar o atleta pendente a completar o cadastro antes de ver o plano, e a conclusão SHALL
exigir objetivo, nível, dias, relógio, data de nascimento e dia do treino longo, sem sobrescrever dado existente com vazio.

#### Scenario: Primeiro acesso
- **WHEN** um atleta pendente aceita o convite e entra
- **THEN** é levado ao onboarding, preenchido com o que o treinador já informou

#### Scenario: Conclusão incompleta
- **WHEN** a conclusão chega sem nível
- **THEN** é recusada e o atleta permanece inalterado

### Requirement: Conflito entre treinador e atleta é informado
O sistema SHALL recusar a conclusão quando um dado que ela gravaria foi alterado depois da criação do
rascunho e o atleta ainda não viu o valor atual, preservando o rascunho.

#### Scenario: Edição entre dois passos
- **WHEN** o treinador muda o objetivo depois do primeiro passo e o atleta salva mais passos e conclui
- **THEN** recebe o conflito com o valor atual, e nada é sobrescrito

### Requirement: Precedência entre treinador e atleta
Em toda conclusão feita pelo atleta, o sistema SHALL manter o nível já gravado, aplicar o objetivo e os
dias do atleta e mostrar ao treinador cada divergência até que ele a revise.

#### Scenario: Nível divergente
- **WHEN** o nível gravado é iniciante e o atleta informa avançado, na primeira conclusão ou depois
- **THEN** o atleta segue iniciante e o treinador vê o que o atleta informou

#### Scenario: Edição que não revisa os três campos
- **WHEN** há divergência e o treinador salva só o nome
- **THEN** o aviso permanece

#### Scenario: Treinador confirma que viu
- **WHEN** o treinador confirma a divergência
- **THEN** o aviso some e os valores gravados não mudam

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
