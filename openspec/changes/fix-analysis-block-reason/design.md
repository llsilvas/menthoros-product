# Design: fix-analysis-block-reason

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-bloco-analise-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:**
> Q1 a Q3 e Q5 são do fundador (ver `proposal.md`). Linhas conferidas em backend `develop` `4596100`
> e front `develop` `afeb5d7`.

## D1. Gravar o desfecho do bloco

Hoje o desfecho é inferido de três campos (`status`, `atleta_como_foi`, `atleta_bloqueado_motivo`), e
o vazio não deixa rastro (`WorkoutAnalysisListener.java:242-244`). Opções:

| Opção | O que grava | Custo | Observação |
|---|---|---|---|
| A. Coluna de desfecho | valor por análise: publicado, bloqueado, vazio, falha | migration aditiva (P1) | o vazio passa a ter registro; o motivo continua em `atleta_bloqueado_motivo` |
| B. Só motivo para o vazio | reaproveita `atleta_bloqueado_motivo` com um valor de vazio | sem coluna nova | mistura guardrail e ausência no mesmo campo, que hoje significa "bloqueado" (V86) |

Em qualquer opção, separar dentro do vazio "o gerador falhou" (`:150-153`) de "bloco incompleto"
(`:242`) é opcional; o handoff pede só vazio distinguível de bloqueado e de falha. Análise anterior à
change (sem o campo) cai no comportamento atual (N2).

## D2. Leitura do atleta (A6, conforme Q1)

O ponto único é `AtletaWorkoutAnalysisServiceImpl.buscarAnalise`: os retornos vazios em `:79-81`
(desligado ou não elegível) e `:91-93` (`FAILED`, bloqueado, anterior à change) viram estado. Formas:

1. **`200` com estado** no `AthleteWorkoutAnalysisOutputDto` (campo novo, textos da IA nulos). O `204`
   fica só para "desligado" (N5) e análise anterior à change (N2).
2. **`204` com cabeçalho ou corpo**: quebra a semântica de `204`; não recomendado.

"Sem relato" sai de `WorkoutAnalysisEligibility.elegivel` (`:35`); para isso a elegibilidade precisa
dizer **por que** não é elegível (sem RPE vs. fora da janela, Q5), não só `false`. O `200 PENDING`
(`:86-88`) não muda (A5). O front troca o balde `empty` (`useAthleteWorkoutAnalysis.ts:10`, `:49-52`)
pelos estados e o `WorkoutDetailDrawer.tsx:80` deixa de esconder o card; o texto público segue a Q3 e
nunca mostra o motivo interno (A7, A9, N4).

## D3. Leitura do treinador (A8, conforme Q2)

`AnaliseWorkoutServiceImpl.toDto` (`:49-66`) não expõe `atletaBloqueadoMotivo` nem o desfecho.
Opções:

- **Expor no DTO existente** (`AnaliseWorkoutOutputDto`) o desfecho e o motivo, e mostrar na tela que
  já consome `useAnaliseTreinoRealizado`. É a exceção ao "não muda o fluxo do coach" que a Q2 decide.
- **Não mexer** (Q2 = não): A8 sai da change; suporte lê no banco.

Nenhuma das duas cria fila.

Se a Q6 responder "sinal" (revisão de 2026-12-21), o mesmo DTO carrega a indicação de que a análise
foi retida por pedido de mudança de plano (`PRESCRICAO_CLASSIFICADOR`), mostrada na tela que o
treinador já tem; continua sem fila. Se a Q7 responder sim, o estado "aguardando relato" no front
aponta para o "Como foi?" existente (D2), sem endpoint novo.

## D4. Falha de tradução

`translation_failed` (`WorkoutAnalysisListener.java:140-148`) é do texto do treinador e não entra no
desfecho do bloco do atleta (N3).

## Fora deste design

Pedir o relato na atividade importada (handoff, seção 8; Q4, Gate 3) e a leitura pós-deploy (5.1 do
`tasks.md`).
