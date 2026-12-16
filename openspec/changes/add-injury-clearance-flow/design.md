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
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_injury_event_tenant_athlete ON tb_injury_event(tenant_id, athlete_id, created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS uk_injury_event_pending
    ON tb_injury_event(athlete_id) WHERE request_status = 'PENDING';
```

`request_status` só existe em `CLEARANCE_REQUESTED`; é a única coluna que muda depois do insert
(`PENDING → CONFIRMED | DECLINED | CANCELLED`; `CANCELLED` quando o atleta reporta dor com o pedido
aberto). O índice parcial garante um pendente por atleta; um segundo pedido com pendente aberto
responde `409`. `text` guarda a descrição do `REPORTED` e a observação do coach no `CLEARED` /
`CLEARANCE_DECLINED`; o sinal do atleta não tem texto.

### D2 — Sinais da fila derivados dos eventos

- `LESAO_REPORTADA`: existe `REPORTED` de autor `ATHLETE` sem `ACKNOWLEDGED`, `CLEARED` ou
  `CLEARANCE_DECLINED` posterior do coach, e `temLesao = true`.
- `LIBERACAO_SOLICITADA`: existe pedido `PENDING`.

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

**Episódio:** os sinais olham só os eventos depois do `CLEARED` mais recente do atleta. Assim, um
`REPORTED` de uma lesão já encerrada não contamina a fila da lesão seguinte.

Avaliadores puros (`evaluateReportedInjury`, `evaluateClearanceRequest`) recebem records, como os
outros. A query busca os eventos do episódio aberto **sem limite de idade** (pre-mortem Codex: uma
janela de 90 dias faria pendências antigas sumirem da fila sem resolução), com `tenant_id` no
`WHERE`. Sem N+1 extra além do padrão atual de `montarItem` (conferir: se o padrão já é por atleta,
seguir; se houver batch, entrar no batch).

### D3 — Liberação compartilhada

A regra de `add-injury-clearance-coach` sai de `updateAtleta` (hoje o `private aplicarRegraDaLesao(Atleta,
boolean tinhaLesao, String descricaoAnterior)`, com o `clock` injetado) para uma regra sem Spring que
recebe a data de hoje e a descrição anterior, lida antes do `updateEntity`
(`InjuryClearanceRule.apply(Atleta, String descricaoAnterior, LocalDate hoje)`), chamada pelos dois caminhos:
`updateAtleta` na transição e `InjuryClearanceService.confirm`. O `confirm` também grava `CLEARED` e
resolve o pendente na mesma transação. Os dois caminhos gravam a mesma auditoria: desmarcar pelo
`AtletaDialog` também grava `CLEARED` com o `user_id` do coach, com ou sem pedido, e resolve o
pendente como `CONFIRMED` se houver. Sem isso, a liberação pelo cadastro ficaria sem trilha e o
episódio não fecharia (D2).

### D4 — Reporte do atleta é seguro sem o coach

`POST /me/lesao` grava `temLesao = true` direto. Só reduz carga (fase `RECOVERY`), então não
precisa de aprovação. A semana atual não é reaberta (decisão de produto, 28/11); o coach vê o item
`CRITICA` e decide.

### D5 — Cache e consistência

`updateAtleta` faz `@CacheEvict` de `atletas`, `atletas-list` e `metadados-atleta`. Os caminhos novos
que mudam `tb_atleta` (reporte, confirmação) fazem o mesmo evict — senão a fila e o planner leem o
estado antigo.

### D6 — Erros

- `409` com `code` (`SEM_LESAO_ATIVA`, `PEDIDO_JA_PENDENTE`, `SEM_PEDIDO_PENDENTE`,
  `LESAO_REPORTADA_NAO_VISTA`): exceção com `code` + handler criados aqui (a fatia 1 da dor não
  cria; a fatia 2, `add-pain-adjust-suggestion`, reusa). Hoje o `DomainConflictException`
  (`GlobalExceptionHandler.handleDomainConflict`) devolve só `status`, `error` e `message`; o handler
  novo acrescenta `code` ao corpo, e o front (`AtletaDialog`, check-in) decide pela `code`, nunca pela
  `message`. O `DomainConflictException` existente não muda.
  - `LESAO_JA_ATIVA` não existe: nenhum fluxo o produz (reportar com lesão ativa é permitido).
  - `SEM_LESAO_ATIVA` vale para o sinal de melhora, `POST /{id}/lesao/liberacao` e
    `GET /{id}/lesao/liberacao` quando o atleta não tem lesão ativa.
  - `PEDIDO_JA_PENDENTE` é o `code` do sinal de melhora com pedido `PENDING` aberto.
  - `POST /{id}/lesao/ciencia` é idempotente: sem `LESAO_REPORTADA` em aberto responde `204`, sem
    gravar evento.
- `404` para atleta de outro tenant (lookup por `findByIdAndTenantId`).

### D7 — Liberar exige ter visto o reporte

`Atleta` não tem `@Version`, e o reporte pode chegar com o `AtletaDialog` aberto. Em vez de rastrear
o que o diálogo viu, a regra usa o estado que a fila já deriva (D2): com `LESAO_REPORTADA` em aberto
(um `REPORTED` do atleta sem `ACKNOWLEDGED`, `CLEARED` ou `CLEARANCE_DECLINED` posterior no episódio),
a transição `true → false` do `updateAtleta` e o `confirm` respondem `409 LESAO_REPORTADA_NAO_VISTA`.
O coach dá ciência e libera. Sem campo novo em `AtletaInputDto`/`AtletaOutputDto` e sem trava de
linha: a checagem roda na transação da escrita (`shortcut:` um reporte gravado no mesmo instante da
liberação pode escapar; pôr trava de linha se aparecer no piloto). O índice parcial do pendente (D1)
segura pedidos duplicados.

### D8 — Onboarding concluído não escreve lesão

`concluirOnboarding` com perfil já `COMPLETO` não copia `temLesao`, `descricaoLesao`,
`dataUltimaLesao` nem `historicoLesoes`; o restante segue como hoje. `salvarRascunho` continua
aceitando os campos (o rascunho é staging), mas eles não têm efeito depois da primeira conclusão.
Sem isso, o atleta se libera sozinho salvando outro rascunho
(`services/onboarding/impl/OnboardingServiceImpl.java:225-228, 295-298`).

### D9 — Leituras para as telas (15/12)

As três telas que voltaram ao escopo pedem duas leituras, no mesmo `InjuryClearanceController`
(sete endpoints no total). Nenhuma grava nem usa cache.

- **`GET /{id}/lesao/liberacao` (coach):** pedido pendente (ou nulo), `descricaoLesao`, "desde
  quando" (data do primeiro `REPORTED` do episódio; nulo se a lesão veio do cadastro ou do
  onboarding), os três números da evidência e `semanas`. Sem lesão ativa → `409 SEM_LESAO_ATIVA`.
  Os números saem da mesma função pura da evidência da fila (D2), para a tela e o card nunca
  discordarem.
- **Histórico por semana:** função pura sobre os mesmos check-ins já buscados para a evidência.
  São 4 semanas de segunda a domingo, a última sendo a atual. A primeira começa na segunda da
  semana atual menos 21 dias, que nunca é anterior a hoje − 27, então a busca de 28 dias de D2
  cobre as 4 sem query nova. Cada linha: início, número de check-ins, número com
  `doresMusculares ≥ 1` e maior dor pela faixa de D2 (nulo sem check-in). A tabela conta só
  check-ins, como no canvas; o `Sensacao.DOR` dos realizados entra só nos três números.
- **`GET /me/lesao` (atleta):** `temLesao`, `descricaoLesao` e o `CLEARANCE_REQUESTED` mais recente
  do atleta, sem o corte de episódio de D2 (o atleta precisa ver a decisão depois do `CLEARED`). A
  observação vem do primeiro `CLEARED` / `CLEARANCE_DECLINED` do coach posterior ao pedido;
  `CANCELLED` não tem observação. Resolve o atleta pelo `AuthenticatedAtletaResolver`, como as
  escritas.

### D10 — Escala de 4 níveis é só no front (15/12)

Com lesão ativa, o check-in troca o controle 0–10 pelos botões Sem dor / Leve / Moderada / Forte,
que gravam 0 / 2 / 5 / 8 em `doresMusculares`. A leitura usa as faixas de D2 (0; 1–3; 4–6; 7–10),
então check-ins antigos com qualquer valor continuam válidos, e um check-in reaberto com 3 aparece
como "Leve". O backend não muda: não há campo, enum nem validação nova, e ele segue aceitando 0–10.

Cada botão leva um rosto em contorno e uma cor do design system, do verde ao vermelho: Sem dor
`#10B981`, Leve `#E8C547`, Moderada `#F59E0B`, Forte `#EF4444`. São as mesmas cores dos selos de
"maior dor" da tela de liberação. O rosto é um ícone de traço (SVG inline, sem preenchimento, não
o emoji do sistema), com a expressão indo do sorriso à careta. A cor vai no traço do rosto e na
borda do botão (e no fundo do selecionado); o rótulo em texto continua, o ícone é decorativo
(`aria-hidden`) e o estado é dado por `aria-pressed`.

## Riscos e mitigações

- **Dois escritores do mesmo estado:** D7 (liberar exige ciência do reporte).
- **Autoliberação pelo onboarding:** D8.
- **Pedido órfão**: lesão desmarcada por outro caminho deixa `PENDING` → D3 resolve no mesmo commit.
- **Texto clínico do atleta no prompt e retenção**: o reporte vira `descricaoLesao`, que já vai ao
  prompt; o comentário do pedido não vai (CA13). `deleteAtleta` é soft delete, então o `CASCADE`
  nunca dispara: os textos de `tb_injury_event` são anonimizados no `deleteAtleta` com `text =
  null`, no padrão do ledger (`responseJson = null`). A cobertura do consentimento foi decidida em
  03/12: a Política passa a informar o uso
  (`update-privacy-policy-injury-report`, gate de deploy na task 0.2).
- **Leitura de dado de saúde pelo coach** (`GET /{id}/lesao/liberacao`): `findByIdAndTenantId`
  e `404` para outro tenant, como as escritas (CA11).
- **Fila inflada**: `LESAO_REPORTADA` some com ciência; `LIBERACAO_SOLICITADA` some com decisão.

## Rollback

Revert dos PRs (piloto fechado; sem flag, por decisão da revisão de produto). A tabela fica; o
`DROP` não é necessário. Linhas de `tb_atleta` alteradas por reporte ou liberação continuam
coerentes com o fluxo só-coach.
