# Spec delta: athlete-activity-link-visibility

> Capability: o atleta vê como a atividade importada se relaciona com o treino planejado. Leitura
> apenas (opção A); a contestação é outra change.
>
> **Gap:** GAP-159. **Change:** `fix-athlete-activity-link-visibility`. Critérios A5 a A8 vêm do
> handoff HND-vinculo-atividade-20261220 (lá A1 a A4). O A9 (lá A5) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. As perguntas Q1 a Q6 do `proposal.md` foram
> decididas pelo fundador em 2026-12-21 (HND-decisoes-onda-atleta-20261221); os cenários abaixo trazem
> o valor decidido.
>
> **Superfície:** "a atividade" é o item da lista `RecentTrainingsList` em `/athlete/training/log`
> (não há tela de detalhe da atividade; `design.md` D4). **Planejado visível ao atleta** = os dois
> níveis: plano em `PlanoSemanalRepository.VISIVEL_AO_ATLETA` **e** treino em
> `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` (`revisaoPendente = false`).

## Requirement: O atleta vê o estado do vínculo da atividade

A leitura da atividade do atleta DEVE informar se ela está vinculada a um treino planejado e, quando
estiver, qual planejado é, com data e tipo.

#### Scenario: A1 — atividade vinculada
- **Given** uma atividade do atleta vinculada a um treino planejado do mesmo atleta, visível ao atleta
- **When** o atleta vê a atividade na lista
- **Then** a tela mostra o estado vinculado e o treino planejado correspondente

#### Scenario: A5 — planejado com data e tipo
- **Given** uma atividade do atleta vinculada a um treino planejado do próprio atleta, visível ao atleta
- **When** o atleta vê a atividade na lista
- **Then** a tela mostra a data e o tipo do treino planejado, não só "vinculado"

#### Scenario: A2 — atividade sem vínculo em dia com plano (Q1: A com o corte do A6)
- **Given** uma atividade sem `treino_planejado_id`, não cancelada e não triada pelo treinador como não
  planejada, numa data em que o atleta tem treino planejado visível (dois níveis), de tipo diferente de
  `DESCANSO` e ainda sem atividade vinculada
- **When** o atleta vê a atividade na lista
- **Then** a tela mostra explicitamente "não vinculada"

#### Scenario: A6 — dia sem treino planejado não é falta de vínculo (Q1: A com o corte do A6)
- **Given** uma atividade sem vínculo numa data em que o atleta não tem treino planejado visível
  (dois níveis) de tipo diferente de `DESCANSO`
- **When** o atleta vê a atividade na lista
- **Then** a tela não mostra "não vinculada" nem outro estado de falta de vínculo

#### Scenario: A8 — saída do estado "não vinculada" (Q2)
- **Given** uma atividade exibida como "não vinculada"
- **When** o atleta vê o estado
- **Then** a tela mostra uma linha de orientação para falar com o treinador; nenhum endpoint novo e
  nenhum botão de escrita é oferecido

## Requirement: Estado interno de conciliação não chega ao atleta

A leitura do atleta NÃO DEVE expor `ReconciliationStatus` (`NAO_PLANEJADO`, `AMBIGUO`, `PENDENTE` ou
outro valor), nem no DTO nem no texto da tela.

#### Scenario: A7 — sem estado interno
- **Given** atividades com cada valor de `ReconciliationStatus`, inclusive nulo
- **When** o atleta lista as próprias atividades
- **Then** a resposta não traz o enum e a tela não reproduz nenhum desses estados

## Requirement: Nada de outro atleta é exposto

A leitura DO atleta NÃO DEVE expor vínculo, planejado ou atividade de outro atleta ou tenant, nem
planejado de plano fora da regra de visibilidade.

#### Scenario: N1 — vínculo de outro atleta
- **Given** um vínculo cujo planejado pertence a outro atleta
- **When** o atleta vê a própria atividade na lista
- **Then** nenhum dado do outro atleta é retornado

#### Scenario: N5 — planejado de plano não visível
- **Given** uma atividade sem vínculo numa data com treino planejado de plano fora de
  `VISIVEL_AO_ATLETA`
- **When** o atleta vê a atividade na lista
- **Then** o dia é tratado como sem plano e nada do planejado é exposto

#### Scenario: N6 — treino de revisão pendente em plano visível
- **Given** um plano em `VISIVEL_AO_ATLETA` com um treino planejado de `revisaoPendente = true` na
  data, e no mesmo dia uma atividade sem vínculo e outra vinculada a esse treino
- **When** o atleta vê as atividades na lista
- **Then** a atividade sem vínculo não mostra "não vinculada" (o dia conta como sem plano, se esse é
  o único planejado) e a vinculada não mostra data, tipo nem estado de vínculo; nada do treino em
  revisão é exposto

#### Scenario: N7 — planejado do dia já vinculado a outra atividade (Q6)
- **Given** um treino planejado visível já vinculado a uma atividade do atleta, e uma segunda
  atividade sem vínculo na mesma data
- **When** o atleta vê a segunda atividade na lista
- **Then** ela não mostra o planejado da primeira como seu e não mostra nada: nem planejado, nem
  "não vinculada"

#### Scenario: N8 — triagem do treinador (Q7)
- **Given** uma atividade sem vínculo que o treinador marcou como não planejada (`NAO_PLANEJADO` com
  autor diferente de `SYSTEM`) e um planejado livre e devido no mesmo dia
- **When** o atleta vê a atividade na lista
- **Then** ela não mostra nada

#### Scenario: N9 — dia de descanso (Q8)
- **Given** uma atividade sem vínculo numa data cujo único planejado visível livre é `DESCANSO`
- **When** o atleta vê a atividade na lista
- **Then** ela não mostra "não vinculada"

#### Scenario: N10 — atividade cancelada na origem (Q9)
- **Given** uma atividade com `status_sincronizacao = CANCELADO`
- **When** o atleta lista as próprias atividades
- **Then** ela continua na lista e não traz estado de vínculo

#### Scenario: N12 — planejado vinculado a atividade cancelada (Q12)
- **Given** um planejado visível e devido vinculado a uma atividade `CANCELADO`, e outra atividade sem
  vínculo na mesma data
- **When** o atleta vê a outra atividade na lista
- **Then** ela não mostra nada (o planejado continua ocupado)

#### Scenario: A5b — planejado vinculado fora da janela
- **Given** uma atividade na janela da lista vinculada a um planejado visível de data fora da janela
- **When** o atleta vê a atividade na lista
- **Then** a tela mostra a data e o tipo desse planejado

#### Scenario: N11 — duas atividades sem vínculo no mesmo dia
- **Given** duas atividades sem vínculo e um planejado livre e devido na mesma data
- **When** o atleta vê as atividades na lista
- **Then** as duas mostram "não vinculada"

## Requirement: O campo do vínculo só sai na lista do atleta

O estado do vínculo (`planLink`) DEVE ser preenchido só em `GET /api/v1/atletas/me/treinos`.

#### Scenario: A10 — sem vazamento pelo DTO compartilhado
- **Given** as outras respostas que usam `TreinoRealizadoOutputDto` e o contexto do prompt do plano
- **When** elas são montadas
- **Then** nenhuma carrega `planLink`

## Requirement: Endpoints de conciliação inalterados

Esta change NÃO DEVE criar endpoint de escrita nem afrouxar o papel exigido pelos endpoints de
conciliação.

#### Scenario: A3 — papéis preservados
- **Given** os 7 endpoints de `/api/v1/reconciliation`
- **When** um `ATLETA` tenta acessá-los
- **Then** o acesso continua negado como hoje

#### Scenario: N2 — planejado removido (Q1)
- **Given** uma atividade cujo planejado foi removido
- **When** o atleta vê a atividade na lista
- **Then** nenhum planejado é mostrado e não há erro; o estado "não vinculada" segue a regra de A2/A6
