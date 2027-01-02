# Spec delta: athlete-adherence

## MODIFIED Requirements

### Requirement: Aderência não conta a semana corrente inteira como planejada

As consultas de aderência por semana e de 4 semanas SHALL contar no denominador só treinos vencidos: data
anterior a hoje, ou de hoje quando já há registro. Treino futuro com pulo declarado SHALL contar como vencido.
Treinos `DESCANSO` SHALL NOT entrar na conta. "Hoje" SHALL ser a data no fuso do atleta.

#### Scenario: Treino futuro fora do denominador
- **WHEN** o atleta tem treinos planejados na semana atual com data depois de hoje e sem pulo declarado
- **THEN** eles não entram no denominador da aderência

#### Scenario: Treino de hoje
- **WHEN** há um treino planejado para hoje sem registro
- **THEN** ele não entra no denominador
- **WHEN** esse treino é feito, feito em parte ou tem pulo declarado
- **THEN** ele entra

#### Scenario: Descanso não é falta
- **WHEN** a semana tem um dia `DESCANSO` já vencido
- **THEN** ele não entra no denominador

#### Scenario: Virada do dia no fuso do atleta
- **GIVEN** um atleta cujo fuso ainda está no dia anterior ao do servidor
- **THEN** o treino desse dia ainda não venceu

## ADDED Requirements

### Requirement: Um percentual de 4 semanas em todas as telas

Roster, perfil e mapa de consistência SHALL obter a aderência de 4 semanas da mesma derivação. A aderência da
progressão de treino é outra medida e SHALL NOT mudar.

#### Scenario: C6 — mesmo número
- **GIVEN** um atleta sem plano oculto na janela
- **THEN** o percentual de 4 semanas é o mesmo no roster, no perfil e no mapa

#### Scenario: Progressão intacta
- **WHEN** a nova derivação entra em uso
- **THEN** a aderência usada pela progressão dá o mesmo resultado de antes para os mesmos dados
