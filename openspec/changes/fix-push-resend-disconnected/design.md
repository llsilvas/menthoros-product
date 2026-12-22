# Design: fix-push-resend-disconnected

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-push-sem-canal-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. Linhas conferidas em backend
> `develop` `4596100` e front `develop` `afeb5d7`.
>
> **Decisões de 2026-12-21** (fundador, HND-decisoes-onda-atleta-20261221): Q1 = opção A (reusar
> `NAO_SINCRONIZADO`); Q2 = evento de conexão; Q3 = atleta não vê; Q5 = só plano vigente/futuro.
> Ficam para o DoR: o predicado exato de "vigente", a forma da seleção (S1) e a chave do Garmin (S2).
>
> **DoR 2026-12-22 (fundador, pacote do push; linhas reconferidas em backend `develop` `621e6fd`):**
> as três ficaram decididas — ver D2 e D2b — junto com R7, R8/R9, R11 e R12. Tamanho S → M.

## D1. Estado do descarte (Q1)

| Opção | O que grava | Custo | Efeito |
|---|---|---|---|
| A. Reusar `NAO_SINCRONIZADO` (recomendação do CPO) | nada novo: já é o default (`TreinoPlanejado.java:162`, `:204`) | sem migration; o descarte em `IntervalsIcuPushListener.java:89-91` só precisa não mexer no estado | não separa "nunca tentado" de "tentado sem canal"; o chip já mostra "Envio pendente"/"Não conectado" |
| B. Estado novo (ex.: aguardando canal) | valor novo no enum, gravado no descarte | migration aditiva (coluna é enum string); chip e `syncReason` ganham o valor | separa os dois casos na leitura |

## D2. Disparador do reenvio (Q2)

- **Evento de conexão (recomendação do CPO).** Publicar um evento ao ativar o canal
  (`GarminConnectionServiceImpl.java:61`, via `GarminOAuthServiceImpl.java:167`;
  `IntervalsIcuOAuthServiceImpl.java:174`) e, depois do commit, chamar `reprocessarPlano`
  (`IntervalsIcuPushListener.java:87`) para os planos aprovados do atleta com treino não
  sincronizado. O claim do processor (`IntervalsIcuPushProcessor.java:164-174`) resolve a corrida com
  o listener da aprovação (N6). Não toca a invariante do scheduler.
- **Varredura no scheduler.** Exige reabrir a invariante (`TreinoPlanejadoRepository.java:223-230`,
  `IntervalsIcuRetrySchedulerImpl.java:32-37`) com critério novo (ex.: só treino de atleta com canal
  e aprovação anterior a X minutos). Maior risco de duplicar o trabalho do listener; latência de até
  15 min (`:75`).

Janela (Q5, decidida): só planos vigentes/futuros. Predicado ("semanaFim >= hoje" do
`PlanoSemanal` ou `data_treino >= hoje`) fixado no DoR.

*Revisão de 2026-12-21 (S1, SUPOSIÇÃO a verificar no DoR):* `reprocessarPlano` carrega **todos** os
treinos do plano (`findAllByPlanoSemanalIdAndTenantId`) e o claim só impede envio simultâneo; chamá-lo
como está, no evento de conexão, pode reenviar treino já sincronizado. A seleção (estado pendente +
janela, A11) precisa acontecer antes do envio — filtro no caminho do reenvio ou variante que receba
os ids dos treinos. Escolha do DoR.

**Decidido no DoR de 2026-12-22 (fundador).** Fluxo:

1. **Evento.** `GarminConnectionServiceImpl.ativar` (`@Transactional`, `:42-44`) e
   `IntervalsIcuOAuthServiceImpl.exchangeCodeForToken` (`@Transactional`, `:118-120`) publicam um
   evento de canal conectado (atleta + tenant) **dentro** da transação, depois de `setAtivo(true)`
   (`:61` e `:174`). R7.
2. **Listener.** `@Async("intervalsIcuPushExecutor")` + `@TransactionalEventListener(AFTER_COMMIT)`,
   como `onPlanoAprovado` (`IntervalsIcuPushListener.java:70-74`). Busca os planos selecionados e, para
   cada um, chama `reprocessarPlano(planoId, atletaId, tenantId)` (`:87`) **sem alteração**, com o
   plano inteiro. Nada de variante só com pendentes (S1 fechado).
3. **Seleção (R10, Q5).** Query nova em `PlanoSemanalRepository`, por plano: tenant + atleta +
   `reviewStatus = APROVADO` + `semanaFim >= hoje` + `EXISTS` treino do plano em `NAO_SINCRONIZADO`
   com `tipoTreino <> DESCANSO` (exportável; task 0.7, 2026-12-22).
   Forma inspirada em `findByAssessoriaIdAndReviewStatusOrderBySemanaInicioAsc`
   (`PlanoSemanalRepository.java:267-275`). "Plano aprovado" = `PlanoSemanal.reviewStatus`
   (`PlanoSemanal.java:99`) = `PlanoReviewStatus.APROVADO`; plano reaberto está em
   `AGUARDANDO_REVISAO` e não entra. "Hoje" é o dia no fuso do atleta,
   `AtletaHojeResolver.hojeDe` (padrão `America/Sao_Paulo`, sobre o `Clock` injetado, testável); não
   `LocalDate.now(clock)`, que é UTC no Railway (`ClockConfig.java:12-14`). DoR 2026-12-22.
4. **Efeito no plano.** O treino pendente é criado; o `SINCRONIZADO` sai como update pelo id
   armazenado (o caminho de toda reaprovação). Os conjuntos de preservação ficam completos e a
   reconciliação de órfãos não apaga `SINCRONIZADO` — R6 eliminado.
5. **Conexão no fim do lote (R12).** O `integracaoExternaRepository.save(conexao)`
   (`IntervalsIcuPushListener.java:123-134`) vira update pontual (`@Modifying`) de
   `ultima_sincronizacao`/`last_sync_error` com `ativo = true` na condição, no padrão de
   `IntegracaoExternaRepository.atualizarStatusSync` (`:151-169`). Query nova; a
   `atualizarUltimaSincronizacao` (`:171-185`) é da fila de pings do Garmin e fica como está. Vale para
   a aprovação também.

Limites declarados: duplicata por resposta perdida (R8, R9); fila do executor em memória — queda entre
a conexão e o envio reenvia na próxima conexão ou aprovação, sem varredura no scheduler (R11).

**Decidido em 2026-12-22 (fundador, task 0.7):** o `EXISTS` conta só treino exportável. Treino não
exportável nunca sincronizado fica em `NAO_SINCRONIZADO` (`IntervalsIcuPushProcessor.java:231-242`) e
não pode, sozinho, selecionar o plano. Critério do código: `IntervalsIcuWorkoutConverter.converter` (`IntervalsIcuWorkoutConverter.java:84-101`, chamado em `IntervalsIcuPushProcessor.java:230`)
devolve vazio para `DESCANSO` (`:88-90`) e quando não sobra step prescritivo (`:99-101`). A query
replica o primeiro; o segundo não cabe no JPQL e fica como limite declarado (plano selecionado, efeito
idempotente). N7 inalterado. Ver R10 no `proposal.md`.

## D2b. Idempotência por canal (A12)

*SUPOSIÇÃO a verificar no DoR (S2):* o intervals.icu faz upsert pelo `externalId` determinístico
(`IntervalsIcuPushListener.java:58-60`); o Garmin não usaria o `externalId` como chave. O DoR confere
em `GarminTrainingAdapter` qual chave evita o segundo workout (ex.: id de workout armazenado no
treino) e, se não houver, o reenvio pelo Garmin só envia treino sem id armazenado (R4).

*Pre-mortem completo (Codex, 2026-12-21), conferido em `4596100`:* a chave existe — o `externalId`
do treino, lido como id numérico (`IntervalsIcuPushProcessor.java:245-246`), é usado pelo Garmin para
atualizar (`GarminTrainingAdapter.java:121-130`); a duplicata resta na resposta perdida (R8). No
intervals.icu a deduplicação é do adapter (busca ±7 dias, `IntervalsIcuAdapter.java:160-166`), não do
provedor (R9). Filtrar a lista do `reprocessarPlano` quebra a reconciliação de órfãos (R6, ver D2).
O evento do Garmin precisa ser publicado dentro de `GarminConnectionServiceImpl.ativar` (R7).

**Fechado no DoR de 2026-12-22 (fundador): S2 confirmada.** Garmin atualiza pelo id armazenado
(`GarminTrainingAdapter.java:121-130`); intervals.icu deduplica no adapter
(`IntervalsIcuAdapter.java:160-166`). O A12 testa só o segundo envio com id gravado (não duplica); a
duplicata por resposta perdida fica como limite declarado (R8, R9), igual ao envio da aprovação.

**DoR 2026-12-22, troca de canal (R13 no `proposal.md`).** O treino guarda um só `externalId`, sem a
plataforma dona; depois da troca, o `SINCRONIZADO` do plano selecionado sai como update com o id do
canal anterior. Hoje só o 404 segue para a criação (`GarminTrainingAdapter.java:128-132`,
`IntervalsIcuAdapter.java:152-157`); 403 vira `ERRO_AUTENTICACAO` sem retry. Mitigação (task 2.7):
403 no update pelo id armazenado também segue para a criação, nos dois adapters, e no Garmin o
workout que não é do Menthoros não recebe `PUT`. As cópias do canal anterior no provedor antigo
ficam (resíduo reportado ao fundador).

## D3. Quem vê (Q3)

Treinador: chip existente (`SyncStatusChip.tsx:29-35`, `:53-57`), sem mudança com a opção A. Atleta:
nenhum DTO expõe o estado hoje; mostrar exige campo novo no DTO do atleta e texto definido —
recomendação do CPO é não fazer nesta change.

## Fora deste design

Convite para conectar o canal na aprovação (handoff, seção 8; candidata a Gate 3, Q4).
