# Design — add-injury-clearance-flow

## Contexto

- Estado da lesão em `tb_atleta`: `tem_lesao`, `descricao_lesao`, `data_ultima_lesao`,
  `historico_lesoes`. Consumido por `InjuryPolicyResolver` (fase), skills de elegibilidade/recuperação
  e `AlertasPromptFormatter` (prompt).
- `add-injury-clearance-coach` já aplica a liberação na transição `true → false` do
  `AtletaServiceImpl.updateAtleta`.
- A fila (`CoachAttentionQueueServiceImpl.montarItem`) monta sinais por atleta com avaliadores puros
  em `CoachAttentionSignalEvaluator`; `MotivoAtencao` carrega peso e `suggestedAction`.
- Endpoints do atleta seguem o padrão `/api/v1/atletas/me/*` com `hasRole('ATLETA')` e
  `resolverAtletaIdAtual()` (`AtletaProgressController`), sem `@RequireTenant`.

## Decisões

### D1 — Estado em `tb_atleta`, trilha em `tb_injury_event`

O estado da lesão continua onde todos os consumidores já leem. A tabela nova é append-only e guarda o
que o estado não guarda: quem fez, quando, e o pedido do atleta.

```sql
CREATE TABLE IF NOT EXISTS tb_injury_event (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL,
    athlete_id UUID NOT NULL REFERENCES tb_atleta(id) ON DELETE CASCADE,
    kind VARCHAR(30) NOT NULL CHECK (kind IN
        ('REPORTED','CLEARANCE_REQUESTED','CLEARED','CLEARANCE_DECLINED','ACKNOWLEDGED')),
    author_role VARCHAR(10) NOT NULL CHECK (author_role IN ('ATHLETE','COACH')),
    author_user_id UUID NOT NULL,
    signal VARCHAR(20) CHECK (signal IN ('SEM_DOR','LIBERADO_MEDICO')),
    text VARCHAR(500),
    request_status VARCHAR(20) CHECK (request_status IN ('PENDING','CONFIRMED','DECLINED','CANCELLED')),
    resolved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS idx_injury_event_tenant_athlete ON tb_injury_event(tenant_id, athlete_id, created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS uk_injury_event_pending
    ON tb_injury_event(athlete_id) WHERE request_status = 'PENDING';
```

`created_at` usa `clock_timestamp()`, não `NOW()`: em PostgreSQL `NOW()` é o início da transação, e
mais de um evento é gravado na mesma transação (reporte com pedido pendente grava `REPORTED` e resolve
o pedido; a ciência e a liberação também), o que daria o mesmo instante a eventos em ordem.
`clock_timestamp()` avança dentro da transação. O mesmo vale para `resolved_at`, preenchido no
`UPDATE` com `clock_timestamp()` (ou pelo service com `Instant.now()`), e a entidade não escreve
`created_at` (`insertable = false, updatable = false`): o valor vem do banco. A ordem dos eventos no
episódio e a do índice são por `created_at`.

`request_status` só existe em `CLEARANCE_REQUESTED`; é a única coluna que muda depois do insert
(`PENDING → CONFIRMED | DECLINED | CANCELLED`; `CANCELLED` quando o atleta reporta dor com o pedido
aberto). O índice parcial garante um pendente por atleta; um segundo pedido com pendente aberto
responde `409`. `text` guarda a descrição do `REPORTED` e a observação do coach no `CLEARED` /
`CLEARANCE_DECLINED`; o sinal do atleta não tem texto. `author_user_id` é o `sub` do JWT de quem
chamou (usuário do atleta nos `/me`, `user_id` do treinador nos `/{id}` e no `PUT`), nunca o
`atleta_id`.

### D2 — Sinais da fila derivados dos eventos

- `LESAO_REPORTADA`: existe `REPORTED` de autor `ATHLETE` sem `ACKNOWLEDGED`, `CLEARED` ou
  `CLEARANCE_DECLINED` posterior do coach, e `temLesao = true`.
- `LIBERACAO_SOLICITADA` (severidade `ALTA`, peso 15): existe pedido `PENDING`. `ALTA` porque o
  corte de exibição da fila é `>= ALTA` (`CORTE_SEVERIDADE` em `CoachAttentionQueueServiceImpl`,
  linhas 65, 113 e 137): em `MEDIA` o pedido nunca chegaria ao Inbox, e uma exceção por motivo
  deixaria o pedido escondido atrás de outro motivo `MEDIA` de peso maior. O corte não muda.

**Evidência de dor:** sem tabela nova. Vem de duas fontes que já existem, nos últimos 28 dias:
o `doresMusculares` do `CheckinProntidao` (0 = sem dor; 1–3 leve; 4–6 moderada; 7–10 forte) e o
`Sensacao.DOR` dos `TreinoRealizado`. Daí saem "dias seguidos sem dor", "treinos sem dor desde a
última dor" e "última dor relatada", calculados numa função pura e entregues como evidência do item
da fila e pela leitura da tela de liberação (D9). Os realizados vêm da query com `sensacoes` criada por
`add-pain-attention-signal` (`findWithSensacoesForPainWindow`), chamada com início próprio de 28
dias; o helper `realizadosComSensacoes` usa a janela de 7 do `DOR_RECORRENTE` e não é reusado como
está. "Treino sem dor" = realizado **com sensações informadas** e sem `DOR`, o mesmo critério do
sinal de dor: realizado sem feedback não conta nem como dor nem como sem dor. Os dois sinais novos
**não** dependem do flag `app.coach.atencao.dor.enabled`, que segue só para `DOR_RECORRENTE`.

**Regras da evidência (16/12):**

- **Dias seguidos sem dor** contam só o dia com evidência explícita: check-in com `doresMusculares =
  0` ou realizado com sensações informadas e sem `DOR`. Dia sem check-in nem realizado quebra a
  sequência.
- **Última dor:** dia com check-in e `doresMusculares ≥ 1` usa o nível do check-in (leve/moderada/
  forte); dia que só tem `Sensacao.DOR` usa o rótulo `treino` ("última dor 23/11 · treino"). Se os
  dois existem no mesmo dia, vale o nível do check-in.

**Episódio:** os sinais olham só os eventos depois do `CLEARED` mais recente do atleta; sem `CLEARED`
no histórico, todos os eventos do atleta (o episódio é um recorte temporal de `tb_injury_event`, sem
entidade nem coluna própria). Uma lesão vinda do onboarding ou do cadastro (`temLesao = true` sem
evento) tem episódio sem nenhum evento: não gera `LESAO_REPORTADA` nem `LIBERACAO_SOLICITADA` e, no
`POST /{id}/lesao/liberacao`, cai em "episódio sem `CLEARANCE_REQUESTED` libera normalmente" (D6).
Assim, um `REPORTED` de uma lesão já encerrada não contamina a fila da lesão seguinte.

**Dois motivos no mesmo atleta:** `montarItem` gera um item por atleta e escolhe o principal por
severidade e depois por peso. Com `LESAO_REPORTADA` (`CRITICA`, 60) e `LIBERACAO_SOLICITADA`
(`ALTA`, 15) juntos, `primaryReason = LESAO_REPORTADA`, as evidências dos dois vão no mesmo item
(principal primeiro) e a ciência tira só o `LESAO_REPORTADA` — o pedido continua na fila. Eles só
coexistem com o `REPORTED` sem ciência e o pedido vindo depois: reportar com pedido `PENDING` cancela
o pedido (spec `athlete-injury-clearance`, "Reporte com lesão ativa cancela o pedido pendente"), então
não há caminho de "reporte que mantém o pedido".

**Decisão independe do motivo principal (16/12, rodada 2):** hoje o item só expõe `primaryReason`, e
um motivo `ALTA` de peso maior (por exemplo `INATIVIDADE`, peso 20, com ≥ 14 dias sem atividade) viraria
o principal e esconderia o pedido (peso 15) atrás de um card sem decisão. `CoachAttentionItemOutputDto`
ganha `motivos` (`List<MotivoAtencao>`, todos os que dispararam, principal primeiro). O Inbox mostra
"Ciente" quando `motivos` contém `LESAO_REPORTADA` e "Manter restrição"/"Liberar" quando contém
`LIBERACAO_SOLICITADA`, em qualquer posição do `primaryReason`; `primaryReason` segue só ordenando e
escolhendo o rótulo principal.

**Evidência do reporte (18/12):** a descrição que a fila mostra é o `text` do último `REPORTED`; sem texto
(reporte com lesão ativa e `descricao` opcional vazia), cai na `descricaoLesao` do atleta, rotulada
"Descrição anterior" para o treinador não confundir com texto novo; sem nenhuma, só a data. O avaliador
recebe a `descricaoLesao` como argumento (continua puro).

**Teto da fila (18/12):** `MAX_ITENS = 20` corta depois da ordenação por severidade e peso, e o
`LIBERACAO_SOLICITADA` (`ALTA`, peso 15) é o último item possível, portanto o primeiro a cair. Os itens
com `LESAO_REPORTADA` ou `LIBERACAO_SOLICITADA` em `motivos` ficam fora do corte: entram sempre, e o
teto de 20 conta só os demais (a lista pode ter mais de 20). Alternativa descartada: reservar vagas
dentro dos 20, que faria os protegidos derrubar outros itens `CRITICA`. O perfil
(`getSinaisParaAtleta`) não passa pelo teto.

Avaliadores puros (`evaluateReportedInjury`, `evaluateClearanceRequest`) recebem records, como os
outros. A query busca os eventos do episódio aberto **sem limite de idade** (pre-mortem Codex: uma
janela de 90 dias faria pendências antigas sumirem da fila sem resolução), com `tenant_id` no
`WHERE`. Sem N+1 extra (conferido em 16/12 no `CoachAttentionQueueServiceImpl`): `montarItem` já faz
consultas por atleta (métricas, plano, treinos), e as provas pendentes vêm em **lote por assessoria**
agrupadas por atleta (`:104-106`). Os eventos do episódio aberto seguem o padrão das provas: uma
consulta por assessoria, agrupada por `atleta_id` fora do laço, e `montarItem` recebe a lista.

### D3 — Liberação compartilhada

A regra de `add-injury-clearance-coach` sai de `updateAtleta` (hoje o `private aplicarRegraDaLesao(Atleta,
boolean tinhaLesao, String descricaoAnterior)`, com o `clock` injetado) para uma regra sem Spring que
recebe a data de hoje
(`InjuryClearanceRule.apply(Atleta, LocalDate hoje)`), chamada pelos dois caminhos:
`updateAtleta` na transição e `InjuryClearanceService.confirm`. O `confirm` também grava `CLEARED` e
resolve o pendente na mesma transação. Os dois caminhos gravam a mesma auditoria: desmarcar pelo
`AtletaDialog` também grava `CLEARED` com o `user_id` do coach, com ou sem pedido, e resolve o
pendente como `CONFIRMED` se houver. Sem isso, a liberação pelo cadastro ficaria sem trilha e o
episódio não fecharia (D2).

**`historicoLesoes` sem texto livre (16/12):** a regra para de copiar `descricaoLesao` (hoje
`AtletaServiceImpl.aplicarRegraDaLesao`, linha 165, grava `data — descrição`). A linha passa a ser
`<data> — <tipo>`, onde `tipo` é `liberada` na transição `true → false` e `descrição sem lesão ativa`
no caminho da descrição sem lesão ativa. O texto do atleta fica só em `tb_injury_event`, que é
anonimizado no `deleteAtleta`; o histórico continua indo ao prompt, mas sem o texto clínico livre.

**Tipo na linha de liberação (18/12):** o `AlertasPromptFormatter` só dispara as precauções por tipo
(canelite, fascite, tendinite) lendo `historicoLesoes`, e a linha `<data> — liberada` não carrega o tipo:
depois de uma liberação nova a precaução some do plano, mesmo com o atleta ainda no retorno. Na
liberação, a regra compara a `descricaoLesao` anterior (sem caixa nem acento) com a lista de tipos
reconhecidos e grava `<data> — liberada (<tipo>)` com o nome canônico do tipo, nunca o texto do
atleta; sem casamento, `<data> — liberada`. A lista de tipos e de palavras vive num lugar só (por
exemplo um enum de tipo de lesão), consumido pela `InjuryClearanceRule` e pelo formatter, para as
duas não divergirem. O caminho "descrição sem lesão ativa" não ganha tipo. Descrição que casa mais de um tipo grava todos, na
ordem canônica da fonte única, separados por vírgula (`liberada (canelite, fascite)`): a linha é a única
fonte da precaução e gravar só um apagaria a outra. Linhas antigas de texto livre
seguem sendo lidas pelo formatter como hoje.

**`deleteAtleta` anonimiza o texto clínico de `tb_atleta` (16/12, rodada 2):** além de `tb_injury_event.text
= null`, anula `descricaoLesao` e `historicoLesoes` — o histórico gravado antes desta change pode
ter texto livre do atleta (CA31) — e anula os mesmos dois campos do rascunho
`tb_perfil_onboarding_atleta`, que o `OnboardingMapper` devolve na leitura e que guarda o último
rascunho mesmo depois de `COMPLETO` (CA33). O soft delete continua, `ativo = INATIVO`; `deleteAtleta`
ganha `@Transactional` (hoje não tem), que cobre as três escritas: `tb_atleta`, `tb_injury_event` e
`tb_perfil_onboarding_atleta`.

**O ledger fica fora dessa garantia e nunca reverte o delete (16/12, rodada 5):** o quarto write é o
ledger de LLM. `LlmCallLedgerWriter.anonimizarRespostasDoAtleta` roda em `REQUIRES_NEW` (transação
própria, que commita sem esperar o `deleteAtleta`), então o `@Transactional` do delete não o alcança,
e `LlmCallLedger.anonimizarRespostasDoAtleta` (`services/helper/LlmCallLedger.java:103-114`) captura
toda exceção, loga `warn ... (ignorado)` e **nunca lança**. Logo uma falha no ledger não reverte
nada: as três escritas e o encerramento do contrato ficam, o atleta fica `INATIVO`, e `response_json`
pode ficar não anulado até uma nova chamada (a query só toca `responseJson is not null`, e
`deleteAtleta` pode rodar de novo — idempotente dos dois lados). Retry automático fica para outra
change: como o dado é de saúde, a rodada 5 adotou **log-only** por recomendação da revisão (a
anulação é idempotente e a próxima chamada fecha o que faltou). **Ordem no `deleteAtleta`:** (a) as
três escritas; (b) `athleteContractService.findActiveContract`/`end` — o `end` é `@Transactional`
(`REQUIRED`) e junta a transação do delete, então o contrato ativo entra na mesma garantia; (c) o
ledger, por último, fora da garantia (uma falha no commit externo depois dele deixa o ledger
anonimizado, que é o lado seguro). A spec da trilha e a task 2.2c descrevem isso; o teste é: falha
no ledger não desfaz as três escritas e deixa aviso no log.

### D4 — Reporte do atleta é seguro sem o coach

`POST /me/lesao` grava `temLesao = true` direto. Só reduz carga (fase `RECOVERY`), então não
precisa de aprovação. A semana atual não é reaberta (decisão de produto, 28/11); o coach vê o item
`CRITICA` e decide. O "modo seguro" do design é **aviso**, não um estado novo: o plano não muda
sozinho e o ajuste de carga é decisão do treinador.

### D5 — Cache e consistência

`updateAtleta` faz `@CacheEvict` de `atletas`, `atletas-list` e `metadados-atleta`. Os cinco caminhos
novos (reporte, sinal de liberação, confirmação, recusa e ciência) fazem o mesmo evict — sinal, recusa
e ciência não mudam `tb_atleta`, mas mudam o que a fila deriva do atleta, e sem o evict a fila e o
planner leem o estado antigo (rodada 2 de 16/12). `concluirOnboarding` hoje não tem `@CacheEvict` e
ganha o mesmo, porque copia campos do atleta.

### D6 — Erros

- `409` com `code` (`SEM_LESAO_ATIVA`, `PEDIDO_JA_PENDENTE`, `SEM_PEDIDO_PENDENTE`,
  `LESAO_REPORTADA_NAO_VISTA`): exceção com `code` + handler criados aqui (a fatia 1 da dor não
  cria; a fatia 2, `add-pain-adjust-suggestion`, reusa). Hoje o `DomainConflictException`
  (`GlobalExceptionHandler.handleDomainConflict`) devolve só `status`, `error` e `message`; o handler
  novo acrescenta `code` ao corpo, e o front (`AtletaDialog`, check-in) decide pela `code`, nunca pela
  `message`. O `DomainConflictException` existente não muda.
  - `LESAO_JA_ATIVA` não existe: nenhum fluxo o produz (reportar com lesão ativa é permitido).
  - `SEM_LESAO_ATIVA` vale para o sinal de melhora e `POST /{id}/lesao/liberacao` quando o atleta
    não tem lesão ativa.
  - `PEDIDO_JA_PENDENTE` é o `code` do sinal de melhora com pedido `PENDING` aberto.
  - `SEM_PEDIDO_PENDENTE` também vale para `POST /{id}/lesao/liberacao` sem `PENDING` quando o último
    pedido do episódio foi `DECLINED`: a decisão do card ficou velha (a recusa já foi tomada) e o
    treinador libera pelo `PUT` do cadastro, que segue permitido. Episódio sem `CLEARANCE_REQUESTED`
    libera normalmente (rodada 2 de 16/12).
  - `POST /{id}/lesao/ciencia` é idempotente: sem `LESAO_REPORTADA` em aberto responde `204`, sem
    gravar evento; uma única ciência por atleta cobre todos os `REPORTED` pendentes do episódio.
    Sem rate limit nesta fatia (a ciência agrupada limita o custo).
- **Contrato de resposta (16/12):** `POST /me/lesao` → `200` com `{temLesao, descricaoLesao}`
  (o front atualiza o bloco com o que o servidor gravou; com lesão ativa volta a descrição
  antiga); `POST /me/lesao/sinal-liberacao`, `/{id}/lesao/liberacao`,
  `/{id}/lesao/sinal-liberacao/recusa` e `/{id}/lesao/ciencia` → `204` sem corpo. O `409` leva
  `{status, error, message, code}` e o `404` segue o do handler.
- **`sub` que não é UUID (16/12, rodada 5):** o `sub` é lido com
  `AuthenticatedPrincipalResolver.getCurrentSubject()` (String) e convertido com `UUID.fromString`,
  como `UsuarioSyncServiceImpl` faz para `Usuario.id`. `IllegalArgumentException` não serve: o
  `GlobalExceptionHandler.handleIllegalArgument` (linhas 332-341) mapeia para `400` mas devolve
  `ex.getMessage()` cru no corpo, que ecoa o valor do `sub`. A conversão falha com exceção própria,
  `SubjectInvalidoException` (nova, em `exception/`), e handler novo no `GlobalExceptionHandler`
  responde `400` com mensagem fixa ("Token com identificador de usuário inválido."), sem `code` (não
  é regra de negócio, é token quebrado) e sem gravar evento.
- **Atleta `INATIVO` (18/12):** `POST /me/lesao` e `POST /me/lesao/sinal-liberacao` respondem `404`
  (mesmo corpo de atleta não encontrado), sem evento. A checagem é do serviço, sobre o `Atleta` lido com
  a trava (`lockRow` e `refresh`, D7), porque o `AuthenticatedAtletaResolver` não filtra `ativo` e o
  `JwtTenantFilter` só barra `Usuario.ativo = false`; depois do `deleteAtleta` o token do atleta segue
  válido e o reporte regravaria texto de saúde já anonimizado. O filtro no resolver afetaria todos os
  `/me` e fica fora; os `/{id}/lesao/*` do treinador não mudam. Limite conhecido: o `deleteAtleta`
  não toma a trava da linha, então um reporte em voo no mesmo instante da exclusão pode gravar depois
  da anonimização (janela de uma transação, não tratada aqui).
- `404` para atleta de outro tenant (lookup por `findByIdAndTenantId`). Por isso os endpoints
  `/{id}` da A **não** levam `@RequireTenant`: nos vizinhos (`AtletaController`, `PUT`/`GET`/`DELETE
  /{id}`) a anotação não é usada, e o aspecto `TenantValidationAspect` lança
  `AccessDeniedException`, que o `GlobalExceptionHandler.handleAccessDenied` mapeia para `403` antes
  do lookup, contradizendo o `404` exigido (CA11). Os `/me` resolvem o atleta pelo token, como
  sempre.

### D7 — Liberar exige ter visto o reporte, com trava de linha

`Atleta` não tem `@Version`, e o reporte pode chegar com o `AtletaDialog` aberto. Em vez de rastrear
o que o diálogo viu, a regra usa o estado que a fila já deriva (D2): com `LESAO_REPORTADA` em aberto
(um `REPORTED` do atleta sem `ACKNOWLEDGED`, `CLEARED` ou `CLEARANCE_DECLINED` posterior no episódio),
a transição `true → false` do `updateAtleta` e o `confirm` respondem `409 LESAO_REPORTADA_NAO_VISTA`.
O coach dá ciência e libera. Sem campo novo em `AtletaInputDto`/`AtletaOutputDto`.

**Trava de linha (16/12, ADR-0016):** a checagem e a escrita rodam com `SELECT ... FOR UPDATE` na
linha do `Atleta` (`findByIdAndTenantIdForUpdate` no repositório), no reporte (`POST /me/lesao`), nos dois
caminhos de liberação (`confirm` e a transição do `updateAtleta`) e também nas demais escritas do
episódio (`POST /me/lesao/sinal-liberacao`, recusa e ciência), que decidem sobre o mesmo pedido
`PENDING`. O `updateAtleta` lê com a trava em **toda** edição (não só na transição): o payload traz
`temLesao` inteiro e um diálogo aberto antes do reporte sobrescreveria a lesão. `concluirOnboarding`
também lê com a trava, nas duas situações, porque copia (ou decide não copiar) os campos de lesão
(D8). O reporte que
chega no mesmo instante da liberação serializa com ela: se o reporte entra primeiro, a liberação vê o
`LESAO_REPORTADA` e dá `409`; se a liberação entra primeiro, o reporte cria um episódio novo. O mesmo
vale para o pedido de liberação: pedido que entra antes é resolvido como `CONFIRMED` pela liberação;
liberação que entra primeiro faz o pedido responder `409 SEM_LESAO_ATIVA`, sem `PENDING` órfão. Recusa
e liberação concorrentes também serializam: a que commita primeiro decide, e a segunda responde
`409 SEM_PEDIDO_PENDENTE` (a recusa, por não haver `PENDING`; a liberação, porque o último pedido do
episódio foi `DECLINED` — regra do D6). **Não**
usar `@Version` em `tb_atleta` (o otimista quebraria edições do cadastro sem motivo). Teste de
concorrência obrigatório (duas transações, a segunda espera a trava). O índice parcial do pendente
(D1) segura pedidos duplicados.

**Os outros escritores de `tb_atleta` (16/12, rodada 4; ajustado na rodada 5):** varredura de
`atletaRepository.save` em `src/main/java` acha seis chamadas: `createAtleta` (insert, não há linha
para perder), `updateAtleta`, `deleteAtleta` (só `ativo`), `concluirOnboarding`, o aceite de convite e
o vínculo de usuário no primeiro acesso. Os dois últimos leem o atleta sem trava e regravam a linha
inteira (`Atleta` não tem `@DynamicUpdate`), então um reporte entre a leitura e o `save` seria
sobrescrito com o `temLesao` antigo. Cada um precisa de um tratamento diferente:

- **Aceite de convite** (`AthleteInviteServiceImpl:211` claim, `:232` `transactionTemplate`,
  `:243-247` leitura + `setUsuario` + `save`): a trava entra só na releitura, com
  `findByIdAndTenantIdForUpdate`, dentro do `transactionTemplate` — ou seja, depois do claim e das
  chamadas ao Keycloak (`criarUsuario`, `atribuirRoleDeRealm`, `adicionarMembroNaOrganization`,
  `enviarVerificacaoDeEmail`). A janela que o teste de concorrência cobre (CA36) é essa: o aceite
  chega à leitura, o reporte entra, e o `save` não sobrescreve a lesão.
- **Vínculo de usuário no primeiro acesso** (`UsuarioSyncServiceImpl:128-130` chama
  `vincularAtletaSeNecessario` em **toda** requisição de `ATLETA`; `:151-155` é a leitura):
  `syncUsuarioFromJwt` é `@Transactional`, mas ler com `FOR UPDATE` ali serializaria cada requisição
  do atleta com o reporte e o check-in e prenderia conexão — o comentário em `:124-127` registra que
  o pool esgotado do incidente de 2026-09-04 veio desse caminho. A leitura continua **sem trava**;
  só quando `atleta.getUsuario() == null` (primeiro acesso, caso raro) o serviço trava a linha (`lockRow`) e relê com `entityManager.refresh(atleta)`, confere que `usuario` ainda é
  `null` e só então grava. **Refresh, não consulta com lock:** a leitura sem trava já deixou o
  `Atleta` no contexto de persistência (`syncUsuarioFromJwt` é `@Transactional`), e uma query com
  `PESSIMISTIC_WRITE` na mesma transação devolveria essa mesma instância sem reler as colunas — o
  `save` gravaria o `temLesao` antigo e apagaria o reporte (`ProvaRepository.java:79-83` registra o
  mesmo problema; `OnboardingServiceImpl.java:183-186` resolve com `refresh`). Como o `refresh` já
  relê por id, a query `findByEmailAndAssessoria_IdForUpdate` deixa de ser necessária. Atleta já
  vinculado não toma lock nenhum (CA36 cobre os dois caminhos).

**Regra geral da trava (16/12, rodada 6):** a leitura travada é a **primeira** leitura do `Atleta` na
transação; se algum caminho já carregou a entidade antes (validação, mapper, leitura sem trava), a trava é `lockRow` seguido de `refresh`, nunca uma consulta com lock. `refresh(atleta, PESSIMISTIC_WRITE)` não serve: no `Atleta` o Hibernate lê (com JOIN) antes de travar, em outro SELECT (follow-on locking, HHH000444), e devolve o estado anterior ao commit concorrente (reproduzido na 2.5, `InjuryClearanceConcurrencyIT`). Vale para `updateAtleta`,
`concluirOnboarding`, os cinco writes do `InjuryClearanceService` e o vínculo. **O resolver de atleta
contamina o contexto quando roda dentro de uma transação já aberta** (rodada 7):
`AuthenticatedAtletaResolver.resolverAtletaIdAtual` devolve só o id, mas faz
`findByUsuario_IdAndAssessoria_Id` e carrega o `Atleta`, e `AtletaProgressServiceImpl.resolverAtletaIdAtual`
é `@Transactional(readOnly = true)` em REQUIRED, ou seja, **junta** a transação do chamador. Só tem
contexto próprio quando chamado fora de transação. Caminhos afetados:
- `concluirOnboarding` (`OnboardingServiceImpl:259-267`): é `@Transactional` e chama
  `validarPosseOuCoach` (`:266`, resolver em `:373`) antes de ler o atleta. A leitura travada que
  vem depois devolveria a instância já carregada. Vale `lockRow` e `entityManager.refresh(atleta)` logo depois da leitura (`:267`) e **antes** de qualquer setter (`:287` em
  diante). Vale para o chamador atleta; o coach não passa pelo resolver.
- Os cinco writes do `InjuryClearanceService` em `/me/...`: o atleta é resolvido **no controller,
  fora da transação do serviço**, e o serviço recebe o `atletaId`. A spec exige isso (task 2.3); um
  resolver chamado de dentro do serviço transacional recai no mesmo problema.
- `updateAtleta` (`AtletaServiceImpl:139`) e o aceite de convite (`:243`, transação nova do
  `transactionTemplate`): a primeira leitura do `Atleta` já é a travada, a troca direta serve.

As duas atualizações em massa de `ativo` em `AtletaRepository` ficam fora: escrevem só `ativo`.
`@DynamicUpdate` continua fora, porque mudaria todo `save` de `Atleta`. Teste de concorrência do
aceite de convite e do vínculo no primeiro acesso com o reporte (task 2.5, CA36).

### D8 — Onboarding concluído não escreve lesão

`concluirOnboarding` com perfil já `COMPLETO` não copia `temLesao`, `descricaoLesao`,
`dataUltimaLesao` nem `historicoLesoes`; o restante segue como hoje. `salvarRascunho` continua
aceitando os campos (o rascunho é staging), mas eles não têm efeito depois da primeira conclusão.
Sem isso, o atleta se libera sozinho salvando outro rascunho
(`services/onboarding/impl/OnboardingServiceImpl.java:225-228, 295-298`). Na primeira conclusão
(perfil ainda não `COMPLETO`), os campos de lesão só são copiados quando o atleta não tem lesão
ativa: o rascunho nunca vira `temLesao` de `true` para `false` nem apaga uma lesão reportada. A
leitura do atleta nas duas situações usa `SELECT ... FOR UPDATE`
(`services/onboarding/impl/OnboardingServiceImpl.java:267` hoje lê sem trava), para serializar com um
reporte concorrente; teste de concorrência com `POST /me/lesao`.

### D9 e D10 — movidas para a fatia B (16/12)

As duas leituras (`GET /me/lesao` e `GET /{id}/lesao/liberacao`), a tabela de 4 semanas, a tela
"Liberação de lesão" com a confirmação em dois passos, a tela de espera em 3 passos e a escala de
dor em 4 níveis com carinhas saíram para `refine-injury-clearance-ux` (fatia B). A A não abre
nenhum endpoint de leitura novo: só as cinco escritas dos itens 1, 2, 5, 6 e 7 do proposal, mais
dois campos no payload que a Home já lê (D11). O desenho da
evidência continua em D2 (função pura sobre os check-ins e realizados de 28 dias), que alimenta o
item `LIBERACAO_SOLICITADA` da fila.

### D11 — Estado mínimo da lesão no payload da Home

O bloco do check-in da A precisa saber que há lesão ativa (inclusive depois de recarregar) e a A não
tem `GET /me/lesao` (fatia B). `AtletaHomeDto` (`GET /api/v1/atletas/me/home`,
`AtletaProgressServiceImpl.getHome`) ganha `temLesao` (booleano) e `descricaoLesao` (omitida quando
não há lesão ativa), lidos do `Atleta` do token. Sem endpoint novo, sem observação do treinador, sem
histórico nem evento. `descricaoLesao` é a mesma que hoje vai ao prompt da LLM (neutralizada, D13); o reporte
do item 1 grava nela o texto do atleta.

### D12 — Entrada do sinal de dor na Home (16/12)

O botão vermelho dentro do card do check-in exige dois toques e só existe com o card aberto; depois
do check-in feito fica atrás do "Editar". A entrada do gesto passa a ser uma linha fixa na Home,
"Senti dor ou lesão nova", abaixo da linha de estado do check-in, visível com o check-in pendente e
com o feito, que abre `/athlete/lesao/nova` em um toque. Não é botão preenchido: o vermelho
preenchido fica no card com lesão ativa e na tela de descrição.

Duas pontes contextuais usam a mesma rota (o toque em si não grava; ver a revisão de 18/12 abaixo): Dores em "fortes" no card ("Está
doendo? Avise seu treinador") e a sensação `DOR` no feedback pós-treino ("Quer explicar para seu
treinador?"). O desenho está em `design/prompt-checkin-sinal-dor.md`, que substitui o
`Main.dc.html` do canvas de 28/11 (que não é o check-in real do app).

**Revisão de 18/12 (pontes):** `useInlineCheckin` agenda o envio em 600 ms e a limpeza do `useEffect`
cancela o timer ao desmontar sem descarregar (`useInlineCheckin.ts:45`, `:71`, `:83`); a ponte que só
navega perdia o que o atleta acabara de marcar. Regra: a ponte do card descarrega o envio pendente
antes de navegar e navega quando ele termina, com sucesso ou erro (o reporte de dor pesa mais que o
check-in). O descarregamento é um `flush()` novo em `useInlineCheckin`, que devolve uma Promise e
resolve na hora quando não há envio pendente ou o check-in inline está incompleto (o hook só envia com
os 5 itens, `contarPendentes === 0`, `:83`): nesses casos a ponte navega direto. No feedback pós-treino o estado (RPE, sensações, comentário) vive só em `useState` e vai no
`enviar` (`TodayFeedbackCard.tsx:27-37`); a ponte passa a aparecer só depois de o feedback ser salvo
com `DOR`, então nada pendente se perde ao navegar. Alternativa descartada: guardar o rascunho do
feedback fora do componente, que seria estado novo sem necessidade.

### D13 — Texto livre de saúde no prompt vai neutralizado (18/12)

`AlertasPromptFormatter` interpola `descricaoLesao` crua em dois pontos (o alerta "LESÃO ATIVA" e o
bloco de restrições de lesão). Isso já era verdade para o onboarding, mas o `POST /me/lesao` amplia a
exposição: o texto é escrito pelo atleta, de até 500 caracteres, a qualquer momento. O consentimento
LGPD cobre o uso do dado (proposal, "LGPD"), não a injeção de instrução. A descrição passa a entrar em
linha única, delimitada como dado e com limite de 500: quebras e caracteres de controle viram espaço,
espaços colapsam, aspas e delimitadores que fecham o trecho saem, o corte é em 500 e o trecho vem
depois de um rótulo que o marca como informação do atleta. Reusa `PosProvaSemanaAnterior.literalDePrompt`
(hoje limite 80, usado em `nomeProva`) com o limite parametrizado, em vez de segunda implementação. A
restrição de intensidade do alerta de lesão ativa não depende do texto. A observação do treinador
continua fora do prompt (CA13). `historicoLesoes` recebe o mesmo tratamento
(19/12, QA): cada linha neutralizada, unidas por `; ` num só trecho rotulado como dado. O
trecho fica com os últimos 2000 caracteres, porque a liberação mais recente é a última linha; as
precauções por tipo leem o histórico inteiro. A regra obrigatória de intervalado
(`IntervaladoElegibilidadeService`) também interpolava a descrição crua, cortada em 80, e a gravava no
log: ela deixa de levar o texto (19/12, segundo QA). A descrição já está nos dois pontos acima, rotulada.

## Riscos e mitigações

- **Dois escritores do mesmo estado:** D7 (liberar exige ciência do reporte) + trava de linha
  (`SELECT ... FOR UPDATE`, ADR-0016) em todas as escritas do episódio, no `updateAtleta` e no
  `concluirOnboarding`; o aceite de convite trava na releitura e o vínculo de usuário só no primeiro
  acesso (leitura normal sem lock). Teste de concorrência nos pares (task 2.5).
- **Autoliberação pelo onboarding:** D8 (perfil `COMPLETO` não copia lesão; primeira conclusão só
  copia se não há lesão ativa, com trava de linha).
- **Pedido órfão**: lesão desmarcada por outro caminho deixa `PENDING` → D3 resolve no mesmo commit.
- **Card sem a decisão do pedido:** outro motivo `ALTA` de peso maior viraria o principal; o item
  ganha `motivos` e as ações saem por presença do motivo (CA32).
- **Cache velho depois de sinal, recusa ou ciência:** os cinco writes fazem `@CacheEvict` (D5); o
  `concluirOnboarding` ganha o evict que hoje não tem.
- **Texto clínico do atleta no prompt e retenção**: o reporte vira `descricaoLesao`, que já vai ao
  prompt; o comentário do pedido não vai (CA13). `deleteAtleta` é soft delete, então o `CASCADE`
  nunca dispara: os textos de `tb_injury_event` são anonimizados no `deleteAtleta` com `text =
  null`, no padrão do ledger (`responseJson = null`), junto de `tb_atleta` e do rascunho
  `tb_perfil_onboarding_atleta` (CA33), com `@Transactional` no método (o ledger roda em
  `REQUIRES_NEW` e fica fora dessa garantia; D3). A cobertura do consentimento
  foi decidida em 03/12: a Política passa a informar o uso
  (`update-privacy-policy-injury-report`, gate de deploy na task 0.2).
- **`historicoLesoes` como vazamento de texto clínico:** D3 guarda só data e tipo; o texto fica em
  `tb_injury_event`, que é anonimizado no `deleteAtleta`, junto de `descricaoLesao` e do histórico
  antigo (CA31).
- **Cross-tenant nos `/{id}`:** sem `@RequireTenant`; `findByIdAndTenantId` e `404` (CA11).
- **Fila inflada**: `LESAO_REPORTADA` some com ciência; `LIBERACAO_SOLICITADA` some com decisão.
- **Check-in inline apagando dor:** o inline da Home não reenvia `doresMusculares` que o atleta
  não editou, e o `observacoes` salvo volta no envio em vez de virar `null` (item 11 do proposal, CA23);
  a correção é só do front, no mesmo mecanismo do valor bruto.
- **Reporte depois da exclusão:** o resolver não filtra `ativo` e o token do atleta excluído segue
  válido; `report` e `requestClearance` respondem `404` para `INATIVO` (D6, CA37).
- **Pedido de liberação cortado pelo teto da fila:** `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` ficam
  fora de `MAX_ITENS` (D2, CA38).
- **Injeção de prompt por `descricaoLesao`:** neutralização em linha única, delimitada e limitada (D13,
  CA39).
- **Precaução por tipo perdida na liberação:** a linha de histórico guarda o tipo canônico reconhecido
  (D3, CA40).
- **Ponte que perde o que o atleta marcou:** a do card descarrega o envio pendente; a do feedback só
  aparece depois de salvar (D12, CA41, CA42).

## Rollback

Revert dos PRs (piloto fechado; sem flag, por decisão da revisão de produto). A tabela fica; o
`DROP` não é necessário. Linhas de `tb_atleta` alteradas por reporte ou liberação continuam
coerentes com o fluxo só-coach. O que o revert **não** desfaz: textos já anulados por
`deleteAtleta` (`descricaoLesao`, `historicoLesoes`, `tb_injury_event.text`) não voltam, e é
intencional (LGPD); um pedido `PENDING` aberto vira dado sem tela até a reentrega, e a limpeza é
manual (`UPDATE ... SET request_status = 'CANCELLED'`).
