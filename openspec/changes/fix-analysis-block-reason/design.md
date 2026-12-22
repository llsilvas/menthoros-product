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

Em qualquer opção, separar "o gerador falhou" (`:150-153`; `AthleteMessageGenerator.java:73-76`
engole a exceção em `Optional.empty()`) de "bloco incompleto" (`:242`) **deixa de ser opcional**
(pre-mortem de 2026-12-22, R-5): o A3 pede falha de geração distinguível de vazio, e hoje a
indisponibilidade do gerador grava vazio numa análise `COMPLETED` (task 2.6). O gerador precisa
devolver a falha de forma distinguível da resposta vazia. Análise anterior à
change (sem o campo) cai no comportamento atual (N2).

## D2. Leitura do atleta (A6, Q1/Q3/Q5/Q7 decididas)

Estados públicos (Q3): "aguardando relato" (sem RPE, dentro da janela), "em análise" (`200 PENDING`
de hoje), "sem análise" (bloqueado, vazio, falha, e relato fora da janela pela Q5). O treino sem RPE
fora da janela está pendente (Q5 do `proposal.md`). Calcular o estado não chama LLM (Q8, A12).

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

## D4. Falha de tradução

`translation_failed` (`WorkoutAnalysisListener.java:140-148`) é do texto do treinador e não entra no
desfecho do bloco do atleta (N3).

## Fora deste design

Pedir o relato na atividade importada (handoff, seção 8; Q4, Gate 3) e a leitura pós-deploy (5.1 do
`tasks.md`).
