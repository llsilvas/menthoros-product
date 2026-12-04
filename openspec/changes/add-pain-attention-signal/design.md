## Context

Backend Java 21 / Spring Boot 3.5, PostgreSQL, multi-tenant por `TenantContext`. Peças existentes:

- `TreinoRealizado.sensacoes` (`Set<Sensacao>`, `ElementCollection` `EAGER`), `percepcaoEsforco`,
  `feedbackAtleta`. `@EntityGraph` sem `type` usa `FETCH`, e atributo fora da lista volta a `LAZY`.
  Por isso `sensacoes` precisa estar no graph (ver o javadoc de
  `findByTenantIdAndFonteDadosAndExternalId`).
- Fila de atenção: `CoachAttentionQueueServiceImpl.montarItem(atleta, hoje, …)` chama o
  `CoachAttentionSignalEvaluator` (funções puras `avaliarX → Optional<SinalAtencao>`), consolida
  evidências e mantém **1 item por atleta**. O motivo principal sai **primeiro pela severidade,
  depois pelo peso**. `getAttentionQueue` e `getSinaisParaAtleta` são
  `@Transactional(readOnly = true)` e rodam a cada abertura do dashboard e do perfil.
- `ProvaRepository.findUpcomingByAtletaIdAndTenantId(atletaId, tenantId, dataMinima)` devolve as
  provas futuras não canceladas, em ordem de data.
- `SugestaoCoachGeneratorJob` mapeia `item.primaryReason()` por `MOTIVO_TIPO` e ignora
  `MOTIVOS_IGNORADOS`.
- ArchUnit já está no `pom.xml`.

## Goals

- Dor relatada em 2+ dias numa semana vira item (ou evidência) na fila, sem LLM e sem escrita.

## Non-Goals

- Sugestão `PAIN_ADJUST` e edição de treino (fatia 2, `add-pain-adjust-suggestion`).
- Região do corpo, gravidade ou classificação do comentário.
- Cadastrar lesão (`Atleta.temLesao`) automaticamente.
- Notificação push/e-mail.

## Decisions

### D1 — Sinal determinístico a partir de `Sensacao.DOR`

```java
public record RecentWorkout(LocalDate date, TipoTreino type, Integer rpe, boolean pain, String comment) {}

Optional<SinalAtencao> evaluateRecurringPain(List<RecentWorkout> workouts, LocalDate today,
                                             Supplier<Optional<Integer>> daysToTargetRace)
```

`today` entrou na implementação (03/12): o evaluator aplica a janela de 7 dias ele mesmo, então a
regra da janela fica testável sem banco. A prova-alvo virou `Supplier` no `/qa` (03/12): só é
consultada depois de o sinal se confirmar, sem uma query a mais por atleta na abertura da fila.

- O serviço da fila mapeia para `RecentWorkout` só os realizados **com sensações informadas**
  (`sensacoes` não vazio). O evaluator não vê entidade JPA. `sensacoes` é opcional no feedback
  (`FeedbackTreinoInputDto:26`): vazio quer dizer que o atleta não disse nada, não "sem dor".
- Entrada: **todos** os realizados com sensações informadas na janela, não só os com dor, porque `CRITICA`
  precisa saber se houve dia sem dor depois.
- Agrupa por dia: um dia tem dor quando qualquer sessão dele tem `DOR`. Conta **dias distintos**
  com dor. `< MINIMO_DIAS (2)` → `Optional.empty()`. `JANELA_DIAS = 7` (hoje e os 6 dias
  anteriores). Comentário `shortcut:` nas constantes: limiar global, mover para config quando houver
  dado do piloto pedindo ajuste.
- Severidade `ALTA`. `CRITICA` quando os **dois últimos dias da janela** (dias com sensações informadas) têm dor.
- Evidências (`Evidencia(label, value)`, uma por dia com dor, ≤ 3, mais recente primeiro). Em cada
  dia, a sessão com `DOR` de maior RPE:
  - `label` = `"Dor 09/11"`;
  - `value` = `"{tipo} · RPE 4 — \"{comentário}\""`, com o comentário truncado em 140 caracteres
    mais "…". Sem comentário, só tipo e RPE.
  Depois delas, `("RPE", "4 → 6")` quando subiu e `("Prova-alvo", "em 11 dias")` com prova em
  ≤ 14 dias. Nenhuma delas muda a severidade.
- Peso 55: dor vence fadiga **na mesma severidade**. Dor `ALTA` perde para um `CRITICA` e vira
  evidência.

### D2 — Uma query nova, por tenant, com `sensacoes` e sem `CANCELADO`

```java
@Query("SELECT DISTINCT tr FROM TreinoRealizado tr LEFT JOIN FETCH tr.sensacoes "
     + "WHERE tr.tenantId = :tenantId AND tr.atleta.id = :atletaId "
     + "AND tr.dataTreino BETWEEN :inicio AND :fim "
     + "AND (tr.statusSincronizacao IS NULL OR tr.statusSincronizacao <> ...CANCELADO)")
List<TreinoRealizado> findWithSensacoesForPainWindow(UUID tenantId, UUID atletaId,
                                                     LocalDate inicio, LocalDate fim);
```

`findByAtletaIdAndTenantIdAndDataTreinoBetween` (`TreinoRealizadoRepository:160`) não serve: não
traz `sensacoes` (`EAGER` vira um select por treino) e conta `CANCELADO`. O filtro de status
copia o de `:146` (`NULL` conta: é o estado dos caminhos FIT e manual). O Strava cancela
preservando o registro (`StravaWebhookServiceImpl:114`).

Prova-alvo: `findUpcomingByAtletaIdAndTenantId(atletaId, tenantId, hoje)`, primeira com
`provaAlvo = true`. Sem query nova. São duas queries por atleta na fila, no mesmo padrão das que
`montarItem` já faz. `shortcut:` buscar em lote por tenant se a fila passar de ~100 atletas.

Flag: `@Value("${app.coach.atencao.dor.enabled:false}")` no serviço da fila. `false` → não chama as
queries nem o evaluator. Lido no startup: desligar exige reiniciar o serviço.

### D3 — Texto do atleta nunca entra em prompt

Teste ArchUnit: nenhuma classe `*PromptDataBuilder`/`*PromptBuilder` acessa
`TreinoRealizado#getFeedbackAtleta`, `SinalAtencao#evidencias` nem
`CoachAttentionItemOutputDto#evidence`. Não usar grep de texto: o javadoc de
`WorkoutAnalysisPromptDataBuilder` cita `feedbackAtleta` justamente para proibi-lo.

### D4 — Dor não gera sugestão nesta change

`DOR_RECORRENTE` entra em `MOTIVOS_IGNORADOS` do `SugestaoCoachGeneratorJob`. Fora de
`MOTIVO_TIPO`, o job já pula o motivo (`SugestaoCoachGeneratorJob:101-105`), mas loga `warn`
"sem mapeamento" por atleta todo dia. `MOTIVOS_IGNORADOS` deixa explícito que é intencional.
O job decide pelo motivo principal, então o atleta com dor principal fica sem a sugestão de
fadiga/sobrecarga do dia. É intencional: com dor, conversa antes de carga.

### D5 — Episódio por consulta de relatório (P2)

`episodios-dor.sql` na pasta da change: um episódio por (atleta, t0), com a definição do
`proposal.md` (t0 = instante `feedback_registrado_em` da sessão que completou o segundo dia com `DOR` a ≤ 6
dias do anterior; novo episódio só quando o **dia de treino** passa de 7 dias depois do dia de
treino do t0. Exemplo: dor em 09/11 e 10/11, feedback de 10/11 enviado em 12/11 → t0 = 12/11, e
um `DOR` em 15/11 ainda é do mesmo episódio, porque a âncora é 10/11), mesmos filtros da fila (com sensações informadas, sem `CANCELADO`) e se houve edição do plano em ≤ 24 h: linha em
`tb_planned_workout_post_approval_edit` com `edited_at` entre t0 e t0 + 24 h, em treino planejado
do atleta. Só edição pós-aprovação conta: o plano em curso já está aprovado. Roda à mão no banco de produção toda semana. O resultado
vai ao `proposal.md`, com a marcação "útil"/"ruído" do coach, porque o feedback pode ser reescrito.

## Architecture

```
CoachAttentionQueueServiceImpl.montarItem   (readOnly; dashboard, perfil, Inbox)
  └─ if dor.enabled:
       treinoRealizadoRepo.findWithSensacoesForPainWindow(tenant, atleta, hoje-6, hoje)
         → com sensações informadas → RecentWorkout
       provaRepo.findUpcomingByAtletaIdAndTenantId → primeira provaAlvo
       evaluator.evaluateRecurringPain(realizados, daysToTargetRace)
         → SinalAtencao(DOR_RECORRENTE, ALTA|CRITICA, evidências) → desempate atual (severidade → peso)
```

## Migration Path

Sem migration. Um PR de front e um PR de backend, com o flag nascendo `false`. O front atual
escreveria "notei undefined" no rascunho ao atleta (`coachInboxHelpers.ts:173`), e o PWA
(`registerType: 'prompt'`, `main.tsx:42`) só troca de versão no cold start. Ligar o flag 7 dias
depois do deploy do front no ambiente e depois de cada coach do piloto confirmar que reabriu o app.
Rollback:
`app.coach.atencao.dor.enabled=false` e reiniciar o serviço.
