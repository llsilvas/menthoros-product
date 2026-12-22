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
  também grava `FALHA`, e `status` continua dizendo se falhou a análise inteira ou só o bloco. Recurso
  desligado (N5) grava nulo.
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

**Alerta:** no `WorkoutAnalysisListener`, depois de `createPending` e antes da chamada `COMPLEX`
(`:125-132`), uma consulta conta as análises do atleta no mês civil corrente (tenant do evento,
índice `idx_realizado_atleta_data` existente). Se `contagem × custo-referencia-usd >
teto-atleta-mes-usd`, incrementa `atleta_analise_teto_custo_excedido_total` (tag `tenant`; sem
`atleta`, para não abrir cardinalidade) e loga WARN com `tenantId` e `atletaId`. A análise segue
sempre (N9); erro na contagem é logado e ignorado. Propriedades em `WorkoutAnalysisProperties`:
`custo.referencia-usd` (0,037) e `custo.teto-atleta-mes-usd` (1,00). Com os padrões, o alerta dispara a
partir da 28ª análise do atleta no mês.

Limite declarado: o custo de referência é estimado, não o real da chamada. A 5.1 confere o custo
unitário real pelo ledger por mês e, se divergir, a referência é ajustada na configuração. Sem
mudança no ledger nem no `CostTrackingAdvisor`.

## D4. Falha de tradução

`translation_failed` (`WorkoutAnalysisListener.java:140-148`) é do texto do treinador e não entra no
desfecho do bloco do atleta (N3).

## Fora deste design

Pedir o relato na atividade importada (handoff, seção 8; Q4, Gate 3) e a leitura pós-deploy (5.1 do
`tasks.md`).
