# Spec delta: prova-crud

> Capability: o treino planejado `PROVA` é espelho do registro da Prova.
> Change: `fix-prova-treino-somente-leitura`.

## ADDED Requirements

### Requirement: O treino PROVA é somente leitura na API de treinos

A API de treinos planejados NÃO DEVE permitir editar, mover ou excluir um treino `PROVA` vinculado a
uma Prova, em qualquer status de plano.

#### Scenario: P1 — PATCH em treino PROVA
- **GIVEN** um treino `PROVA` vinculado
- **WHEN** o coach envia PATCH
- **THEN** a API responde 422 apontando o cadastro da Prova
- **AND** treino e volume ficam inalterados

#### Scenario: P2 — exclusão de treino PROVA
- **GIVEN** um treino `PROVA` vinculado
- **WHEN** o coach tenta excluir o treino
- **THEN** a API responde 422
- **AND** o treino e a Prova permanecem

### Requirement: A tela leva o treinador à Prova

Na revisão do plano e na semana vigente do perfil, o treino `PROVA` vinculado NÃO DEVE oferecer
edição nem exclusão e DEVE oferecer a edição da Prova do atleta sem sair da tela.

#### Scenario: P4/P5 — editar a prova a partir do card
- **GIVEN** um plano com treino `PROVA` vinculado
- **WHEN** o treinador aciona "Editar prova", salva e fecha o diálogo
- **THEN** o card mostra os valores novos

### Requirement: Alteração da Prova chega ao relógio

Alterar a Prova sem trocar a data, em plano `APROVADO`, DEVE atualizar o treino pendente vinculado e,
com canal conectado, data ainda editável e mudança no que o relógio recebe, reenviá-lo. O tempo
objetivo não é enviado ao relógio.

#### Scenario: P6 — reenvio
- **GIVEN** um plano `APROVADO` com treino `PROVA` pendente em dia futuro e canal conectado
- **WHEN** a distância da Prova é alterada
- **THEN** o treino reflete a nova distância
- **AND** o treino é reenviado ao relógio

#### Scenario: P7 — nada mudou ou fora da janela
- **GIVEN** um treino de dia passado, ou uma alteração só do tempo objetivo
- **WHEN** a Prova é salva
- **THEN** não há reenvio

#### Scenario: P8 — envio em andamento
- **GIVEN** um envio do treino em andamento
- **WHEN** a Prova é alterada
- **THEN** a alteração é salva sem disparar um segundo envio
- **AND** o envio em curso reagenda o conteúdo novo

#### Scenario: P11 — espelho restaurado
- **GIVEN** um treino `PROVA` com data, etapas ou observação divergentes
- **WHEN** a Prova é salva
- **THEN** o treino volta a refletir a Prova

### Requirement: Tempo objetivo alterado pelo atleta pede ciência

Alterar o tempo objetivo pelo atleta DEVE deixar a prova pendente de ciência do treinador.

#### Scenario: P10
- **GIVEN** uma prova já revisada
- **WHEN** o atleta altera só o tempo objetivo
- **THEN** ela entra na fila de atenção com o motivo "tempo objetivo alterado"

#### Scenario: P10 — prova já pendente
- **GIVEN** uma prova pendente por troca de prova-alvo
- **WHEN** o atleta altera só o tempo objetivo
- **THEN** o motivo e o alvo anterior permanecem
