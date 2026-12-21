# Spec delta: athlete-activity-link-visibility

> Capability: o atleta vê como a atividade importada se relaciona com o treino planejado. Leitura
> apenas (opção A); a contestação é outra change.
>
> **Gap:** GAP-159. **Change:** `fix-athlete-activity-link-visibility`. Critérios A5 a A8 vêm do
> handoff HND-vinculo-atividade-20261220 (lá A1 a A4). O A9 (lá A5) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. Os trechos marcados "conforme Q<n>" dependem das
> perguntas abertas do `proposal.md` e são reescritos quando o fundador responder.

## Requirement: O atleta vê o estado do vínculo da atividade

A leitura da atividade do atleta DEVE informar se ela está vinculada a um treino planejado e, quando
estiver, qual planejado é, com data e tipo.

#### Scenario: A1 — atividade vinculada
- **Given** uma atividade do atleta vinculada a um treino planejado do mesmo atleta
- **When** o atleta abre a atividade
- **Then** a tela mostra o estado vinculado e o treino planejado correspondente

#### Scenario: A5 — planejado com data e tipo
- **Given** uma atividade do atleta vinculada a um treino planejado do próprio atleta
- **When** o atleta abre a atividade
- **Then** a tela mostra a data e o tipo do treino planejado, não só "vinculado"

#### Scenario: A2 — atividade sem vínculo (conforme Q1)
- **Given** uma atividade sem `treino_planejado_id`
- **When** o atleta abre a atividade
- **Then** a tela mostra explicitamente "não vinculada" (com o corte da Q1, só em dia com treino
  planejado visível; ver A6)

#### Scenario: A6 — dia sem treino planejado não é falta de vínculo
- **Given** uma atividade sem vínculo numa data em que o atleta não tem treino planejado visível
- **When** o atleta abre a atividade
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
- **When** o atleta consulta a própria atividade
- **Then** nenhum dado do outro atleta é retornado

#### Scenario: N5 — planejado de plano não visível
- **Given** uma atividade sem vínculo numa data com treino planejado de plano fora de
  `VISIVEL_AO_ATLETA`
- **When** o atleta abre a atividade
- **Then** o dia é tratado como sem plano e nada do planejado é exposto

## Requirement: Endpoints de conciliação inalterados

Esta change NÃO DEVE criar endpoint de escrita nem afrouxar o papel exigido pelos endpoints de
conciliação.

#### Scenario: A3 — papéis preservados
- **Given** os 7 endpoints de `/api/v1/reconciliation`
- **When** um `ATLETA` tenta acessá-los
- **Then** o acesso continua negado como hoje

#### Scenario: N2 — planejado removido (conforme Q1)
- **Given** uma atividade cujo planejado foi removido
- **When** o atleta abre a atividade
- **Then** nenhum planejado é mostrado e não há erro; o estado "não vinculada" segue a regra de A2/A6
