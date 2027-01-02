# Spec delta: athlete-activity-link-visibility

## ADDED Requirements

### Requirement: Atividade sem treino devido no dia é sinalizada ao atleta

A leitura da atividade do atleta SHALL informar "Não planejado" quando não havia treino devido no dia ou
quando o treinador a classificou assim. O texto MUST ser informativo, sem orientação de correção, e a
resposta MUST NOT carregar `ReconciliationStatus`.

#### Scenario: B2 — dia sem treino planejado
- **GIVEN** uma atividade sem vínculo em dia sem nenhum treino planejado
- **WHEN** o atleta a vê na lista ou no detalhe
- **THEN** aparece "Não planejado"

#### Scenario: Dia só com descanso
- **GIVEN** o único planejado do dia é `DESCANSO`
- **THEN** aparece "Não planejado"

#### Scenario: Triada pelo treinador
- **GIVEN** o treinador marcou a atividade como não planejada
- **THEN** aparece "Não planejado"

#### Scenario: Confirmada como prova
- **GIVEN** a atividade foi confirmada como prova
- **THEN** aparece "Prova" com o nome dela, e "Não planejado" não aparece

### Requirement: Plano oculto não vira "Não planejado"

Quando há treino devido no dia que o atleta não pode ver, a leitura MUST NOT mostrar "Não planejado" nem
qualquer indício do treino.

#### Scenario: N8 — treino em revisão
- **GIVEN** o único treino devido do dia está em plano não visível ou com `revisaoPendente = true`
- **WHEN** o atleta vê a atividade
- **THEN** nenhum estado de vínculo aparece

#### Scenario: Planejado já cumprido por outra atividade
- **GIVEN** o treino do dia já está vinculado a outra atividade
- **THEN** a segunda atividade não mostra estado de vínculo
