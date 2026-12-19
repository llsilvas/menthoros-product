**Tamanho:** M · **Trilha:** Full
**Decisões:** 2026-12-18 — passe cross-model (Codex) do DoR dispensado pelo founder: a conta bateu o limite de
uso (volta às 16:54) e ele escolheu não esperar. O gate do `spec-reviewer` vale e deu READY na rodada 3
(spec `49edcd10`). A dispensa vale só para esta change e para esta rodada.

> Foi a M na revisão ponytail de 03/12, voltou a L em 15/12 e desceu a M de novo em 16/12, quando a
> parte de tela e leitura do atleta virou a fatia B, `refine-injury-clearance-ux` (ver "Revisão de
> 16/12", no fim). `add-injury-clearance-coach` está arquivada (03/12) e já aplica a regra em
> `develop`. `add-pain-attention-signal` tem o código em `develop` e só validação operacional
> pendente: é rebase, não bloqueio.

# add-injury-clearance-flow — atleta sinaliza a lesão, coach decide a liberação

**Design:** https://claude.ai/artifact/5Y2fzou7t87vH7V9YQAyc5 (canvas "Liberação de lesão — sinal
do atleta, aprovação do coach", versão `1797378618-ad97`, conferido em 15/12; até então este
proposal fixava a versão 7, `1795863599-622a`): check-in do atleta com sinal, atleta aguardando,
inbox do coach, decisão de liberação e, na segunda fileira, lesão nova, resultado da decisão e
dor reportada com "Ciente". O que a spec corta ou muda do design está em "Divergências
do design". As telas do canvas que a fatia B (`refine-injury-clearance-ux`) leva: tela "Liberação
de lesão", escala de dor em 4 níveis, tela de espera em 3 passos e os estados de resultado no
check-in.

## Why

Lesão hoje é dado só do coach depois do onboarding: o atleta informa no passo de saúde e, concluído o
onboarding, não tem como dizer "me machuquei" nem "estou sem dor". O coach descobre a lesão nova por
mensagem fora do app (ou não descobre), e o fim da lesão depende de ele lembrar de abrir o cadastro.

A regra certa é **assimétrica**:

- **Piorar vale na hora.** O atleta reporta lesão nova e a próxima geração já sai em `RECOVERY`, sem
  esperar o coach. Atraso aqui custa lesão.
- **Melhorar é decisão do coach.** O atleta sinaliza "sem dor" ou "liberado pelo médico"; só a
  confirmação do coach destrava a carga. Atleta em retorno é o perfil mais ansioso para voltar, e
  desmarcar a lesão sobe a carga do plano — decisão de carga é do coach (coach-in-the-loop).

Estrela-guia: o coach deixa de caçar a informação. Lesão nova e pedido de liberação chegam à fila de
atenção com o que ele precisa para decidir em um clique.

Para a assessoria (quem paga): atleta que se lesiona de novo por um retorno mal conduzido some do
plano. Isso é churn. Lesão vista no dia, e retorno decidido com dados, é retenção.

## What Changes

**Atleta (`ATLETA`, resolve o atleta do token, sem id na URL):**

1. **Reportar dor ou lesão nova (Reporte de lesão)** — `POST /api/v1/atletas/me/lesao` com
   `descricao` (até 500). Um endpoint só para os botões vermelhos ("Senti dor ou lesão nova" no
   check-in; o "A dor voltou" da tela de espera é da fatia B):
   - **sem lesão ativa:** `descricao` obrigatória; `temLesao = true`, `descricaoLesao = descricao`;
   - **com lesão ativa:** `descricao` opcional; a lesão não muda, o pedido pendente (se houver) vira
     `CANCELLED`, e `LESAO_REPORTADA` volta à fila. É o cancela-o-pedido-na-hora do design, sem
     endpoint de cancelamento à parte.

   Todas as escritas que decidem o episódio, o `updateAtleta`, o `concluirOnboarding`, o aceite de
   convite e o vínculo de usuário no primeiro acesso preservam um reporte concorrente (ADR-0016, D7):
   o episódio, o `updateAtleta` e o `concluirOnboarding` leem com a linha travada; o aceite trava só
   na releitura, dentro do `transactionTemplate`, depois do claim e do Keycloak; o vínculo lê sem
   trava (roda em toda requisição de `ATLETA`) e só relê travado quando o atleta ainda não tem
   usuário.
   A semana já gerada ou aprovada **não** é reaberta (decisão de 28/11): quem mexe nela é o coach.
   Atleta `INATIVO` (excluído) recebe `404` nos dois endpoints `/me/lesao*` (18/12, CA37).
2. **Sinalizar melhora (Pedido de liberação)** — `POST /api/v1/atletas/me/lesao/sinal-liberacao` com
   `tipo ∈ {SEM_DOR, LIBERADO_MEDICO}`, sem texto (o design não tem campo; menos dado sensível).
   **Não** muda `temLesao`. Sem lesão ativa → `409 SEM_LESAO_ATIVA`; com pedido pendente → `409
   PEDIDO_JA_PENDENTE` (revisão de produto: sem estado `SUPERSEDED`; o atleta espera a decisão do
   coach).
3. **Atleta, no check-in de prontidão** (design: "Atleta · check-in com sinal"): com lesão ativa,
   o bloco "Lesão em acompanhamento" (descrição e aviso de que o plano não muda até o treinador
   decidir, e que o ajuste de carga é dele), os dois sinais e o botão vermelho. Sem lesão, só o
   botão vermelho e o controle de dor 0–10 de hoje. Texto neutro, sem conselho clínico.
   - A tela de espera em 3 passos, a escala de dor em 4 níveis e o resultado da decisão no
     check-in são da fatia B (`refine-injury-clearance-ux`).
   - O bloco lê `temLesao` e `descricaoLesao` do payload que a Home já consome
     (`GET /api/v1/atletas/me/home`, D11): a fatia A não cria endpoint de leitura novo.
   - **Entrada fixa na Home:** a linha "Senti dor ou lesão nova" abaixo da linha de estado do
     check-in, visível com o check-in pendente e com o feito, abre `/athlete/lesao/nova` em um
     toque (o botão vermelho preenchido fica no card com lesão ativa e na tela de descrição).
     Duas pontes contextuais levam à mesma tela, sem dado novo: Dores em "fortes" no card ("Está
     doendo? Avise seu treinador") e a sensação `DOR` no feedback pós-treino ("Quer explicar para
     seu treinador?"), com a regra de 18/12: a ponte do card envia o check-in pendente antes de navegar e
     a do feedback só aparece depois de o feedback ser salvo (CA41, CA42). CAs 28–30; prompt de redesenho em `design/prompt-checkin-sinal-dor.md`.
   - O **check-in inline da Home** (item 11) manda o valor já salvo nos campos que o atleta não
     editou.

**Coach (`TECNICO`/`ADMIN`, sem `@RequireTenant` nos `/{id}`: o `404` vem do `findByIdAndTenantId`, como nos vizinhos `PUT`/`GET`/`DELETE /{id}` do `AtletaController`):**

4. **Fila de atenção:** dois motivos novos em `MotivoAtencao`:
   - `LESAO_REPORTADA` (peso 60, severidade `CRITICA`): lesão reportada pelo atleta ainda não vista
     pelo coach. Evidência: data e descrição.
   - `LIBERACAO_SOLICITADA` (peso 15, severidade `ALTA`; ver revisão de 16/12): pedido pendente.
     Evidência (a do design):
     tipo e data do sinal, lesão registrada e desde quando, dias seguidos sem dor, treinos feitos
     sem dor desde a última dor e última dor relatada (data e nível).
   - **Teto da fila (18/12):** os dois motivos não são cortados por `MAX_ITENS`; o teto de 20 conta só
     os itens sem eles (CA38). A descrição da evidência de `LESAO_REPORTADA` é o `text` do último
     `REPORTED`; sem texto, a `descricaoLesao` como "Descrição anterior" (CA43).
   - **Fonte da dor:** o `doresMusculares` do check-in e o `Sensacao.DOR` do feedback pós-treino, que
     já existem. "Com dor" = `doresMusculares ≥ 1` ou `DOR` no realizado.
5. **Confirmar liberação** — `POST /api/v1/atletas/{id}/lesao/liberacao`: aplica a regra da
   `add-injury-clearance-coach` (`dataUltimaLesao = hoje`, linha do histórico só com data e tipo (`liberada`, mais o tipo reconhecido da lesão quando houver; 18/12, CA40),
   `temLesao = false`), resolve o pedido pendente como `CONFIRMED` e grava quem liberou. Funciona
   com ou sem pedido do atleta. Aceita `observacao` opcional (até 500), gravada só no evento
   `CLEARED`: exibir ao atleta é da fatia B. Sem lesão ativa → `409 SEM_LESAO_ATIVA`; sem pedido
   pendente e com o último pedido do episódio em `DECLINED` → `409 SEM_PEDIDO_PENDENTE` (a decisão
   do card ficou velha; o `PUT` do cadastro segue liberando) (CA15, CA34, CA35).
6. **Recusar pedido** ("Manter restrição" no design) —
   `POST /api/v1/atletas/{id}/lesao/sinal-liberacao/recusa` com a mesma `observacao` opcional:
   pedido vira `DECLINED` e o texto fica no evento `CLEARANCE_DECLINED`; o canal do atleta para ler
   a decisão nasce na fatia B.
7. **Ciência da lesão reportada** — `POST /api/v1/atletas/{id}/lesao/ciencia`: tira
   `LESAO_REPORTADA` da fila. Não muda a lesão. Mantido apesar da sugestão de corte da revisão de
   produto: sem ciência explícita, um item `CRITICA` só sairia da fila se o coach editasse o plano ou
   liberasse. O caso comum ("vi, a recuperação gerada está certa, não preciso mexer") ficaria preso
   no topo da fila. **Uma única ciência por atleta cobre todos os reportes pendentes** do episódio
   (sem rate limit: a ciência agrupada limita o custo). Idempotente: sem `LESAO_REPORTADA` em
   aberto, responde `204` sem gravar evento.
8. **Front do coach, a partir do Inbox:**
   - Rótulos "Liberação de lesão" e "Dor reportada" (`REASON_LABEL`, `MOTIVO_TEXTO`). A evidência do
     item 4 aparece no card como a dos outros motivos.
   - "Ciente" no item `LESAO_REPORTADA`.
   - No item `LIBERACAO_SOLICITADA`, a decisão sai no próprio card: "Manter restrição" e "Liberar",
     com a observação opcional. A tela "Liberação de lesão" com o histórico de 4 semanas e a
     confirmação em dois passos é da fatia B.
   - Texto de ajuda no `AtletaDialog`: "Desmarcar libera o retorno: 30 dias em volta aos treinos."

**Persistência:** tabela `tb_injury_event` (append-only) com os eventos `REPORTED`,
`CLEARANCE_REQUESTED`, `CLEARED`, `CLEARANCE_DECLINED`, `ACKNOWLEDGED`, autor (`ATHLETE`/`COACH`,
`user_id`), tipo do sinal, texto e `status` do pedido. O estado da lesão continua em `tb_atleta`; a
tabela é trilha e fonte da fila.

**Fechar os outros escritores da lesão** (pre-mortem Codex, conferido no código):

9. **Onboarding concluído não mexe mais na lesão.** Hoje `salvarRascunho` não bloqueia depois de
   `COMPLETO` e `concluirOnboarding` pode rodar de novo, copiando `temLesao`, data e histórico do
   rascunho (`services/onboarding/impl/OnboardingServiceImpl.java:225-228, 295-298`). O atleta
   consegue se liberar sozinho.
   Depois de `COMPLETO`, os campos de lesão do rascunho são ignorados na conclusão (o restante segue
   como hoje); na primeira conclusão o rascunho não vira `temLesao` de `true` para `false`. A
   conclusão lê o atleta com `SELECT ... FOR UPDATE`, para serializar com um reporte concorrente.
10. **Liberar exige ter visto o reporte.** O diálogo aberto antes de um reporte mandaria o `false`
    antigo e liberaria uma lesão que o coach nunca avaliou. Regra: enquanto houver
    `LESAO_REPORTADA` em aberto (reporte do atleta sem ciência nem decisão do coach), a transição
    `true → false` do `PUT` e o `POST /{id}/lesao/liberacao` respondem `409
    LESAO_REPORTADA_NAO_VISTA` e nada é gravado. O coach dá "Ciente" e libera. Sem campo novo nos
    DTOs. A checagem e as escritas rodam com **trava de linha** (`SELECT ... FOR UPDATE` em `tb_atleta`,
    ADR-0016), sem `@Version`: um reporte concorrente com a liberação não escapa; o aceite de convite
    trava na releitura (depois do claim e do Keycloak) e o vínculo de usuário só trava no primeiro
    acesso, quando o atleta ainda não tem usuário (ver D7 do design).
11. **Check-in inline não apaga a dor.** O inline da Home reenvia o DTO inteiro do check-in e o
    mapeamento colapsa a dor em 3 níveis: editar o sono pode apagar a dor já gravada
    (`useInlineCheckin.ts`, `inlineCheckinMapping.ts`). Na fatia A, o campo que o atleta não editou
    é enviado com o valor já salvo no check-in de hoje, não remapeado. A escala de 4 níveis é da
    fatia B.

Fora de escopo: reabrir a semana atual; reancorar a temporada; ler o texto do atleta com LLM; inferir
região ou gravidade; notificação push; o sinal de dor recorrente do pós-treino
(`add-pain-attention-signal`); as leituras e telas da fatia B (`GET /me/lesao`,
`GET /{id}/lesao/liberacao` com o histórico de 4 semanas, escala de 4 níveis, tela de espera em 3
passos, tela "Liberação de lesão").

## Divergências do design

Conferido em 15/12 contra o canvas (versão `1797378618-ad97`), depois de o canvas ser alinhado à
spec no mesmo dia.

**Voltou ao escopo em 15/12 e foi para a fatia B em 16/12** (o canvas segue sendo a referência da
B): a tela "Liberação de lesão" com o histórico de dor por semana, a escala de dor de 4 níveis no
check-in e a tela de espera em 3 passos.

**Ajustado no canvas em 15/12** (o canvas passou a seguir a spec):

- Volume e longão editáveis saíram: o painel "Sua decisão" é só leitura (fase e carga gradual),
  com o link "Ajustar temporada". Não há mecanismo para digitar a carga, e ele seria novo: a carga
  do próximo plano vem da fase de volta aos treinos (`RETURN_TO_TRAINING`).
- O checkbox "Reancorar a temporada a partir desta semana" saiu (decisão do founder de 28/11:
  liberar não mexe na temporada; o recálculo que já existe, `add-season-recalculate-from-week`,
  cobre o caso pelo link).
- "A carga sobe de 9 km para 20 km" virou "entra em volta aos treinos: carga gradual por 30 dias",
  no "Por que importa" do Inbox e no passo de confirmação.
- "O atleta é avisado da decisão" virou "O atleta vê a decisão no próximo check-in" (sem push
  nesta change).
- Os textos que o atleta lê usam "treinador", não "coach".

**Desenhado em 15/12** (estados que a spec pedia e o canvas não tinha; segunda fileira do canvas):

- "Atleta · lesão nova (sem lesão ativa)": a descrição obrigatória do item 1. (Fica na A.)
- "Coach · dor reportada com Ciente": o detalhe do item `LESAO_REPORTADA` com a ação do item 7.
  (Fica na A.)
- "Atleta · aguardando (liberado pelo médico)", "Atleta · treinador manteve a recuperação" e
  "Atleta · treinador liberou": o passo 1 com o outro tipo de sinal, o resultado e a observação no
  check-in. Ficam na fatia B.

**Ainda diverge** (o front segue a spec):

- **Botão "Ajustar plano" no cabeçalho do Inbox.** Esta change não cria nem muda esse botão: se o
  Inbox já o tem, fica como está.
- **"Atleta · treinador liberou" não desenha o check-in sem lesão.** Ele volta ao formato de hoje
  (dor de 0 a 10); o artboard só indica o lugar.

## Capabilities

### New Capabilities

- `athlete-injury-clearance`: reporte de lesão pelo atleta, pedido de liberação, confirmação ou recusa
  pelo coach, e a trilha de eventos.
- `coach-injury-attention`: motivos `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` na fila de atenção,
  evidência de dor e regra de episódio. (Era `Modified Capabilities` → `coach-attention-queue`, que
  não existe em `openspec/specs/`; mesmo caminho do irmão `add-pain-attention-signal`, que criou
  `coach-pain-attention`.)

## Impact

**Backend:** enum `MotivoAtencao` (+2), `CoachAttentionQueueServiceImpl.montarItem` (+2 sinais),
`CoachAttentionSignalEvaluator` (funções puras), entidade + repositório `InjuryEvent`, serviço
`InjuryClearanceService` (reusa a regra de liberação da change anterior, extraída para um método
compartilhado), controller novo `InjuryClearanceController` (`/me/lesao/*` e `/{id}/lesao/*`, cinco
endpoints de escrita), trava de linha (`SELECT ... FOR UPDATE`) nas escritas do episódio (reporte,
pedido, liberação, recusa e ciência; ADR-0016), `historicoLesoes` só com data e tipo (sem texto livre), migration **V125**
(próxima livre em `develop` em 16/12; `V124` é `add_derived_review_fields`; revalidar no PR),
exceção `409` com `code` + handler (criada aqui; a fatia 2 da dor reusa), `CoachAttentionItemOutputDto`
(+`motivos`, D2), `AtletaHomeDto` +
`AtletaProgressServiceImpl.getHome` (+`temLesao`, +`descricaoLesao`, D11, CA27), `deleteAtleta`
(+`@Transactional`, anonimiza `descricaoLesao`, `historicoLesoes`, `tb_injury_event.text` e o rascunho
`tb_perfil_onboarding_atleta`, CA31/CA33; o ledger de LLM roda em `REQUIRES_NEW`, nunca lança e fica
fora dessa transação — falha só no log, D3), `concluirOnboarding` (trava de linha, não apaga lesão
reportada, `@CacheEvict`, D8), `AthleteInviteServiceImpl` (trava na releitura dentro do
`transactionTemplate`) e `UsuarioSyncServiceImpl` (leitura sem trava; relê travado só quando o atleta
ainda não tem usuário — D7, CA36), `AtletaRepository` (+`findByIdAndTenantIdForUpdate`),
`SubjectInvalidoException` + handler `400` (D6).

**Frontend:** check-in do atleta (bloco de lesão; linha fixa "Senti dor ou lesão nova" na Home e
pontes de Dores em "fortes" e sensação `DOR`; inline preserva a dor não editada; rota
`/athlete/lesao/nova`),
`coachInboxHelpers.ts`, `types/Coach.ts`, `AtletaDialog` (ajuda e `409`), `src/api` curado à mão
(sem `generate:api`).

**Contrato:** endpoints novos; `primaryReason`/`motivo` ganham dois valores. `switch` exaustivo no
front quebra o build se faltar rótulo — é o aviso desejado.

**Dependências:**
- **`add-injury-clearance-coach`**: arquivada em 03/12; a regra de liberação está em `develop`.
- **`add-pain-attention-signal`**: código em `develop`, só validação operacional pendente (03/12).
  É rebase, não bloqueio: a busca de realizados com `sensacoes` que ela cria
  (`findWithSensacoesForPainWindow`) já está disponível. Esta change se rebase sobre o que ela
  adicionou nos mesmos pontos (`MotivoAtencao`, `MOTIVOS_IGNORADOS`, `REASON_LABEL`/`MOTIVO_TEXTO`).
  Lá, `temLesao` ficou fora de escopo
  como "decisão do coach via cadastro"; esta change muda isso só para o lado seguro (reportar).
- `add-attention-reason-sem-sincronizacao`, `add-aviso-mensalidade`, `add-retention-radar-lite`:
  mesmos pontos de rebase.
- `rag-injury-aware-prescription` lê `descricaoLesao`; a descrição escrita pelo atleta passa a ser uma
  das fontes.
- **`fix-atleta-edit-save-error`** (change própria, em `changes/`, spec v6, implementação ainda não
  autorizada): só a task 4.3c (texto do `409`) depende dela e começa depois do merge; o resto do
  bloco 4 segue sem ela. Ela entrega
  `describeAthleteSaveError` (devolve `{ message, code }`) e faz o `AtletaDialog` mostrar a mensagem do
  servidor com o `ApiError` intacto. O caminho do treinador é `/coach/athletes`
  (`CoachAthletesPage.salvarAtleta` + `AtletaDialog`), não `useCrud` + `AtletasList`, que é o
  caminho do `ADMIN` em `/atletas`. Esta change cobre só o texto próprio do
  `code = LESAO_REPORTADA_NAO_VISTA` no `AtletaDialog` (CA45) e não reimplementa o tratamento do erro
  (18/12).

## Critérios de aceite

CA24 a CA26 não existem: são números sem critério, não reutilizados.

- **CA1** — **Dado** atleta sem lesão, **quando** ele chama `POST /me/lesao` com "dor no joelho",
  **então** `temLesao = true`, `descricaoLesao = "dor no joelho"`, existe evento `REPORTED` de autor
  `ATHLETE`, e o `InjuryPolicyResolver` devolve `RECOVERY` / `INJURY_ACTIVE`.
- **CA2** — **Dado** CA1, **quando** a fila do coach roda, **então** o atleta aparece com
  `primaryReason = LESAO_REPORTADA`, severidade `CRITICA` e a descrição na evidência.
- **CA3** — **Dado** CA2, **quando** o coach chama `POST /{id}/lesao/ciencia`, **então** o motivo sai
  da fila e a lesão continua ativa.
- **CA4** — **Dado** CA1 e um plano semanal já aprovado, **quando** o atleta reporta, **então** o plano
  não muda (status, treinos e `review_status` iguais).
- **CA5** — **Dado** lesão ativa e pedido `PENDING`, **quando** o atleta chama `POST /me/lesao` ("a dor
  voltou"), **então** o pedido vira `CANCELLED`, `temLesao` e `descricaoLesao` não mudam, existe
  evento `REPORTED`, e a fila mostra `LESAO_REPORTADA`.
- **CA6** — **Dado** lesão ativa, check-ins com `doresMusculares` 3 em 19/11 e 0 de 20/11 a 28/11, e 4
  realizados com sensações informadas e sem `DOR` depois de 19/11 (realizado sem feedback não
  conta), **quando** o atleta sinaliza `SEM_DOR` em 28/11, **então**
  `temLesao` segue `true`, existe pedido `PENDING`, e a fila mostra `LIBERACAO_SOLICITADA` com
  "9 dias seguidos sem dor", "4 treinos sem dor" e "última dor 19/11 · leve".
- **CA7** — **Dado** pedido pendente, **quando** o atleta sinaliza `LIBERADO_MEDICO`, **então** `409
  PEDIDO_JA_PENDENTE` e o pedido pendente continua o mesmo.
- **CA8** — **Dado** pedido pendente, **quando** o coach confirma em 28/11, **então** a regra da
  `add-injury-clearance-coach` é aplicada, o pedido vira `CONFIRMED`, o evento `CLEARED` tem o
  `user_id` do coach, e o motivo sai da fila.
- **CA9** — **Dado** pedido pendente, **quando** o coach recusa com a observação "mais uma semana",
  **então** o pedido vira `DECLINED`, a lesão continua ativa e o texto "mais uma semana" fica no
  evento `CLEARANCE_DECLINED` (a exibição ao atleta é da fatia B).
- **CA10** — **Dado** atleta sem lesão, **quando** sinaliza melhora, **então** `409 SEM_LESAO_ATIVA`.
- **CA11** — **Dado** coach de outro tenant, **quando** chama qualquer `/{id}/lesao/*`, **então**
  `404`, sem efeito.
- **CA12** — **Dado** atleta autenticado, **quando** chama os endpoints `/me`, **então** só o próprio
  atleta é afetado (não existe parâmetro de id).
- **CA13** — **Dado** a observação do coach numa decisão, **quando** um plano é gerado, **então** o
  texto não entra no prompt (só `descricaoLesao` e `historicoLesoes`, como hoje).
- **CA14** — **Dado** onboarding `COMPLETO` e lesão ativa, **quando** o atleta salva um rascunho com
  `temLesao = false` e conclui de novo, **então** `temLesao`, `descricaoLesao`, `dataUltimaLesao` e
  `historicoLesoes` não mudam. (O teste salva o rascunho depois do reporte: o guard de
  `concluirOnboarding` dá `409` quando `atleta.updatedAt` é posterior ao rascunho, e esse `409` não
  pode ser o que faz o CA passar.)
- **CA15** — **Dado** um reporte do atleta sem ciência do coach (o `AtletaDialog` pode estar aberto
  desde antes), **quando** o coach salva com `temLesao = false` ou chama `POST /{id}/lesao/liberacao`,
  **então** `409 LESAO_REPORTADA_NAO_VISTA` e a lesão continua ativa. Depois da ciência, a mesma
  chamada libera.
- **CA16** — **Dado** o coach desmarcando a lesão pelo `AtletaDialog` sem pedido pendente, **quando**
  salva, **então** existe evento `CLEARED` com o `user_id` do coach.
- **CA17** — **Dado** um pedido `PENDING` criado há 120 dias, **quando** a fila roda, **então**
  `LIBERACAO_SOLICITADA` aparece.
- **CA23** — **Dado** check-in de hoje com `doresMusculares = 5`, **quando** o atleta edita o sono no
  check-in inline da Home sem tocar em Dores, **então** o check-in é salvo com o sono novo e
  `doresMusculares = 5` e o `observacoes` salvo (o valor bruto já salvo, não o remapeado de 3 níveis; a
  observação não é apagada); se ele edita a própria dor, o check-in vai com o valor do nível escolhido e o sono, o que já estava salvo.
- **CA27** — **Dado** o atleta com `temLesao = true` e `descricaoLesao = "fascite plantar no pé
  direito"`, **quando** chama `GET /api/v1/atletas/me/home`, **então** a resposta traz `temLesao =
  true` e `descricaoLesao`; sem lesão ativa, `temLesao = false` e `descricaoLesao` omitida.
- **CA28** — **Dado** a Home do atleta, **quando** o check-in de hoje está pendente e quando já
  está feito, **então** a linha "Senti dor ou lesão nova" aparece nas duas situações e um toque
  abre `/athlete/lesao/nova`.
- **CA29** — **Dado** o card do check-in expandido, **quando** Dores está em "fortes", **então** a
  ponte "Está doendo? Avise seu treinador" aparece e leva a `/athlete/lesao/nova`; em "leves",
  "ok" ou "bom", não aparece.
- **CA30** — **Dado** o feedback pós-treino, **quando** o atleta salva o feedback com a sensação `DOR`, **então** a
  ponte "Quer explicar para seu treinador?" aparece e leva a `/athlete/lesao/nova`; sem `DOR` salva
  (inclusive marcada e ainda não salva), não aparece.
- **CA31** — **Dado** um atleta com `descricaoLesao = "dor no joelho"`, `historicoLesoes` com texto
  livre antigo e eventos com `text`, **quando** `deleteAtleta` roda, **então** `descricaoLesao` e
  `historicoLesoes` ficam `null`, o `text` de todos os eventos fica `null` e o atleta fica
  `INATIVO`.
- **CA32** — **Dado** um atleta com pedido `PENDING` e 20 dias sem atividade, **quando** a fila roda,
  **então** o item tem `primaryReason = INATIVIDADE` e `motivos` com `LIBERACAO_SOLICITADA`, e o
  card oferece "Manter restrição" e "Liberar".
- **CA33** — **Dado** um atleta com rascunho em `tb_perfil_onboarding_atleta` contendo
  `descricaoLesao` e `historicoLesoes`, **quando** `deleteAtleta` roda, **então** os dois campos do
  rascunho ficam `null`.
- **CA34** — **Dado** o treinador recusou o pedido do atleta (pedido `DECLINED`, sem pedido novo),
  **quando** ele chama `POST /{id}/lesao/liberacao`, **então** a resposta é `409 SEM_PEDIDO_PENDENTE`,
  nenhum `CLEARED` é gravado e a lesão continua ativa (o `PUT` do cadastro segue liberando).
- **CA35** — **Dado** uma recusa e uma liberação do mesmo pedido disparadas no mesmo instante,
  **quando** as duas transações rodam, **então** as duas serializam pela trava da linha, a que commita
  primeiro decide e a segunda responde `409 SEM_PEDIDO_PENDENTE` sem sobrescrever a decisão.
- **CA36** — **Dado** o atleta que aceita convite, **quando** o aceite roda no mesmo instante de um
  `POST /me/lesao`, **então** em qualquer ordem `temLesao = true` e a `descricaoLesao` do reporte
  permanecem, com o evento `REPORTED` gravado, e o estado relido para gravar vem do banco (não da
  instância já carregada no contexto).
- **CA37** — **Dado** o atleta `INATIVO` (excluído por `deleteAtleta`) com token ainda válido,
  **quando** chama `POST /me/lesao` ou `POST /me/lesao/sinal-liberacao`, **então** a resposta é `404`,
  `temLesao` e `descricaoLesao` não mudam e nenhum evento é gravado.
- **CA38** — **Dado** 25 atletas com `INATIVIDADE` e um com só `LIBERACAO_SOLICITADA` (ou
  `LESAO_REPORTADA`), **quando** a fila roda, **então** o item do pedido (ou do reporte) aparece e
  `MAX_ITENS = 20` vale só para os itens sem esses motivos.
- **CA39** — **Dado** `descricaoLesao` com quebras de linha, aspas e uma instrução adversarial,
  **quando** o prompt é gerado, **então** o texto entra em linha única, delimitado como dado, com no
  máximo 500 caracteres e sem aspas internas, e a restrição de intensidade da lesão ativa continua.
- **CA40** — **Dado** o atleta com `descricaoLesao = "fascite plantar no pé direito"`, **quando** o
  treinador libera, **então** `historicoLesoes` ganha `<data> — liberada (fascite)` sem "pé direito",
  e o prompt seguinte mantém a precaução de fascite. Com "dor no joelho", a linha é `<data> — liberada`.
  Com "canelite e fascite", a linha é `<data> — liberada (canelite, fascite)`: todos os tipos que casam,
  na ordem canônica.
- **CA41** — **Dado** Dores em "fortes" no check-in inline, **quando** o atleta toca a ponte antes dos
  600 ms do debounce, **então** o check-in é enviado antes da navegação e `/athlete/lesao/nova` abre
  depois; com o envio falhando, navega mesmo assim; com o check-in inline incompleto (menos de 5 itens,
  nada a enviar), navega direto.
- **CA42** — **Dado** o feedback pós-treino, **quando** o atleta marca `DOR` e ainda não salvou,
  **então** a ponte não aparece; **quando** salva com RPE e `DOR`, **então** o feedback é gravado e a
  ponte aparece e leva a `/athlete/lesao/nova`.
- **CA43** — **Dado** o atleta com lesão ativa "dor no joelho" que reporta de novo sem `descricao`,
  **quando** a fila roda, **então** a evidência traz a data do reporte e "Descrição anterior: dor no
  joelho"; com texto novo, traz o texto do reporte.
- **CA44** — **Dado** o card do Inbox com `LESAO_REPORTADA` em `motivos` (em qualquer posição de
  `primaryReason`), **quando** o treinador toca "Ciente", **então** o front chama
  `POST /{id}/lesao/ciencia` e o motivo sai do item; **dado** o card com `LIBERACAO_SOLICITADA`,
  **quando** ele toca "Manter restrição" com "mais uma semana", **então** o front chama
  `POST /{id}/lesao/sinal-liberacao/recusa` com essa observação (sem ela, sem observação no corpo).
- **CA45** — **Dado** o treinador em `/coach/athletes` salvando o `AtletaDialog` com `temLesao = false`,
  **quando** o backend responde `409` com `code = LESAO_REPORTADA_NAO_VISTA`, **então** o diálogo mostra
  o texto próprio desse `code`, continua aberto com os valores digitados e nada é dado como gravado.
- **CA46** — **Dado** o atleta sem usuário vinculado, **quando** o primeiro acesso
  (`syncUsuarioFromJwt`) roda no mesmo instante de um `POST /me/lesao`, **então** valem as garantias
  do CA36 e o vínculo grava só o `usuario`.
- **CA47** — **Dado** o atleta já vinculado, **quando** o `sync` roda, **então** ele não toma lock nem
  faz `save` de `tb_atleta`.

**Da fatia B** (`refine-injury-clearance-ux`): CA18 (tabela de 4 semanas), CA19 (escala de 4 níveis),
CA20 (`GET /me/lesao` e tela de espera), CA21 (`GET /{id}/lesao/liberacao` sem lesão ativa) e CA22
(confirmação em dois passos).

## Métrica de sucesso

Medidas pelos eventos de `tb_injury_event`. Com N pequeno no piloto, reportar os casos um a um, não
só a mediana.

- Tempo entre o atleta reportar a lesão e a primeira ação do coach (ciência, liberação ou recusa,
  medidas pelos eventos de `tb_injury_event`; editar o plano não gera evento e não entra na conta):
  < 24 h. Baseline: hoje não existe reporte, a lesão chega por fora do app.
- Tempo entre o pedido de liberação e a decisão do coach: < 48 h.
- Valor: atletas liberados sem novo `REPORTED` em 30 dias. É o sinal de que o retorno foi bem
  conduzido.
- Para o moat: a decisão do coach (confirmou, recusou, editou a carga do plano `RETURN_TO_TRAINING`
  depois) fica registrada e pode alimentar as sugestões semanais. O consumo fica fora desta change.

## Open Questions & Assumptions

- **Decidido (28/11):** reportar não reabre a semana atual; liberar não mexe na temporada. Com isso,
  depois de um reporte o coach age a partir do item `CRITICA` na fila (editar a semana, ou dar
  ciência).
- **Decidido (15/12, fatia B):** com lesão ativa, a dor do dia é pedida em 4 níveis e gravada
  no `doresMusculares` do check-in; continua sem campo novo. Limite: mistura dor muscular com dor
  da lesão. Campo `injuryPain` só se o piloto mostrar confusão. (Ficou na B em 16/12.)
- **Decidido (15/12, fatia B):** tela "Liberação de lesão" com histórico semanal e tela de
  espera em 3 passos; volume/longão editáveis e reancorar seguem cortados. (Ficou na B em 16/12.)
- **Premissa (fatia B):** os 4 níveis gravam 0 / 2 / 5 / 8 (um valor dentro de cada faixa de
  leitura: 0, 1–3, 4–6, 7–10). Trocar os valores não muda contrato.
- **Premissa:** "desde quando" é a data do primeiro `REPORTED` do episódio. Lesão que veio do
  cadastro ou do onboarding não tem essa data, e a tela mostra "—".
- **Decidido (03/12):** `add-pain-attention-signal` entra antes; esta faz o rebase.
- **Premissa:** lesão reportada pelo atleta é sempre segura de aplicar sem o coach, porque só reduz
  carga. Abuso (reportar para treinar menos) é problema de relação, não de segurança.
- **LGPD (desbloqueado em 03/12):** o texto do atleta é dado de saúde (dado sensível). O texto do
  reporte vira `descricaoLesao` e vai ao prompt da LLM, como a descrição de hoje (neutralizada em linha única desde 18/12, CA39). Arquivar no
  histórico estende essa ida a todas as gerações futuras.
  - **Decidido pelo founder (03/12):** o consentimento de dados sensíveis cobre o uso, desde que a
    Política informe. Isso é feito por `update-privacy-policy-injury-report`, que precisa estar em
    `production` antes do deploy que habilita o relato (task 0.2);
  - definir retenção: `deleteAtleta` é soft delete, então o `ON DELETE CASCADE` de
    `tb_injury_event` nunca dispara. Os textos de `tb_injury_event` são anonimizados no
    `deleteAtleta`, no mesmo padrão do ledger de LLM (`add-plan-generation-ledger`, D7), gravando
    `text = null` (o ledger faz `set responseJson = null`).
- **Aberto:** lesão ativa sem nenhum sinal por muitas semanas deveria gerar lembrete ao coach? Fora
  desta change; anotado para a fila.
- **Decidido (15/12):** os textos que o atleta lê usam "treinador" (como o CA9); o canvas foi
  ajustado.
- **Decidido (16/12, fatia B):** o resultado da decisão fica visível no check-in só até o próximo
  check-in que o atleta salvar; a leitura durável passa a ser o bloco de lesão no perfil do app
  dele (fatia B). O canal nasce com `GET /me/lesao` na B.
- **Decidido (16/12):** o atleta não edita a descrição depois de reportar; não há endpoint nem campo
  de edição, e um novo `POST /me/lesao` com lesão ativa registra outro `REPORTED` sem trocar
  `descricaoLesao`.

**Decisões da revisão de 16/12** (specs do delta, contra o código de `develop`):

- **Capabilities:** duas novas, `athlete-injury-clearance` e `coach-injury-attention` (ver
  "Capabilities").
- **`LESAO_JA_ATIVA` sai:** nenhum fluxo o produz (reportar com lesão ativa é permitido), então não
  está na lista de `code` do D6.
- **`PEDIDO_JA_PENDENTE`:** `code` do `409` do sinal de melhora com pedido pendente.
- **Sem lesão ativa:** `POST /{id}/lesao/liberacao` responde `409 SEM_LESAO_ATIVA`;
  `POST /{id}/lesao/ciencia` é idempotente (`204`, sem gravar evento) quando não há
  `LESAO_REPORTADA` em aberto.
- **Dias seguidos sem dor:** só conta o dia com evidência explícita (`doresMusculares = 0` ou
  realizado com sensações informadas e sem `DOR`); dia sem check-in nem realizado quebra a
  sequência.
- **Última dor vinda de `Sensacao.DOR`:** não tem nível 0–10; a evidência mostra "última dor 23/11 ·
  treino" (check-in mantém leve/moderada/forte).
- **`SugestaoCoachGeneratorJob`:** `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` entram em
  `MOTIVOS_IGNORADOS`.
- **Migration:** `V125` (V124 já é `add_derived_review_fields` em `develop`).

**Decisões da revisão de 16/12, segunda rodada (NOT READY — spec-reviewer e Codex)** (contra o código de `develop`):

- **Corte da fila esconderia o pedido:** `CoachAttentionQueueServiceImpl` só devolve `severidade >=
  ALTA` (`CORTE_SEVERIDADE`, linhas 65, 113 e 137). Com `LIBERACAO_SOLICITADA` em `MEDIA` o pedido
  nunca chegaria ao Inbox. Passa a `ALTA` (peso 15, para ordenar abaixo dos outros `ALTA`); o corte
  não muda. No design, o chip do card vira "Crítico" (o Inbox mapeia `MEDIA` → "Atenção" e o resto
  → "Crítico"); se o founder preferir manter "Atenção", a alternativa é exceção por motivo no
  corte, como o `add-retention-radar-lite` decidiu para `RISCO_RETENCAO`.
- **Trava de linha em todas as escritas do episódio:** `SELECT ... FOR UPDATE` no `Atleta` também
  no sinal de liberação, na recusa e na ciência (não só em reporte e liberação). Sem isso, um pedido
  concorrente com a confirmação podia gravar `PENDING` depois do `CLEARED` e ficar órfão.
- **Anonimização do texto clínico:** `deleteAtleta` passa a anular `descricaoLesao` e
  `historicoLesoes` (o histórico anterior à change pode ter texto livre), além do `text = null` de
  `tb_injury_event` (CA31).
- **Contrato de resposta:** `POST /me/lesao` → `200` com `{temLesao, descricaoLesao}`; sinal,
  liberação, recusa e ciência → `204` sem corpo; `409` com `{status, error, message, code}`;
  `404` padrão (D6).
- **Testes da task 1.3:** os testes que afirmam `data — descrição` em `AtletaServiceImplTest`
  (`liberaLesao`, `preservaHistorico`, `quebraDeLinhaViraEspaco`, `CA3`, `CA4b`) são reescritos com
  o valor novo; a asserção não é removida nem afrouxada. O golden de prompt não muda por
  esta task (usa `descricaoLesao`); muda na 3b.5 (rótulo) e na 4.2e (regra obrigatória sem a descrição).
- **Dois motivos no mesmo atleta:** `montarItem` consolida em um item por atleta; com os dois
  motivos, `primaryReason = LESAO_REPORTADA` (`CRITICA` vence `ALTA`, e 60 > 15 por peso), as
  evidências das duas fontes vão no mesmo item com a do principal primeiro; a ciência tira o
  `LESAO_REPORTADA` e o `LIBERACAO_SOLICITADA` segue na fila.
- **Validação pós-deploy:** seção própria no `tasks.md`, como em `add-pain-attention-signal`.

**DoR, terceira rodada (16/12, NOT READY no spec-reviewer e no Codex — 9 abertos e 4 achados
novos):**

- **D-B, onboarding na trava:** `concluirOnboarding` passa a ler o atleta com `SELECT ... FOR
  UPDATE` nas duas situações (perfil `COMPLETO` e primeira conclusão); na primeira conclusão o
  rascunho não vira `temLesao` de `true` para `false`. Teste de concorrência com `POST /me/lesao`
  (task 2.2b + 2.5, D8).
- **Decisão fora do `primaryReason` (item 1):** `CoachAttentionItemOutputDto` ganha `motivos`; o
  card mostra "Ciente" e "Manter restrição"/"Liberar" pela presença do motivo em `motivos`, não
  pelo principal. `INATIVIDADE` (`ALTA`, peso 20) esconderia o pedido (peso 15) (CA32, D2).
- **Ordem das tasks (item 2):** as três queries do episódio aberto (predicado `LESAO_REPORTADA` em
  aberto, último pedido do episódio, eventos depois do último `CLEARED`) nascem na 1.2; a 2.2 usa as
  duas primeiras direto, sem depender da 3.1. Tabela "Cobertura de CA por task" no `tasks.md`.
- **Recusa x liberação (item 4):** as duas serializam; a que commita primeiro decide e a segunda
  responde `409 SEM_PEDIDO_PENDENTE`. `POST /{id}/lesao/liberacao` sem `PENDING` com último pedido
  `DECLINED` devolve `409 SEM_PEDIDO_PENDENTE`; episódio sem pedido libera; o `PUT` do cadastro
  segue liberando (D6, D7).
- **Métricas com task e data (item 5):** tasks 5.6 (24 h e 48 h, leitura semanal no piloto) e 5.7
  (30 dias sem novo `REPORTED`, D+30 da primeira liberação).
- **`author_user_id` (item 6):** `sub` do JWT de quem chamou, nunca o `atleta_id` (`ATHLETE` nos
  `/me`, `COACH` nos `/{id}` e no `PUT`) (D1, spec da trilha).
- **`deleteAtleta` (item 7):** ganha `@Transactional` (hoje não tem).
- **ADR-0016 (item 8):** atualizado para a decisão ampliada: trava em todas as escritas do episódio,
  no `updateAtleta` inteiro e no `concluirOnboarding`; anonimização também do rascunho.
- **Datas e referências (item 9):** a revisão é de 16/12 (as notas anteriores traziam a data adiantada
  em um dia) e o item do check-in inline é o 11 (não 13).
- **Achado, staging do onboarding:** `PerfilOnboardingAtleta` guarda `descricaoLesao` e
  `historicoLesoes` e o `OnboardingMapper` devolve os dois; `deleteAtleta` passa a anulá-los (CA33,
  D3, task 2.2c).
- **Achado, `updateAtleta`:** o `PUT` grava `temLesao` do DTO inteiro; a leitura com
  `SELECT ... FOR UPDATE` vale em toda edição, não só na transição (D7, task 2.2).
- **Achado, cache:** os cinco writes do episódio fazem `@CacheEvict` (não só reporte e confirmação) e
  o `concluirOnboarding` ganha o evict que hoje não tem (D5, tasks 2.1 e 2.2b).
- **Achado, teste do front:** a task 4.3 nomeia `AtletaDialog.test.tsx` cobrindo o
  `409 LESAO_REPORTADA_NAO_VISTA` (mostra pelo `code`, não fecha, não salva).

**DoR, quarta rodada (16/12, NOT READY no Codex e no spec-reviewer — 5 abertos):**

- **Outros escritores de `tb_atleta` (item 1):** a varredura de `atletaRepository.save` em
  `src/main/java` acha seis chamadas; `AthleteInviteServiceImpl` (aceite de convite, `setUsuario` +
  `save` dentro do `transactionTemplate`) e `UsuarioSyncServiceImpl` (vínculo de usuário no primeiro
  acesso, mesmo padrão, em `syncUsuarioFromJwt` que é `@Transactional`) liam sem trava e regravavam a
  linha inteira. Decisão (recomendação dos dois revisores, aplicada): os dois leem com
  `SELECT ... FOR UPDATE`, o aceite por `findByIdAndTenantIdForUpdate` e o vínculo por `lockRow` e `entityManager.refresh` (a entidade já está no contexto), cada um na transação que já tem; `@DynamicUpdate` fica fora.
  Teste de concorrência do aceite com o reporte (CA36, tasks 2.2d e 2.5, ADR-0016). As duas
  atualizações em massa de `ativo` escrevem só `ativo` e não entram.
- **Métrica de 24 h (item 2):** `PlanoSemanal` não mapeia `updated_at` e editar o plano não gera
  evento; a 5.6 passa a medir só por `tb_injury_event` (primeiro evento de autor `COACH` depois do
  `REPORTED`, e `CLEARANCE_REQUESTED` → `CLEARED`/`CLEARANCE_DECLINED` para as 48 h), com o critério
  do caso aberto. A 5.7 delimita a reincidência aos 30 dias e só conta quem teve a janela completa.
- **Atomicidade da anonimização (item 3):** `LlmCallLedgerWriter.anonimizarRespostasDoAtleta` usa
  `REQUIRES_NEW`, então o `@Transactional` do `deleteAtleta` cobre as três tabelas (`tb_atleta`,
  `tb_injury_event`, `tb_perfil_onboarding_atleta`) e o ledger fica fora, chamado por último, com
  idempotência dos dois lados; teste de falha dos dois lados (D3, task 2.2c).
- **CAs de recusa x liberação (item 4):** CA34 (liberação depois de recusa já commitada) e CA35
  (recusa e liberação concorrentes), ligados às tasks 2.2 e 2.5; o item 5 acima passa a citar
  `SEM_PEDIDO_PENDENTE`.
- **`sub` → UUID e numeração (item 5):** `AuthenticatedPrincipalResolver.getCurrentSubject()` devolve
  `String` e o serviço converte com `UUID.fromString`, como `UsuarioSyncServiceImpl` já faz para o
  `Usuario.id`; `sub` que não é UUID falha sem gravar evento (corrigido na rodada 5 para `400` com
  exceção própria, sem ecoar o `sub`). O item do check-in inline voltou a ser o 11 (havia um "13"
  solto na lista).

**DoR, quinta rodada (16/12, NOT READY no spec-reviewer; Codex no limite de uso):**

- **Ledger (item 1):** `LlmCallLedger.anonimizarRespostasDoAtleta` (`:103-114`) captura toda
  exceção, loga `warn` e nunca lança, e o writer é `REQUIRES_NEW`: falha no ledger nunca reverte
  nada. A spec passa a dizer que a falha é logada e ignorada, que o atleta fica `INATIVO` com
  `response_json` possivelmente não anulado, e o teste vira "falha no ledger não desfaz as três
  escritas e deixa aviso no log". Adotado log-only por recomendação da revisão (retry é outra change).
- **Trava do vínculo (item 2):** corrigida a recomendação da rodada 4. `vincularAtletaSeNecessario`
  roda em toda requisição de `ATLETA` e travar ali prenderia conexão (incidente de 2026-09-04,
  comentário `:124-127`): a leitura continua sem trava, e só quando `atleta.getUsuario() == null` o
  serviço trava a linha (`lockRow`) e faz `refresh` (não consulta com lock: devolveria a instância velha, rodada 6), reconfere e grava. CA36 cobre o caminho
  sem trava.
- **`sub` não-UUID (item 3):** `IllegalArgumentException` é mapeada para `400`, mas devolve
  `ex.getMessage()` cru (com o `sub`); passa a exceção própria `SubjectInvalidoException` → `400`
  com mensagem fixa, sem eco.
- **Convite (menor 4):** a trava entra só na releitura, depois do claim (`:211`) e do Keycloak,
  dentro do `transactionTemplate` (`:232`); o CA36 testa essa janela.
- **`deleteAtleta` (menor 5):** ordem escritas → contrato (`end` é `@Transactional` `REQUIRED` e
  junta a transação) → ledger por último, fora da garantia.
- **Episódio (achado 7):** definição posta no D2 e no requisito "Os sinais olham só o episódio
  aberto": eventos depois do último `CLEARED`; sem `CLEARED`, todos os eventos; lesão vinda do
  onboarding/cadastro não tem evento (episódio vazio, sem sinal, e `POST /{id}/lesao/liberacao` cai
  em "sem pedido libera").
- **CA6 (achado 6):** o fixture já tinha check-in em todos os dias (0 de 20/11 a 28/11); o texto
  ficou explícito.

## Revisão ponytail (03/12)

Cortes aprovados pelo usuário em 03/12 (L → M):

- **Ordem invertida:** `add-pain-attention-signal` (S, pronta) entra antes. Esta segue bloqueada pela
  LGPD (task 0.1), e a outra não deve esperar só para evitar um rebase em 4 pontos.
- **D7 simplificada:** `lesaoVistaEm` (campo em dois DTOs, trava de linha, round-trip no front) virou
  a regra "não libera com reporte sem ciência". Ela usa o estado que a fila já calcula.
- **Telas:** sem tela própria de liberação (diálogo no Inbox), sem histórico semanal, sem escala de
  dor nova, sem tela de espera em 3 passos. Isso tira o endpoint/campo de perfil da antiga task 3.4
  e a task de ajuste do design. (Revisto em 15/12: três dessas telas voltaram; ver abaixo.)

## Revisão de 15/12

Conferência da spec contra o canvas, com decisão do founder (M → L). **A parte de tela foi
separada na fatia B em 16/12** (ver abaixo):

- **Voltam ao escopo (hoje na fatia B):** tela própria "Liberação de lesão" com o histórico de dor
  por semana; escala de dor de 4 níveis no check-in; tela de espera em 3 passos.
- **Seguem cortados:** volume e longão editáveis; reancorar a temporada.
- **Custo:** duas leituras novas (na época itens 11 e 12, depois tasks da fatia B) e os blocos 4.2
  e 4.3 maiores. Persistência, escritas, fila, D7 e a ordem com `add-pain-attention-signal` não
  mudam.

## Revisão de 16/12 (Full + grilling com o founder)

Revisão Full (product-reviewer REFINE, Codex NOT READY), decisions aprovadas pelo founder. As
telas e leituras do atleta saem para a fatia B, `refine-injury-clearance-ux` (L → M):

- **Escopo da A:** `POST /me/lesao`, fila com `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` com
  evidência, `confirm`, `decline`, ciência, `tb_injury_event`, D7 e D8. **Vão para a B:** tasks
  3.5, 4.2b e 4.3b, `GET /me/lesao`, `GET /{id}/lesao/liberacao` com a tabela de 4 semanas, escala
  de 4 níveis com carinhas (D10) e tela de espera em 3 passos.
- **Corrida reporte x liberação (D7):** trava de linha (`SELECT ... FOR UPDATE`) nos caminhos de
  reporte e de liberação; sem `@Version` em `tb_atleta`; teste de concorrência; ADR-0016.
- **`historicoLesoes`:** parar de copiar o texto livre do atleta; a linha guarda só data e tipo. O
  texto fica em `tb_injury_event`, que é anonimizado.
- **Cross-tenant (CA11):** sem `@RequireTenant` em nenhum `/{id}` da A: o aspecto lança
  `AccessDeniedException` (403, `handleAccessDenied`) antes do lookup e contradiz o `404`. O `404`
  vem de `findByIdAndTenantId`, como nos vizinhos `PUT`/`GET`/`DELETE /{id}` do `AtletaController`.
- **"Modo seguro":** é aviso apenas (o plano não muda; o ajuste de carga é decisão do treinador).
- **Ciência (D7):** mantém o `409 LESAO_REPORTADA_NAO_VISTA`; uma única ciência por atleta cobre
  todos os reportes pendentes; sem rate limit agora (a ciência agrupada limita o custo).
- **Check-in inline da Home (item 11):** não reenvia `doresMusculares` que o atleta não editou
  (task nova com teste, CA23).
- **Liberação sem pedido:** a observação fica só no registro do treinador (`tb_injury_event`);
  "exibida ao atleta" sai. O canal do atleta nasce com `GET /me/lesao` na B.
- **Ordem e verify:** a leitura que depende da evidência vem depois da função de evidência (na B,
  depois da task 3.4 da A); a 5.1 ganhou resultado esperado.
- **Dependências:** `add-injury-clearance-coach` arquivada (03/12); `add-pain-attention-signal`
  com código em `develop` e só validação operacional pendente é rebase, não bloqueio; task 0.2
  (Política de privacidade) feita.
- **Termos:** "treinador" (não "coach") em texto de produto; glossário novo no `CONTEXT.md`
  (branch `docs/glossario-lesao` do `menthoros-infra`): Reporte de lesão, Pedido de liberação,
  Liberação, Ciência.

## Revisão de 18/12 (oito achados de revisão externa)

Oito achados de pareceres independentes, conferidos no código dos worktrees no HEAD (nenhum estava
tratado na spec). Decisões do founder; as seções 2 e 3 já implementadas voltam para correção, com
teste antes, depois de a spec voltar a READY (tasks 3b.1 a 3b.5):

- **Achado 2 (CA37):** atleta `INATIVO` recebe `404` nos dois endpoints `/me/lesao*`; filtro no
  resolver fora.
- **Achado 3 (CA38):** `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` escapam de `MAX_ITENS`.
- **Achado 1 (CA39):** `descricaoLesao` entra no prompt neutralizada (D13).
- **Achado 8 (CA40):** liberação grava `<data> — liberada (<tipo>)` para canelite, fascite e
  tendinite.
- **Achado 6 (CA41, CA42):** ponte do card envia o pendente antes de navegar; ponte do feedback só
  aparece depois de salvar.
- **Achado 7 (CA43):** evidência do reporte com fallback na descrição anterior.
- **Achado 4:** fora desta change, é `fix-atleta-edit-save-error`; só a task 4.3c depende dela.
- **Achado 5:** o `observacoes` do check-in inline entra no CA23 e na task 4.2c (decidido em 18/12; não é change à parte).
