# Spec delta: athlete-injury-clearance

> Capability nova (fatia A, `add-injury-clearance-flow`): o atleta reporta lesão e sinaliza melhora;
> o treinador decide a liberação. Piorar vale na hora, melhorar só com a confirmação do treinador. A
> fila de atenção que consome esses eventos é a capability `coach-injury-attention`. As leituras e
> telas do atleta (`GET /me/lesao`, tela de espera, escala de 4 níveis, tela "Liberação de lesão")
> são a fatia B, `refine-injury-clearance-ux`.

## ADDED Requirements

### Requirement: Atleta reporta lesão nova

`POST /api/v1/atletas/me/lesao` (papel `ATLETA`) SHALL aceitar `descricao` com até 500 caracteres. Sem
lesão ativa, a `descricao` MUST ser obrigatória, e o endpoint SHALL gravar `temLesao = true` e
`descricaoLesao = descricao` e registrar um evento `REPORTED` de autor `ATHLETE`. Depois do reporte, o
`InjuryPolicyResolver` SHALL devolver `RECOVERY` / `INJURY_ACTIVE`. O reporte SHALL NOT reabrir, alterar
nem regerar a semana já gerada ou aprovada (status, treinos e `review_status` SHALL permanecer iguais).
Uma `descricao` ausente (sem lesão ativa) ou acima de 500 caracteres SHALL ser rejeitada e nada SHALL
ser gravado. A leitura do atleta e a escrita SHALL rodar com a linha do atleta travada
(`SELECT ... FOR UPDATE`), de modo que o reporte serialize com uma liberação concorrente.

#### Scenario: Atleta sem lesão reporta dor no joelho
- **WHEN** o atleta sem lesão ativa chama `POST /me/lesao` com `descricao = "dor no joelho"`
- **THEN** `temLesao = true`, `descricaoLesao = "dor no joelho"`, existe um evento `REPORTED` de autor `ATHLETE`, e o `InjuryPolicyResolver` devolve `RECOVERY` / `INJURY_ACTIVE`

#### Scenario: Reporte não reabre a semana aprovada
- **WHEN** o atleta sem lesão, com o plano semanal de 24/11 já aprovado, reporta "dor no joelho" em 26/11
- **THEN** o status, os treinos e o `review_status` do plano de 24/11 são os mesmos de antes do reporte

#### Scenario: Descrição obrigatória sem lesão ativa
- **WHEN** o atleta sem lesão ativa chama `POST /me/lesao` sem `descricao`
- **THEN** a chamada é rejeitada, `temLesao` continua `false` e nenhum evento é gravado

#### Scenario: Descrição acima de 500 caracteres
- **WHEN** o atleta chama `POST /me/lesao` com `descricao` de 501 caracteres
- **THEN** a chamada é rejeitada e nada é gravado

#### Scenario: Reporte concorrente com a liberação
- **WHEN** um reporte e uma liberação do mesmo atleta acontecem no mesmo instante, cada um em sua transação
- **THEN** uma transação espera a trava da outra: se o reporte entra primeiro, a liberação responde `409 LESAO_REPORTADA_NAO_VISTA`; se a liberação entra primeiro, o reporte abre um episódio novo e não é apagado

### Requirement: Reporte com lesão ativa cancela o pedido pendente

Com lesão ativa, `POST /me/lesao` SHALL aceitar `descricao` opcional, SHALL NOT alterar `temLesao` nem
`descricaoLesao`, e SHALL registrar um evento `REPORTED` de autor `ATHLETE`. Se houver pedido
`PENDING`, o endpoint SHALL mudar o pedido para `CANCELLED` na mesma operação, sem endpoint de
cancelamento à parte. O reporte com lesão ativa SHALL fazer `LESAO_REPORTADA` voltar à fila de atenção.

#### Scenario: Dor volta com pedido pendente
- **WHEN** o atleta tem lesão ativa ("dor no joelho") e pedido `PENDING`, e chama `POST /me/lesao` com "a dor voltou" em 30/11
- **THEN** o pedido vira `CANCELLED`, `temLesao` e `descricaoLesao` ("dor no joelho") não mudam, existe um evento `REPORTED`, e a fila mostra `LESAO_REPORTADA`

#### Scenario: Reporte com lesão ativa sem descrição
- **WHEN** o atleta tem lesão ativa, sem pedido pendente, e chama `POST /me/lesao` sem `descricao`
- **THEN** a chamada é aceita, a lesão não muda e existe um novo evento `REPORTED`

### Requirement: Atleta não edita a descrição depois de reportar

O atleta SHALL NOT ter endpoint nem campo para editar `descricaoLesao` depois do reporte. `POST
/me/lesao` com lesão ativa MUST NOT alterar `descricaoLesao`, mesmo com `descricao` preenchida. Para
complementar ou corrigir, o atleta SHALL reportar de novo, e o novo texto fica no evento `REPORTED`.

#### Scenario: Novo reporte não troca a descrição da lesão ativa
- **WHEN** o atleta com lesão ativa "dor no joelho" chama `POST /me/lesao` com `descricao = "torção no tornozelo"`
- **THEN** `descricaoLesao` continua "dor no joelho" e o novo evento `REPORTED` guarda "torção no tornozelo"

### Requirement: Atleta sinaliza melhora sem alterar a lesão

`POST /api/v1/atletas/me/lesao/sinal-liberacao` SHALL aceitar `tipo ∈ {SEM_DOR, LIBERADO_MEDICO}` e
MUST NOT aceitar texto. O endpoint SHALL registrar um evento `CLEARANCE_REQUESTED` com `request_status =
PENDING` e SHALL NOT alterar `temLesao`. Sem lesão ativa, o endpoint SHALL responder `409` com
`code = SEM_LESAO_ATIVA`. Com pedido `PENDING` aberto, o endpoint SHALL responder `409` com `code =
PEDIDO_JA_PENDENTE`, e o pedido pendente SHALL permanecer o mesmo; o sistema SHALL NOT ter estado
`SUPERSEDED`. O banco SHALL garantir no máximo um pedido `PENDING` por atleta. A leitura do estado
e a gravação SHALL rodar com a linha do atleta travada (`SELECT ... FOR UPDATE`), para que um
pedido concorrente com a liberação não grave `PENDING` depois do `CLEARED`.

#### Scenario: Sinal SEM_DOR cria pedido pendente
- **WHEN** o atleta com lesão ativa sinaliza `SEM_DOR` em 28/11
- **THEN** `temLesao` segue `true` e existe um evento `CLEARANCE_REQUESTED` com `request_status = PENDING` e `signal = SEM_DOR`

#### Scenario: Sinal com pedido pendente
- **WHEN** o atleta tem pedido `PENDING` e sinaliza `LIBERADO_MEDICO`
- **THEN** a resposta é `409` com `code = PEDIDO_JA_PENDENTE` e o pedido pendente continua o mesmo

#### Scenario: Sinal sem lesão ativa
- **WHEN** o atleta sem lesão ativa sinaliza melhora
- **THEN** a resposta é `409` com `code = SEM_LESAO_ATIVA` e nenhum evento é gravado

#### Scenario: Pedido concorrente com a liberação
- **WHEN** o atleta sinaliza `SEM_DOR` no mesmo instante em que o treinador libera a lesão
- **THEN** uma transação espera a trava da outra: se o pedido entra primeiro, a liberação resolve o `PENDING` como `CONFIRMED`; se a liberação entra primeiro, o pedido responde `409 SEM_LESAO_ATIVA` e não fica `PENDING` órfão

### Requirement: Treinador confirma a liberação

`POST /api/v1/atletas/{id}/lesao/liberacao` (`TECNICO`/`ADMIN`, sem `@RequireTenant`: o `404` vem do
`findByIdAndTenantId`) SHALL aplicar a regra da `add-injury-clearance-coach` (`dataUltimaLesao = hoje`,
linha de `historicoLesoes` só com data e tipo, `temLesao = false`), registrar um evento `CLEARED` de
autor `COACH` com o `user_id` do treinador e, se houver pedido `PENDING`, resolvê-lo como `CONFIRMED`
na mesma transação. O endpoint SHALL funcionar com ou sem pedido do atleta e SHALL aceitar
`observacao` opcional com até 500 caracteres, gravada só no evento `CLEARED` (exibir ao atleta é da
fatia B). Sem lesão ativa, o endpoint SHALL responder `409` com `code = SEM_LESAO_ATIVA` e nada SHALL
ser gravado. A mesma regra e a mesma auditoria SHALL valer quando o treinador desmarca a lesão pelo
`AtletaDialog` (`PUT` na transição `true → false`): o `updateAtleta` SHALL registrar `CLEARED` com o
`user_id` do treinador, com ou sem pedido, e resolver o pendente como `CONFIRMED`. Os dois caminhos
SHALL usar a mesma regra compartilhada, `InjuryClearanceRule.apply`, que recebe a data de hoje e não
copia o texto livre para `historicoLesoes`. Os dois caminhos SHALL ler o atleta com
`SELECT ... FOR UPDATE`.

#### Scenario: Treinador confirma pedido pendente
- **WHEN** há pedido `PENDING` do atleta e o treinador confirma em 28/11
- **THEN** `dataUltimaLesao = 28/11`, `temLesao = false`, o pedido vira `CONFIRMED`, o evento `CLEARED` tem o `user_id` do treinador, e o motivo sai da fila

#### Scenario: Treinador libera sem pedido do atleta
- **WHEN** o atleta tem lesão ativa, sem pedido, e o treinador chama `POST /{id}/lesao/liberacao` com `observacao = "retorno gradual"`
- **THEN** a lesão é liberada, existe `CLEARED` com o texto "retorno gradual" e nenhum pedido é alterado

#### Scenario: Liberação pelo AtletaDialog grava trilha
- **WHEN** o treinador desmarca a lesão pelo `AtletaDialog` e salva, sem pedido pendente
- **THEN** existe um evento `CLEARED` com o `user_id` do treinador

#### Scenario: Histórico não guarda o texto livre
- **WHEN** o treinador libera a lesão cuja `descricaoLesao` era "dor no joelho"
- **THEN** `historicoLesoes` ganha a linha "`<data> — liberada`" e não contém "dor no joelho"; o texto fica no evento `REPORTED`

#### Scenario: Liberação sem lesão ativa
- **WHEN** o atleta não tem lesão ativa e o treinador chama `POST /{id}/lesao/liberacao`
- **THEN** a resposta é `409` com `code = SEM_LESAO_ATIVA` e nenhum evento é gravado

### Requirement: Treinador recusa o pedido de liberação

`POST /api/v1/atletas/{id}/lesao/sinal-liberacao/recusa` (`TECNICO`/`ADMIN`, sem `@RequireTenant`) SHALL
mudar o pedido `PENDING` para `DECLINED`, registrar um evento `CLEARANCE_DECLINED` de autor `COACH` e
aceitar `observacao` opcional com até 500 caracteres, gravada só no evento. A recusa SHALL NOT alterar
`temLesao`. Sem pedido pendente, o endpoint SHALL responder `409` com `code = SEM_PEDIDO_PENDENTE`. A
leitura e a escrita SHALL rodar com a linha do atleta travada (`SELECT ... FOR UPDATE`): duas
decisões concorrentes sobre o mesmo pedido serializam e a segunda responde `SEM_PEDIDO_PENDENTE`. A
exibição da recusa ao atleta ("o treinador manteve a recuperação" e a observação) é da fatia B.

#### Scenario: Treinador recusa com observação
- **WHEN** há pedido `PENDING` e o treinador recusa com `observacao = "mais uma semana"`
- **THEN** o pedido vira `DECLINED`, a lesão continua ativa, e o texto "mais uma semana" fica no evento `CLEARANCE_DECLINED`

#### Scenario: Recusa sem pedido pendente
- **WHEN** o treinador chama a recusa e o atleta não tem pedido `PENDING`
- **THEN** a resposta é `409` com `code = SEM_PEDIDO_PENDENTE` e nada é gravado

### Requirement: Treinador dá ciência da lesão reportada

`POST /api/v1/atletas/{id}/lesao/ciencia` (`TECNICO`/`ADMIN`, sem `@RequireTenant`) SHALL registrar um
evento `ACKNOWLEDGED` de autor `COACH` e SHALL tirar `LESAO_REPORTADA` da fila. Uma única ciência por
atleta SHALL cobrir todos os `REPORTED` pendentes do episódio aberto. A ciência SHALL NOT alterar a
lesão (`temLesao`, `descricaoLesao`, histórico). O endpoint SHALL ser idempotente: sem
`LESAO_REPORTADA` em aberto, SHALL responder `204` e SHALL NOT gravar evento. A leitura e a escrita
SHALL rodar com a linha do atleta travada (`SELECT ... FOR UPDATE`), para não gravar ciência
depois de uma liberação concorrente. Não há rate limit nesta fatia.

#### Scenario: Ciência não muda a lesão
- **WHEN** o atleta tem `LESAO_REPORTADA` na fila e o treinador chama `POST /{id}/lesao/ciencia`
- **THEN** o motivo sai da fila e a lesão continua ativa

#### Scenario: Ciência cobre todos os reportes pendentes
- **WHEN** o atleta tem dois eventos `REPORTED` sem ciência (reportes de 26/11 e 30/11) e o treinador chama `POST /{id}/lesao/ciencia` uma vez
- **THEN** um único evento `ACKNOWLEDGED` cobre os dois e `LESAO_REPORTADA` sai da fila

#### Scenario: Ciência repetida sem reporte aberto
- **WHEN** o treinador repete `POST /{id}/lesao/ciencia` depois da ciência anterior
- **THEN** a resposta é `204` e nenhum evento novo é gravado

### Requirement: Liberar exige ter visto o reporte

Enquanto houver `LESAO_REPORTADA` em aberto (um `REPORTED` do atleta sem `ACKNOWLEDGED`, `CLEARED` ou
`CLEARANCE_DECLINED` posterior no episódio), a transição `true → false` do `PUT` do atleta e `POST
/{id}/lesao/liberacao` SHALL responder `409` com `code = LESAO_REPORTADA_NAO_VISTA` e nada SHALL ser
gravado. A checagem SHALL rodar com a linha do atleta travada (`SELECT ... FOR UPDATE`); `tb_atleta`
MUST NOT ganhar `@Version`. Depois da ciência, a mesma chamada SHALL liberar. A regra MUST NOT depender
de campo novo em `AtletaInputDto` ou `AtletaOutputDto`.

#### Scenario: Liberação bloqueada com reporte sem ciência
- **WHEN** o `AtletaDialog` foi aberto antes de o atleta reportar "dor no joelho" em 29/11, e o treinador salva com `temLesao = false` ou chama `POST /{id}/lesao/liberacao`
- **THEN** a resposta é `409` com `code = LESAO_REPORTADA_NAO_VISTA` e a lesão continua ativa

#### Scenario: Liberação depois da ciência
- **WHEN** o treinador dá ciência do reporte de 29/11 e repete a mesma chamada de liberação
- **THEN** a lesão é liberada

### Requirement: Onboarding concluído não escreve a lesão

`concluirOnboarding` com perfil já `COMPLETO` SHALL NOT copiar `temLesao`, `descricaoLesao`,
`dataUltimaLesao` nem `historicoLesoes` do rascunho para o atleta; o restante da conclusão SHALL seguir
como hoje. `salvarRascunho` SHALL continuar aceitando os campos de lesão, que MUST NOT ter efeito depois
da primeira conclusão. A recusa SHALL NOT depender do guard de `409` por `atleta.updatedAt` posterior ao
rascunho.

#### Scenario: Atleta tenta se liberar pelo onboarding
- **WHEN** o atleta com onboarding `COMPLETO` e lesão ativa reporta em 29/11, salva depois um rascunho com `temLesao = false` e conclui de novo
- **THEN** `temLesao`, `descricaoLesao`, `dataUltimaLesao` e `historicoLesoes` não mudam, sem que o `409` do `updatedAt` seja o que faz o teste passar

### Requirement: Isolamento por tenant e por identidade

Os endpoints `/{id}/lesao/*` SHALL localizar o atleta por `findByIdAndTenantId` e SHALL responder `404`,
sem nenhum efeito, quando o atleta é de outro tenant. Eles MUST NOT usar `@RequireTenant`: o aspecto
lança `AccessDeniedException` (mapeada para `403` pelo `GlobalExceptionHandler`) antes do lookup e
contradiz o `404`. Os endpoints `/me/lesao*` SHALL resolver o atleta pelo token
(`AuthenticatedAtletaResolver`), SHALL NOT receber id na URL nem no corpo e SHALL afetar só o próprio
atleta. Os cinco endpoints SHALL ficar em `InjuryClearanceController` sob `/api/v1/atletas`, com
`@PreAuthorize` por método: `ATLETA` nos `/me` e `TECNICO`/`ADMIN` nos `/{id}`.

#### Scenario: Treinador de outro tenant
- **WHEN** um treinador de outro tenant chama qualquer `/{id}/lesao/*` para um atleta deste tenant
- **THEN** a resposta é `404` (não `403`), e nenhum evento nem alteração é gravado

#### Scenario: Endpoints /me afetam só o próprio atleta
- **WHEN** o atleta autenticado A chama `POST /me/lesao` e existe um atleta B no mesmo tenant
- **THEN** só A é alterado, e a chamada não tem parâmetro de id

### Requirement: Observação do treinador nunca entra no prompt

A observação do treinador (`CLEARED`, `CLEARANCE_DECLINED`) SHALL NOT entrar no prompt de geração de
plano. O prompt SHALL continuar lendo só `descricaoLesao` e `historicoLesoes`. A `descricao` escrita
pelo atleta num reporte sem lesão ativa SHALL passar a ser uma das fontes de `descricaoLesao`.

#### Scenario: Observação fora do prompt
- **WHEN** o treinador confirma a liberação com `observacao = "mais uma semana"` e um plano é gerado depois
- **THEN** o texto "mais uma semana" não aparece no prompt

### Requirement: Trilha de eventos append-only

A tabela `tb_injury_event` SHALL guardar os eventos `REPORTED`, `CLEARANCE_REQUESTED`, `CLEARED`,
`CLEARANCE_DECLINED` e `ACKNOWLEDGED`, com autor (`ATHLETE`/`COACH`), `author_user_id`, `signal`
(`SEM_DOR`/`LIBERADO_MEDICO`), `text` (até 500) e `request_status`. `request_status` SHALL existir só em
`CLEARANCE_REQUESTED` e SHALL ser a única coluna alterada depois do insert (com `resolved_at`), nas
transições `PENDING → CONFIRMED | DECLINED | CANCELLED`. O sinal do atleta SHALL NOT ter `text`. Um índice
parcial único, `uk_injury_event_pending`, SHALL garantir um `PENDING` por atleta, e toda consulta SHALL
filtrar por `tenant_id`. O estado da lesão SHALL continuar em `tb_atleta`. `created_at` SHALL ser gerado
pelo banco com `clock_timestamp()` (não `NOW()`, que é o início da transação), para que dois eventos
gravados na mesma transação tenham instantes distintos, e a ordem dos eventos SHALL ser por `created_at`.

#### Scenario: Eventos da mesma transação em ordem
- **WHEN** o atleta com pedido `PENDING` reporta "a dor voltou" em 30/11 e o serviço grava o `REPORTED` e muda o pedido para `CANCELLED` na mesma transação
- **THEN** os dois eventos têm `created_at` distintos e o `REPORTED` é o mais recente

#### Scenario: Segundo pendente rejeitado pelo índice
- **WHEN** um segundo `CLEARANCE_REQUESTED` com `request_status = PENDING` é inserido para o atleta que já tem um pendente
- **THEN** o índice `uk_injury_event_pending` rejeita o insert

#### Scenario: Evento resolvido muda só o status
- **WHEN** o treinador confirma um pedido `PENDING`
- **THEN** a linha do pedido muda só `request_status` (`CONFIRMED`) e `resolved_at`, e a decisão é um novo evento `CLEARED`

### Requirement: Textos da trilha anonimizados no soft delete

`deleteAtleta` SHALL anonimizar os textos de `tb_injury_event` do atleta gravando `text = null`, no
mesmo padrão do ledger de LLM (`add-plan-generation-ledger`, D7, que faz `responseJson = null`), porque
o soft delete nunca dispara o `ON DELETE CASCADE`. As demais colunas SHALL permanecer. O
`deleteAtleta` SHALL também anular `descricaoLesao` e `historicoLesoes` em `tb_atleta`: o histórico
gravado antes desta change pode conter texto livre do atleta. `ativo = INATIVO` SHALL continuar, e
a operação SHALL ser idempotente.

#### Scenario: Atleta excluído
- **WHEN** o atleta com um `REPORTED` ("dor no joelho") e um `CLEARED` (observação do treinador) é excluído por `deleteAtleta`
- **THEN** o campo `text` dos dois eventos fica `null`

#### Scenario: Texto clínico do atleta excluído
- **WHEN** o atleta com `descricaoLesao = "dor no joelho"` e `historicoLesoes` com uma linha antiga de texto livre é excluído por `deleteAtleta`
- **THEN** `descricaoLesao` e `historicoLesoes` ficam `null`, o `text` de todos os eventos fica `null` e o atleta fica `INATIVO`

### Requirement: Contrato de resposta dos endpoints

`POST /api/v1/atletas/me/lesao` SHALL responder `200` com `{temLesao, descricaoLesao}`, refletindo o
que ficou gravado (com lesão ativa, a descrição anterior, não a nova). `POST
/api/v1/atletas/me/lesao/sinal-liberacao`, `POST /api/v1/atletas/{id}/lesao/liberacao`, `POST
/api/v1/atletas/{id}/lesao/sinal-liberacao/recusa` e `POST /api/v1/atletas/{id}/lesao/ciencia` SHALL
responder `204` sem corpo. O `409` SHALL trazer `{status, error, message, code}` e o `404` SHALL
seguir o corpo do handler atual. Nenhum endpoint SHALL devolver observação do treinador nesta
fatia.

#### Scenario: Reporte devolve o estado gravado
- **WHEN** o atleta sem lesão ativa chama `POST /me/lesao` com "dor no joelho"
- **THEN** a resposta é `200` com `temLesao = true` e `descricaoLesao = "dor no joelho"`

#### Scenario: Reporte com lesão ativa devolve a descrição antiga
- **WHEN** o atleta com lesão ativa (`descricaoLesao = "dor no joelho"`) chama `POST /me/lesao` com "torção no tornozelo"
- **THEN** a resposta é `200` com `temLesao = true` e `descricaoLesao = "dor no joelho"`

#### Scenario: Sinal, decisão e ciência sem corpo
- **WHEN** o atleta sinaliza `SEM_DOR` e o treinador libera, recusa outro pedido e dá ciência
- **THEN** cada uma das respostas é `204` sem corpo

#### Scenario: Erro traz o code
- **WHEN** o atleta sem lesão ativa sinaliza `SEM_DOR`
- **THEN** o corpo do `409` traz `code = SEM_LESAO_ATIVA`

### Requirement: Escritas na lesão invalidam o cache

Os caminhos novos que alteram `tb_atleta` (reporte e confirmação) SHALL fazer `@CacheEvict` de `atletas`,
`atletas-list` e `metadados-atleta`, como o `updateAtleta`, para que a fila e o planner não leiam o
estado antigo.

#### Scenario: Reporte invalida o cache
- **WHEN** o atleta reporta lesão e, em seguida, a fila ou o planner lê o atleta
- **THEN** a leitura vê `temLesao = true`, sem estado antigo em `atletas`, `atletas-list` ou `metadados-atleta`

### Requirement: Conflitos 409 trazem code no corpo

Uma exceção nova com `code`, com handler novo, SHALL responder `409` com `code` no corpo, com os valores
`SEM_LESAO_ATIVA`, `PEDIDO_JA_PENDENTE`, `SEM_PEDIDO_PENDENTE` e `LESAO_REPORTADA_NAO_VISTA`. Não existe
`LESAO_JA_ATIVA`: nenhum fluxo o produz. O `DomainConflictException` existente SHALL NOT mudar. O front
SHALL decidir pela `code`, nunca pela `message`.

#### Scenario: Corpo do 409
- **WHEN** o treinador libera com `LESAO_REPORTADA` em aberto
- **THEN** o corpo do `409` traz `code = LESAO_REPORTADA_NAO_VISTA`, e o front mostra a mensagem do `AtletaDialog` a partir do `code`

#### Scenario: Sinal de melhora com pedido pendente
- **WHEN** o atleta com pedido `PENDING` chama `POST /me/lesao/sinal-liberacao`
- **THEN** o corpo do `409` traz `code = PEDIDO_JA_PENDENTE`

### Requirement: Home do atleta carrega o estado mínimo da lesão

`GET /api/v1/atletas/me/home` (`AtletaHomeDto`) SHALL trazer `temLesao` (booleano) e `descricaoLesao`
(omitida quando não há lesão ativa), lidos do atleta do token. É a fonte do bloco do check-in nesta
fatia: a fatia A MUST NOT criar endpoint de leitura novo (`GET /me/lesao` é da fatia
B). O payload MUST NOT trazer observação do treinador, histórico nem evento da trilha.

#### Scenario: Home com lesão ativa
- **WHEN** o atleta com lesão ativa `fascite plantar no pé direito` chama `GET /api/v1/atletas/me/home`
- **THEN** a resposta traz `temLesao = true` e `descricaoLesao = "fascite plantar no pé direito"`

#### Scenario: Home sem lesão ativa
- **WHEN** o atleta sem lesão ativa chama `GET /api/v1/atletas/me/home`
- **THEN** a resposta traz `temLesao = false` e omite `descricaoLesao`

### Requirement: Entrada fixa do sinal de dor na Home

A Home SHALL mostrar, abaixo da linha de estado do check-in, a linha de entrada "Senti dor ou lesão
nova", visível com o check-in de hoje pendente e com o check-in feito. Um toque SHALL abrir a rota
`/athlete/lesao/nova` (tela de descrição em página cheia). A linha MUST NOT ser um botão preenchido:
o botão vermelho preenchido fica no card do check-in com lesão ativa e na tela de descrição.

Duas pontes contextuais SHALL levar à mesma rota, com o mesmo destino, e MUST NOT gravar dado nem
alterar o check-in salvo (o toque só navega):

- no card do check-in expandido, quando `Dores` estiver no pior nível ("fortes"), a ponte "Está
  doendo? Avise seu treinador"; nos outros níveis, ela não aparece;
- no feedback pós-treino, quando o atleta marcar a sensação `DOR`, a ponte "Quer explicar para seu
  treinador?"; sem `DOR` marcada, ela não aparece.

#### Scenario: Linha fixa com check-in pendente
- **WHEN** o atleta abre a Home com o check-in de hoje pendente
- **THEN** vê a linha "Senti dor ou lesão nova" abaixo da linha do check-in, e um toque abre `/athlete/lesao/nova`

#### Scenario: Linha fixa com check-in feito
- **WHEN** o check-in de hoje já foi salvo
- **THEN** a linha continua visível, sem exigir abrir o card pelo "Editar"

#### Scenario: Ponte com Dores em fortes
- **WHEN** o atleta abre o card do check-in e coloca Dores em "fortes"
- **THEN** a ponte "Está doendo? Avise seu treinador" aparece e leva a `/athlete/lesao/nova`; em "ok" ou "bom" (ou "leves"), ela não aparece

#### Scenario: Ponte no feedback pós-treino
- **WHEN** o atleta marca a sensação `DOR` no feedback pós-treino
- **THEN** a ponte "Quer explicar para seu treinador?" aparece e leva a `/athlete/lesao/nova`; sem `DOR` marcada, ela não aparece

### Requirement: Check-in do atleta mostra o estado da lesão

No check-in de prontidão, com lesão ativa (lida de `temLesao` e `descricaoLesao` no payload da Home),
o atleta SHALL ver o bloco "Lesão em acompanhamento"
(descrição e o aviso de que o plano não muda até o treinador decidir, e que o ajuste de carga é dele),
os dois sinais (`SEM_DOR`, `LIBERADO_MEDICO`) e o botão vermelho "Senti dor ou lesão nova". O "modo
seguro" é **aviso apenas**: nenhum campo ou estado novo no plano. Sem lesão, o atleta SHALL ver só o
botão vermelho no card e o controle de dor 0–10 de hoje, além da linha fixa da Home (requisito
"Entrada fixa do sinal de dor na Home"). O controle de dor 0–10 SHALL ser o mesmo campo que já existe
no check-in, com e sem lesão ativa. A copy SHALL ser: bloco "Lesão em acompanhamento" com a descrição e
a linha "Seu plano não muda até o treinador decidir. Ajustar a carga é com ele.", sem volume nem km da
semana; sob o botão vermelho, "Vale na hora: o treinador é avisado e os próximos treinos saem em modo
seguro.". Os textos SHALL ser neutros, sem conselho clínico, e usar "treinador", não "coach".
A tela de espera em 3 passos, a escala de 4 níveis e o resultado da decisão no check-in são da fatia B.

#### Scenario: Bloco de lesão no check-in
- **WHEN** o atleta com lesão ativa, sem pedido pendente, abre o check-in
- **THEN** vê "Lesão em acompanhamento" com a descrição, o aviso de que o plano não muda até o treinador decidir, os dois sinais e o botão vermelho

#### Scenario: Sem lesão no check-in
- **WHEN** o atleta sem lesão ativa abre o check-in
- **THEN** vê só o botão vermelho "Senti dor ou lesão nova" e o controle de dor 0–10 de hoje, sem o bloco de lesão

### Requirement: Check-in inline preserva a dor não editada

No check-in inline da Home, o campo que o atleta não editou SHALL ser enviado com o valor já salvo no
check-in de hoje, não remapeado para os 3 níveis do controle inline. Editar o sono MUST NOT alterar
`doresMusculares` (nem qualquer outro campo não editado). A correção vale para o inline da Home; a
escala de 4 níveis do check-in é da fatia B.

#### Scenario: Editar o sono mantém a dor salva
- **WHEN** o check-in de hoje tem `doresMusculares = 5` e o atleta muda só o sono no inline da Home
- **THEN** o check-in é salvo com o sono novo e `doresMusculares = 5`

## Notas de elaboração

Decisões de 16/12 que fecharam as questões abertas do delta de staging e da revisão Full:

- **`LESAO_JA_ATIVA` não existe:** `POST /me/lesao` com lesão ativa é permitido e cancelar o pedido
  é o comportamento esperado; o `code` saiu do D6.
- **Sinal com pedido pendente:** `409 PEDIDO_JA_PENDENTE`.
- **Sem lesão ativa:** `POST /{id}/lesao/liberacao` → `409 SEM_LESAO_ATIVA`; `POST /{id}/lesao/ciencia`
  é idempotente (`204`, sem evento) sem `LESAO_REPORTADA` em aberto.
- **Anonimização:** `text = null`, como o ledger faz `responseJson = null`.
- **Descrição:** o atleta não edita depois de reportar; reporta de novo.
- **Corrida reporte x liberação:** trava de linha (`SELECT ... FOR UPDATE`) em todas as escritas do
  episódio (reporte, sinal, liberação, recusa e ciência), sem `@Version`, com teste de
  concorrência (ADR-0016, 17/12).
- **`historicoLesoes`:** só data e tipo; o texto livre fica em `tb_injury_event`.
- **Cross-tenant:** sem `@RequireTenant` nos `/{id}`; `404` pelo `findByIdAndTenantId` (CA11).
- **Ciência:** uma por atleta cobre todos os reportes pendentes; sem rate limit agora.
- **Modo seguro:** aviso apenas; o plano não muda e o ajuste de carga é do treinador.

## Cobertura de critérios de aceite

| CA | Cenário |
|----|---------|
| CA1 | Atleta sem lesão reporta dor no joelho |
| CA2 | Coberto em `coach-injury-attention`: Lesão reportada aparece como CRITICA |
| CA3 | Ciência não muda a lesão |
| CA4 | Reporte não reabre a semana aprovada |
| CA5 | Dor volta com pedido pendente |
| CA6 | Sinal SEM_DOR cria pedido pendente (evidência em `coach-injury-attention`: Pedido com evidência de dor) |
| CA7 | Sinal com pedido pendente |
| CA8 | Treinador confirma pedido pendente |
| CA9 | Treinador recusa com observação |
| CA10 | Sinal sem lesão ativa |
| CA11 | Treinador de outro tenant |
| CA12 | Endpoints /me afetam só o próprio atleta |
| CA13 | Observação fora do prompt |
| CA14 | Atleta tenta se liberar pelo onboarding |
| CA15 | Liberação bloqueada com reporte sem ciência |
| CA16 | Liberação pelo AtletaDialog grava trilha |
| CA17 | Coberto em `coach-injury-attention`: Pedido de 120 dias continua na fila |
| CA23 | Editar o sono mantém a dor salva |
| CA27 | Home traz o estado mínimo da lesão (`/me/home`) |
| CA28 | Linha fixa "Senti dor ou lesão nova" na Home com check-in pendente e feito |
| CA29 | Ponte "Está doendo? Avise seu treinador" só com Dores em "fortes" |
| CA30 | Ponte no feedback pós-treino só com a sensação `DOR` |
| CA31 | Texto clínico do atleta excluído |
