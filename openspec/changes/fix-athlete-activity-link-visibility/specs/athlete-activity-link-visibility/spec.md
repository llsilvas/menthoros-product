# Spec delta: athlete-activity-link-visibility

> Capability: o atleta vê como a atividade importada se relaciona com o treino planejado. Leitura
> apenas (opção A); a contestação é outra change.
>
> **Gap:** GAP-159. **Change:** `fix-athlete-activity-link-visibility`. Critérios A5 a A8 vêm do
> handoff HND-vinculo-atividade-20261220 (lá A1 a A4). O A9 (lá A5) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. Os trechos marcados "conforme Q<n>" dependem das
> perguntas abertas do `proposal.md` e são reescritos quando o fundador responder.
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

#### Scenario: A2 — atividade sem vínculo em dia com plano (conforme Q1)
- **Given** uma atividade sem `treino_planejado_id` numa data em que o atleta tem treino planejado
  visível (dois níveis) ainda sem atividade vinculada
- **When** o atleta vê a atividade na lista
- **Then** a tela mostra explicitamente "não vinculada"

#### Scenario: A6 — dia sem treino planejado não é falta de vínculo (regra-base, conforme Q1)
- **Given** uma atividade sem vínculo numa data em que o atleta não tem treino planejado visível
  (dois níveis)
- **When** o atleta vê a atividade na lista
- **Then** a tela não mostra "não vinculada" nem outro estado de falta de vínculo

#### Scenario: A8 — saída do estado "não vinculada" (conforme Q2)
- **Given** uma atividade exibida como "não vinculada"
- **When** o atleta vê o estado
- **Then** a tela orienta a falar com o treinador, ou o estado é declarado informativo; nenhum botão
  de escrita é oferecido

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

#### Scenario: N7 — planejado do dia já vinculado a outra atividade (conforme Q6)
- **Given** um treino planejado visível já vinculado a uma atividade do atleta, e uma segunda
  atividade sem vínculo na mesma data
- **When** o atleta vê a segunda atividade na lista
- **Then** ela não mostra o planejado da primeira como seu; se mostra "não vinculada" ou nenhum
  estado segue a resposta à Q6

## Requirement: Endpoints de conciliação inalterados

Esta change NÃO DEVE criar endpoint de escrita nem afrouxar o papel exigido pelos endpoints de
conciliação.

#### Scenario: A3 — papéis preservados
- **Given** os 7 endpoints de `/api/v1/reconciliation`
- **When** um `ATLETA` tenta acessá-los
- **Then** o acesso continua negado como hoje

#### Scenario: N2 — planejado removido (conforme Q1)
- **Given** uma atividade cujo planejado foi removido
- **When** o atleta vê a atividade na lista
- **Then** nenhum planejado é mostrado e não há erro; o estado "não vinculada" segue a regra de A2/A6
