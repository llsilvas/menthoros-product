# Spec delta: weekly-close-jump-reason

> Capability: o atleta pode declarar que pulou um treino de dia passado, e o produto distingue pulo
> declarado de não executado na tela do atleta e na fila do treinador.
>
> **Gap:** GAP-149. **Change:** `fix-weekly-close-jump-reason`. Critérios A6 a A9 vêm do handoff
> HND-pulo-declarado-20261220 (lá A1, A2, A4 e A5); o A3 foi reescrito com o HND A3. O A10 (HND A6) é
> conferência do `tasks.md` e a métrica de sucesso é leitura pós-deploy (`## Validação pós-deploy` do
> `tasks.md`); nenhum dos dois vive aqui. Trechos marcados "conforme Q<n>" dependem das perguntas
> abertas do `proposal.md` e são reescritos quando o fundador responder.

## Requirement: Declaração de pulo para dia passado

O atleta DEVE poder declarar pulo para um treino de dia passado dentro da janela definida no DoR
(conforme Q1), gravando o motivo, a partir de uma entrada na agenda da semana ou no detalhe do dia.

#### Scenario: A1 — declaração retroativa
- **Given** um treino planejado `PENDENTE` de dia passado dentro da janela
- **When** o atleta declara que pulou, com motivo
- **Then** `motivo_pulo` é gravado e o treino é distinguível como pulo declarado

#### Scenario: A6 — declaração pela agenda
- **Given** a agenda da semana com um treino de ontem não executado, dentro da janela
- **When** o atleta abre a linha ou o detalhe do dia e declara o pulo com um dos motivos
  (`SEM_TEMPO`, `CANSADO`, `DOR`, `OUTRO`)
- **Then** a declaração é gravada e a linha passa a mostrar "pulado" com o motivo, sem navegar para
  `workout/today`

#### Scenario: N1 — fora da janela
- **Given** um treino fora da janela de declaração
- **When** o atleta tenta declarar pulo
- **Then** a operação é recusada com erro de negócio, sem gravar, e a entrada não é oferecida na tela

#### Scenario: N2 — treino já realizado
- **Given** um treino `REALIZADO` ou `PARCIAL`
- **When** o atleta tenta declarar pulo
- **Then** o estado e o motivo não mudam

## Requirement: Pulo declarado é distinto de não executado

Depois do fechamento semanal, o produto DEVE distinguir treino com pulo declarado de treino não
executado sem declaração, na resposta da API, na tela do atleta e na fila de atenção do treinador. A
representação (derivada de `PERDIDO` + `motivo_pulo` ou valor próprio) é conforme Q2.

#### Scenario: A2 — distinção após fechamento
- **Given** dois treinos `PENDENTE` de dia passado, um com pulo declarado e outro sem
- **When** o fechamento semanal roda
- **Then** os dois são lidos de forma distinta na resposta e na tela do atleta

#### Scenario: A7 — rótulo do dia no app do atleta
- **Given** dois treinos `PERDIDO` na semana, um com `motivo_pulo` e um sem, e um treino `REALIZADO`
- **When** o atleta abre a agenda, a "Sua semana" da Home ou o hero do dia
- **Then** o feito, o pulado declarado e o não executado têm rótulos distintos, e o treino sem
  declaração não é chamado de "pulado"

#### Scenario: A8 — fila do treinador separa pulo de falta
- **Given** na janela da fila de atenção um treino `PERDIDO` com `motivo_pulo` e um sem
- **When** a fila do treinador é calculada para o atleta
- **Then** o pulo declarado não entra na mesma razão de "não cumprido" que o não executado; a razão
  exibida nomeia os dois casos separadamente

#### Scenario: A4 — fechamento preservado
- **Given** treinos pendentes elegíveis sem declaração
- **When** o fechamento semanal roda
- **Then** eles continuam marcados como `PERDIDO` como hoje

#### Scenario: N3 — declaração duplicada
- **Given** um treino que já recebeu declaração
- **When** o atleta declara de novo
- **Then** existe um único motivo e nenhum estado duplicado

## Requirement: Aderência não promete o que não lê

O número da aderência NÃO DEVE mudar por causa de uma declaração de pulo; a declaração é contexto,
não crédito (conforme Q3). A distinção DEVE aparecer ao lado do número ou ficar fora da aderência
(conforme Q6).

#### Scenario: A3 — aderência com pulo declarado e falta
- **Given** uma semana com um treino cumprido, um pulo declarado e uma falta
- **When** a aderência é calculada (`AdherenceCalculator`)
- **Then** o número é o mesmo que seria sem a declaração; e, conforme Q6, a leitura expõe a contagem
  de pulos declarados ao lado do número, ou não expõe nada e a distinção vive só em A7 e A8

## Requirement: Declaração não altera o passado executado

A declaração NÃO DEVE alterar treino já realizado nem reabrir plano encerrado.

#### Scenario: A9 / N5 — semana encerrada
- **Given** um plano com semana já encerrada
- **When** o atleta tenta declarar pulo tardio
- **Then** o plano não é reaberto e seu estado não muda; se a Q1 permitir declarar após o fechamento,
  só `motivo_pulo` é gravado

#### Scenario: A9 — realizado preservado
- **Given** um treino `REALIZADO` vinculado a um `TreinoRealizado`
- **When** uma declaração de pulo chega para ele
- **Then** a declaração é recusada e o vínculo, o estado e as métricas do realizado não mudam
