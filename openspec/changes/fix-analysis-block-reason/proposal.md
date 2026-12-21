# Proposal: fix-analysis-block-reason

**Tamanho:** S · **Trilha:** Full (backend + front; persistência do desfecho do bloco de análise e
leitura no app do atleta)
**Iniciativa:** INI-04
**Gaps:** GAP-153
**Evidências:** EV-20261205-318, EV-20261205-297, EV-20261205-341,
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
- **Conforme Q1:** o estado "sem relato" (treino não elegível por falta de RPE) entra como estado
  público.
- **Conforme Q2:** o estado diagnóstico (bloqueado, vazio, falha) entra na leitura que o treinador já
  tem. Ver o conflito em "Fora de escopo".

## Fora de escopo

- Não altera a geração da análise nem o prompt.
- Não muda o fluxo do coach nem cria fila nova. **Conflito declarado com A8 (HND A3):** o handoff pede
  que a leitura que o treinador já tem distinga falha, bloqueio e vazio, e hoje ela não distingue
  bloqueado de vazio (ver "Problema"). A8 só passa se a leitura do treinador mudar (expor o desfecho no
  DTO de `AnaliseWorkoutServiceImpl` e mostrá-lo na tela). A saída sem exceção seria a Q2 responder
  "não", e então A8 sai da change. A8 e esta linha dependem uma da outra; a resposta à Q2 vem antes
  do DoR e diz se a leitura do treinador é a exceção. Sem fila nova em nenhum caso.
- Não faz backfill das análises existentes.
- Não pede o relato do atleta na atividade importada (proposta derivada do handoff, seção 8,
  candidata a Gate 3, fora desta change; complementa o A9 de `fix-athlete-partial-execution`, que
  mantém o passo do relato na conclusão direta).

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

- **A6** (HND A1). O atleta vê estado distinguível para os quatro casos que existem hoje — sem
  relato, bloqueado, vazio e falha —, mantendo o comportamento de "em processamento" (A5). O handoff
  diz "mantendo `204`"; na leitura do atleta esse estado é `200 PENDING`. O estado "sem relato"
  depende da Q1. Verifica-se com um cenário por estado.
- **A7** (HND A2). O guardrail não aparece ao atleta como "bloqueado": é a regra que impede a
  mensagem de pedir troca de plano, e o texto público encaminha ao treinador. Verifica-se por revisão
  de texto.
- **A8** (HND A3). O estado diagnóstico é legível por quem pode agir (treinador e suporte): a leitura
  que o treinador já tem distingue falha, bloqueio e vazio. **Conflita com o "Fora de escopo"**;
  depende da Q2. Verifica-se com um cenário do treinador.
- **A9** (HND A4). O texto público não carrega motivo interno do validador nem do classificador (N4
  preservado). Verifica-se por revisão.
- **A10** (HND A5). A spec registra a leitura pós-deploy com a contagem por estado e o total de
  treinos com análise. *Ajustado na revisão de 2026-12-21:* a leitura recorta só treinos realizados
  **a partir do deploy em `main`**, porque as 4 análises bloqueadas existentes não terão o campo novo
  de desfecho (sem backfill) e a contagem "por desfecho gravado" não compara com o baseline de 90 dias.
  O baseline (9 de 71 com análise; 9 de 71 com RPE) fica como referência de ordem de grandeza. Direção
  esperada declarada: **sobe** a fração de treinos com análise (e de treinos com RPE), e **cai** a de
  treinos sem estado distinguível para o atleta. O limiar que conta como sucesso é a Q9; sem resposta,
  a leitura registra a direção, não aprovação. A leitura e as consultas ficam na
  `## Validação pós-deploy` do `tasks.md`.

## Cenários negativos

- **N1.** Análise ainda em processamento: `200 PENDING` preservado na leitura do atleta e `204` na do
  treinador (A5).
- **N2.** Análise anterior à change (sem campo novo): leitura não quebra e cai no estado atual.
- **N3.** *Reescrito no refine de 2026-12-20:* análise com `translation_failed = true` e bloco
  completo: o bloco segue sendo mostrado; a falha de tradução do texto do treinador não define o
  estado do bloco do atleta.
- **N4.** Motivo de bloqueio não é exposto ao atleta com detalhe interno do validador; só o estado
  público definido no DoR (Q3).
- **N5.** Recurso desligado (`athlete-message.enabled = false`): comportamento atual preservado, sem
  estado novo ao atleta. Acrescentado no refine.

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy, sobre treinos realizados **a partir do deploy em
`main`** (recorte da revisão de 2026-12-21; ver A10):

- treinos com análise sobre treinos realizados — direção esperada: **sobe** (baseline de referência 9
  de 71 nos 90 dias até 2026-12-20; 9 com RPE);
- contagem por estado (baseline: bloqueado 4, vazio 0, falha 0, sem relato 62);
- cobertura: treinos com estado distinguível para o atleta sobre realizados (4 de 71 com os três
  estados originais; 66 de 71 com "sem relato", se a Q1 responder sim) — direção esperada: **sobe**.

O limiar de sucesso não está definido (Q9). As 4 bloqueadas anteriores ao deploy não entram no
recorte: não têm o campo novo.

O gap não fecha no merge: fecha com a leitura pós-deploy registrada (5.1 do `tasks.md`).

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios acima
e o recorte da change, não os substitui. Todas são do fundador.

- **Q1. O estado "sem relato" (62 de 71) entra nesta change como estado público?** Recomendação do
  CPO: sim; é o estado que o atleta mais vê, e o dado vem da mesma elegibilidade
  (`WorkoutAnalysisEligibility`). Define o recorte de A6.
- **Q2. O estado diagnóstico entra na leitura do treinador**, apesar do "não muda o fluxo do coach"?
  Recomendação do CPO: sim, só na leitura existente, sem fila nova. Define se A8 fica e qual linha do
  "Fora de escopo" vira exceção.
- **Q3. Vocabulário público dos estados.** Substitui a antiga decisão 0.2. Recomendação do CPO: dois
  níveis — o atleta vê "aguardando relato" / "em análise" / "sem análise"; treinador e suporte veem
  bloqueado / vazio / falha / sem relato. A Q1 de `fix-athlete-partial-execution` fixa o vocabulário
  de estado da onda Atleta (pelo HND-pulo-declarado-20261220, esta change mexe no mesmo terreno);
  esta resposta precisa ser coerente com aquela, e a recomendação ali é não criar valor novo de enum
  quando o estado puder ser derivado.
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: pedir o relato na atividade importada)
  vira candidata a Gate 3? É decisão de roadmap, não entra nesta change em nenhum caso, e o DoR não
  espera por ela.
- **Q5. Treino com relato, mas fora da janela de idade** (`WorkoutAnalysisEligibility.java:43-44`):
  qual estado público? "Aguardando relato" seria falso. Pergunta acrescentada no refine, não está no
  handoff; só existe se a Q1 responder sim.

Acrescentadas na revisão de produto de 2026-12-21 (também do fundador; nenhuma vira critério de
aceite):

- **Q6. O treinador deve ver que o atleta pediu mudança de plano?** Acrescentada na revisão de
  2026-12-21. `PRESCRICAO_CLASSIFICADOR` bloqueou 4 de 9 análises e corresponde ao atleta pedindo
  troca de plano. A7 manda o texto público "encaminhar ao treinador", mas a A8/Q2 só expõe o desfecho
  na tela da análise, que o treinador precisa abrir. Opções: (a) sinal ao treinador de que há pedido
  de mudança de plano, na leitura existente, sem fila nova; (b) só texto ao atleta. Com (b) o
  encaminhamento não chega a ninguém (R3). Se (a), entra como critério e cenário próprios e conversa
  com o "sem fila nova" do "Fora de escopo".
- **Q7. O estado "aguardando relato" mostra o caminho para relatar, ou só texto?** Acrescentada na
  revisão de 2026-12-21. Para 62 de 71 treinos o estado convida ao relato, e o caminho já existe (o
  "Como foi?", `POST /api/v1/atletas/me/realizados/{id}/feedback`, `AtletaTreinoController.java:124`).
  Só existe se a Q1 responder sim. Mostrar o caminho existente a partir do estado é diferente de
  **pedir** o relato ativamente na atividade importada (handoff, seção 8; Q4), que continua fora.
- **Q8. Custo marginal de LLM por atleta/mês cabe no envelope?** Acrescentada na revisão de
  2026-12-21. Se o estado funcionar, o RPE sobe de 9/71 e as análises crescem na mesma proporção (cada
  relato dispara uma análise, P2). Referência citada na revisão: envelope de custo de R$1,10 por atleta
  — **a confirmar** a fonte e a unidade. A pergunta é se o custo de uma análise vezes os treinos com
  relato por atleta/mês cabe nele, e o que fazer se não couber.
- **Q9. Qual limiar conta como sucesso na leitura pós-deploy?** Acrescentada na revisão de 2026-12-21.
  A Métrica declara a direção (sobe a fração de treinos com análise), não o alvo. Sem limiar, a 5.1
  registra a direção observada e não aprova nem reprova.

Premissas:

- **P1:** o desfecho do bloco cabe em coluna aditiva em `tb_analise_workout`; "sem relato" é derivado
  da elegibilidade na leitura, sem coluna. A confirmar no design.
- **P2:** o relato posterior dispara a análise (`AtletaTreinoFeedbackServiceImpl.java:73`), então
  "aguardando relato" é um convite verdadeiro dentro da janela de idade.

## Riscos

- **R1.** Expor estado de falha pode confundir o atleta. Mitigação: texto curto, sem jargão; detalhe
  técnico fica no lado do treinador e do suporte (Q3).
- **R2.** Chamar o guardrail de "bloqueado" ou "falha" para o atleta transforma uma regra de segurança
  em defeito percebido. Mitigação: A7 e revisão de texto.
- **R3.** *Acrescentado na revisão de 2026-12-21.* O guardrail vira beco sem saída: o atleta pediu
  mudança de plano (4 de 9 análises), o texto o "encaminha ao treinador", e o treinador não recebe
  sinal nenhum fora da tela da análise. Mitigação: decisão da Q6; enquanto não houver resposta, A7 não
  pode prometer que o treinador foi avisado.
- **R4.** *Acrescentado na revisão de 2026-12-21.* Custo de LLM cresce com o sucesso: mais relatos,
  mais análises. Mitigação: Q8 antes do DoR; a 5.1 registra também o número de análises no recorte.

## Dependências

- **`fix-weekly-close-jump-reason`** (acrescentada na revisão de 2026-12-21): as duas changes mexem na
  mesma tela do atleta, o `WorkoutDetailDrawer` (esta change no card da análise,
  `WorkoutDetailDrawer.tsx:80`; aquela usa o drawer como entrada da declaração do pulo). Ordenar o
  merge: a segunda a entrar faz rebase sobre a primeira e reconfere o drawer. Sem dependência de
  backend entre elas.

## Rollback

Reverter o PR. Migration aditiva se necessária; sem backfill.
