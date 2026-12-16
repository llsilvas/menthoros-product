# Spec delta: athlete-injury-clearance

> Capability nova: o atleta reporta lesão e sinaliza melhora; o coach decide a liberação. Piorar vale
> na hora, melhorar só com a confirmação do coach. A fila de atenção que consome esses eventos é a
> capability `coach-injury-attention`.

## ADDED Requirements

### Requirement: Atleta reporta lesão nova

`POST /api/v1/atletas/me/lesao` (papel `ATLETA`) SHALL aceitar `descricao` com até 500 caracteres. Sem
lesão ativa, a `descricao` MUST ser obrigatória, e o endpoint SHALL gravar `temLesao = true` e
`descricaoLesao = descricao` e registrar um evento `REPORTED` de autor `ATHLETE`. Depois do reporte, o
`InjuryPolicyResolver` SHALL devolver `RECOVERY` / `INJURY_ACTIVE`. O reporte SHALL NOT reabrir, alterar
nem regerar a semana já gerada ou aprovada (status, treinos e `review_status` SHALL permanecer iguais).
Uma `descricao` ausente (sem lesão ativa) ou acima de 500 caracteres SHALL ser rejeitada e nada SHALL
ser gravado.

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
`SUPERSEDED`. O banco SHALL garantir no máximo um pedido `PENDING` por atleta.

#### Scenario: Sinal SEM_DOR cria pedido pendente
- **WHEN** o atleta com lesão ativa sinaliza `SEM_DOR` em 28/11
- **THEN** `temLesao` segue `true` e existe um evento `CLEARANCE_REQUESTED` com `request_status = PENDING` e `signal = SEM_DOR`

#### Scenario: Sinal com pedido pendente
- **WHEN** o atleta tem pedido `PENDING` e sinaliza `LIBERADO_MEDICO`
- **THEN** a resposta é `409` com `code = PEDIDO_JA_PENDENTE` e o pedido pendente continua o mesmo

#### Scenario: Sinal sem lesão ativa
- **WHEN** o atleta sem lesão ativa sinaliza melhora
- **THEN** a resposta é `409` com `code = SEM_LESAO_ATIVA` e nenhum evento é gravado

### Requirement: Coach confirma a liberação

`POST /api/v1/atletas/{id}/lesao/liberacao` (`TECNICO`/`ADMIN`, `@RequireTenant`) SHALL aplicar a regra
da `add-injury-clearance-coach` (`dataUltimaLesao = hoje`, descrição arquivada no histórico, `temLesao =
false`), registrar um evento `CLEARED` de autor `COACH` com o `user_id` do coach e, se houver pedido
`PENDING`, resolvê-lo como `CONFIRMED` na mesma transação. O endpoint SHALL funcionar com ou sem pedido
do atleta e SHALL aceitar `observacao` opcional com até 500 caracteres, exibida ao atleta. Sem lesão
ativa, o endpoint SHALL responder `409` com `code = SEM_LESAO_ATIVA` e nada SHALL ser gravado. A mesma
regra e a mesma auditoria SHALL valer quando o coach desmarca a lesão pelo `AtletaDialog` (`PUT` na
transição `true → false`): o `updateAtleta` SHALL registrar `CLEARED` com o `user_id` do coach, com ou
sem pedido, e resolver o pendente como `CONFIRMED`. Os dois caminhos SHALL usar a mesma regra
compartilhada, `InjuryClearanceRule.apply`, que recebe a data de hoje e a descrição anterior lida antes
do `updateEntity`.

#### Scenario: Coach confirma pedido pendente
- **WHEN** há pedido `PENDING` do atleta e o coach confirma em 28/11
- **THEN** `dataUltimaLesao = 28/11`, `temLesao = false`, o pedido vira `CONFIRMED`, o evento `CLEARED` tem o `user_id` do coach, e o motivo sai da fila

#### Scenario: Coach libera sem pedido do atleta
- **WHEN** o atleta tem lesão ativa, sem pedido, e o coach chama `POST /{id}/lesao/liberacao` com `observacao = "retorno gradual"`
- **THEN** a lesão é liberada, existe `CLEARED` com o texto "retorno gradual" e nenhum pedido é alterado

#### Scenario: Liberação pelo AtletaDialog grava trilha
- **WHEN** o coach desmarca a lesão pelo `AtletaDialog` e salva, sem pedido pendente
- **THEN** existe um evento `CLEARED` com o `user_id` do coach

#### Scenario: Liberação sem lesão ativa
- **WHEN** o atleta não tem lesão ativa e o coach chama `POST /{id}/lesao/liberacao`
- **THEN** a resposta é `409` com `code = SEM_LESAO_ATIVA` e nenhum evento é gravado

### Requirement: Coach recusa o pedido de liberação

`POST /api/v1/atletas/{id}/lesao/sinal-liberacao/recusa` (`TECNICO`/`ADMIN`, `@RequireTenant`) SHALL
mudar o pedido `PENDING` para `DECLINED`, registrar um evento `CLEARANCE_DECLINED` de autor `COACH` e
aceitar `observacao` opcional com até 500 caracteres. A recusa SHALL NOT alterar `temLesao`. Sem pedido
pendente, o endpoint SHALL responder `409` com `code = SEM_PEDIDO_PENDENTE`. O atleta SHALL ver no
check-in "o treinador manteve a recuperação" e a observação do coach.

#### Scenario: Coach recusa com observação
- **WHEN** há pedido `PENDING` e o coach recusa com `observacao = "mais uma semana"`
- **THEN** o pedido vira `DECLINED`, a lesão continua ativa, e o check-in do atleta mostra "o treinador manteve a recuperação" e "mais uma semana"

#### Scenario: Recusa sem pedido pendente
- **WHEN** o coach chama a recusa e o atleta não tem pedido `PENDING`
- **THEN** a resposta é `409` com `code = SEM_PEDIDO_PENDENTE` e nada é gravado

### Requirement: Coach dá ciência da lesão reportada

`POST /api/v1/atletas/{id}/lesao/ciencia` (`TECNICO`/`ADMIN`, `@RequireTenant`) SHALL registrar um
evento `ACKNOWLEDGED` de autor `COACH` e SHALL tirar `LESAO_REPORTADA` da fila. A ciência SHALL NOT
alterar a lesão (`temLesao`, `descricaoLesao`, histórico). O endpoint SHALL ser idempotente: sem
`LESAO_REPORTADA` em aberto, SHALL responder `204` e SHALL NOT gravar evento.

#### Scenario: Ciência não muda a lesão
- **WHEN** o atleta tem `LESAO_REPORTADA` na fila e o coach chama `POST /{id}/lesao/ciencia`
- **THEN** o motivo sai da fila e a lesão continua ativa

#### Scenario: Ciência repetida sem reporte aberto
- **WHEN** o coach repete `POST /{id}/lesao/ciencia` depois da ciência anterior
- **THEN** a resposta é `204` e nenhum evento novo é gravado

### Requirement: Liberar exige ter visto o reporte

Enquanto houver `LESAO_REPORTADA` em aberto (um `REPORTED` do atleta sem `ACKNOWLEDGED`, `CLEARED` ou
`CLEARANCE_DECLINED` posterior no episódio), a transição `true → false` do `PUT` do atleta e `POST
/{id}/lesao/liberacao` SHALL responder `409` com `code = LESAO_REPORTADA_NAO_VISTA` e nada SHALL ser
gravado. Depois da ciência, a mesma chamada SHALL liberar. A regra MUST NOT depender de campo novo em
`AtletaInputDto` ou `AtletaOutputDto`.

#### Scenario: Liberação bloqueada com reporte sem ciência
- **WHEN** o `AtletaDialog` foi aberto antes de o atleta reportar "dor no joelho" em 29/11, e o coach salva com `temLesao = false` ou chama `POST /{id}/lesao/liberacao`
- **THEN** a resposta é `409` com `code = LESAO_REPORTADA_NAO_VISTA` e a lesão continua ativa

#### Scenario: Liberação depois da ciência
- **WHEN** o coach dá ciência do reporte de 29/11 e repete a mesma chamada de liberação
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
sem nenhum efeito, quando o atleta é de outro tenant. Os endpoints `/me/lesao*` SHALL resolver o atleta
pelo token (`AuthenticatedAtletaResolver`), SHALL NOT receber id na URL nem no corpo e SHALL afetar só o
próprio atleta. Os sete endpoints SHALL ficar em `InjuryClearanceController` sob `/api/v1/atletas`, com
`@PreAuthorize` por método: `ATLETA` nos `/me` e `TECNICO`/`ADMIN` com `@RequireTenant` nos `/{id}`.

#### Scenario: Coach de outro tenant
- **WHEN** um coach de outro tenant chama qualquer `/{id}/lesao/*` para um atleta deste tenant
- **THEN** a resposta é `404` e nenhum evento nem alteração é gravado

#### Scenario: Endpoints /me afetam só o próprio atleta
- **WHEN** o atleta autenticado A chama `POST /me/lesao` e existe um atleta B no mesmo tenant
- **THEN** só A é alterado, e a chamada não tem parâmetro de id

### Requirement: Observação do coach nunca entra no prompt

A observação do coach (`CLEARED`, `CLEARANCE_DECLINED`) SHALL NOT entrar no prompt de geração de plano.
O prompt SHALL continuar lendo só `descricaoLesao` e `historicoLesoes`. A `descricao` escrita pelo
atleta num reporte sem lesão ativa SHALL passar a ser uma das fontes de `descricaoLesao`.

#### Scenario: Observação fora do prompt
- **WHEN** o coach confirma a liberação com `observacao = "mais uma semana"` e um plano é gerado depois
- **THEN** o texto "mais uma semana" não aparece no prompt

### Requirement: Trilha de eventos append-only

A tabela `tb_injury_event` SHALL guardar os eventos `REPORTED`, `CLEARANCE_REQUESTED`, `CLEARED`,
`CLEARANCE_DECLINED` e `ACKNOWLEDGED`, com autor (`ATHLETE`/`COACH`), `author_user_id`, `signal`
(`SEM_DOR`/`LIBERADO_MEDICO`), `text` (até 500) e `request_status`. `request_status` SHALL existir só em
`CLEARANCE_REQUESTED` e SHALL ser a única coluna alterada depois do insert (com `resolved_at`), nas
transições `PENDING → CONFIRMED | DECLINED | CANCELLED`. O sinal do atleta SHALL NOT ter `text`. Um índice
parcial único, `uk_injury_event_pending`, SHALL garantir um `PENDING` por atleta, e toda consulta SHALL
filtrar por `tenant_id`. O estado da lesão SHALL continuar em `tb_atleta`.

#### Scenario: Segundo pendente rejeitado pelo índice
- **WHEN** um segundo `CLEARANCE_REQUESTED` com `request_status = PENDING` é inserido para o atleta que já tem um pendente
- **THEN** o índice `uk_injury_event_pending` rejeita o insert

#### Scenario: Evento resolvido muda só o status
- **WHEN** o coach confirma um pedido `PENDING`
- **THEN** a linha do pedido muda só `request_status` (`CONFIRMED`) e `resolved_at`, e a decisão é um novo evento `CLEARED`

### Requirement: Textos da trilha anonimizados no soft delete

`deleteAtleta` SHALL anonimizar os textos de `tb_injury_event` do atleta gravando `text = null`, no
mesmo padrão do ledger de LLM (`add-plan-generation-ledger`, D7, que faz `responseJson = null`), porque
o soft delete nunca dispara o `ON DELETE CASCADE`. As demais colunas SHALL permanecer.

#### Scenario: Atleta excluído
- **WHEN** o atleta com um `REPORTED` ("dor no joelho") e um `CLEARED` (observação do coach) é excluído por `deleteAtleta`
- **THEN** o campo `text` dos dois eventos fica `null`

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
- **WHEN** o coach libera com `LESAO_REPORTADA` em aberto
- **THEN** o corpo do `409` traz `code = LESAO_REPORTADA_NAO_VISTA`, e o front mostra a mensagem do `AtletaDialog` a partir do `code`

#### Scenario: Sinal de melhora com pedido pendente
- **WHEN** o atleta com pedido `PENDING` chama `POST /me/lesao/sinal-liberacao`
- **THEN** o corpo do `409` traz `code = PEDIDO_JA_PENDENTE`

### Requirement: Check-in do atleta mostra o estado da lesão

No check-in de prontidão, com lesão ativa e sem pedido pendente, o atleta SHALL ver o bloco "Lesão em
acompanhamento" (descrição e selo de modo seguro), a dor do dia, os dois sinais (`SEM_DOR`,
`LIBERADO_MEDICO`) e o botão vermelho de reporte. Com pedido pendente, o atleta SHALL ver a tela de
espera em 3 passos (o que ele avisou: tipo e data do sinal; a revisão do histórico de dor como
"aguardando"; a liberação da volta aos treinos) e o plano da semana em modo seguro com "Nada muda no seu
plano até o treinador confirmar" e o botão vermelho "A dor voltou". Depois da decisão, o atleta SHALL
ver o resultado e a observação do coach no bloco do check-in. Sem lesão, o atleta SHALL ver só o botão
vermelho. Os textos SHALL ser neutros, sem conselho clínico, e usar "treinador", não "coach".

#### Scenario: Pedido pendente no check-in
- **WHEN** o atleta com lesão ativa e pedido `PENDING` de tipo `LIBERADO_MEDICO` abre o check-in
- **THEN** vê a tela de espera com "liberado pelo médico" no passo 1, "aguardando" no passo 2, e "Nada muda no seu plano até o treinador confirmar", sem os botões de sinal

#### Scenario: Sem lesão no check-in
- **WHEN** o atleta sem lesão ativa abre o check-in
- **THEN** vê só o botão vermelho "Senti dor ou lesão nova" e o controle de dor 0–10 de hoje

#### Scenario: Resultado da recusa no check-in
- **WHEN** o coach recusa o pedido com a observação "mais uma semana"
- **THEN** o bloco do check-in mostra "o treinador manteve a recuperação" e "mais uma semana"

### Requirement: Escala de dor de 4 níveis é só no front

Com lesão ativa, o check-in SHALL trocar o controle 0–10 por quatro botões (Sem dor, Leve, Moderada,
Forte) que gravam 0, 2, 5 e 8 em `doresMusculares`, sem campo, enum nem validação nova no backend, que
SHALL continuar aceitando 0–10. Sem lesão ativa, o check-in SHALL manter o controle 0–10. A leitura da
evidência SHALL usar as faixas 0; 1–3 leve; 4–6 moderada; 7–10 forte, de modo que check-in antigo ou
reaberto com qualquer valor continue válido. Cada botão SHALL ter rótulo em texto, rosto em contorno
(SVG inline, decorativo, `aria-hidden`) e cor do verde ao vermelho, com o estado em `aria-pressed`.

#### Scenario: Check-in grava o valor da faixa
- **WHEN** o atleta com lesão ativa marca "Moderada" no check-in
- **THEN** o check-in é salvo com `doresMusculares = 5`, e "Sem dor", "Leve" e "Forte" gravam 0, 2 e 8

#### Scenario: Check-in sem lesão mantém a escala 0–10
- **WHEN** o atleta sem lesão ativa abre o check-in
- **THEN** vê o controle 0–10 de hoje, sem os quatro botões

#### Scenario: Check-in antigo com valor intermediário
- **WHEN** um check-in de 3 é reaberto com lesão ativa
- **THEN** "Leve" aparece selecionado, e o backend devolve o valor 3 como gravado

### Requirement: Atleta lê o estado da lesão e o último pedido

`GET /api/v1/atletas/me/lesao` (`ATLETA`) SHALL resolver o atleta pelo token e devolver `temLesao`,
`descricaoLesao` e o `CLEARANCE_REQUESTED` mais recente (tipo, `status`, data do pedido, data e
observação da decisão), sem o corte de episódio da fila: o atleta SHALL continuar vendo a decisão
depois do `CLEARED`. A observação SHALL vir do primeiro `CLEARED` ou `CLEARANCE_DECLINED` do coach
posterior ao pedido; `CANCELLED` SHALL NOT ter observação. Sem pedido, o campo de pedido SHALL ser nulo.
A leitura SHALL NOT gravar nem usar cache.

#### Scenario: Pedido pendente de liberado pelo médico
- **WHEN** o atleta com lesão ativa e pedido `PENDING` de tipo `LIBERADO_MEDICO` chama `GET /me/lesao`
- **THEN** recebe `temLesao = true` e o pedido com tipo, `PENDING` e data

#### Scenario: Decisão visível depois da recusa
- **WHEN** o coach recusou o pedido com a observação "mais uma semana" e o atleta chama `GET /me/lesao`
- **THEN** recebe o pedido com `status = DECLINED` e a observação "mais uma semana"

#### Scenario: Decisão visível depois da liberação
- **WHEN** o coach confirmou o pedido e o atleta chama `GET /me/lesao`
- **THEN** recebe `temLesao = false` e o pedido com `status = CONFIRMED`, a data da decisão e a observação

### Requirement: Coach lê a revisão da liberação

`GET /api/v1/atletas/{id}/lesao/liberacao` (`TECNICO`/`ADMIN`, `@RequireTenant`) SHALL devolver o pedido
pendente (ou nulo), `descricaoLesao`, "desde quando" (data do primeiro `REPORTED` do episódio, nula se a
lesão veio do cadastro ou do onboarding), os três números da evidência (dias seguidos sem dor, treinos
sem dor, última dor) e `semanas`: as 4 semanas de segunda a domingo que terminam na semana atual, cada
uma com início, número de check-ins, número de check-ins com dor e maior dor (`SEM_DOR`, `LEVE`,
`MODERADA`, `FORTE`; nulo sem check-in). A primeira semana SHALL começar na segunda da semana atual menos
21 dias. A tabela SHALL contar só check-ins, e o `Sensacao.DOR` dos realizados SHALL entrar só nos três
números. Sem lesão ativa, o endpoint SHALL responder `409` com `code = SEM_LESAO_ATIVA`. A leitura SHALL
NOT gravar nem usar cache, e SHALL responder `404` para atleta de outro tenant.

#### Scenario: Revisão traz as 4 semanas de dor
- **WHEN** em 28/11 o atleta tem o cenário do CA6 mais 3 check-ins na semana de 02/11 (todos com dor, maior `doresMusculares` 5) e 3 na de 09/11 (2 com dor, maior 3), e o coach chama `GET /{id}/lesao/liberacao`
- **THEN** `semanas` traz 4 linhas (02/11, 09/11, 16/11, 23/11) com `checkins` 3, 3, 4, 6, `comDor` 3, 2, 1, 0 e `maiorDor` `MODERADA`, `LEVE`, `LEVE`, `SEM_DOR`, e os três números são os mesmos da evidência da fila

#### Scenario: Revisão sem lesão ativa
- **WHEN** o atleta não tem lesão ativa e o coach chama `GET /{id}/lesao/liberacao`
- **THEN** a resposta é `409` com `code = SEM_LESAO_ATIVA`

#### Scenario: Lesão vinda do cadastro
- **WHEN** a lesão foi cadastrada pelo coach, sem `REPORTED` no episódio
- **THEN** "desde quando" vem nulo

### Requirement: Confirmação da liberação em dois passos

Na tela "Liberação de lesão", o botão "Liberar…" SHALL abrir um passo de confirmação ("Confirmar
liberação" / "Voltar") sem chamar a API. Só "Confirmar liberação" SHALL chamar
`POST /{id}/lesao/liberacao`. "Voltar" SHALL desfazer o passo sem efeito.

#### Scenario: Confirmar em dois passos
- **WHEN** o coach abre "Liberar…" e depois clica "Voltar"
- **THEN** nenhuma chamada é feita; clicando "Liberar…" e "Confirmar liberação", só então o `POST` é chamado

## Notas de elaboração

Decisões de 16/12 que fecharam as questões abertas do delta de staging:

- **`LESAO_JA_ATIVA` não existe:** `POST /me/lesao` com lesão ativa é permitido e cancelar o pedido
  é o comportamento esperado; o `code` saiu do D6.
- **Sinal com pedido pendente:** `409 PEDIDO_JA_PENDENTE`.
- **Sem lesão ativa:** `POST /{id}/lesao/liberacao` → `409 SEM_LESAO_ATIVA`; `POST /{id}/lesao/ciencia`
  é idempotente (`204`, sem evento) sem `LESAO_REPORTADA` em aberto.
- **Anonimização:** `text = null`, como o ledger faz `responseJson = null`.
- **Descrição:** o atleta não edita depois de reportar; reporta de novo.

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
| CA8 | Coach confirma pedido pendente |
| CA9 | Coach recusa com observação |
| CA10 | Sinal sem lesão ativa |
| CA11 | Coach de outro tenant |
| CA12 | Endpoints /me afetam só o próprio atleta |
| CA13 | Observação fora do prompt |
| CA14 | Atleta tenta se liberar pelo onboarding |
| CA15 | Liberação bloqueada com reporte sem ciência |
| CA16 | Liberação pelo AtletaDialog grava trilha |
| CA17 | Coberto em `coach-injury-attention`: Pedido de 120 dias continua na fila |
| CA18 | Revisão traz as 4 semanas de dor |
| CA19 | Check-in grava o valor da faixa (e `coach-injury-attention`: Revisão traz as 4 semanas de dor para `checkins` e `maiorDor`) |
| CA20 | Pedido pendente de liberado pelo médico (e Decisão visível depois da recusa; Decisão visível depois da liberação) |
| CA21 | Revisão sem lesão ativa |
| CA22 | Confirmar em dois passos |
