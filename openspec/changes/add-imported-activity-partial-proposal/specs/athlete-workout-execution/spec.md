## ADDED Requirements

### Requirement: Atividade importada parcial gera proposta ao atleta

A tela do treino do dia SHALL propor execução parcial, com a fração calculada, quando o treino
planejado visível de hoje está `PENDENTE`, o dia tem exatamente uma atividade de tipo compatível, ela é
importada e sem vínculo, cobre de 15% a 85% da duração prescrita e o motor de conciliação não a
vincularia. A proposta MUST NOT alterar estado.

#### Scenario: atividade cobre 60% do prescrito
- **GIVEN** um planejado de hoje `PENDENTE` de 55 min e uma única atividade importada hoje, de 33 min
- **WHEN** o atleta abre a tela do treino do dia
- **THEN** vê a proposta com a fração 0,600
- **AND** o planejado segue `PENDENTE` e a atividade sem vínculo

#### Scenario: duas atividades compatíveis no dia
- **GIVEN** um planejado de 55 min, uma atividade de 11 min e outra de 55 min no mesmo dia
- **WHEN** o atleta abre a tela
- **THEN** não há proposta

#### Scenario: casos sem proposta
- **GIVEN** cobertura abaixo de 15% ou acima de 85%, atividade de outro dia, registro manual, atividade
  vinculada, atividade que o motor vincularia, atividade triada por humano como não planejada,
  proposta já recusada, ou planejado `REALIZADO`, `CONCLUIDO`, `PARCIAL` ou `PERDIDO`
- **WHEN** o atleta abre a tela
- **THEN** não há proposta

### Requirement: Só o atleta aplica a proposta

O sistema SHALL gravar `PARCIAL` a partir da proposta somente quando o atleta confirmar. Importação,
scheduler e fechamento semanal MUST NOT aplicá-la.

#### Scenario: confirmar
- **WHEN** o atleta confirma a proposta
- **THEN** o planejado fica `PARCIAL` com a fração exibida, que passa a valer na aderência
- **AND** nenhum treino realizado é criado nem vinculado, e o volume do dia não muda

#### Scenario: atleta não age
- **GIVEN** uma atividade parcial importada e nenhuma ação do atleta
- **WHEN** rodam o scheduler e o fechamento semanal
- **THEN** o planejado não vira `PARCIAL`

#### Scenario: recusar
- **WHEN** o atleta recusa a proposta
- **THEN** o status do planejado e a atividade não mudam
- **AND** a proposta daquele planejado não reaparece

#### Scenario: a proposta mudou depois da exibição
- **GIVEN** uma proposta exibida e depois o planejado de hoje é trocado ou tem a duração alterada
- **WHEN** o atleta confirma
- **THEN** recebe erro (409 quando ainda há outra proposta, 422 quando não há) e nada vira `PARCIAL`

### Requirement: Dia com parcial confirmado não é conciliado de novo

A conciliação automática MUST NOT vincular a planejado algum uma atividade cuja data tem, para o mesmo
atleta, planejado de tipo compatível com parcial confirmado.

#### Scenario: treino vizinho compatível
- **GIVEN** um parcial confirmado e, no dia seguinte, um planejado `PENDENTE` que teria score de 0,80 ou
  mais com aquela atividade
- **WHEN** a conciliação automática roda
- **THEN** a atividade segue sem vínculo e o planejado vizinho segue `PENDENTE`

#### Scenario: cópia da mesma corrida em outra fonte
- **GIVEN** um parcial confirmado sobre o registro do FIT
- **WHEN** a cópia da mesma corrida vinda do Strava é conciliada
- **THEN** a cópia não é vinculada a planejado algum
