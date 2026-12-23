# Design: fix-analysis-block-reason

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-bloco-analise-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:**
> Q1 a Q3 e Q5 são do fundador (ver `proposal.md`). Linhas conferidas em backend `develop` `4596100`
> e front `develop` `afeb5d7`.
>
> **2026-12-21:** respostas do fundador (HND-decisoes-onda-atleta-20261221) aplicadas abaixo onde
> decidem uma opção de produto: Q1, Q2, Q3, Q5, Q7 e Q8. A Q6 está em conflito com o código (ver
> `proposal.md`). As escolhas de engenharia (forma do D1, forma do D2) continuam para o DoR (0.4).
>
> **2026-12-22:** Q6 decidida (D3) e pre-mortem incorporado: D1 (falha do gerador), D2 (Q10 e Q11 do
> `proposal.md` em aberto: avulso passado e análise pronta fora da janela).
>
> **2026-12-22 (DoR):** Q10 e Q11 decididas pela opção (a) — avulso passado fora do A6 (derivada D6);
> análise pronta visível em qualquer idade, a janela corta só o disparo (D2, task 2.7).
>
> **2026-12-22 (DoR, 0.9):** sem RPE fora da janela = "sem análise" ao atleta (D2); quinto rótulo do
> treinador "Fora da janela de análise", derivado no backend (D3.1).
>
> **2026-12-22 (DoR, 0.4, 0.6, 0.7):** D1 decidido pela opção A (coluna `atleta_desfecho`, V127); ordem
> de merge depois de `fix-weekly-close-jump-reason` (task 4.3); custo medido e teto de US$ 1,00 por
> atleta/mês, só alerta (D5).
>
> **2026-12-22 (DoR rodada 1, sobre `266e85d4`):** correções de engenharia conferidas em backend
> `develop` `621e6fd` e front `develop` `85eb2ab`: a escrita do desfecho ignora o kill switch (D1); a
> contagem do teto roda depois do commit, fora da transação da análise (D5); contrato do DTO do atleta
> (D2.1); Home consulta a análise sem depender do carimbo e o drawer abre o "Como foi?" só com o id
> (D2.2).

## D1. Gravar o desfecho do bloco

Hoje o desfecho é inferido de três campos (`status`, `atleta_como_foi`, `atleta_bloqueado_motivo`), e
o vazio não deixa rastro (`WorkoutAnalysisListener.java:242-244`). Opções:

| Opção | O que grava | Custo | Observação |
|---|---|---|---|
| A. Coluna de desfecho | valor por análise: publicado, bloqueado, vazio, falha | migration aditiva (P1) | o vazio passa a ter registro; o motivo continua em `atleta_bloqueado_motivo` |
| B. Só motivo para o vazio | reaproveita `atleta_bloqueado_motivo` com um valor de vazio | sem coluna nova | mistura guardrail e ausência no mesmo campo, que hoje significa "bloqueado" (V86) |

**Vocabulário da onda (bloco 1, T1):** nada novo no enum de execução (`TreinoExecucaoStatus`). O
desfecho é da análise, não da execução: um tipo próprio na opção A não é enum de execução. Bloqueado
(`atleta_bloqueado_motivo`) e falha (`status = FAILED`) já derivam de colunas existentes; o que não
deriva é o vazio, porque hoje ele é indistinguível de análise anterior à change. Isso pesa a favor de
gravar só o que falta, e o DoR decide entre A e B com esse critério.

**Decisão (0.4, 2026-12-22, engenharia, aceita pelo fundador): opção A.** A B não distingue a falha
do gerador (R9) sem pôr um terceiro significado em `atleta_bloqueado_motivo`, e o critério "gravar só
o que falta" já pede um registro novo para o vazio e para a falha do gerador; com eles, um campo único
de desfecho é mais simples de ler do que a combinação de três colunas.

- Coluna `atleta_desfecho VARCHAR(20) NULL` em `tb_analise_workout`, com
  `CONSTRAINT chk_analise_workout_atleta_desfecho CHECK (atleta_desfecho IS NULL OR atleta_desfecho IN
  ('PUBLICADO', 'BLOQUEADO', 'VAZIO', 'FALHA'))`, no padrão de `tb_llm_call.result` (V94) e com o
  prefixo `atleta_` das colunas do bloco (V86). Enum Java próprio da análise, persistido como
  `STRING`; não é enum de execução.
- Migration aditiva **V127** (`V127__add_atleta_desfecho_to_tb_analise_workout.sql`): V125 é a última
  em `develop` `621e6fd` e a V126 está reservada por `fix-athlete-partial-execution`. Sem backfill e sem
  default: análise anterior fica nula e a leitura cai na derivação atual (N2).
- Escrita no `WorkoutAnalysisListener`: `aplicarBlocoAtleta` grava `PUBLICADO`, `BLOQUEADO` (motivo
  segue em `atleta_bloqueado_motivo`, inclusive `PRESCRICAO_CLASSIFICADOR` para o A13) ou `VAZIO`; a
  falha do gerador (task 2.6) grava `FALHA` com `status = COMPLETED`; o caminho `FAILED` (`:168-183`)
  também grava `FALHA`, e `status` continua dizendo se falhou a análise inteira ou só o bloco.
- **A escrita ignora o kill switch** (DoR rodada 1). `athlete-message.enabled` só é lido na leitura
  (`AtletaWorkoutAnalysisServiceImpl.java:79`, `PlanoServiceImpl.java:470`); o listener gera e grava o
  bloco com ele desligado, de propósito (`WorkoutAnalysisEligibility.java:20-21`,
  `WorkoutAnalysisProperties.java:36-39`). O desfecho é gravado sempre, como o bloco; N5 vale só para
  a leitura do atleta, que devolve como hoje. Reativado o switch, a leitura mostra o desfecho gravado
  enquanto estava desligado.
- **Reanálise reaproveita a linha** (`createPending`, `:190-200`): `limparBlocoAtleta` (`:230-236`)
  passa a zerar também `atleta_desfecho`, e `createPending` o chama, para que linha em `PENDING` nunca
  carregue o desfecho da tentativa anterior. Todo caminho terminal grava o desfecho depois de limpar.
- Leitura: atleta (D2) e treinador (D3) passam a ler a coluna; nula cai no que existe hoje. A
  distinção bloqueado/falha que hoje sai de `atleta_bloqueado_motivo` e `status` deixa de ser derivada
  nas leituras novas, mas as colunas não mudam.
- Rollback: reverter o código; a coluna fica inerte (como a V86).

Em qualquer opção, separar "o gerador falhou" (`:150-153`; `AthleteMessageGenerator.java:73-76`
engole a exceção em `Optional.empty()`) de "bloco incompleto" (`:242`) **deixa de ser opcional**
(pre-mortem de 2026-12-22, R-5): o A3 pede falha de geração distinguível de vazio, e hoje a
indisponibilidade do gerador grava vazio numa análise `COMPLETED` (task 2.6). O gerador precisa
devolver a falha de forma distinguível da resposta vazia. Análise anterior à
change (sem o campo) cai no comportamento atual (N2).

**Forma (DoR rodada 1):** a assinatura `Optional<AthleteMessageDto> gerar(String, PrimaryAnalysisCause)`
fica; o `try/catch` de `AthleteMessageGenerator.java:61-76` sai e a exceção propaga. `Optional.empty()`
passa a significar só "o modelo respondeu nada" (→ `VAZIO`). O listener envolve a chamada de `:153`
num `try/catch` próprio, loga o WARN que hoje está no gerador e grava `FALHA` com `status = COMPLETED`;
a exceção não chega ao `catch` de `:168`, que marcaria a análise inteira `FAILED`. O listener é o único
chamador; o `AthleteMessageGeneratorTest` que espera vazio na exceção passa a esperar a exceção.

## D2. Leitura do atleta (A6, Q1/Q3/Q5/Q7 decididas)

Estados públicos (Q3): "aguardando relato" (sem RPE, dentro da janela), "em análise" (`200 PENDING`
de hoje), "sem análise" (bloqueado, vazio, falha, e relato fora da janela pela Q5). O treino sem RPE
fora da janela também é "sem análise" (0.9, decidida em 2026-12-22; N8): a elegibilidade com motivo
devolve "fora da janela" antes de "sem RPE" quando os dois valem. Calcular o estado não chama LLM (Q8, A12).

O ponto único é `AtletaWorkoutAnalysisServiceImpl.buscarAnalise`: os retornos vazios em `:79-81`
(desligado ou não elegível) e `:91-93` (`FAILED`, bloqueado, anterior à change) viram estado. Formas:

1. **`200` com estado** no `AthleteWorkoutAnalysisOutputDto` (campo novo, textos da IA nulos). O `204`
   fica só para "desligado" (N5) e análise anterior à change (N2).
2. **`204` com cabeçalho ou corpo**: quebra a semântica de `204`; não recomendado.

"Sem relato" sai de `WorkoutAnalysisEligibility.elegivel` (`:35`); para isso a elegibilidade precisa
dizer **por que** não é elegível (sem RPE vs. fora da janela, Q5), não só `false`. O `200 PENDING`
(`:86-88`) não muda (A5). Pre-mortem de 2026-12-22: a janela é checada antes de buscar a análise
existente (`:79` antes de `:83`), então a análise pronta some no 31º dia. Q11 decidida (a): a ordem
passa a ser kill switch (N5) → busca da análise existente (`COMPLETED` com bloco é devolvida em
qualquer idade) → elegibilidade com motivo para quem não tem análise pronta (task 2.7). O re-sync do Strava que preenche RPE não dispara análise e o treino fica em "em análise"
(R6, task 2.5). Avulso passado não tem entrada no app e fica fora do A6 (Q10 decidida (a); derivada D6). O front troca o balde `empty` (`useAthleteWorkoutAnalysis.ts:10`, `:49-52`)
pelos estados e o `WorkoutDetailDrawer.tsx:80` deixa de esconder o card; o texto público segue a Q3 e
nunca mostra o motivo interno (A7, A9, N4). "Aguardando relato" abre o "Como foi?" existente (Q7,
A11): o componente `TodayFeedbackCard` e o hook `useAthleteFeedback` já chamam
`POST /me/realizados/{id}/feedback`; hoje só montam para o realizado de hoje (`AthleteHomePage.tsx:291`)
e o tipo da prop é `AthleteRealizadoHoje`. Reusar a partir do drawer é suposição a conferir no DoR.

### D2.1 Contrato do DTO do atleta (DoR rodada 1)

- Campo novo `estado` no `AthleteWorkoutAnalysisOutputDto`, enum `EstadoAnaliseAtleta` com
  `AGUARDANDO_RELATO` e `SEM_ANALISE`. Presente só quando não há análise para mostrar; aí `status` e os
  textos da IA vão nulos (o DTO já é `NON_NULL`) e `executado`/`planejado` seguem preenchidos.
- "Em análise" continua `status = PENDING` sem `estado`, e a análise pronta `status = COMPLETED` sem
  `estado`: os dois contratos de hoje não mudam (A5).
- `204` fica para o kill switch (N5) e para a análise anterior à change que hoje já dá `204` (N2:
  `FAILED` ou `COMPLETED` sem bloco, com `atleta_desfecho` nulo). O front trata `204` como hoje
  (`empty`, sem card).
- Front: `useAthleteWorkoutAnalysis` lê `estado` antes de `status` e não agenda nova consulta para
  ele; hoje qualquer `status` diferente de `COMPLETED` vira `pending` e reconsulta 12 vezes
  (`useAthleteWorkoutAnalysis.ts:54-62`). Por isso o front sobe antes do backend (ou no mesmo deploy):
  um front antigo leria `status` nulo como "Analisando…".
- **Adapter e consumidores (DoR rodada 2):** o `estado` passa também pelo
  `buildWorkoutAnalysisView` (`buildWorkoutAnalysisView.ts:95` hoje mapeia tudo que não é
  `COMPLETED` para `pending`, "Analisando…"). `WorkoutAnalysisViewStatus` ganha os dois estados, e o
  `WorkoutAnalysisCard` renderiza cada um (3.2). Consumidores conferidos em front `85eb2ab`:
  `useAthleteWorkoutAnalysis` é chamado em `WorkoutDetailDrawer.tsx:40`, `AthleteHomePage.tsx:91` e
  `ManualTrainingFormPage.tsx:41`; `buildWorkoutAnalysisView` nos mesmos três (`:41`, `:93`, `:45`), e
  a view chega a `TodayCompletedCard`, `PostWorkoutFeedbackCard` (registro manual) e
  `FitUploadResultCard` (importação .fit), todos via `WorkoutAnalysisCard`. O registro manual sempre
  manda RPE (`ManualTrainingForm.tsx`), então ali só aparece "sem análise"; o .fit sem RPE dá
  "aguardando relato" e, pela A11, abre o "Como foi?" com o mesmo mecanismo do drawer (D2.2).

### D2.2 "Como foi?" no drawer e na Home (DoR rodada 1)

- **Drawer:** a prop `realizado: AthleteRealizadoHoje` do `TodayFeedbackCard` só exige `id`; os
  demais campos são opcionais e só servem de exibição (`AthleteHome.ts:34-47`,
  `TodayFeedbackCard.tsx:27,39-58`). O drawer monta `{ id: treinoRealizadoId, percepcaoEsforco:
  rpeRealizado }` com o que já tem (`WorkoutDetailDrawer.tsx:39,42`), sem mudar a prop e sem buscar o
  realizado. O envio usa `useAthleteFeedback.enviar(treinoRealizadoId, input)` e depois a reconsulta
  da 3.6.
- **Home:** hoje a análise só é consultada com `feedbackRegistradoEm` (`AthleteHomePage.tsx:88-91`),
  mas o RPE pode chegar pelo Strava sem esse carimbo (`selectTodayState.ts:18`; o carimbo é só do
  "Como foi?", `AtletaTreinoFeedbackService.java:12`), e a análise disparada pela ingestão não aparece.
  A Home passa a consultar com `home.realizadoHoje.id` sempre. Em `FEITO_SEM_FEEDBACK` o
  `TodayFeedbackCard` continua igual; abaixo dele entra o card de estado quando a leitura não é
  `AGUARDANDO_RELATO` (o próprio "Como foi?" já é esse estado). Como o id não muda depois do envio, a
  Home usa a mesma reconsulta da 3.6 no `handleFeedbackSubmit` (`:212-216`).

## D3. Leitura do treinador (A8, Q2 decidida: expor no DTO existente)

`AnaliseWorkoutServiceImpl.toDto` (`:49-66`) não expõe `atletaBloqueadoMotivo` nem o desfecho.
Opções:

- **Expor no DTO existente** (`AnaliseWorkoutOutputDto`) o desfecho e o motivo, e mostrar na tela que
  já consome `useAnaliseTreinoRealizado`. É a exceção ao "não muda o fluxo do coach" que a Q2 decide.
- **Não mexer** (Q2 = não): A8 sai da change; suporte lê no banco.

Nenhuma das duas cria fila.

Q2 = sim: segue a primeira opção. A tela é o `ExecucaoAnaliseBanner` (via
`useAnaliseTreinoRealizado`), que hoje já mostra "sem relato" (`semRpe`, `:29`), esconde a falha (o hook
mapeia `FAILED` para `erro`, `useAnaliseTreinoRealizado.ts:70-71`, e o banner devolve nada, `:30`) e
junta bloqueado e vazio em "Nenhum retorno foi enviado ao atleta" (`:83-86`). Vocabulário de
treinador e suporte (Q3): bloqueado, vazio, falha, sem relato.

Q6 (sinal próprio de mensagem retida por sugerir mudança de plano): **decidida em 2026-12-22** — sim,
sobre a pergunta reformulada (o `PRESCRICAO_CLASSIFICADOR` marca o texto da IA,
`AthleteMessageClassifier.java:40-50`, não pedido do atleta). O DTO e o banner distinguem a retenção
pelo classificador da do validador (A13). Só o fato: o texto retido não é persistido
(`WorkoutAnalysisListener.java:240,258-259`).

### D3.1 "Fora da janela de análise" no treinador (0.9, decidida em 2026-12-22; A14)

Quinto rótulo do treinador: treino com RPE, fora da janela de `maxIdadeDias` e sem análise. Conferido
em backend `develop` `621e6fd` e front `develop` `85eb2ab`.

Hoje: o hook só busca com RPE (`useAnaliseTreinoRealizado.ts:44-46` devolve `semRpe` sem chamar o
backend), e o serviço do treinador devolve vazio quando não há análise ou ela está `PENDING`
(`AnaliseWorkoutServiceImpl.java:40-43`), que o controller traduz em `204`
(`AnaliseWorkoutController.java:47-50`). O hook trata `204` como "processando" e reconsulta a cada
15 s até 12 vezes antes de virar `indisponivel` (`useAnaliseTreinoRealizado.ts:7-8`, `:60-66`); o
banner mostra "indisponível" (`ExecucaoAnaliseBanner.tsx:28`). O comentário em `:5-6` registra a
causa: o `204` não distingue "gerando" de "nunca será gerada".

**Decisão: derivar no backend**, em `AnaliseWorkoutServiceImpl.buscarAnalise`, reusando
`WorkoutAnalysisEligibility` (a mesma elegibilidade com motivo da task 2.2). Motivos:

- O limite da janela é propriedade do backend (`WorkoutAnalysisProperties.java:28`,
  `maxIdadeDias = 30`). Derivar no front copiaria o 30 e a regra de `WorkoutAnalysisEligibility.java:43-44`,
  e a classe existe justamente para que listener e leitura não divirjam (`:13-18`).
- É o padrão do lado do atleta: `AtletaWorkoutAnalysisServiceImpl.buscarAnalise` já decide pela
  elegibilidade no serviço (D2). O `semRpe` do front fica como está, porque o RPE já chega à tela e não
  depende de configuração.
- O treino já é carregado no serviço (`AnaliseWorkoutServiceImpl.java:36-38`); a derivação não custa
  consulta nova nem coluna (Fora de escopo: "fora da janela" deriva de `data_treino`).

Ordem no serviço: análise `COMPLETED` ou `FAILED` existente → devolvida como hoje, em qualquer idade
(coerente com a Q11); sem análise, ou só `PENDING`, e `data_treino` fora da janela → `200` com o
desfecho "fora da janela" no `AnaliseWorkoutOutputDto` (o mesmo campo de desfecho da task 2.3; demais
campos nulos); dentro da janela → `204`, como hoje (A5, N1). `data_treino` nula continua elegível
(`WorkoutAnalysisEligibility.java:38-41`), então nunca vira "fora da janela". No front, o hook mapeia
o desfecho para um status próprio na primeira resposta, sem agendar nova consulta, e o banner mostra
"Fora da janela de análise". Treino sem RPE continua "sem relato" em qualquer idade.

## D5. Custo por atleta e alerta do teto (Q8, 0.7, decidida em 2026-12-22; A15, N9)

Medido em produção em 2026-12-22 (só leitura, 30 dias): ~US$ 0,037 por análise (US$ 0,0357 da rota
`complex` mais a fatia da `simple`); ~US$ 0,13/atleta/mês na meta da Q9 e ~US$ 0,67 no pior caso.
Amostra de 8. **Teto: US$ 1,00 por atleta por mês, só alerta.**

O que já existe: o `CostTrackingAdvisor` publica `llm.cost.estimated.usd` (Micrometer, tags `model`,
`route`, `tenant`, exposto em `/actuator/prometheus`) e grava cada chamada em `tb_llm_call` pelo
`LlmCallLedger`. Não há regra de alerta (Alertmanager ou equivalente) no backend nem no
`menthoros-infra`; o padrão de sinal em uso é counter Micrometer + log WARN (o próprio listener já
publica `atleta_analise_remete_coach_total`). `tb_llm_call.atleta_id` só é preenchido na rota `plano`.

**Atribuição ao atleta: pela análise, não pelo ledger.** A análise pertence a um atleta por
`tb_analise_workout.treino_realizado_id → tb_treino_realizado.atleta_id`. Preencher `atleta_id` na
rota `complex` exigiria abrir `LlmCallScope` com requisição e tentativa, cujo contexto
(`LlmCallContext`) exige versão e hash do prompt e versão de schema da rota `plano`, e cobrir as
chamadas `simple` da mesma análise (gerador, classificador, tradução), que o ledger não liga a
análise nenhuma. É mudança maior no contrato do ledger para o mesmo número. Por isso: contagem de
análises do atleta no mês × custo de referência.

**Alerta (revisto na DoR rodada 1):** a contagem roda **depois do commit** da análise, fora da
transação dela. O `onTreinoRegistrado` inteiro é uma transação `REQUIRES_NEW`
(`WorkoutAnalysisListener.java:90-92`): uma consulta lá dentro que falhe no PostgreSQL aborta a
transação e o interceptor do repositório a marca rollback-only, e o `catch` não salva a análise. E,
como o `createPending` só fica visível no commit, duas análises concorrentes do mesmo atleta (pool de
2 a 4 threads, `WorkoutAnalysisAsyncConfig.java:20-21`) não se veem e podem cruzar o teto sem alerta.

- Forma: o listener registra, depois de `createPending`, uma
  `TransactionSynchronization.afterCommit` (padrão de `BatchPlanServiceImpl.java:63-68`) com
  `tenantId`, `atletaId` e a referência da própria `AnaliseWorkout`; o `TenantContext` já foi limpo
  no `finally` (`:186`) quando o `afterCommit` roda, então a consulta recebe o tenant por parâmetro.
  Rollback não dispara o `afterCommit`; `COMPLETED` e `FAILED` disparam (as duas tiveram custo de LLM).
- **Mês da contagem (DoR rodada 2):** o `analyzed_at` nasce ao concluir, depois do LLM
  (`WorkoutAnalysisListener.java:225` em `COMPLETED`, `:182` em `FAILED`), não no registro. Um mês
  capturado antes do LLM erra a análise que cruza a meia-noite do último dia. Por isso o
  `afterCommit` lê o `analyzedAt` já gravado na entidade e deriva dele os limites `[início, fim)` do
  mês civil em `America/Sao_Paulo` (o fuso de servidor do backend, `SeasonWeekLock.FUSO`,
  `TsbDecaimentoDiarioScheduler.FUSO_SERVIDOR`), convertidos em `Instant` para a consulta. A 5.1 usa
  o mesmo fuso.
- **A consulta só lê e não depende de filtro de tenant do Hibernate** (não há `@Filter` nem
  `enableFilter` no backend em `621e6fd`; o isolamento é por parâmetro, como em
  `findByTreinoRealizadoIdAndTenantId`). Roda depois do commit, sem a transação da análise; não grava
  nada, então não precisa de `REQUIRES_NEW`.
- Consulta em `AiWorkoutAnalysisRepository` (o repositório da tabela; não existe
  `AnaliseWorkoutRepository`): conta as linhas de `tb_analise_workout` do tenant cujo
  `tb_treino_realizado.atleta_id` é o do treino e cujo `analyzed_at` cai nos limites do mês acima (a
  análise é cobrada quando roda, não pela `data_treino`). Índices existentes: `uq_analise_treino`
  (V26:17) e `idx_treino_realizado_atleta` (V1:305).
- Se `contagem × custo-referencia-usd > teto-atleta-mes-usd`, incrementa
  `atleta_analise_teto_custo_excedido_total` (tag `tenant`; sem `atleta`, para não abrir
  cardinalidade) e loga WARN com `tenantId` e `atletaId`. Qualquer exceção no `afterCommit` é
  capturada e logada (N9). Propriedades em `WorkoutAnalysisProperties`: `custo.referencia-usd` (0,037)
  e `custo.teto-atleta-mes-usd` (1,00). Com os padrões, o alerta dispara a partir da 28ª análise do
  atleta no mês, e a cada análise seguinte.
- Concorrência: a última análise a commitar conta todas as já commitadas, inclusive a outra; o alerta
  pode sair duplicado, nunca perdido. Duplicar é aceito porque o alerta é só aviso.

Limites declarados: o custo de referência é estimado, não o real da chamada. A 5.1 confere o custo
unitário real pelo ledger por mês e, se divergir, a referência é ajustada na configuração. Sem
mudança no ledger nem no `CostTrackingAdvisor`. A reanálise de uma `FAILED` reaproveita a linha
(`createPending`, `:190-200`), então conta uma vez embora tenha chamado o LLM duas: **a contagem não
inclui as chamadas de reanálise** (limite aceito) e subestima quem tem falhas repetidas. Se a
reanálise cair em outro mês, a linha passa a contar só no mês novo. O counter conta disparos acima do teto, não atletas.

## D4. Falha de tradução

`translation_failed` (`WorkoutAnalysisListener.java:140-148`) é do texto do treinador e não entra no
desfecho do bloco do atleta (N3).

## Fora deste design

Pedir o relato na atividade importada (handoff, seção 8; Q4, Gate 3) e a leitura pós-deploy (5.1 do
`tasks.md`).
