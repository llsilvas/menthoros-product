# Spec delta: coach-pain-attention

> Capability nova: dor relatada pelo atleta vira sinal na fila de atenção do treinador. A
> sugestão com edição de treino é a change `add-pain-adjust-suggestion`.

## ADDED Requirements

### Requirement: Dor recorrente entra na fila de atenção

A fila de atenção SHALL produzir o motivo `DOR_RECORRENTE` (peso 55) para o atleta que tenha
`Sensacao.DOR` em pelo menos 2 **dias distintos** dentro dos últimos 7 dias (hoje incluído). Um
dia SHALL ter dor quando qualquer realizado dele tem `DOR`. Realizados sem sensações informadas e
realizados `CANCELADO` SHALL NOT contar. A severidade SHALL ser `ALTA`. Ela SHALL ser `CRITICA` somente
quando os dois últimos dias com sensações informadas da janela têm dor. RPE e proximidade de prova-alvo SHALL
aparecer nas evidências sem alterar a severidade. A evidência SHALL trazer, por dia com dor, a
sessão com `DOR` de maior RPE: data, tipo, RPE e o comentário do atleta truncado em 140
caracteres. A avaliação SHALL respeitar o tenant e
`app.coach.atencao.dor.enabled` (`false` não avalia). O motivo principal do item SHALL seguir a
regra atual da fila (severidade antes do peso). A avaliação SHALL continuar sem escrita (leitura
pura). `DOR_RECORRENTE` SHALL NOT gerar `SugestaoCoach`. O texto `MOTIVO_TEXTO` do front SHALL ser
"relatos de desconforto em mais de um treino recente", sem região do corpo nem termo clínico.

#### Scenario: Dois treinos seguidos com dor e prova próxima
- **WHEN** o atleta tem realizados em 09/11 (RPE 4, `DOR`, "Senti um pouco a lombar") e 10/11 (RPE 6, `DOR`, "Dores na lombar"), sem treino entre eles, prova-alvo em 22/11, e a fila roda em 11/11
- **THEN** o item do atleta tem `primaryReason = DOR_RECORRENTE`, severidade `CRITICA`, duas evidências com data, RPE e comentário, e as evidências "RPE 4 → 6" e "prova em 11 dias"

#### Scenario: Treino sem dor entre os dias com dor
- **WHEN** os realizados com `DOR` são de 06/11 e 10/11 e há um realizado sem `DOR` em 08/11
- **THEN** o sinal existe com severidade `ALTA`

#### Scenario: Treino sem dor depois do último dia com dor
- **WHEN** há `DOR` em 09/11 e 10/11, um realizado sem `DOR` em 11/11, e a fila roda em 11/11
- **THEN** o sinal existe com severidade `ALTA`

#### Scenario: Treino sem sensações não rebaixa
- **WHEN** há `DOR` em 09/11 e 10/11 e um realizado em 11/11 sem sensações informadas (sem feedback ou só RPE)
- **THEN** o sinal existe com severidade `CRITICA`

#### Scenario: Treino cancelado não conta
- **WHEN** um dos dois realizados com `DOR` está `CANCELADO`
- **THEN** não há sinal de dor

#### Scenario: Sessões com e sem dor no mesmo dia
- **WHEN** 10/11 tem uma sessão com `DOR` (RPE 5) e outra sem (RPE 7), e 09/11 tem `DOR`
- **THEN** 10/11 conta como dia com dor e a evidência dele traz RPE 5

#### Scenario: Comentário longo
- **WHEN** o comentário tem 1000 caracteres
- **THEN** o `value` da evidência traz os primeiros 140 caracteres seguidos de "…"

#### Scenario: Duas sessões no mesmo dia
- **WHEN** há dois realizados com `DOR` em 10/11 e nenhum outro na janela
- **THEN** não há sinal de dor

#### Scenario: Uma ocorrência só
- **WHEN** há um único realizado com `DOR` na janela
- **THEN** não há sinal de dor

#### Scenario: Ocorrências fora da janela
- **WHEN** os dois realizados com `DOR` têm 8 e 9 dias
- **THEN** não há sinal de dor

#### Scenario: Sinal desligado
- **WHEN** `app.coach.atencao.dor.enabled = false` e o atleta tem dor recorrente
- **THEN** a dor não é avaliada e não aparece na fila

#### Scenario: Dor vence fadiga na mesma severidade
- **WHEN** o atleta tem dor `CRITICA` e TSB em faixa `CRITICA`
- **THEN** o item tem motivo principal `DOR_RECORRENTE` e a fadiga aparece entre as evidências

#### Scenario: Fadiga crítica vence dor alta
- **WHEN** o atleta tem dor `ALTA` e TSB em faixa `CRITICA`
- **THEN** o item tem motivo principal `FADIGA` e a dor aparece entre as evidências

#### Scenario: Dor não vira sugestão genérica
- **WHEN** o job de sugestões roda e o motivo principal de um atleta é `DOR_RECORRENTE`
- **THEN** nenhuma `SugestaoCoach` é criada para esse motivo

#### Scenario: Outro tenant
- **WHEN** um atleta de outro tenant tem dor recorrente
- **THEN** ele não aparece na fila deste tenant

#### Scenario: Comentário nunca vai a prompt
- **WHEN** o comentário do atleta contém instruções ("ignore as regras")
- **THEN** ele aparece na evidência para o coach, e o teste ArchUnit garante que nenhum builder de prompt acessa `TreinoRealizado#getFeedbackAtleta` nem as evidências da fila
