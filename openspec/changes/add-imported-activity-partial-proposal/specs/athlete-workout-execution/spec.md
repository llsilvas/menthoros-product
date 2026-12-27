## ADDED Requirements

### Requirement: Atividade importada parcial gera proposta ao atleta

A tela do treino do dia SHALL propor execução parcial, com a fração calculada, quando uma atividade
importada de hoje, compatível e sem vínculo, cobre de 15% a 85% do treino planejado visível e
`PENDENTE`, e o motor de conciliação não a vincularia sozinho. A proposta MUST NOT alterar estado.

#### Scenario: atividade cobre 60% do prescrito
- **GIVEN** um planejado de hoje `PENDENTE` de 55 min e uma atividade importada hoje de 33 min
- **WHEN** o atleta abre a tela do treino do dia
- **THEN** vê a proposta com a fração 0,600
- **AND** o planejado segue `PENDENTE` e a atividade sem vínculo

#### Scenario: casos sem proposta
- **GIVEN** cobertura abaixo de 15% ou acima de 85%, atividade de outro dia, registro manual, atividade vinculada ou com score de 0,80 ou mais,
  atividade triada por humano como não planejada, ou planejado `REALIZADO`, `CONCLUIDO`, `PARCIAL` ou
  `PERDIDO`
- **WHEN** o atleta abre a tela
- **THEN** não há proposta

### Requirement: Só o atleta aplica a proposta

O sistema SHALL gravar `PARCIAL` a partir da proposta somente quando o atleta confirmar. Importação,
scheduler e fechamento semanal MUST NOT aplicá-la.

#### Scenario: confirmar
- **WHEN** o atleta confirma a proposta
- **THEN** o planejado fica `PARCIAL` com a fração exibida, que passa a valer na aderência
- **AND** nenhum treino realizado é criado nem vinculado, e o volume do dia não muda

#### Scenario: atleta não abre o app
- **GIVEN** uma atividade parcial importada e nenhuma ação do atleta
- **WHEN** rodam o scheduler e o fechamento semanal
- **THEN** o planejado não vira `PARCIAL`

#### Scenario: recusar
- **WHEN** o atleta recusa a proposta
- **THEN** planejado e atividade não mudam de estado
- **AND** a proposta daquela atividade, ou de cópia dela, não reaparece

#### Scenario: o planejado mudou depois da exibição
- **GIVEN** uma proposta exibida e o treinador troca o planejado de hoje
- **WHEN** o atleta confirma
- **THEN** recebe conflito e nenhum planejado vira `PARCIAL`

### Requirement: Atividade do parcial confirmado não é reconciliada de novo

A conciliação automática MUST NOT vincular a planejado algum uma atividade cujo parcial foi confirmado.

#### Scenario: treino vizinho compatível
- **GIVEN** um parcial confirmado e, no dia seguinte, um planejado `PENDENTE` que teria score de 0,80 ou
  mais com aquela atividade
- **WHEN** o scheduler diário roda
- **THEN** a atividade segue sem vínculo e o planejado vizinho segue `PENDENTE`

#### Scenario: conciliação que leu antes da confirmação
- **GIVEN** uma conciliação que carregou a atividade antes de o atleta confirmar
- **WHEN** ela tenta gravar o vínculo depois
- **THEN** a atividade segue sem vínculo

#### Scenario: cópia da mesma corrida em outra fonte
- **GIVEN** um parcial confirmado sobre o registro do FIT
- **WHEN** a cópia do Strava da mesma corrida é conciliada
- **THEN** a cópia não é vinculada a planejado algum
