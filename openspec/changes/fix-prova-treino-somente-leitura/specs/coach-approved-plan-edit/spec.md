# Spec delta: coach-approved-plan-edit

## MODIFIED Requirements

### Requirement: Edição de treino pendente em plano aprovado

O sistema SHALL permitir que o treinador edite um treino de um plano `APROVADO` quando o treino está
pendente de execução e sua data é hoje ou futura no fuso do atleta, e SHALL recusar com 422 a edição
de treino realizado, perdido ou de dia passado, e a edição cujo resultado deixa de ser exportável ao
relógio. Com envio ao relógio em andamento, o sistema SHALL recusar com 409. O treino `PROVA`
vinculado a uma Prova é exceção: o sistema SHALL recusar sua edição com 422 em qualquer status de
plano.

#### Scenario: Treino de hoje com relógio conectado
- **WHEN** o treinador tenta editar o treino de hoje de um atleta com conexão de canal, ativa ou revogada
- **THEN** a resposta é 422 e o treino não muda

#### Scenario: Registro da edição
- **WHEN** o treinador salva a edição de um treino de plano aprovado, com ou sem motivo
- **THEN** o sistema grava o treino antes e depois, quem editou, quando e o motivo informado

#### Scenario: Treino pulado hoje pelo atleta
- **WHEN** o treinador tenta editar um treino de hoje que o atleta marcou como pulado
- **THEN** a resposta é 422 e o treino não muda

#### Scenario: Envio em andamento
- **WHEN** o treinador tenta editar um treino cujo envio ao relógio está em andamento
- **THEN** a resposta é 409 e o treino não muda

#### Scenario: Treino futuro em plano aprovado
- **WHEN** o treinador edita um treino de amanhã, sem treino realizado, num plano `APROVADO`
- **THEN** o treino é atualizado e `editedAfterApprovalAt` é preenchido

#### Scenario: Treino realizado
- **WHEN** o treinador tenta editar um treino com treino realizado vinculado num plano `APROVADO`
- **THEN** a resposta é 422 e o treino não muda

#### Scenario: Treino de dia passado
- **WHEN** o treinador tenta editar um treino de ontem num plano `APROVADO`
- **THEN** a resposta é 422 e o treino não muda

#### Scenario: Plano em revisão
- **WHEN** o treinador edita um treino de um plano `AGUARDANDO_REVISAO`
- **THEN** o comportamento é o atual: sem reenvio ao relógio e sem `editedAfterApprovalAt`

## ADDED Requirements

### Requirement: Treino da prova não é editável como treino aprovado

O treino `PROVA` vinculado a uma Prova DEVE ser informado como não editável, com motivo próprio.
Execução encerrada (realizado, perdido ou pulado) prevalece sobre esse motivo.

#### Scenario: P3 — motivo da recusa
- **GIVEN** um plano `APROVADO` com treino `PROVA` pendente vinculado
- **WHEN** o coach consulta o plano ou o perfil do atleta
- **THEN** o treino vem com `editable = false` e `editRejection = PROVA_VINCULADA`

#### Scenario: P3 — perfil com plano em revisão
- **GIVEN** um plano em revisão com treino `PROVA` vinculado
- **WHEN** o coach consulta o perfil do atleta
- **THEN** o treino da prova vem com `editable = false` e os demais continuam editáveis
