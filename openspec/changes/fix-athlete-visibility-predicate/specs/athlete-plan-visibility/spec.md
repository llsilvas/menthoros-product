# Spec delta: athlete-plan-visibility

> Capability nova: o que o atleta pode ver e alterar de um treino planejado, em função do estado de
> revisão do plano. Os cenários `N1`–`N10` são os do Engineering Handoff `HND-INI-04-20261210` §7.3;
> `N7` pertence à change `add-reopened-plan-workout-freeze`. "Plano visível" = `APROVADO`, ou
> `AGUARDANDO_REVISAO` com `motivo_reabertura` preenchido. "Superfícies do atleta" = treino do dia
> (`GET /me/treinos/hoje`), pular hoje (`POST /me/treinos/hoje/pular`), home (`GET /me/home`), plano
> (`GET` do plano semanal com papel `ATLETA`), o registro manual
> (`POST /me/treinos`) e as escritas por ID (`marcar-realizado`, `marcar-perdido`) quando quem chama não é
> `TECNICO` nem `ADMIN`.

## Requirement: Uma única regra de visibilidade ao atleta

O backend DEVE implementar a regra "plano visível ao atleta" em um único ponto nomeado, e toda
superfície do atleta DEVE consultá-lo. Nenhum service do atleta DEVE reimplementar checagem de
`review_status`.

#### Scenario: A6 — ponto único
- **Given** o código-fonte de `src/main`
- **Then** a regra de visibilidade existe em uma única definição
- **And** as consultas de plano e de treinos do atleta a referenciam
- **And** `AtletaTreinoHojeServiceImpl`, `AtletaProgressServiceImpl` e `TreinoServiceImpl` não mencionam
  `PlanoReviewStatus`

## Requirement: Treino de plano não visível não é devolvido ao atleta

Treino do dia e home NÃO DEVEM devolver treino cujo plano não seja visível. As duas leituras DEVEM
permanecer sem efeito de escrita.

#### Scenario: N1 — plano nunca aprovado, treino hoje
- **Given** um plano `AGUARDANDO_REVISAO` sem `motivo_reabertura`, com treino na data de hoje do atleta
- **When** o atleta consulta o treino do dia e a home
- **Then** o treino do dia responde como dia sem treino
- **And** `proximoTreino` da home não é esse treino

#### Scenario: N2 — plano nunca aprovado, treino em qualquer dia da janela
- **Given** o mesmo plano com treino em `hoje + k`, para cada `k` de 0 a 14
- **When** o atleta consulta a home
- **Then** `proximoTreino` não é esse treino em nenhum dos 15 casos

#### Scenario: N5 — plano rejeitado
- **Given** um plano `REJEITADO` com treino hoje
- **Then** nenhuma superfície do atleta devolve o treino

#### Scenario: N8 — plano mais novo não aprovado, anterior aprovado
- **Given** dois planos do mesmo atleta com treino no mesmo dia: o mais novo `AGUARDANDO_REVISAO`
  sem `motivo_reabertura`, o anterior `APROVADO`
- **When** o atleta consulta o treino do dia e a home
- **Then** as duas devolvem o treino do plano `APROVADO`

#### Scenario: N10 — treino além da janela
- **Given** um plano `APROVADO` com treino em `hoje + 15`
- **Then** a home não o devolve como `proximoTreino`

## Requirement: Atleta não altera treino de plano não visível

Pular o treino de hoje DEVE falhar de forma determinística quando o treino de hoje pertence a plano
não visível, com a mesma resposta de "não há treino planejado para hoje", e NÃO DEVE gravar estado.

#### Scenario: N3 — pular sobre treino não visível
- **Given** um plano `AGUARDANDO_REVISAO` sem `motivo_reabertura`, com treino `PENDENTE` hoje
- **When** o atleta envia o pulo, com ou sem motivo
- **Then** a resposta é o erro de domínio de dia sem treino
- **And** `status_treino`, `motivo_pulo` e `pulado_em` da linha permanecem inalterados
- **And** o contador de pulos não é incrementado

#### Scenario: N3b — marcar realizado ou perdido por ID, como atleta
- **Given** um treino `PENDENTE` de plano não visível e o atleta dono autenticado
- **When** ele chama marcar-realizado ou marcar-perdido com o ID do treino
- **Then** a resposta é a de treino não encontrado
- **And** `status_treino` permanece inalterado e nenhum treino realizado é criado

#### Scenario: N3c — o treinador continua operando por ID
- **Given** o mesmo treino e um treinador da assessoria autenticado
- **When** ele chama marcar-realizado ou marcar-perdido
- **Then** a operação é aceita como hoje

#### Scenario: N3f — papel que não é atleta nem treinador
- **Given** o mesmo treino e um usuário da assessoria com papel `VISUALIZADOR`
- **When** ele chama marcar-realizado ou marcar-perdido
- **Then** a resposta é a de treino não encontrado e nada é gravado

#### Scenario: N3g — atividade já registrada não contorna a regra
- **Given** o mesmo treino, o atleta dono e um treino realizado já gravado com um `externalId`
- **When** ele chama marcar-realizado no treino não visível com esse `externalId`
- **Then** a resposta é a de treino não encontrado

#### Scenario: N3h — treino não visível de outro atleta da mesma assessoria
- **Given** um treino de plano não visível do atleta B e o atleta A autenticado
- **When** A chama marcar-realizado (com o próprio `atletaId`) ou marcar-perdido com o ID do treino de B
- **Then** status e corpo da resposta são os mesmos de um ID inexistente, e nada é gravado

#### Scenario: N3i — atividade de atleta de outra assessoria
- **Given** um treino realizado, com `externalId`, de um atleta de outra assessoria
- **When** um usuário autenticado chama marcar-realizado com esse `externalId` e esse `atletaId`
- **Then** a resposta é não encontrado, sem dado do treino realizado

## Requirement: Registro manual não alcança treino de plano não visível

O registro manual do atleta DEVE ser aceito independentemente do estado do plano, e NÃO DEVE vincular
nem alterar treino planejado de plano não visível.

#### Scenario: N3d — registro manual com planejado não visível
- **Given** um treino planejado `PENDENTE` ou `PERDIDO` de plano não visível
- **When** o atleta registra manualmente um treino com a mesma data e o mesmo tipo
- **Then** o treino realizado é gravado, sem treino planejado vinculado
- **And** `status_treino`, `motivo_pulo` e `pulado_em` do planejado permanecem inalterados

#### Scenario: N3e — registro manual com planejado visível
- **Given** um treino planejado `PENDENTE` de plano visível, com ou sem outro de plano não visível na
  mesma data e tipo
- **When** o atleta registra manualmente um treino com a mesma data e o mesmo tipo
- **Then** o realizado é vinculado ao planejado do plano visível, que passa a `REALIZADO`

## Requirement: Plano visível continua visível

A regra NÃO DEVE esconder do atleta o que o treinador aprovou, nem interromper a semana reaberta por
prova.

#### Scenario: N4 — plano aprovado
- **Given** um plano `APROVADO` com treino hoje
- **Then** o treino aparece no treino do dia, na home e no plano
- **And** o atleta consegue pular o treino

#### Scenario: N6 — plano reaberto por prova, sem edição
- **Given** um plano `AGUARDANDO_REVISAO` com `motivo_reabertura` preenchido, sem treino editado desde
  a reabertura
- **Then** os treinos continuam visíveis nas superfícies do atleta

## Requirement: Isolamento por tenant preservado

#### Scenario: N9 — treino de outro tenant
- **Given** um treino de plano `APROVADO` de um atleta de outra assessoria
- **Then** continua inacessível por qualquer superfície do atleta
