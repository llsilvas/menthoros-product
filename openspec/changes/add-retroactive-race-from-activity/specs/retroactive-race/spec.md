# Spec delta: retroactive-race

## ADDED Requirements

### Requirement: Confirmar atividade fora do plano como prova

O sistema SHALL permitir que o treinador crie, a partir de uma atividade sem treino planejado vinculado, uma
prova já concluída e vinculada a essa atividade. O tempo realizado MUST vir da atividade, e a prova MUST NOT
nascer como prova-alvo.

#### Scenario: T3 — confirmação
- **GIVEN** uma atividade de 31/12 com 15,452 km em 2:04:40, sem treino planejado vinculado
- **WHEN** o treinador confirma com nome, data, terreno Rua e 15 km
- **THEN** a resposta é 201 e existe uma prova `CONCLUIDA`, com `foiRealizada = true`, `provaAlvo = false`, tipo `CORRIDA_RUA`, 15 km, tempo 2:04:40 e vínculo com a atividade

#### Scenario: T6 — dialog fechado sem confirmar
- **WHEN** o treinador abre "É uma prova?" e cancela
- **THEN** nenhuma requisição de escrita é feita e a atividade continua fora do plano

#### Scenario: T5 — distância diverge mais de 3%
- **WHEN** o treinador informa 15 km para uma atividade de 15,452 km
- **THEN** o dialog mostra a diferença para o relógio e a confirmação continua disponível

#### Scenario: Divergência dentro do limite
- **WHEN** o treinador informa 15,5 km para uma atividade de 15,452 km
- **THEN** nenhum aviso aparece

### Requirement: Plano da semana intacto

A prova criada a partir de atividade MUST NOT alterar treinos planejados, volume planejado, estado de revisão
nem sincronização com o relógio, na criação, na edição ou no cancelamento.

#### Scenario: T4 — plano aprovado
- **GIVEN** a semana da atividade tem plano `APROVADO`
- **WHEN** a prova é confirmada
- **THEN** o plano continua `APROVADO`, com os mesmos treinos e o mesmo volume planejado, e nada é enviado ao relógio

#### Scenario: N6 — semana regerada
- **GIVEN** uma prova criada a partir de atividade na semana
- **WHEN** o plano dessa semana é gerado de novo
- **THEN** nenhum treino `PROVA` é criado para ela

#### Scenario: Edição com troca de data
- **WHEN** o treinador muda a data da prova criada a partir de atividade
- **THEN** nenhum treino é inserido nem removido e a revisão não é reaberta

### Requirement: Edição da prova retroativa não afeta a temporada

A prova criada a partir de atividade MUST NOT virar prova-alvo. Sua edição MUST preservar o tempo realizado, a
marca de realizada e o status, mesmo que o pedido traga outros valores.

#### Scenario: T16 — tentativa de marcar como alvo
- **GIVEN** um atleta com prova-alvo e temporada `ACTIVE`, e uma prova criada a partir de atividade
- **WHEN** o treinador edita essa prova com `provaAlvo = true`
- **THEN** a resposta é 422, e a prova-alvo e a temporada continuam como estavam

#### Scenario: Resultado protegido
- **WHEN** o treinador altera o nome da prova e o pedido traz `foiRealizada = false`
- **THEN** o nome muda e a prova continua realizada, com o tempo da atividade

#### Scenario: T18 — confirmada no dia da corrida
- **GIVEN** a prova foi confirmada no mesmo dia da corrida
- **WHEN** o próximo plano é gerado
- **THEN** ela não aparece entre as provas por vir

### Requirement: Uma prova por atividade

O sistema SHALL recusar com 409 a confirmação quando a atividade já está vinculada a uma prova ou quando o
atleta já tem prova não cancelada na data.

#### Scenario: T7 — repetição
- **GIVEN** uma atividade já confirmada como prova
- **WHEN** outra confirmação chega para ela
- **THEN** a resposta é 409 e continua existindo uma única prova

#### Scenario: N5 — confirmações simultâneas
- **WHEN** duas confirmações da mesma atividade chegam ao mesmo tempo
- **THEN** uma recebe 201, a outra 409, e existe uma única prova

#### Scenario: Duas atividades do mesmo dia
- **WHEN** duas atividades do mesmo atleta e dia são confirmadas ao mesmo tempo
- **THEN** uma recebe 201 e a outra 409

#### Scenario: Prova cancelada libera a atividade
- **GIVEN** a prova criada a partir da atividade foi cancelada
- **WHEN** o treinador abre a semana
- **THEN** a atividade aparece fora do plano e pode ser confirmada de novo

### Requirement: Atividade elegível e acesso

Só `TECNICO` e `ADMIN` do tenant SHALL confirmar a prova. Atividade vinculada a planejado, com conciliação
pendente ou cancelada na origem MUST ser recusada com 422.

#### Scenario: N1 — atleta
- **WHEN** um `ATLETA` chama o endpoint
- **THEN** a resposta é 403

#### Scenario: N2 — outro atleta ou tenant
- **WHEN** a atividade não pertence ao atleta da URL ou é de outro tenant
- **THEN** a resposta é 404

#### Scenario: N3 e N4 — atividade não elegível
- **WHEN** a atividade tem treino planejado vinculado ou está `CANCELADO`
- **THEN** a resposta é 422 e nada é criado

#### Scenario: N10 — conciliação pendente
- **WHEN** a atividade está `AMBIGUO` ou `PENDENTE`
- **THEN** a resposta é 422 e nada é criado

### Requirement: Prova retroativa não calibra desempenho

A prova criada a partir de atividade MUST NOT entrar na inferência de pace limiar nem na projeção de prova,
mesmo que a atividade seja apagada depois. (Decidido na Q1, 2027-01-02: a calibração por prova depende de
evidência de esforço, que fica para card próprio e vale para qualquer prova.)

#### Scenario: T10 — limiar e projeção
- **GIVEN** um atleta cuja única prova realizada foi criada a partir de atividade
- **WHEN** o limiar é inferido e a projeção é calculada
- **THEN** os resultados são os mesmos de antes da confirmação

#### Scenario: N7 — atividade apagada
- **WHEN** a atividade vinculada é apagada
- **THEN** a prova permanece concluída, sem vínculo, e continua fora da inferência e da projeção
