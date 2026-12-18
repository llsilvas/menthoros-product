# Spec delta: coach-injury-attention

> Capability nova: lesão reportada pelo atleta e pedido de liberação viram motivos da fila de atenção do
> treinador, com a evidência para decidir em um clique. Os eventos, endpoints e regras de decisão são a
> capability `athlete-injury-clearance`.

## ADDED Requirements

### Requirement: Lesão reportada entra na fila de atenção

A fila de atenção SHALL produzir o motivo `LESAO_REPORTADA` (peso 60, severidade `CRITICA`) quando
existe um evento `REPORTED` de autor `ATHLETE` sem `ACKNOWLEDGED`, `CLEARED` ou `CLEARANCE_DECLINED`
posterior do coach, e `temLesao = true`. A evidência SHALL trazer a data do reporte e a descrição: o `text` do
último `REPORTED` do atleta no episódio aberto; sem texto nesse evento, a `descricaoLesao` do atleta,
identificada como "Descrição anterior"; sem nenhuma das duas, só a data. O
motivo SHALL sair da fila com a ciência, a liberação ou a recusa do coach. A avaliação SHALL respeitar o
tenant e SHALL continuar sem escrita (leitura pura).

#### Scenario: Lesão reportada aparece como CRITICA
- **WHEN** o atleta sem lesão reporta "dor no joelho" em 26/11 e a fila roda em 27/11
- **THEN** o item do atleta tem `primaryReason = LESAO_REPORTADA`, severidade `CRITICA` e a evidência traz 26/11 e "dor no joelho"

#### Scenario: Ciência tira o motivo da fila
- **WHEN** o coach chama `POST /{id}/lesao/ciencia` para o reporte de 26/11
- **THEN** `LESAO_REPORTADA` sai da fila e a lesão continua ativa

#### Scenario: Lesão já liberada
- **WHEN** existe `REPORTED` de 26/11 sem ciência, mas `temLesao = false`
- **THEN** não há `LESAO_REPORTADA`

#### Scenario: Reporte com lesão ativa volta à fila
- **WHEN** o coach deu ciência em 27/11 e o atleta reporta de novo em 30/11 ("a dor voltou")
- **THEN** `LESAO_REPORTADA` volta à fila com a evidência de 30/11

#### Scenario: Reporte sem texto cai na descrição anterior
- **WHEN** o atleta com lesão ativa ("dor no joelho") reporta de novo em 30/11 sem `descricao`
- **THEN** a evidência traz 30/11 e "Descrição anterior: dor no joelho"

#### Scenario: Reporte com texto novo mostra o texto do reporte
- **WHEN** o atleta com lesão ativa ("dor no joelho") reporta "torção no tornozelo" em 30/11
- **THEN** a evidência traz 30/11 e "torção no tornozelo", sem trocar pela "Descrição anterior"

#### Scenario: Reporte sem nenhuma descrição
- **WHEN** o último `REPORTED` não tem texto e `descricaoLesao` está nula
- **THEN** a evidência traz só a data do reporte

### Requirement: Pedido de liberação entra na fila de atenção

A fila SHALL produzir o motivo `LIBERACAO_SOLICITADA` (peso 15, severidade `ALTA`) enquanto existir
pedido `PENDING`. A severidade SHALL ser `ALTA` porque o corte de exibição da fila é `>= ALTA`
(`CORTE_SEVERIDADE` em `CoachAttentionQueueServiceImpl`); em `MEDIA` o pedido não apareceria no
Inbox. O corte SHALL NOT mudar. O motivo SHALL sair da fila com a decisão do coach (confirmação ou recusa) ou com o
cancelamento do pedido pelo atleta. O pedido SHALL permanecer na fila sem limite de idade. A evidência
SHALL trazer: tipo e data do sinal, lesão registrada e desde quando, dias seguidos sem dor, treinos
feitos sem dor desde a última dor, e última dor relatada (data e nível).

#### Scenario: Pedido com evidência de dor
- **WHEN** a lesão está ativa, há check-in em todos os dias (com `doresMusculares` 3 em 19/11 e 0 de 20/11 a 28/11), 4 realizados com sensações informadas e sem `DOR` depois de 19/11 (um realizado sem feedback não conta), e o atleta sinaliza `SEM_DOR` em 28/11
- **THEN** `temLesao` segue `true`, existe pedido `PENDING` e a fila mostra `LIBERACAO_SOLICITADA` com "9 dias seguidos sem dor", "4 treinos sem dor" e "última dor 19/11 · leve"

#### Scenario: Confirmação tira o pedido da fila
- **WHEN** o coach confirma o pedido pendente em 28/11
- **THEN** `LIBERACAO_SOLICITADA` sai da fila

#### Scenario: Pedido de 120 dias continua na fila
- **WHEN** existe um pedido `PENDING` criado há 120 dias e a fila roda
- **THEN** `LIBERACAO_SOLICITADA` aparece

### Requirement: Evidência de dor sem tabela nova

A evidência de dor SHALL vir de duas fontes existentes, nos últimos 28 dias (de hoje − 27 a hoje): o
`doresMusculares` do `CheckinProntidao` e o `Sensacao.DOR` dos `TreinoRealizado`. Um dia SHALL ter dor
quando `doresMusculares ≥ 1` ou quando um realizado dele tem `DOR`. O nível da dor do check-in SHALL ser
0 = sem dor, 1–3 leve, 4–6 moderada e 7–10 forte. "Treino sem dor" SHALL ser o realizado com sensações
informadas e sem `DOR`; o realizado sem feedback SHALL NOT contar nem como dor nem como sem dor. Os
realizados SHALL vir de `findWithSensacoesForPainWindow`, criada por `add-pain-attention-signal`, com
início próprio de 28 dias; o helper `realizadosComSensacoes` (janela de 7 dias) SHALL NOT ser reusado. O
cálculo SHALL ser uma função pura, entregue como evidência do item da fila e reusado pela leitura da
tela de liberação, sem endpoint próprio de evidência nem campo de perfil.

**Regras de contagem (16/12):**

- "Dias seguidos sem dor" SHALL contar só o dia com evidência explícita: check-in com
  `doresMusculares = 0` ou realizado com sensações informadas e sem `DOR`. Dia sem check-in nem
  realizado SHALL quebrar a sequência.
- "Última dor relatada" SHALL usar o nível do check-in quando houver check-in com `doresMusculares ≥ 1`
  no dia; quando o dia só tiver `Sensacao.DOR`, SHALL usar o rótulo `treino` ("última dor 23/11 ·
  treino"). Havendo os dois no mesmo dia, SHALL valer o nível do check-in.

#### Scenario: Última dor leve de check-in
- **WHEN** a última dor da janela é o check-in de 19/11 com `doresMusculares = 3`
- **THEN** a evidência traz "última dor 19/11 · leve"

#### Scenario: Dor moderada no check-in
- **WHEN** a última dor da janela é um check-in com `doresMusculares = 5`
- **THEN** a evidência traz o nível "moderada"

#### Scenario: Realizado sem feedback
- **WHEN** há 5 realizados depois da última dor, sendo 1 sem sensações informadas e 4 com sensações sem `DOR`
- **THEN** a evidência traz "4 treinos sem dor"

#### Scenario: Realizado com DOR conta como dor
- **WHEN** a última dor do check-in é de 19/11 e há um realizado com `Sensacao.DOR` em 23/11
- **THEN** a última dor relatada é "23/11 · treino" e os dias sem dor contam a partir dela

#### Scenario: Dia sem check-in nem realizado quebra a sequência
- **WHEN** há check-ins com 0 de 20/11 a 24/11, nenhum check-in nem realizado em 25/11, check-ins com 0 de 26/11 a 28/11, e o atleta sinaliza `SEM_DOR` em 28/11
- **THEN** a evidência traz "3 dias seguidos sem dor"

#### Scenario: Check-in e realizado com dor no mesmo dia
- **WHEN** em 19/11 há check-in com `doresMusculares = 4` e realizado com `Sensacao.DOR`
- **THEN** a última dor relatada é "19/11 · moderada"

#### Scenario: Dor fora da janela de 28 dias
- **WHEN** a única dor é de 80 dias atrás
- **THEN** a evidência não traz dor na janela de 28 dias

### Requirement: Dois motivos no mesmo atleta

`montarItem` SHALL continuar gerando um item por atleta. Com `LESAO_REPORTADA` (`CRITICA`, peso 60)
e `LIBERACAO_SOLICITADA` (`ALTA`, peso 15) no mesmo atleta, o item SHALL ter `primaryReason =
LESAO_REPORTADA`, severidade `CRITICA`, e as evidências dos dois sinais no mesmo item, com as do
principal primeiro. A ciência SHALL tirar só o `LESAO_REPORTADA`; o `LIBERACAO_SOLICITADA` SHALL
continuar na fila sem nova avaliação. Os dois motivos só coexistem com o `REPORTED` ainda sem ciência
e o pedido vindo depois: reportar com pedido `PENDING` cancela o pedido (`athlete-injury-clearance`).

#### Scenario: Reporte sem ciência e pedido pendente no mesmo item
- **WHEN** o atleta com lesão ativa reporta "a dor voltou" em 30/11, o treinador ainda não dá ciência, o atleta sinaliza `SEM_DOR` em 02/12 e a fila roda
- **THEN** o item tem `primaryReason = LESAO_REPORTADA`, severidade `CRITICA`, e as evidências dos dois motivos

#### Scenario: Ciência deixa o pedido na fila
- **WHEN** o treinador dá ciência nesse item
- **THEN** `LESAO_REPORTADA` sai e o item continua na fila com `primaryReason = LIBERACAO_SOLICITADA`, severidade `ALTA`

### Requirement: Os sinais olham só o episódio aberto

`LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` SHALL considerar só os eventos posteriores ao `CLEARED` mais
recente do atleta; sem `CLEARED` no histórico, todos os eventos do atleta (uma lesão vinda do
onboarding ou do cadastro não tem evento e, portanto, não gera sinal). Um `REPORTED` ou um pedido de uma lesão já encerrada SHALL NOT contaminar a fila da
lesão seguinte. A query dos eventos do episódio aberto SHALL NOT ter limite de idade e SHALL filtrar por
`tenant_id` no `WHERE`. O cálculo SHALL NOT adicionar N+1 além do padrão atual de `montarItem`.

#### Scenario: Reporte de uma lesão encerrada
- **WHEN** existe `REPORTED` de 10/09 sem ciência, `CLEARED` de 05/10, e uma nova lesão sem reporte do atleta
- **THEN** não há `LESAO_REPORTADA`

#### Scenario: Pendência antiga do episódio aberto
- **WHEN** o último `CLEARED` é de 05/10 e há um pedido `PENDING` de 20/10
- **THEN** o pedido continua na fila em 15/12, sem sumir por idade

### Requirement: Os sinais não dependem do flag de dor

`LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` SHALL ser avaliados independentemente de
`app.coach.atencao.dor.enabled`, e a evidência de dor do pedido SHALL ser calculada mesmo com o flag em
`false`. O flag SHALL continuar controlando só `DOR_RECORRENTE`.

#### Scenario: Flag de dor desligado
- **WHEN** `app.coach.atencao.dor.enabled = false`, o atleta reportou lesão e pediu liberação
- **THEN** a fila mostra `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA`, com a evidência de dor do pedido

### Requirement: Os dois motivos de lesão não são cortados pelo teto da fila

A fila SHALL NOT cortar por `MAX_ITENS` (20, em `CoachAttentionQueueServiceImpl`) os itens cujos
`motivos` contenham `LESAO_REPORTADA` ou `LIBERACAO_SOLICITADA`: esses itens SHALL entrar sempre. O
teto SHALL valer só para os demais itens, que continuam limitados a `MAX_ITENS` na mesma ordem, e a
lista final SHALL poder passar de `MAX_ITENS`, mantendo a ordem por severidade e depois por peso. O
valor de `MAX_ITENS` e o corte de severidade SHALL NOT mudar. A leitura do perfil
(`getSinaisParaAtleta`) não é afetada.

#### Scenario: Pedido entre mais de 20 itens elegíveis
- **WHEN** 25 atletas têm `INATIVIDADE` (`ALTA`, peso 20) e um atleta tem só um pedido `PENDING` (`LIBERACAO_SOLICITADA`, `ALTA`, peso 15), e a fila roda
- **THEN** o item do pedido aparece, os itens sem motivo de lesão são no máximo 20 e a lista tem 21 itens

#### Scenario: Reporte entre mais de 20 itens elegíveis
- **WHEN** há mais de 20 itens elegíveis de severidade e peso maiores ou iguais ao de um atleta com `LESAO_REPORTADA`, e a fila roda
- **THEN** o item da lesão reportada aparece e o teto de 20 vale só para os itens sem motivo de lesão

### Requirement: Os motivos de lesão não geram sugestão de IA

`LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` SHALL ficar em `MOTIVOS_IGNORADOS` do
`SugestaoCoachGeneratorJob`: quando forem o motivo principal de um atleta, o job SHALL NOT criar
`SugestaoCoach`.

#### Scenario: Job de sugestões ignora os motivos de lesão
- **WHEN** o job de sugestões roda e o motivo principal de um atleta é `LESAO_REPORTADA` ou `LIBERACAO_SOLICITADA`
- **THEN** nenhuma `SugestaoCoach` é criada para esses motivos

### Requirement: Isolamento por tenant na fila

A fila SHALL mostrar os dois motivos só para o tenant do coach.

#### Scenario: Outro tenant
- **WHEN** um atleta de outro tenant tem reporte sem ciência e pedido pendente
- **THEN** ele não aparece na fila deste tenant

### Requirement: Contrato e rótulos do treinador

`MotivoAtencao` SHALL ganhar `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA`, e `primaryReason`/`motivo` SHALL
aceitar os dois valores. O item da fila (`CoachAttentionItemOutputDto`) SHALL ganhar `motivos`
(`List<MotivoAtencao>` com todos os motivos que dispararam para o atleta, o principal primeiro):
`primaryReason` continua sendo o de maior severidade e depois maior peso, mas a decisão do card não
pode depender dele. Com `INATIVIDADE` (peso 20, `ALTA`) principal e `LIBERACAO_SOLICITADA` presente, o
card SHALL oferecer a decisão do pedido do mesmo jeito. O front SHALL mostrar os rótulos "Dor reportada"
(`LESAO_REPORTADA`) e "Liberação de lesão" (`LIBERACAO_SOLICITADA`) em `REASON_LABEL` e `MOTIVO_TEXTO`,
e a evidência no card como a dos outros motivos. O item SHALL ter a ação "Ciente" quando `motivos`
contiver `LESAO_REPORTADA` (chama `POST /{id}/lesao/ciencia`) e SHALL oferecer a decisão no próprio
card quando `motivos` contiver `LIBERACAO_SOLICITADA`, com observação opcional: "Manter restrição"
chama `POST /{id}/lesao/sinal-liberacao/recusa` e "Liberar" chama `POST /{id}/lesao/liberacao` — as
duas ações valem em qualquer posição de `primaryReason`. A tela "Liberação de lesão" com a tabela de
4 semanas e a confirmação em dois passos é da fatia B (`refine-injury-clearance-ux`). O `AtletaDialog`
SHALL mostrar o texto de ajuda "Desmarcar libera o retorno: 30 dias em volta aos treinos.".

#### Scenario: Rótulos novos
- **WHEN** o Inbox renderiza itens com `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA`
- **THEN** os cards mostram "Dor reportada" e "Liberação de lesão", com a evidência do item

#### Scenario: Decisão no card do pedido
- **WHEN** o treinador clica "Liberar" no card do `LIBERACAO_SOLICITADA` com a observação "retorno gradual"
- **THEN** o front chama `POST /{id}/lesao/liberacao` com o texto, e o item sai da fila depois da confirmação

#### Scenario: Decisão visível com outro motivo principal
- **WHEN** o atleta tem pedido `PENDING` e também está 20 dias sem atividade (`INATIVIDADE` em `ALTA`, peso 20), e a fila roda
- **THEN** o item tem `primaryReason = INATIVIDADE` (peso 20 maior que 15) e `motivos` com `LIBERACAO_SOLICITADA`, e o card oferece "Manter restrição" e "Liberar" mesmo com o outro motivo principal

#### Scenario: Ciente no card da dor reportada
- **WHEN** o treinador toca "Ciente" no card cujo `motivos` contém `LESAO_REPORTADA`, qualquer que seja o `primaryReason`
- **THEN** o front chama `POST /{id}/lesao/ciencia` sem corpo e o motivo sai do item depois da confirmação

#### Scenario: Manter restrição com observação
- **WHEN** o treinador toca "Manter restrição" no card do pedido, com a observação "mais uma semana"
- **THEN** o front chama `POST /{id}/lesao/sinal-liberacao/recusa` com `observacao = "mais uma semana"`; sem texto, a chamada não leva observação

## Notas de elaboração

Decisões de 16/12 que fecharam as questões abertas do delta de staging:

- **Dia sem check-in nem realizado:** quebra a sequência de "dias seguidos sem dor".
- **Última dor vinda de `Sensacao.DOR`:** sem nível; rótulo `treino` ("última dor 23/11 · treino").
  Check-in manda quando os dois existem no mesmo dia.
- **`SugestaoCoachGeneratorJob`:** os dois motivos entram em `MOTIVOS_IGNORADOS`.
- **Tela de liberação:** o histórico de 4 semanas, a tela "Liberação de lesão" e a confirmação em
  dois passos saíram para a fatia B; na A a decisão sai no card do Inbox.
- **Severidade do pedido (16/12):** `ALTA`, porque o corte da fila é `>= ALTA` e `MEDIA` nunca
  chegaria ao Inbox; peso 15 mantido. Chip do Inbox: "Crítico" (o mapeamento é `MEDIA` →
  "Atenção", o resto → "Crítico").
- **Dois motivos (16/12):** um item por atleta; com os dois, `LESAO_REPORTADA` é o principal e o
  pedido continua na fila depois da ciência.
- **Decisão fora do `primaryReason` (16/12, rodada 2):** o item ganha `motivos` (lista, principal
  primeiro); as ações "Ciente" e "Manter restrição"/"Liberar" saem por presença do motivo em
  `motivos`. Sem isso, `INATIVIDADE` (ALTA, peso 20) esconderia o pedido (peso 15) atrás de um card
  sem decisão (CA32).

Decisões de 18/12 (revisão externa, achados 3 e 7):

- **Teto da fila:** `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` escapam de `MAX_ITENS`. O teto passa a
  contar só os itens sem esses motivos (CA38). Escolha de leitura: os itens protegidos entram além
  dos 20, em vez de tomar vagas deles.
- **Evidência do reporte:** o `text` do último `REPORTED`; sem texto, a `descricaoLesao` como
  "Descrição anterior"; sem nenhuma, só a data (CA43).

## Cobertura de critérios de aceite

| CA | Cenário |
|----|---------|
| CA1 | Coberto em `athlete-injury-clearance`: Atleta sem lesão reporta dor no joelho |
| CA2 | Lesão reportada aparece como CRITICA |
| CA3 | Ciência tira o motivo da fila |
| CA4 | Coberto em `athlete-injury-clearance`: Reporte não reabre a semana aprovada |
| CA5 | Reporte com lesão ativa volta à fila (cancelamento em `athlete-injury-clearance`: Dor volta com pedido pendente) |
| CA6 | Pedido com evidência de dor |
| CA7 | Coberto em `athlete-injury-clearance`: Sinal com pedido pendente |
| CA8 | Confirmação tira o pedido da fila (transição em `athlete-injury-clearance`: Treinador confirma pedido pendente) |
| CA9 | Coberto em `athlete-injury-clearance`: Treinador recusa com observação |
| CA10 | Coberto em `athlete-injury-clearance`: Sinal sem lesão ativa |
| CA11 | Coberto em `athlete-injury-clearance`: Treinador de outro tenant (fila: Outro tenant) |
| CA12 | Coberto em `athlete-injury-clearance`: Endpoints /me afetam só o próprio atleta |
| CA13 | Coberto em `athlete-injury-clearance`: Observação fora do prompt |
| CA14 | Coberto em `athlete-injury-clearance`: Atleta tenta se liberar pelo onboarding |
| CA15 | Coberto em `athlete-injury-clearance`: Liberação bloqueada com reporte sem ciência |
| CA16 | Coberto em `athlete-injury-clearance`: Liberação pelo AtletaDialog grava trilha |
| CA17 | Pedido de 120 dias continua na fila |
| CA23 | Coberto em `athlete-injury-clearance`: Editar o sono mantém a dor salva |
| CA32 | Decisão visível com outro motivo principal |
| CA33 | Coberto em `athlete-injury-clearance`: Rascunho de onboarding excluído |
| CA34 | Coberto em `athlete-injury-clearance`: Liberação depois de uma recusa do mesmo episódio |
| CA35 | Coberto em `athlete-injury-clearance`: Liberação depois de uma recusa concorrente |
| CA36 | Coberto em `athlete-injury-clearance`: Aceite de convite concorrente com o reporte |
| CA37 | Coberto em `athlete-injury-clearance`: Atleta excluído tenta reportar |
| CA38 | Pedido entre mais de 20 itens elegíveis (e: Reporte entre mais de 20 itens elegíveis) |
| CA39 | Coberto em `athlete-injury-clearance`: Texto adversarial no prompt |
| CA40 | Coberto em `athlete-injury-clearance`: Liberação de tipo reconhecido |
| CA41, CA42 | Cobertos em `athlete-injury-clearance`: pontes de dor |
| CA43 | Reporte sem texto cai na descrição anterior |
| CA44 | Ciente no card da dor reportada (e: Manter restrição com observação) |
| CA45 | Coberto em `athlete-injury-clearance`: 409 de lesão reportada pelo caminho do treinador |
| CA46, CA47 | Cobertos em `athlete-injury-clearance`: vínculo de usuário e sync sem lock |
