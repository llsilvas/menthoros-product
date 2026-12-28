## ADDED Requirements

### Requirement: Cadastro mínimo de atleta
O sistema SHALL criar atleta com nome e e-mail como únicos dados pessoais obrigatórios, SHALL NOT inventar
objetivo nem dias, e SHALL gravar o nível Iniciante quando não informado.

#### Scenario: Criação só com nome e e-mail
- **WHEN** o treinador cria um atleta informando nome e e-mail, sem marcar lesão
- **THEN** o atleta é criado sem objetivo nem dias, com nível iniciante

#### Scenario: Criação sem e-mail
- **WHEN** a criação chega sem e-mail
- **THEN** é recusada

#### Scenario: Edição de um campo
- **WHEN** o treinador salva só o objetivo de um atleta mínimo
- **THEN** o envio contém só o objetivo e o nome, sem exigir os demais

### Requirement: Cadastro pendente não recebe treino
O sistema SHALL NOT gerar plano semanal para atleta criado sob esta regra enquanto ele não tiver completado o
cadastro, e SHALL informar o que falta.

#### Scenario: Geração em lote
- **WHEN** o lote inclui três ou mais pendentes e outros completos
- **THEN** cada pendente recebe o motivo com o que falta e os completos são gerados

#### Scenario: Atleta anterior à regra
- **WHEN** um atleta já existente está com o cadastro incompleto
- **THEN** recebe o aviso na carteira e a geração funciona como antes

### Requirement: Cadastro completo uma única vez
O sistema SHALL encerrar a pendência quando os sete campos estiverem preenchidos e o atleta concluir o onboarding
ou o treinador liberar, e SHALL NOT reabri-la.

#### Scenario: Liberação pelo treinador
- **WHEN** os campos estão preenchidos e o treinador libera respondendo sobre lesão
- **THEN** o atleta pode receber plano

#### Scenario: Campos preenchidos depois do onboarding
- **WHEN** o atleta concluiu o onboarding e o treinador completa o último campo
- **THEN** a pendência se encerra

#### Scenario: Liberação com campo faltando
- **WHEN** o treinador libera sem o peso
- **THEN** a liberação é recusada citando o peso

#### Scenario: Lesão ativa
- **WHEN** o atleta tem lesão registrada e o treinador libera respondendo que não há
- **THEN** o registro de lesão permanece

#### Scenario: Lesão informada depois de o atleta concluir
- **WHEN** o atleta deixa de ser pendente e o treinador, na tela antiga, libera informando lesão
- **THEN** a lesão é gravada

### Requirement: Onboarding é do atleta
O sistema SHALL aceitar escrita no onboarding somente do próprio atleta, SHALL exigir a resposta sobre lesão do
atleta pendente e SHALL NOT apagar dados gravados com valores vazios.

#### Scenario: Treinador tenta concluir
- **WHEN** um treinador salva ou conclui o onboarding de um atleta
- **THEN** recebe 403

#### Scenario: Conclusão sem resposta de lesão
- **WHEN** o atleta pendente conclui sem responder sobre lesão
- **THEN** é recusada

#### Scenario: Nível preservado
- **WHEN** o atleta conclui o onboarding
- **THEN** o nível definido pelo treinador não muda

### Requirement: Dados ausentes são legíveis
As telas e o cálculo de carga SHALL funcionar com atleta sem os dados opcionais.

#### Scenario: Atleta mínimo
- **WHEN** carteira e perfil de um atleta só com nome e e-mail são abertos
- **THEN** os campos vazios aparecem como não informados e nada falha
