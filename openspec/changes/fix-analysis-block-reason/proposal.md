# Proposal: fix-analysis-block-reason

**Tamanho:** M · **Trilha:** Full (backend + front; persistência do desfecho do bloco de análise,
leitura do atleta com "sem relato" e caminho ao "Como foi?", e leitura do treinador com o desfecho.
Subiu de S para M em 2026-12-21: a Q1 e a Q2 responderam sim, regra já admitida no Status; a Q7 sim
pesa no mesmo sentido. São quatro superfícies: escrita do desfecho, elegibilidade com motivo, DTO e
tela do atleta, DTO e tela do treinador)
**Iniciativa:** INI-04
**Gaps:** GAP-153
**Decisões:** Q1 a Q5 e Q7 a Q9 (fundador, 2026-12-21, HND-decisoes-onda-atleta-20261221); Q6; DoR 2026-12-22 rodada 2: passada final do Codex dispensada pelo fundador (limite de uso até 26/12; o Codex já rodou duas vezes nesta change); "Como foi?" abre no próprio card pós-.fit em "aguardando relato" (fundador, confirma a A11)
(fundador, 2026-12-22); DoR 2026-12-22 Q10-Q11 (fundador); DoR 2026-12-22 0.4, 0.6, 0.7 (0.4 e 0.6
engenharia, aceitas pelo fundador; 0.7 teto do fundador)
**Evidências:** EV-20261205-318, EV-20261205-297, EV-20261205-341, HND-decisoes-onda-atleta-20261221,
HND-bloco-analise-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-bloco-analise-20261220.md`)
INI-04 = predicado único de visibilidade e publicação ao atleta. GAP-153 = P2 · CONFIRMED · BROKEN ·
HIGH · TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem pela trilha Full).
- Backend conferido em `develop` `18a7ea65`.
- 2026-12-20: refinada com o handoff HND-bloco-analise-20261220 (seções 2, 3, 4 e 7); linhas
  reconferidas em backend `develop` `4596100` e front `develop` `afeb5d7` (o handoff conferiu em
  `20fa9c7f`). Tamanho continua S; pode subir para M se as Q1 e Q2 entrarem (estado "sem relato" e
  leitura do treinador).
- 2026-12-21: revisão de produto (veredito Refine) acrescentou as Q6 a Q9, os riscos R3 e R4, a seção
  "Dependências" e o recorte da leitura pós-deploy (A10, Métrica). O Tamanho continua S e **sobe para
  M se a Q1 e a Q2 responderem sim** (o que já estava admitido); a Q6 e a Q7, se sim, pesam no mesmo
  sentido.
- 2026-12-21: respostas do fundador registradas (HND-decisoes-onda-atleta-20261221, seção 8): Q1 a
  Q5 e Q7 a Q9 decididas e levadas aos critérios. **Q6 em conflito com o código** (ver a Q6): a
  premissa "o atleta pediu mudança de plano" não bate com `AthleteMessageClassifier`; fica fora dos
  critérios até nova decisão. Tamanho reavaliado para M. **Pre-mortem NÃO FEITO:** o `codex exec` de 2026-12-21 leu a change e o
  código, mas parou no limite de uso da conta ("You've hit your usage limit", liberação prevista para
  as 23h20) antes de devolver achados; nada foi simulado. A change aguarda o DoR
  (`/menthoros-workflow:implement init`), que **não fecha** enquanto a Q6 estiver em conflito e o
  pre-mortem (trilha Full) não for feito. `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22: **Q6 decidida** pelo fundador sobre a pergunta reformulada: sim, o treinador vê, na
  leitura existente, que a mensagem da IA ao atleta foi retida por sugerir mudança de plano (→ A13;
  1.11, 2.4 e 3.5 deixam de estar suspensas). **Pre-mortem feito** (Codex, backend `621e6fd`, front
  `85eb2ab`, veredito NO-GO), achados conferidos no código: 6 confirmados (um parcial), 0 refutados;
  viraram os riscos R5 a R10, as tasks 2.5, 2.6 e 3.6, o ajuste da 5.1, e duas perguntas novas ao
  fundador (Q10 e Q11), que seguram o DoR com a 0.9. `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22 (DoR): **Q10 e Q11 decididas** pelo fundador, ambas pela opção (a). Q10: avulso de dia
  passado fica fora do A6 e do denominador da 5.1; dar entrada pela lista de recentes vira derivada
  **D6**, sem change aberta. Q11: análise pronta continua visível depois de 30 dias; a janela corta só
  o disparo (→ task 2.7). Q6 confirmada sem objeção: o treinador vê o fato da retenção, não o texto.
  Seguem abertas no DoR a 0.9, a 0.4, a 0.6 e a 0.7. `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22 (DoR): **0.9 decidida** pelo fundador. Atleta: treino sem RPE e fora da janela = "sem
  análise" (→ A6, N8). Treinador: treino com RPE, fora da janela e sem análise ganha o quinto rótulo
  "Fora da janela de análise", derivado de `data_treino` sem coluna nova, em vez de cair em
  "indisponível" depois de 12 consultas (→ Q3, A14; tasks 1.13, 2.8, 3.7). Seguem abertas no DoR a
  0.4, a 0.6 e a 0.7. `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22 (DoR): **0.4, 0.6 e 0.7 fechadas.** 0.4: coluna `atleta_desfecho`, migration aditiva
  V127, sem backfill (design D1, P1). 0.6: entra depois de `fix-weekly-close-jump-reason` (gate 4.3).
  0.7: ~US$ 0,037 por análise medido em produção; teto de US$ 1,00 por atleta/mês, só alerta (Q8, A15,
  N9, D5). Nenhuma task 0.x aberta; a autorização fica para o `/menthoros-workflow:implement init`.
- 2026-12-22, DoR rodada 1 (spec-reviewer A NOT READY, B READY, Codex NOT READY sobre `266e85d4`):
  correções de engenharia aplicadas, sem decisão de produto nova. A escrita do desfecho ignora o kill
  switch (N5 só na leitura); a contagem do teto roda depois do commit (N9, N10 novo); contrato `estado`
  do DTO do atleta; Home consulta a análise sem o carimbo do "Como foi?"; E2E nas tasks (3.9).
- Gap **não** fecha no merge.

## Problema

O motivo da ausência do bloco de análise existe só na escrita, e nem sempre; na leitura do atleta
some por completo.

- O `AtletaWorkoutAnalysisServiceImpl.buscarAnalise` devolve vazio para `FAILED`, bloco bloqueado e
  análise anterior à change (`AtletaWorkoutAnalysisServiceImpl.java:91-93`), e também para treino não
  elegível ou recurso desligado (`:79-81`: `!properties.getAthleteMessage().isEnabled() ||
  !eligibility.elegivel(treino)`). O handoff citava `:80-82`; o conteúdo é o mesmo, a linha mudou e a
  condição inclui o kill switch.
- **Sem relato não há análise.** `WorkoutAnalysisEligibility.elegivel` exige `percepcaoEsforco != null`
  (`WorkoutAnalysisEligibility.java:35`) e limita a idade do treino (`:43-44`). O relato pode chegar
  depois: o "Como foi?" (`POST /api/v1/atletas/me/realizados/{id}/feedback`,
  `AtletaTreinoController.java:124`) republica o evento que dispara a análise
  (`AtletaTreinoFeedbackServiceImpl.java:73`).
- A superfície do atleta é `GET /api/v1/atletas/me/realizados/{id}/analise`
  (`AtletaTreinoController.java:143`). Ali, "em processamento" é **`200 PENDING`** (por elegibilidade,
  `AtletaWorkoutAnalysisServiceImpl.java:86-88`), e o **`204`** é o balde único de "sem análise": não
  elegível, falhou, bloco indisponível ou recurso desligado (`AtletaTreinoController.java:152`).
  *Correção do refine de 2026-12-20:* a versão anterior atribuía à leitura do atleta o `204` de "em
  processamento ou não iniciada"; esse `204` é do endpoint do **treinador**
  (`AnaliseWorkoutController.java:39,50`).
- Escrita do desfecho (`WorkoutAnalysisListener.java:238-265`): bloco ausente ou incompleto fica com os
  campos nulos **sem** motivo (`:242-244`); bloqueado pelo validador grava o motivo do validador
  (`:246-251`); bloqueado pelo classificador grava `PRESCRICAO_CLASSIFICADOR` (`:255-259`,
  `AthleteMessageClassifier.java:28`). "Vazio" hoje junta duas causas: o gerador do bloco falhou
  (devolve `Optional.empty()`, `:150-153`) ou o bloco veio incompleto. `FAILED` é falha da análise
  inteira e zera o bloco (`:168-183`).
- **`PRESCRICAO_CLASSIFICADOR` não é falha.** É o guardrail de coach-in-the-loop: a mensagem ao atleta
  pediria troca de plano, e quem troca o plano é o treinador. O texto público não pode tratá-lo como
  "bloqueado".
- *Correção do refine de 2026-12-20:* `translation_failed` é a falha da tradução do texto técnico do
  **treinador** (`WorkoutAnalysisListener.java:140-148`), não do bloco do atleta, que é gerado em
  chamada própria já em PT-BR (`:150-153`). Um bloco completo pode coexistir com
  `translation_failed = true`. A versão anterior tratava falha de tradução como estado do bloco.
- Leitura do treinador (`AnaliseWorkoutServiceImpl.java:40-43`, DTO em `:49-66`): devolve o `status`
  (`COMPLETED`/`FAILED`) e os quatro campos do bloco, mas não `atletaBloqueadoMotivo` nem
  `translationFailed`. O treinador distingue falha, mas **não** distingue bloqueado de vazio.
- O front colapsa tudo em `empty` (`useAthleteWorkoutAnalysis.ts:10`, `:49-52`) e não renderiza nada
  nesse estado (`WorkoutDetailDrawer.tsx:80`).

### Baseline medido (produção, leitura do CPO em 2026-12-20)

*Correção do refine de 2026-12-20:* a versão anterior dizia "1 análise bloqueada com motivo e 1 sem
bloco" (medição de 2026-12-05). Hoje:

- `tb_analise_workout`: **9** análises, todas `COMPLETED`; **4** com `atleta_bloqueado_motivo =
  'PRESCRICAO_CLASSIFICADOR'`; 4 com `atleta_como_foi` nulo (as mesmas 4); 0 com
  `translation_failed`. Ou seja: bloqueado 4, vazio 0, falha 0.
- `tb_treino_realizado`, 90 dias: **71** realizados, **62 sem análise**; **9 de 71** com
  `percepcao_esforco`. As 9 análises são exatamente os 9 treinos com relato.

Consequência: os três estados da versão anterior (bloqueado, vazio, falha) cobrem **4 de 71**
treinos. O estado que o atleta encontra em 62 de 71 — "não há análise porque o treino não tem relato"
— não estava na proposal e cairia no comportamento atual (nada). Falha de geração, guardrail e
ausência de relato ficam iguais para o atleta, o treinador e o suporte, sem rastro de causa.

## Escopo

- Gravar o desfecho do bloco em campo próprio, incluindo bloco vazio (hoje sem motivo).
- Expor o estado distinguível na leitura do atleta, sem mudar o `200 PENDING` de "em processamento".
- O front renderiza o estado de forma distinguível (em vez de nada).
- **Q1 (decidida em 2026-12-21):** o estado "sem relato" (treino não elegível por falta de RPE)
  entra como estado público.
- **Q2 (decidida em 2026-12-21):** o estado diagnóstico (bloqueado, vazio, falha, sem relato) entra
  na leitura que o treinador já tem, sem fila nova: `GET /api/v1/analises/treino/{id}`
  (`AnaliseWorkoutController.java:30`, DTO em `AnaliseWorkoutServiceImpl.java:49-66`), consumida por
  `useAnaliseTreinoRealizado` (front `useAnaliseTreinoRealizado.ts:30`) e mostrada no
  `ExecucaoAnaliseBanner` (dentro do `ExecucaoTreinoDialog`). Hoje o banner já mostra "sem relato"
  (`semRpe`, `ExecucaoAnaliseBanner.tsx:29`), esconde a falha (`erro` → nada, `:30`) e junta bloqueado
  e vazio em "Nenhum retorno foi enviado ao atleta" (`:83-86`).
- **Q7 (decidida em 2026-12-21):** o estado "aguardando relato" abre o "Como foi?" existente
  (`POST /api/v1/atletas/me/realizados/{id}/feedback`, `AtletaTreinoController.java:124`), sem
  endpoint novo.

## Fora de escopo

- Não altera a geração da análise nem o prompt.
- Não muda o fluxo do coach nem cria fila nova. **Exceção declarada (Q2, decidida em 2026-12-21):** a
  leitura que o treinador já tem (`GET /api/v1/analises/treino/{id}` e o `ExecucaoAnaliseBanner`)
  passa a expor o desfecho e o motivo do bloqueio (A8). É a única mudança do lado do treinador; sem
  fila nova, sem notificação, sem tela nova.
- Não cria valor novo no enum de execução (`TreinoExecucaoStatus`; vocabulário da onda, bloco 1 /
  T1 do HND-decisoes-onda-atleta-20261221). O desfecho do bloco é atributo da **análise**
  (`tb_analise_workout`), não da execução do treino: se o design D1 escolher um tipo próprio para ele,
  esse tipo não é enum de execução. "Sem relato" e "fora da janela" derivam de colunas existentes
  (`percepcao_esforco`, `data_treino`) e não viram valor persistido.
- Não faz backfill das análises existentes.
- Não pede o relato do atleta na atividade importada. Derivada **D5** do HND-decisoes-onda-atleta-20261221
  (Q4): candidata a Gate 3 (T2), sem change aberta. Complementa o A9 de
  `fix-athlete-partial-execution`, que mantém o passo do relato na conclusão direta.
- Não muda o custo de LLM por leitura: o estado novo é calculado sem chamar LLM (Q8).

## Critérios de aceite

- **A1.** Bloco bloqueado grava o motivo do bloqueio, e a leitura o devolve ao lado do diagnóstico
  (não ao atleta; ver A7 e A9).
- **A2.** Bloco vazio grava desfecho próprio, distinguível de bloqueado.
- **A3.** Falha de geração também fica distinguível de bloco vazio.
- **A4.** O front mostra o estado distinguível; não há mais "nada" para situações diferentes.
- **A5.** "Em processamento" mantém o comportamento atual em cada endpoint: `200 PENDING` na leitura
  do atleta e `204` na do treinador. *Correção do refine de 2026-12-20:* antes dizia "o `204` de em
  processamento", que só existe no endpoint do treinador.

Critérios de produto do handoff HND-bloco-analise-20261220 (seção 4; lá numerados A1 a A5,
renumerados aqui para não colidir):

- **A6** (HND A1; texto fixado pelas Q1, Q3 e Q5 em 2026-12-21 e pelas Q10 e Q11 em 2026-12-22).
  Nenhum treino realizado **vinculado a treino planejado, nem o avulso do dia**, fica sem estado para
  o atleta. A leitura do atleta (`GET /api/v1/atletas/me/realizados/{id}/analise`) devolve um de três
  estados públicos, mais a análise pronta:
  - **análise pronta**: `COMPLETED` com bloco publicado, **em qualquer idade do treino** (Q11: a
    janela de `maxIdadeDias` corta só o disparo da análise, não a leitura da que já existe);
  - **"aguardando relato"**: sem RPE, dentro da janela de idade (Q1);
  - **"em análise"**: o `200 PENDING` de hoje, sem mudança, dentro da janela (A5);
  - **"sem análise"**: bloqueado (validador ou classificador), vazio, falha, ou com relato fora da
    janela de idade sem análise pronta (`WorkoutAnalysisEligibility.java:43-44`; Q5 lida com a Q11:
    vale para o treino que nunca teve análise pronta).
  O treino **sem** RPE e fora da janela também é "sem análise" (0.9, decidida em 2026-12-22): um
  relato enviado ali não dispara análise, então "aguardando relato" seria falso (N8).
  **Fora do A6 (Q10, 2026-12-22):** o realizado avulso (sem `treino_planejado_id`) de dia passado. O
  backend devolve o estado dele se consultado, mas o app não tem caminho até ele
  (`RecentTrainingsList.tsx:45`, `WorkoutDetailDrawer.tsx:44`); dar entrada é a derivada D6.
  **Também fora (DoR rodada 1):** a análise anterior à change sem bloco publicado (`atleta_desfecho`
  nulo) segue em `204`, como hoje (N2). O avulso do dia entra com RPE do relato ou da importação
  (a Home passa a consultar sem depender de `feedbackRegistradoEm`, design D2.2).
  Os quatro casos diagnósticos (bloqueado, vazio, falha, sem relato) se distinguem do lado do
  treinador e do suporte (A8), não no texto do atleta (Q3). Verifica-se com um cenário por estado.
- **A7** (HND A2). O guardrail não aparece ao atleta como "bloqueado": é a regra que impede a
  mensagem de pedir troca de plano. Ao atleta, cai em "sem análise" (Q3). O texto público pode
  remeter ao treinador, mas **não promete que o treinador foi avisado**: pela Q6 (decidida em
  2026-12-22) o treinador **vê** a retenção na leitura que já tem (A13), sem notificação nem fila, então
  ele só fica sabendo quando abre a execução (R3). Verifica-se por revisão de texto.
- **A8** (HND A3; Q2 decidida em 2026-12-21). O estado diagnóstico é legível por quem pode agir: a
  leitura que o treinador já tem (`GET /api/v1/analises/treino/{id}` e o `ExecucaoAnaliseBanner`)
  distingue bloqueado, vazio, falha e sem relato, com o motivo na bloqueada, no vocabulário de
  treinador e suporte da Q3. Sem fila nova. Verifica-se com um cenário do treinador.
- **A14** (0.9, decidida em 2026-12-22). Na mesma leitura do treinador, o treino **com** RPE, com
  `data_treino` anterior a hoje menos `maxIdadeDias` e sem análise `COMPLETED` nem `FAILED` (inclusive
  com linha `PENDING` presa) aparece como **"Fora da janela de análise"** na primeira consulta, sem
  polling e sem cair em "indisponível". Derivado de `data_treino` pela mesma regra do disparo
  (`WorkoutAnalysisEligibility.java:43-44`), sem coluna nova. Análise existente, em qualquer idade, é
  mostrada como hoje. Treino sem RPE segue "sem relato" em qualquer idade. Verifica-se com teste de
  serviço e teste do hook.
- **A9** (HND A4). O texto público não carrega motivo interno do validador nem do classificador (N4
  preservado). Verifica-se por revisão.
- **A11** (Q7, decidida em 2026-12-21). O estado "aguardando relato" leva ao "Como foi?" existente
  (`POST /api/v1/atletas/me/realizados/{id}/feedback`), sem endpoint novo e sem pedido ativo do relato
  (D5 fora). Depois do envio, o estado passa a "em análise" pelo caminho atual
  (`AtletaTreinoFeedbackServiceImpl.java:72-73` publica o evento quando não há análise). Verifica-se
  com teste de componente.
- **A12** (Q8, decidida em 2026-12-21). Calcular e devolver o estado não chama LLM: só o relato
  dispara a análise, como hoje. Verifica-se por teste (nenhuma chamada a `ModelRouter` na leitura).
- **A13** (Q6, decidida em 2026-12-22). Na leitura que o treinador já tem
  (`GET /api/v1/analises/treino/{id}` e o `ExecucaoAnaliseBanner`), a análise com
  `atleta_bloqueado_motivo = 'PRESCRICAO_CLASSIFICADOR'` aparece como **mensagem ao atleta retida por
  sugerir mudança de plano**, distinta do bloqueio do validador. É o **fato**, não o texto retido: o
  texto gerado não é persistido quando o bloco é bloqueado (`WorkoutAnalysisListener.java:240`
  limpa o bloco e `:258-259` grava só o motivo). A mensagem é da IA, não pedido do atleta
  (`AthleteMessageClassifier.java:40-50`). Sem fila nova e sem notificação. Verifica-se com um cenário
  do treinador.
- **A15** (Q8, teto fixado na 0.7 em 2026-12-22). Quando uma análise leva o atleta acima de
  **US$ 1,00 no mês civil** (`America/Sao_Paulo`, pelo `analyzed_at` da análise; análises do atleta no
  mês × custo de referência de US$ 0,037), o sistema
  emite um alerta (counter `atleta_analise_teto_custo_excedido_total` por tenant e log WARN com tenant
  e atleta). Verifica-se por teste do listener e pela leitura de custo por atleta/mês da 5.1.
- **A10** (HND A5). A spec registra a leitura pós-deploy com a contagem por estado e o total de
  treinos com análise. *Ajustado na revisão de 2026-12-21:* a leitura recorta só treinos realizados
  **a partir do deploy em `main`**, porque as 4 análises bloqueadas existentes não terão o campo novo
  de desfecho (sem backfill) e a contagem "por desfecho gravado" não compara com o baseline de 90 dias.
  O baseline (9 de 71 com análise; 9 de 71 com RPE) fica como referência de ordem de grandeza. Direção
  esperada declarada: **sobe** a fração de treinos com análise (e de treinos com RPE), e **cai** a de
  treinos sem estado distinguível para o atleta. **Limiar (Q9, decidida em 2026-12-21):** 100% dos
  realizados (vinculados a planejado, Q10 de 2026-12-22) a partir do deploy com estado
  distinguível, e fração de realizados com relato ≥ 20% em 30 dias após o deploy (baseline 9/71 = 12,7%). A leitura e as consultas ficam na
  `## Validação pós-deploy` do `tasks.md`.

## Cenários negativos

- **N1.** Análise ainda em processamento: `200 PENDING` preservado na leitura do atleta e `204` na do
  treinador (A5).
- **N2.** Análise anterior à change (sem campo novo): leitura não quebra e cai no estado atual.
- **N3.** *Reescrito no refine de 2026-12-20:* análise com `translation_failed = true` e bloco
  completo: o bloco segue sendo mostrado; a falha de tradução do texto do treinador não define o
  estado do bloco do atleta.
- **N4.** Motivo de bloqueio não é exposto ao atleta com detalhe interno do validador; só o estado
  público da Q3 ("sem análise").
- **N6.** Treino com RPE e fora da janela de idade, sem análise pronta: "sem análise", nunca
  "aguardando relato" nem "em análise" (Q5), inclusive se houver linha `PENDING` presa.
- **N7.** Treino fora da janela **com** análise `COMPLETED` e bloco publicado: a análise continua
  sendo devolvida (Q11, decidida em 2026-12-22). Hoje some no 31º dia.
- **N8.** Treino **sem** RPE e fora da janela de idade: o atleta vê "sem análise", nunca "aguardando
  relato" (0.9, decidida em 2026-12-22); o treinador vê "sem relato", como hoje.
- **N5.** Recurso desligado (`athlete-message.enabled = false`): comportamento atual preservado, sem
  estado novo ao atleta. Acrescentado no refine. O switch só corta a leitura: a escrita do desfecho
  segue gravando (DoR rodada 1, design D1), e ao reativar a leitura mostra o desfecho gravado.
- **N9.** Atleta acima do teto de custo (A15): a análise é disparada, gravada e lida como abaixo do
  teto; o alerta não corta nem atrasa nada, e falha ao calcular o teto não impede a análise (0.7).
- **N10.** Duas análises concorrentes do mesmo atleta na fronteira do teto: o alerta sai ao menos uma
  vez, podendo duplicar; nunca se perde (contagem depois do commit, design D5).

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy, sobre treinos realizados **a partir do deploy em
`main`** (recorte da revisão de 2026-12-21; ver A10):

- treinos com análise sobre treinos realizados — direção esperada: **sobe** (baseline de referência 9
  de 71 nos 90 dias até 2026-12-20; 9 com RPE);
- contagem por estado (baseline: bloqueado 4, vazio 0, falha 0, sem relato 62);
- cobertura: treinos com estado distinguível para o atleta sobre realizados (4 de 71 com os três
  estados originais; 66 de 71 com "sem relato", que a Q1 incluiu) — direção esperada: **sobe**.

**Denominador (Q10, decidida em 2026-12-22):** realizados vinculados a treino planejado
(`treino_planejado_id` não nulo). O avulso fica fora do denominador da cobertura e da fração com
análise: o do dia tem caminho no app, mas a leitura retroativa não separa "do dia" de "passado"; o
total de avulsos do recorte é registrado à parte, como referência.

**Limiar de sucesso (Q9, decidida em 2026-12-21):**

- cobertura = **100%** dos realizados vinculados a planejado a partir do deploy com estado
  distinguível;
- fração de realizados com relato (`percepcao_esforco` preenchido) **≥ 20%** em 30 dias após o
  deploy (baseline 9/71 = 12,7%).

As 4 bloqueadas anteriores ao deploy não entram no recorte: não têm o campo novo.

O gap não fecha no merge: fecha com a leitura pós-deploy registrada (5.1 do `tasks.md`).

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios acima
e o recorte da change, não os substitui. Todas são do fundador.

- **Q1. O estado "sem relato" (62 de 71) entra nesta change como estado público?** Recomendação do
  CPO: sim; é o estado que o atleta mais vê, e o dado vem da mesma elegibilidade
  (`WorkoutAnalysisEligibility`). Define o recorte de A6.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** "sem relato" entra como
  estado público. → Escopo, A6.
- **Q2. O estado diagnóstico entra na leitura do treinador**, apesar do "não muda o fluxo do coach"?
  Recomendação do CPO: sim, só na leitura existente, sem fila nova. Define se A8 fica e qual linha do
  "Fora de escopo" vira exceção.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** estado diagnóstico na
  leitura existente do treinador, sem fila nova. → A8 fica; exceção declarada no "Fora de escopo".
  Leitura existente identificada: `GET /api/v1/analises/treino/{id}` (`AnaliseWorkoutController.java:30`)
  → `useAnaliseTreinoRealizado.ts:30` → `ExecucaoAnaliseBanner.tsx:26`.
- **Q3. Vocabulário público dos estados.** Substitui a antiga decisão 0.2. Recomendação do CPO: dois
  níveis — o atleta vê "aguardando relato" / "em análise" / "sem análise"; treinador e suporte veem
  bloqueado / vazio / falha / sem relato. A Q1 de `fix-athlete-partial-execution` fixa o vocabulário
  de estado da onda Atleta (pelo HND-pulo-declarado-20261220, esta change mexe no mesmo terreno);
  esta resposta precisa ser coerente com aquela, e a recomendação ali é não criar valor novo de enum
  quando o estado puder ser derivado.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** dois níveis de
  vocabulário. Atleta: "aguardando relato", "em análise", "sem análise". Treinador e suporte:
  bloqueado, vazio, falha, sem relato. Coerente com o bloco 1: nada novo no enum de execução. → A6,
  A7, A8, N4.
  **Quinto rótulo do treinador (fundador, 2026-12-22, task 0.9):** "Fora da janela de análise", para
  o treino com RPE, fora da janela de `maxIdadeDias` e sem análise. Derivado de `data_treino`, sem
  coluna nova e sem valor no enum de execução. O atleta não ganha estado novo: o caso é "sem análise".
  → A14, N8.
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: pedir o relato na atividade importada)
  vira candidata a Gate 3? É decisão de roadmap, não entra nesta change em nenhum caso, e o DoR não
  espera por ela.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** derivada **D5** candidata a
  Gate 3 (T2), sem change aberta. → "Fora de escopo".
- **Q5. Treino com relato, mas fora da janela de idade** (`WorkoutAnalysisEligibility.java:43-44`):
  qual estado público? "Aguardando relato" seria falso. Pergunta acrescentada no refine, não está no
  handoff; só existe se a Q1 responder sim.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** relato fora da janela de
  idade = "sem análise". → A6, N6. **Pendente (não decidido):** o treino **sem** RPE e fora da janela.
  Um relato enviado ali não dispara análise (a elegibilidade corta pela idade), então "aguardando
  relato" seria falso pelo mesmo motivo da Q5 (P2). A leitura literal da resposta ("relato fora da
  janela") cobre o caso, mas a pergunta foi feita para o treino com relato; confirmar no DoR. Do lado
  do treinador, a Q3 não tem estado para "fora da janela" (hoje o hook cai em `indisponivel` depois de
  12 consultas, `useAnaliseTreinoRealizado.ts:60-65`); também a confirmar no DoR.
  **Decidido em 2026-12-22 (fundador, task 0.9):** sem RPE e fora da janela = "sem análise" para o
  atleta (N8); do lado do treinador, rótulo próprio "Fora da janela de análise" (Q3, A14).

Acrescentadas na revisão de produto de 2026-12-21 (também do fundador; nenhuma vira critério de
aceite):

- **Q6. O treinador deve ver que o atleta pediu mudança de plano?** Acrescentada na revisão de
  2026-12-21. `PRESCRICAO_CLASSIFICADOR` bloqueou 4 de 9 análises e corresponde ao atleta pedindo
  troca de plano. A7 manda o texto público "encaminhar ao treinador", mas a A8/Q2 só expõe o desfecho
  na tela da análise, que o treinador precisa abrir. Opções: (a) sinal ao treinador de que há pedido
  de mudança de plano, na leitura existente, sem fila nova; (b) só texto ao atleta. Com (b) o
  encaminhamento não chega a ninguém (R3). Se (a), entra como critério e cenário próprios e conversa
  com o "sem fila nova" do "Fora de escopo".
  **Resposta do fundador em conflito (2026-12-21, HND-decisoes-onda-atleta-20261221):** "o treinador
  vê o pedido de mudança de plano na leitura existente". A resposta se apoia na premissa de que
  `PRESCRICAO_CLASSIFICADOR` é **o atleta pedindo** troca de plano (texto desta Q e handoff, seção 8,
  Q6). O código diz outra coisa: o classificador lê o **texto gerado pela IA para o atleta**
  (`AthleteMessageClassifier.java:40-50`, chamado em `WorkoutAnalysisListener.java:255-258`) e
  responde "SIM" quando esse texto "manda, sugere ou insinua que o atleta mude o plano"
  (`src/main/resources/prompts/athlete-message-classifier-prompt.txt`). Não há pedido do atleta; há
  uma mensagem da IA retida porque sugeria mudar o plano. O próprio "Problema" desta proposal já
  descreve assim ("a mensagem ao atleta pediria troca de plano"). Por isso a resposta **não** vira
  critério: 1.11, 2.4, 3.5 e o cenário "Sinal de pedido de mudança de plano" ficam suspensos.
  Pergunta reformulada para nova decisão: o treinador deve ver, na leitura existente, que **a
  mensagem ao atleta foi retida porque sugeria mudança de plano** (e, se sim, com o texto retido ou
  só o fato)? Note que, com a Q2 decidida, o A8 já mostra "bloqueado" com o motivo na leitura do
  treinador; a nova decisão diz se isso basta ou se há sinal próprio.
  **Decidida em 2026-12-22 (fundador), sobre a pergunta reformulada:** sim, o treinador vê, na leitura
  existente, que **a mensagem da IA ao atleta foi retida porque sugeria mudança de plano**. Não é
  pedido do atleta. → A13; 1.11, 2.4, 3.5 e o cenário da spec deixam de estar suspensos. A resposta
  não escolheu entre "texto retido" e "só o fato": o A13 fica com o fato, porque o texto não é
  persistido (`WorkoutAnalysisListener.java:240,258-259`); mostrar o texto exigiria gravá-lo, o que
  amplia o escopo e pediria nova decisão.
  **Confirmado em 2026-12-22 (DoR):** apresentado ao fundador o recorte "o fato da retenção, não o
  texto", sem objeção.
- **Q7. O estado "aguardando relato" mostra o caminho para relatar, ou só texto?** Acrescentada na
  revisão de 2026-12-21. Para 62 de 71 treinos o estado convida ao relato, e o caminho já existe (o
  "Como foi?", `POST /api/v1/atletas/me/realizados/{id}/feedback`, `AtletaTreinoController.java:124`).
  Só existe se a Q1 responder sim. Mostrar o caminho existente a partir do estado é diferente de
  **pedir** o relato ativamente na atividade importada (handoff, seção 8; Q4), que continua fora.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** "aguardando relato" abre o
  "Como foi?" existente. → A11. Endpoint conferido em `develop` `4596100`
  (`AtletaTreinoController.java:124-141`). No front, o "Como foi?" existe como componente
  (`TodayFeedbackCard`, montado só para o realizado de hoje em `AthleteHomePage.tsx:291-294`, tipado com
  `AthleteRealizadoHoje`); abri-lo a partir do drawer de um treino passado reusa o componente e o hook
  `useAthleteFeedback` com outro realizado — suposição a conferir no DoR, sem endpoint novo.
- **Q8. Custo marginal de LLM por atleta/mês cabe no envelope?** Acrescentada na revisão de
  2026-12-21. Se o estado funcionar, o RPE sobe de 9/71 e as análises crescem na mesma proporção (cada
  relato dispara uma análise, P2). Referência citada na revisão: envelope de custo de R$1,10 por atleta
  — **a confirmar** a fonte e a unidade. A pergunta é se o custo de uma análise vezes os treinos com
  relato por atleta/mês cabe nele, e o que fazer se não couber.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** o estado novo não chama
  LLM (→ A12); só o relato dispara a análise, como hoje. O custo real por análise é medido no DoR e o
  teto é fixado lá (→ tasks 0.7). O envelope de R$1,10 por atleta **não foi localizado**: sem fonte no
  vault nem no knowledge; não é usado como referência.
  **Custo medido e teto fixado em 2026-12-22 (DoR, 0.7):** leitura em produção, só leitura, de
  `tb_llm_call` e `tb_analise_workout` nos últimos 30 dias: 8 chamadas `complex` (claude-sonnet-4-6),
  US$ 0,2859 no total, média US$ 0,0357 por análise; 48 chamadas `simple` (gpt-6-luna: gerador,
  classificador, tradução e foco semanal juntos), US$ 0,0052 no total; 8 análises `COMPLETED`; ledger
  desde 2026-09-17, 10 análises desde 2026-11-05. Estimativa: ~US$ 0,037 por análise, ~US$ 0,13 por
  atleta/mês na meta da Q9 (20% com relato, ~18 realizados/mês) e ~US$ 0,67 no pior caso (relato em
  todo treino). Limite: amostra de 8. **Teto (fundador): US$ 1,00 por atleta por mês, só alerta; não
  corta a análise.** → A15, N9, design D5, tasks 1.14, 2.9 e 5.1.
- **Q9. Qual limiar conta como sucesso na leitura pós-deploy?** Acrescentada na revisão de 2026-12-21.
  A Métrica declara a direção (sobe a fração de treinos com análise), não o alvo. Sem limiar, a 5.1
  registra a direção observada e não aprova nem reprova.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** 100% dos realizados com
  estado distinguível a partir do deploy; fração com relato ≥ 20% em 30 dias (baseline 9/71 =
  12,7%). → A10, Métrica, 5.1.

Acrescentadas pelo pre-mortem de 2026-12-22 (do fundador; nenhuma vira critério até a resposta):

- **Q10. Realizado avulso (sem treino planejado) entra no A6?** O A6 diz "nenhum treino realizado fica
  sem estado", e o backend devolve o estado de qualquer realizado do atleta. Mas no app só há caminho
  até a análise para o realizado de **hoje** (Home: `AtletaProgressServiceImpl.java:232-238` escolhe o
  realizado do dia sem olhar vínculo; `AthleteHomePage.tsx:91,301`) e logo após o registro manual ou
  FIT (`ManualTrainingFormPage.tsx:41`). Um avulso de dia passado não abre em lugar nenhum: a agenda
  monta só dos planejados (`buildWeekAgenda.ts:103,116`), o drawer exige o planejado
  (`WorkoutDetailDrawer.tsx:32,44`) e a lista de recentes não é clicável (`RecentTrainingsList.tsx:45`).
  Opções: (a) avulso passado fora do A6 e fora do denominador da 5.1 (escopo atual, texto do A6
  corrigido); (b) dar entrada ao avulso (lista de recentes abre o detalhe com o estado), o que amplia
  o escopo do front. Recomendação: (a) nesta change, com (b) como derivada; a 5.1 passa a medir os
  realizados vinculados a planejado mais o avulso do dia. → task 0.10, R5.
  **Decidida em 2026-12-22 (fundador, DoR):** opção (a). O avulso de dia passado fica fora do A6 e
  fora do denominador da 5.1; a opção (b) vira derivada **D6** (lista de recentes abre o detalhe com o
  estado), candidata, sem change aberta. → A6, Métrica, 5.1, R5. Na consulta retroativa da 5.1 o
  denominador é o realizado vinculado a planejado (`treino_planejado_id` não nulo): "avulso do dia" e
  "avulso passado" não se separam depois do fato, então o avulso sai inteiro do denominador e é contado
  à parte.
- **Q11. Análise pronta de treino que saiu da janela de 30 dias continua visível ao atleta?** Hoje
  some: a elegibilidade (`maxIdadeDias = 30`, `WorkoutAnalysisProperties.java:28`;
  `WorkoutAnalysisEligibility.java:43-44`) é checada antes de buscar a análise existente
  (`AtletaWorkoutAnalysisServiceImpl.java:79` antes de `:83`), então um treino analisado vira `204`
  no 31º dia. A Q5 ("relato fora da janela = sem análise") foi feita para o treino que **nunca** teve
  análise; aplicada ao pé da letra, também esconderia a pronta. Opções: (a) a análise pronta segue
  visível para sempre e "sem análise" vale só para quem não tem análise COMPLETED com bloco (a janela
  passa a cortar só o disparo); (b) manter como hoje (some no 31º dia, cai em "sem análise").
  Recomendação: (a); a análise já foi paga e o atleta pode reabrir o treino. Não contradiz a Q5 se a Q5
  for lida como "sem análise gerada". → task 0.11, R8.
  **Decidida em 2026-12-22 (fundador, DoR):** opção (a). A análise pronta continua visível depois da
  janela; a janela passa a cortar só o disparo/geração. **Leitura da Q5, sem contradição:** "relato
  fora da janela = sem análise" vale para o treino que nunca teve análise pronta. → A6, N6, N7, R8,
  task 2.7 (buscar a análise existente antes de cortar pela elegibilidade,
  `AtletaWorkoutAnalysisServiceImpl.java:79`/`:83`). O kill switch (N5) continua cortando antes de tudo.

Premissas:

- **P1:** o desfecho do bloco cabe em coluna aditiva em `tb_analise_workout`; "sem relato" é derivado
  da elegibilidade na leitura, sem coluna. A confirmar no design. *Nota de 2026-12-21 (vocabulário
  da onda):* bloqueado e falha já derivam de colunas existentes (`atleta_bloqueado_motivo`,
  `status = FAILED`); só o vazio não deixa rastro distinguível de análise anterior à change
  (`WorkoutAnalysisListener.java:242-244`). Um tipo próprio do desfecho da análise, se o D1 o
  escolher, não é enum de execução e não fere o "nada novo no enum de execução".
  *Confirmada no DoR (0.4, 2026-12-22):* coluna `atleta_desfecho` (`PUBLICADO`, `BLOQUEADO`, `VAZIO`,
  `FALHA`), migration aditiva V127, sem backfill (design D1).
- **P2:** o relato posterior dispara a análise (`AtletaTreinoFeedbackServiceImpl.java:73`), então
  "aguardando relato" é um convite verdadeiro dentro da janela de idade.

## Riscos

- **R1.** Expor estado de falha pode confundir o atleta. Mitigação: texto curto, sem jargão; detalhe
  técnico fica no lado do treinador e do suporte (Q3).
- **R2.** Chamar o guardrail de "bloqueado" ou "falha" para o atleta transforma uma regra de segurança
  em defeito percebido. Mitigação: A7 e revisão de texto.
- **R3.** *Acrescentado na revisão de 2026-12-21; corrigido em 2026-12-21 e 2026-12-22.* O guardrail
  vira beco sem saída: a mensagem da IA ao atleta foi retida porque sugeria mudar o plano (4 de 9
  análises; não é pedido do atleta, ver a Q6), e o treinador só vê isso se abrir a execução.
  Mitigação: Q6 decidida em 2026-12-22 — o A13 mostra a retenção, com rótulo próprio, na leitura que o
  treinador já tem. Sem notificação (fora de escopo), por isso o A7 continua sem prometer aviso.
- **R4.** *Acrescentado na revisão de 2026-12-21.* Custo de LLM cresce com o sucesso: mais relatos,
  mais análises (Sonnet da análise, gerador do bloco, classificador e tradução por relato,
  `WorkoutAnalysisListener.java:132-153,255`). Mitigação (Q8): o estado não chama LLM; custo real por
  análise medido e teto fixado no DoR (0.7, 2026-12-22: ~US$ 0,037 por análise, teto de US$ 1,00 por
  atleta/mês, só alerta, A15); a 5.1 registra o custo por atleta/mês real contra o teto. Resíduo
  aceito: o alerta usa custo de referência, não o real da chamada (design D5).

Do pre-mortem de 2026-12-22 (Codex, backend `621e6fd`, front `85eb2ab`, NO-GO), cada achado conferido
no código; o `R-n` entre parênteses é a numeração do Codex:

- **R5.** (R-1, Major, **parcial**.) Realizado avulso de dia passado não tem caminho até a análise nem
  até o "Como foi?": a agenda e o drawer partem do planejado (`buildWeekAgenda.ts:103,116`,
  `WorkoutDetailDrawer.tsx:44`) e a lista de recentes não abre detalhe (`RecentTrainingsList.tsx:45`).
  Parcial porque o avulso **do dia** tem caminho (Home, `AtletaProgressServiceImpl.java:232-238`;
  registro manual/FIT, `ManualTrainingFormPage.tsx:41`). Mitigação: decisão de escopo (Q10, decidida
  em 2026-12-22 pela opção (a)): o avulso passado fica fora do A6 e do denominador da 5.1; dar entrada
  a ele é a derivada D6. Resíduo aceito: o atleta não vê o estado do avulso passado.
- **R6.** (R-2, Major, confirmado.) "Em análise" sem processamento iniciado. O re-sync do Strava
  (webhook e varreduras, `StravaActivityServiceImpl.java:143,277,532`) preenche o RPE em
  `mergeActivityIntoTreino` (`:672-674`), mas o treino já existe e `registrar` só publica o evento em
  inserção nova (`IngestaoTreinoRealizadoServiceImpl.java:86-88`; comentário em
  `StravaActivityServiceImpl.java:279-281`). O primeiro evento, sem RPE, foi descartado pela
  elegibilidade (`WorkoutAnalysisListener.java:119-122`) sem criar linha. O treino fica elegível e sem
  análise, e a leitura devolve `200 PENDING` (`AtletaWorkoutAnalysisServiceImpl.java:86-88`) até sair
  da janela. O `enriquecerTreinoComStrava` já publica quando preenche o RPE (`:414-425`); o caminho de
  sync não. Mitigação (engenharia): task 2.5. Resíduo aceito: evento perdido por outra causa (reinício
  com o `@Async` pendente) também fica em "em análise"; o polling do front para em 3 min
  (`useAthleteWorkoutAnalysis.ts:13-15`).
- **R7.** (R-3, Major, confirmado — risco da task 3.4, ainda não do código.) Depois do POST do relato
  aberto no drawer, a leitura não recomeça: `useAthleteFeedback.enviar` só faz o POST
  (`useAthleteFeedback.ts:10-22`) e `useAthleteWorkoutAnalysis` só reconsulta quando o ID muda
  (`useAthleteWorkoutAnalysis.ts:76`); o ID é o mesmo, então o card fica em "aguardando relato" e o A11
  ("depois do envio, passa a em análise") falha. Mitigação (engenharia): task 3.6.
- **R8.** (R-4, Major, confirmado.) Análise pronta some quando o treino passa de 30 dias
  (`WorkoutAnalysisProperties.java:28`; `WorkoutAnalysisEligibility.java:43-44` checada em
  `AtletaWorkoutAnalysisServiceImpl.java:79`, antes da busca em `:83`). Mitigação: Q11 decidida em
  2026-12-22 pela opção (a); a correção de engenharia (buscar a análise antes de cortar pela janela) é
  a task 2.7.
- **R9.** (R-5, Major, confirmado.) Indisponibilidade do gerador do bloco vira "vazio": a exceção é
  engolida em `Optional.empty()` (`AthleteMessageGenerator.java:73-76`), a análise fica `COMPLETED`
  (`WorkoutAnalysisListener.java:214`) e `aplicarBlocoAtleta` não grava motivo (`:242-243`). O design
  D1 tratava separar essa falha do bloco incompleto como opcional, mas o A3 pede "falha de geração"
  distinguível de vazio. Mitigação (engenharia): task 2.6; o D1 deixa de tratar a separação como
  opcional.
- **R10.** (R-6, Minor, confirmado.) A consulta "com análise" da 5.1 conta qualquer linha de
  `tb_analise_workout`, inclusive `FAILED` (gravada em `WorkoutAnalysisListener.java:171,183`) e
  `PENDING` (`:125`, `:199-200`). Mitigação: a 5.1 passa a contar só `COMPLETED` e separa "com bloco
  publicado" (`atleta_como_foi` não nulo); ajustada no `tasks.md`.

Refutados: nenhum.

## Dependências

- **`fix-weekly-close-jump-reason`** (acrescentada na revisão de 2026-12-21): as duas changes mexem na
  mesma tela do atleta, o `WorkoutDetailDrawer` (esta change no card da análise,
  `WorkoutDetailDrawer.tsx:80`; aquela usa o drawer como entrada da declaração do pulo). Ordenar o
  merge: a segunda a entrar faz rebase sobre a primeira e reconfere o drawer. Sem dependência de
  backend entre elas. **Ordem decidida no DoR (0.6, 2026-12-22):** esta change entra **depois** de
  `fix-weekly-close-jump-reason`; o gate é a task 4.3 do `tasks.md`.
- **`fix-athlete-partial-execution`**: reserva a migration V126; esta usa a V127 (0.4).

## Rollback

Reverter o PR. A migration V127 é aditiva e nula: a coluna `atleta_desfecho` fica inerte depois do
revert (como as da V86); sem backfill. As propriedades do teto (D5) saem com o código.
