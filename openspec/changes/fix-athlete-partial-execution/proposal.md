# Proposal: fix-athlete-partial-execution

**Tamanho:** L · **Trilha:** Full (backend + front; escrita de estado de execução e vínculo;
migration aditiva V126 da fração, `fracao_execucao` em `tb_treino_planejado`; mudança de contrato da
API nas contagens de aderência, que passam a decimais — DoR 0.2c). *Subiu de M para L em 2026-12-22:*
a 0.2c acrescenta mudança de tipo em três DTOs de saída (`Aderencia4SemanasDto`,
`AderenciasSemanalDto`, `DiaAdesaoDto`) com consumidores no app do atleta e no do treinador, e deploy
coordenado entre os dois repositórios; a trilha já era Full.
**Iniciativa:** INI-04
**Gaps:** GAP-148
**Evidências:** EV-20261205-226, EV-20261205-251, EV-20261205-325, EV-20261205-326,
HND-parcial-execucao-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-parcial-execucao-20261220.md`),
HND-decisoes-onda-atleta-20261221
**Decisões:** HND-decisoes-onda-atleta-20261221 (Q1 a Q8); DoR 2026-12-22 (a)-(f) (pacote técnico
proposto pela engenharia e aceito pelo fundador; ver Status); DoR 2026-12-22 0.2c (contagens decimais,
`AderenciaJanela` com fração, dia com `PARCIAL` vale a fração mesmo com avulso; design D13 a D15);
DoR 2026-12-22 C1 e decomposição (app do treinador só formata; limite declarado de `calcularSemana` e
da visão da assessoria; change única L com deploy coordenado); DoR 2026-12-22 confirmações e R5
(atleta não corrige a fração, fração 0 recusada e "Concluí" com prescrito: confirmados; treinador pode
marcar `PERDIDO` um `PARCIAL`: alterado; "Concluí" vincula o avulso do dia: R5; design D16, D17, D22); DoR 2026-12-22 resíduo R5 e auditoria
da fração (concluir → importar: limite declarado + change derivada; fração anterior do `PARCIAL`
marcado `PERDIDO` pelo treinador: log estruturado, sem schema novo; design D16, D17, D22); Codex dispensado pelo fundador em 2026-12-22 (limite de uso até 26/12; passada interrompida sem
veredito, pistas conferidas)
INI-04 = predicado único de visibilidade e publicação ao atleta (fatia nova). GAP-148 = P1 · CONFIRMED
· FRAGMENTED · HIGH · TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta, decisão de ordenação do fundador).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem obrigatório pela trilha
  Full).
- Backend conferido em `develop` `18a7ea65`, front em `develop` `8a5d89f6`.
- 2026-12-20: refinada com o handoff HND-parcial-execucao-20261220 (seções 2, 4 e 7). Linhas
  reconferidas em backend `develop` `4596100` e front `develop` `afeb5d7`; ver "Leitores do estado de
  execução". Tamanho e trilha não mudam.
- 2026-12-21: Open Questions de fundador decididas (Q1 a Q8, HND-decisoes-onda-atleta-20261221,
  seção 4), com os dois acréscimos do CPO (exceção de aderência declarada; regra de re-match de
  `PARCIAL`). Respostas conferidas em backend `develop` `4596100`: nenhuma conflita com o código.
  Ficam para o DoR a regra concreta do re-match (R11), o comportamento do sinal de aderência quando só
  há `PARCIAL` na janela (A7), o valor de um `PARCIAL` sem fração nos leitores (N10) e o desenho da
  coluna da fração (0.3). A change aguarda o DoR
  (`/menthoros-workflow:implement init`); `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22: o fundador aceitou o pacote técnico do DoR (a)-(f), que fecha R11, A7, N10 e a 0.3:
  (a) `PARCIAL` fora dos elegíveis do re-match manual; (b) `PARCIAL` sozinho na janela não dispara
  `ADERENCIA` nem pesa na severidade; (c) `PARCIAL` sem fração vale 0,5 nos leitores; (d) coluna
  `fracao_execucao NUMERIC(4,3)` nula em `tb_treino_planejado`, migration V126, sem backfill;
  (e) registrar parcial não cria `TreinoRealizado` vinculado; (f) o `AdherenceCalculator` soma a
  fração e os DTOs de saída continuam inteiros (percentual arredondado). Texto incorporado abaixo e
  no design (D7 a D12). Fica aberta a task 0.2c (efeitos de (e) e (f) nos campos de contagem e no
  avulso do mesmo dia), a decidir antes do DoR fechar.
- 2026-12-22 (0.2c): o fundador decidiu os efeitos abertos. (1) As contagens de treinos feitos passam
  a decimais ("1,5 de 4"): `Aderencia4SemanasDto.realizado`, `AderenciasSemanalDto.totalRealizado` e
  `DiaAdesaoDto.treinosRealizados` mudam de inteiro para decimal — **mudança de contrato**, ver
  "Impacto de contrato"; o percentual continua inteiro arredondado. Isso emenda a parte "DTOs
  continuam inteiros" do item (f). (2) Em `AderenciaJanela` a fração entra na razão sem arredondamento;
  `cumpridos` acompanha como decimal interno, sem exposição. (3) Na aderência diária, dia com `PARCIAL`
  vale a fração (ou 0,5), mesmo com avulso no mesmo dia; (a) e (e) mantidos. Linhas reconferidas em
  backend `develop` `621e6fd` e front `develop` `85eb2ab`. Tamanho sobe para L.
- 2026-12-22 (C1 e decomposição): o fundador resolveu o conflito C1. O app do treinador só formata as
  contagens decimais (task 3.9: "1,5"; inteiro sem casa), sem UI nova de fração; a leitura da fração
  pelo treinador segue adiada (Q8). `calcularSemana` e a visão da assessoria ficam como limite
  declarado (ver "Fora de escopo"). O tamanho L fica numa change só (ver "Decomposição").
- 2026-12-22 (DoR rodada 1): dois spec-reviewers deram NOT READY sobre `b7186c17`. M1 (escritores
  que sobrescrevem o `PARCIAL`) resolvido com a decisão do fundador "automático evita, treinador
  promove" (design D16); M2 (fila observável, contrato da escrita) e os Minors resolvidos por decisão
  de engenharia dentro de Q1-Q8 e (a)-(f) (design D17 a D21). Premissas corrigidas: o vínculo
  automático da importação já existe, e o match manual já grava `REALIZADO`. Codex não rodou (limite
  de uso); passada pendente.
- Gap **não** fecha no merge.

## Problema

`TreinoExecucaoStatus` tem seis estados e `PARCIAL` é um deles (`TreinoExecucaoStatus.java:11`), mas
nenhum fluxo o atribui: o estado existe no enum e não tem escrita.

A tela do treino do dia oferece "Concluí o treino" (`AthleteWorkoutPage.tsx:132`), mas o botão não
fecha o treino planejado: navega para o registro manual pré-preenchido
(`AthleteWorkoutPage.test.tsx:69`), que cria `TreinoRealizado` por `registrarTreinoManualAtleta`
(`TreinoServiceImpl.java:618`). O match desse caminho (`findFirstForManualMatch`,
`TreinoPlanejadoRepository.java:158`) **vincula** ao planejado quando data, tipo e visibilidade batem
(`TreinoServiceImpl.java:654`) e, ao casar, grava `REALIZADO` no planejado (`:663-672`; *corrigido na
rodada 1 do DoR, 2026-12-22*: a versão anterior dizia que não mudava o estado); qualquer diferença de
tipo deixa o realizado sem vínculo. *Correção do refine de 2026-12-20:* a versão anterior desta proposal
dizia que o match não vinculava; o pre-mortem mostrou o contrário. A causa exata dos 46/48 sem
vínculo (tipo divergente, importação, plano não visível) não está medida.

Medido em produção: **46 de 48** treinos realizados sem `treino_planejado_id`. A aderência e o volume
são calculados sobre um estado que não representa o que o atleta fez (E6), e toda decisão do treinador
herda o erro.

### Leitores do estado de execução (reconferido em backend `4596100`)

Hoje os dois leitores do estado de execução discordam, e a discordância aparece assim que o parcial
for gravável:

- **Aderência diária** conta `TreinoRealizado` da data contra `TreinoPlanejado` da data, sem ler
  status (`MetricasAdesaoService.java:97-140`; contagem em `:114-120`, percentual em `:140`). Um
  realizado parcial conta como aderência cheia.
- **Fila de atenção do treinador** conta `PERDIDO` **e** `PARCIAL` como não cumprido
  (`CoachAttentionQueueServiceImpl.java:289`, `CoachAttentionSignalEvaluator.java:143` e `:147`), com a
  razão "N treino(s) não cumprido(s) nos últimos 14 dias (PERDIDO ou PARCIAL)". O handoff citava
  `:237` e `:132` em `20fa9c7f`; o conteúdo é o mesmo, só a linha mudou.

Há um terceiro leitor: o `AdherenceCalculator` conta o planejado com realizado vinculado que entra na
carga como cumprido inteiro, nas leituras de quatro semanas, semanal e de progressão
(`AdherenceCalculator.java:72`, `:106`, `:153`).

Resultado: o mesmo treino parcial vira aderência cheia no painel e "não cumprido" na fila.

Outros fatos que restringem a solução:

- **Importação não conhece o planejado.** `IntervalsIcuActivityMapper.map` carimba `REALIZADO` em
  toda atividade (`IntervalsIcuActivityMapper.java:87`). Não existe critério de parcial por
  importação em lugar nenhum; a escrita de `PARCIAL` pela importação não é verificável sem um.
- **O relato completo do atleta só existe no log manual.** Ele grava `percepcaoEsforco`, `nivelDor`,
  `nivelFadiga`, `qualidadeSonoNoiteAnterior` e `nivelRecuperacao` (`TreinoServiceImpl.java:645-650`).
  Existe um relato posterior, o "Como foi?" (`FeedbackTreinoInputDto`), mas ele leva só RPE, sensações
  e comentário, sem os quatro sinais. O readiness lê o RPE do último `TreinoRealizado` por data
  (`AtletaProgressServiceImpl.java:176-182`), sem desempate entre sessões do mesmo dia e sem exigir RPE
  preenchido; com check-in no dia, o score vem do check-in e o RPE só aparece como fator.
- **O pulo do dia sobrescreve o parcial.** `AtletaTreinoHojeServiceImpl.java:67` recusa o pulo só em
  `REALIZADO`/`CONCLUIDO`; um `PARCIAL` viraria `PERDIDO`. O fechamento semanal e a marcação em lote
  filtram `PENDENTE` (`EncerramentoSemanaServiceImpl.java:190`, `TreinoServiceImpl.java:493`) e não têm
  esse problema.
- **Hipótese (não medida):** conclusões parciais serão minoria dos treinos.

Leitura refutada que a spec não deve repetir: a afirmação de que a tela só oferecia pular está errada
no `develop` atual — o botão existe; o defeito é o destino dele.

## Escopo

- "Concluí o treino" fecha o treino planejado da data: grava `REALIZADO` e o vínculo ao
  `TreinoRealizado` da conclusão, em vez de navegar ao log manual.
- Execução parcial passa a ser gravável a partir da tela, com `PARCIAL` + fração (Q1): o atleta
  declara na tela, o sistema não infere (Q7). Fração = etapas concluídas ÷ etapas planejadas; sem
  etapas no planejado, duração feita ÷ duração prescrita; ausente quando o prescrito é zero
  (`Duration.ZERO` = "não prescrita", `AtletaTreinoHojeServiceImpl.java:96`). A fração é persistida
  em `tb_treino_planejado.fracao_execucao NUMERIC(4,3)`, nula, por migration aditiva V126 (DoR
  2026-12-22 (d)); nada novo no enum `TreinoExecucaoStatus`. Registrar parcial grava estado e fração
  no planejado e **não** cria `TreinoRealizado` vinculado (DoR (e)).
- Importação: não grava `PARCIAL`, só vincula (Q3). *Corrigido na rodada 1 do DoR (2026-12-22):* o
  vínculo automático **já existe** (`CandidateSelector` → `ReconciliationDecisionExecutor.java:124-135`,
  nos três caminhos de importação) e não é escrita nova; a visibilidade dele é do GAP-159, fora daqui.
  O que falta é a conciliação automática não escolher planejado `PARCIAL` como candidato: a atividade
  vira avulsa e o dia continua valendo a fração (design D16).
- Escritores do status diante do `PARCIAL` (decisão do fundador, rodada 1 do DoR: "automático evita,
  treinador promove"; tabela no design D16): a conciliação automática evita; o vínculo manual do
  treinador e o "marcar realizado" do treinador promovem a `REALIZADO` com `fracao_execucao` nula; o
  atleta não promove (re-match, "Concluí" e "marcar realizado" recusam `PARCIAL`); `pularHoje` e
  `marcarTreinoPerdido` do atleta recusam `PARCIAL`; o treinador pode marcar perdido (`PERDIDO`,
  fração nula, fração anterior em log; DoR 2026-12-22).
- "Concluí" com avulso elegível no dia (atividade importada que não vinculou) vincula esse avulso em
  vez de criar outro realizado; o parcial não vincula (R5, design D22).
- Contrato da escrita do atleta (design D17): `POST /api/v1/atletas/me/treinos/hoje/concluir` e
  `POST /api/v1/atletas/me/treinos/hoje/parcial` (`etapasConcluidas` ou `duracaoFeitaMin`), no padrão
  do pulo de hoje; idempotência por lock pessimista no planejado (D18).
- Leitor que manda (Q2): aderência diária (`MetricasAdesaoService`) e `AdherenceCalculator` (quatro
  semanas, semanal, progressão) leem a fração; a fila de atenção conta `PERDIDO` e `PARCIAL` separados
  na mesma razão, e o `PARCIAL` sai do "não cumprido" (A7). `PARCIAL` sozinho na janela não dispara
  `ADERENCIA` nem pesa na severidade (DoR (b)); `PARCIAL` sem fração vale 0,5 nos leitores (DoR (c));
  o `AdherenceCalculator` soma a fração, o percentual é calculado com ela e arredondado como hoje
  (DoR (f)), e as contagens de treinos feitos passam a decimais (DoR 0.2c, emenda a (f)). Na aderência
  diária, o dia com `PARCIAL` vale a fração mesmo com realizado avulso no mesmo dia (DoR 0.2c).
- Front: tipos, formatação PT-BR ("1,5"; inteiro sem casa) e testes dos consumidores das contagens
  decimais (ver "Impacto de contrato").
- O match manual (`findFirstForManualMatch`) mantém `PARCIAL` fora dos elegíveis (DoR (a), R11): o
  registro manual posterior não casa com o planejado parcial.
- A especificação vive numa capability nova, `athlete-workout-execution` (design D20).
- O "Como foi?" (`FeedbackTreinoInputDto`) passa a aceitar os cinco sinais: RPE, dor, fadiga, sono e
  recuperação (Q4). As colunas já existem em `TreinoRealizado` (`:93-107`); o DTO hoje leva só RPE,
  sensações e comentário.
- O registro manual continua existindo para o treino avulso e, quando casar com um planejado, segue
  a regra de visibilidade canônica, que tem **dois níveis** e o match já aplica os dois
  (`TreinoPlanejadoRepository.java:153-154`): plano visível (`PlanoSemanalRepository.VISIVEL_AO_ATLETA`:
  `APROVADO`, ou `AGUARDANDO_REVISAO` reaberto) **e** treino fora de revisão
  (`TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA`: `revisaoPendente = false`).
- O pulo do dia passa a recusar treino em `PARCIAL` (transição `PARCIAL → PERDIDO` proibida ao
  atleta; só o treinador a faz, por `marcarTreinoPerdido`).

### Impacto de contrato (DoR 0.2c)

Mudança de contrato da API, declarada: três campos de contagem passam de inteiro a decimal.

| Campo | Endpoint de origem | Antes | Depois |
|---|---|---|---|
| `Aderencia4SemanasDto.realizado` | perfil do atleta no app do treinador (`AtletaPerfilCoachOutputDto.aderencia4Semanas`) | `int` | `BigDecimal` escala 3, sem arredondar |
| `AderenciasSemanalDto.totalRealizado` | `AtletaProgressController.java:207` e `AtletaPerfilCoachOutputDto.aderenciaSemanal` | `int` | `BigDecimal` escala 3, sem arredondar |
| `DiaAdesaoDto.treinosRealizados` | `MetricasController.java:65` (aderência diária) | `Integer` | `BigDecimal` escala 3, sem arredondar |

Contrato novo e aditivo (rodada 1 do DoR, design D17): rotas `POST .../me/treinos/hoje/concluir` e
`POST .../me/treinos/hoje/parcial`; `TreinoHojeDto` ganha `fracaoExecucao` e `treinoRealizadoId`;
`FeedbackTreinoInputDto` ganha `nivelDor`, `nivelFadiga`, `qualidadeSonoNoiteAnterior` e
`nivelRecuperacao` (opcionais, 1 a 10). Nenhum consumidor quebra: são campos e rotas novos.

Exemplo: 1 cumprido + 1 `PARCIAL` 0,5 sai com valor 1.5 (`"realizado": 1.500`); sem parcial, valor 2
(`2.000`). `percentual` continua inteiro. O tipo segue o padrão do código para quantidade decimal
somada e exposta: soma em `BigDecimal` com a escala 3 da fração, sem arredondar na API, porque o app do
atleta soma as contagens semanais e recalcula o percentual de quatro semanas (design D13, DoR
2026-12-22 rodada 2, P2); o arredondamento a uma casa é do formatador do front; `Double` fica para razões e percentuais (`DiaAdesaoDto.percentual`,
`AderenciaJanela.aderencia`). Compatibilidade: para o front (TypeScript `number`) o JSON continua
número, então o front antigo não quebra com o backend novo, só mostra "1.5" (ou "1.333") com ponto até o front novo
subir. Consumidores conferidos:

- **Front, app do atleta:** `types/AthleteProgress.ts:34`, `adapters/buildProgressReadings.ts:124-132`
  (soma das semanas), `components/progress/AdherenceBlock.tsx:17` e `:30` ("x de y", "x/y"),
  `adapters/aderenciaAdapter.ts` (só teste o consome).
- **Front, app do treinador:** `types/AtletaPerfilCoach.ts:21` e `:31`,
  `adapters/diagnosisChartsAdapters.ts:148`, `:166`, `:245` e `:285` ("x de y" no tooltip e no tile),
  `types/CoachInbox.ts:49` e `:62`. `AdherenceChart.tsx` lê só `percentual`.
- **Front, aderência diária:** `types/Metricas.ts:73` (`DiaAdesao.treinosRealizados`); nenhum
  componente exibe o campo (`GraficoAdesaoWidget.tsx` lê só `percentual`).
- **Backend:** `CoachDashboardServiceImpl.java:315-316` lê só `planejado` e `percentual`;
  `CoachAthleteProfileServiceImpl.java:113-119` repassa os DTOs. Nenhum prompt, skill ou template de IA
  lê essas contagens (`src/main/resources/prompts`, `skills`, `templates`), nem o
  `menthoros-hermes-skills`.
- **Interno, sem contrato:** `AderenciaJanela.cumpridos` e `ProgressaoHistoricoResumo.treinosCumpridos`
  (lidos só em log, `ProgressaoTreinoServiceImpl.java:117-130`, e em testes) passam a `double`.

Fora do contrato alterado: `SemanaAdesaoDto.treinosRealizados` (`MetricasAdesaoService.calcularSemana`,
exibido em `TaxaAdesaoWidget.tsx:84`) e a visão agregada da assessoria
(`getAdesaoDiariaAssessoria`) não são leitores da Q2 e seguem como hoje: limite declarado (C1,
decidido em 2026-12-22; ver "Fora de escopo").

## Decomposição

Decidido pelo fundador em 2026-12-22: tamanho L mantido como **uma change**, sem divisão. A fração
(escrita do `PARCIAL`, V126, leitores da Q2) e a mudança de contrato das contagens (DoR 0.2c) são
acopladas: a fração sem o contrato decimal não tem como chegar à tela, e o contrato sem a fração não
tem o que mostrar. Consequência: **deploy coordenado** — backend e front vão para `main` juntos (ver
"Rollback").

## Dependências

- `fix-weekly-close-jump-reason`: mexe nas mesmas linhas da fila (`avaliarAderencia`,
  `contarNaoCumpridos`), em `AderenciasSemanalDto`, em `pularHoje` e nos mesmos componentes do front.
  **Esta change entra primeiro**; a outra rebaseia (registrado nas duas proposals; design D21; gate na
  task 0.5).
- `fix-athlete-activity-link-visibility` (GAP-159): dona da visibilidade do vínculo automático; esta
  change só exclui o `PARCIAL` dos candidatos, sem tocar a regra de visibilidade.

## Fora de escopo

- Não altera fórmula de aderência nem de volume, **com uma exceção declarada** (Q2, decidida em
  2026-12-21): a aderência diária (`MetricasAdesaoService`) e o `AdherenceCalculator` (quatro semanas,
  semanal e progressão) passam a ler a fração do `PARCIAL` em vez de contar o treino como cumprido
  inteiro; e a razão da fila de atenção passa a contar `PARCIAL` separado de `PERDIDO`, fora do "não
  cumprido". Fora desses leitores, nenhuma fórmula muda; volume não muda.
- Não separa o sinal de atenção do parcial do de `PERDIDO` (derivada **D1**, candidata a Gate 3 (T2),
  sem change aberta; Q5).
- Não grava `PARCIAL` pela importação (Q3).
- Não mostra a fração na leitura do atleta pelo treinador (Q8: adiado, vai com a derivada).
- Não mexe no fechamento semanal (GAP-149) nem na visibilidade do vínculo (GAP-159).
- Não cria estado novo no enum e não faz backfill dos 46 realizados.
- No app do treinador, só formatação (C1, decidido em 2026-12-22): as contagens decimais chegam pelo
  tile e pelo tooltip de aderência (`diagnosisChartsAdapters.ts:245`, `:285`), que passam a usar o
  formatador (task 3.9: "1,5"; inteiro sem casa). Nenhuma UI nova de fração para o treinador; a
  leitura da fração pelo treinador segue adiada (Q8).
- **Limite declarado** (C1, decidido em 2026-12-22): `calcularSemana` (`SemanaAdesaoDto`,
  `MetricasAdesaoService.java:276-301`, exibido em `TaxaAdesaoWidget.tsx:84`) e a visão da assessoria
  (`getAdesaoDiariaAssessoria`) contam realizados do dia sem ler status: com um `PARCIAL` sem avulso,
  mostram 0 para o treino e divergem da aderência diária do atleta. Ficam como estão; alinhá-los é
  candidata a change derivada, sem change aberta.
- **Limite declarado** (resíduo do R5, decidido em 2026-12-22): na ordem concluir → importar, o
  realizado do "Concluí" ocupa o planejado, a conciliação automática descarta o planejado e grava a
  atividade do relógio avulsa: dois realizados no dia e volume dobrado, como hoje. Só a ordem
  importar → concluir é tratada (D22). Change derivada sugerida: `dedup-concluir-importar-reconciliacao`
  — deduplicação concluir → importar na reconciliação automática (sem change aberta).

## Critérios de aceite

- **A1.** Com o treino planejado de hoje aprovado, "Concluí o treino" grava `REALIZADO` no planejado
  e vínculo ao realizado; a tela não navega para o log manual.
- **A2.** O treino concluído aparece em aderência e volume pelo vínculo novo, não por inferência.
- **A3.** Execução parcial declarada pelo atleta na tela (Q7) grava `PARCIAL` + fração (Q1: etapas
  concluídas ÷ etapas planejadas; sem etapas, duração feita ÷ prescrita; ausente com prescrito zero),
  e a tela mostra o estado parcial em vez de PENDENTE ou REALIZADO. O sistema não infere parcial.
  A declaração grava só no planejado: nenhum `TreinoRealizado` é criado nem vinculado (DoR (e)).
  Declarar parcial não custa mais passos que declarar completo e não empurra para "pulei" (handoff, seção 3): se o parcial for desconfortável, o atleta
  declara completo e a aderência continua inflada para o treinador.
- **A4.** Registro manual de treino avulso (sem planejado correspondente) continua funcionando igual.
- **A5.** Treino fora da regra de visibilidade canônica não recebe vínculo pelo match manual nem pela
  conclusão: plano fora de `VISIVEL_AO_ATLETA` (nunca aprovado, `REJEITADO`, ou `AGUARDANDO_REVISAO`
  sem reabertura) **ou** treino com `revisaoPendente = true` (`TREINO_VISIVEL_AO_ATLETA`). Plano
  reaberto em `AGUARDANDO_REVISAO` continua visível, e seus treinos sem revisão pendente aceitam a
  conclusão.
- **A6.** Teste assere o vínculo novo em banco (não só o status), e a ausência de vínculo em plano não
  aprovado.

Critérios de produto do handoff HND-parcial-execucao-20261220 (seção 4; lá numerados A1 a A4,
renumerados aqui para não colidir):

- **A7** (HND A1). Para um mesmo treino `PARCIAL`, aderência e sinal de atenção do treinador não se
  contradizem. Manda a fração (Q2): aderência diária e `AdherenceCalculator` (quatro semanas, semanal,
  progressão) contam o `PARCIAL` pela fração; a fila conta `PARCIAL` separado de `PERDIDO` na mesma
  razão, fora do "não cumprido". Verifica-se com um treino parcial de fração 0,5, único planejado do
  dia, conferido nas três saídas: aderência do dia = 50%; `AdherenceCalculator` soma 0,5 cumprido
  nesse treino; a fila, que só emite sinal agregado por atleta (`CoachAttentionSignalEvaluator.java:137-147`),
  não conta o treino em "Treinos perdidos (14d)" e não emite `ADERENCIA` por ele; com um `PERDIDO` na
  janela, o sinal traz a evidência "Treinos parciais (14d)" separada (*reescrito na rodada 1 do DoR*:
  a versão anterior dizia que a fila "lista o treino", o que a fila não faz; definição de divergência
  no design D19). **Decidido no DoR
  (2026-12-22, (b)):** `PARCIAL` sem nenhum `PERDIDO` na janela não dispara o sinal `ADERENCIA` e não
  pesa na severidade (`CoachAttentionSignalEvaluator.java:137-147`): severidade e disparo contam só
  `PERDIDO`; o `PARCIAL` aparece na razão apenas quando o sinal já disparou por `PERDIDO`. **DoR (f),
  emendado na 0.2c:** o percentual é calculado com a fração e arredondado pela regra que o código já
  usa, `(int) Math.round(x * 100.0 / total)` (`AdherenceCalculator.java:75` e `:109`; meio arredonda
  para cima, equivalente a HALF_UP para valores positivos), e continua inteiro; as contagens de
  treinos feitos (`Aderencia4SemanasDto.realizado`, `AderenciasSemanalDto.totalRealizado`,
  `DiaAdesaoDto.treinosRealizados`) passam a decimais ("1,5 de 4"), mudança de contrato declarada em
  "Impacto de contrato". `AderenciaJanela.aderencia` recebe a fração sem arredondamento. **DoR 0.2c:**
  na aderência diária, um dia com `PARCIAL` vale a fração (ou 0,5), mesmo com realizado avulso no
  mesmo dia; o avulso não completa o parcial, e a fila continua sem contá-lo como perdido
  (divergência aderência × fila = 0 também nesse caso, no sentido do D19).
- **A8** (HND A2). A importação do relógio não grava `PARCIAL`: continua `REALIZADO` e o vínculo
  segue a conciliação automática que já existe (Q3). Planejado em `PARCIAL` não é candidato: a
  atividade importada no dia dele fica sem vínculo a ele e o planejado mantém estado e fração (D16).
  Verifica-se com atividade importada no dia de treino planejado e no dia de um `PARCIAL`.
- **A9** (HND A3). "Concluí o treino" em um toque mantém, na mesma tela, o passo de RPE e wellness
  (dor, fadiga, sono, recuperação), opcional e sem bloquear a conclusão (Q4); o "Como foi?" existente
  passa a aceitar os cinco sinais, então o realizado criado por conclusão direta não fica sem chance de
  receber RPE. Verifica-se com uma conclusão direta e o readiness do dia seguinte. Sem RPE, o readiness
  mostra o fator como ausente, não como zero.
- **A10** (HND A4). Leitura de verificação pós-deploy do GAP-148 e limiar que fecha o gap (Q6,
  decidida): realizados em dia com treino planejado visível com vínculo ≥ 80% em 30 dias após o deploy
  (baseline 8/12 = 67%); divergência entre aderência e fila em dia com parcial = 0 (definição no design
  D19: aderência do dia conta a fração e a fila não conta o `PARCIAL` como perdido; conferida pela
  task 5.1); taxa semanal de `PARCIAL` > 0. A leitura e as consultas ficam na `## Validação pós-deploy` do `tasks.md`. O
  denominador conta só realizados com `data_treino` a partir do deploy em `main` **e em dia com
  treino planejado visível ao atleta**: sem backfill, o histórico não muda e diluiria a taxa; e
  atividade em dia sem plano não tem com o que vincular (59 de 63 sem vínculo em 90 dias, medido pelo
  CPO em 2026-12-20, HND-vinculo-atividade-20261220).

## Cenários negativos

- **N1.** Plano fora da regra de visibilidade na data: "Concluí o treino" não vincula nem altera o
  plano. Cobrir nunca aprovado, rejeitado e reaberto (com treino editado e não editado).
- **N2.** Dois cliques em "Concluí o treino": um único `TreinoRealizado` e um único vínculo; a
  segunda chamada devolve 200 com o realizado existente (lock pessimista, design D18).
- **N3.** Treino já pulado: não oferece concluir.
- **N4.** Atividade importada do relógio no mesmo dia do planejado: não duplica vínculo nem realizado.
- **N5.** Falha no meio da escrita: nenhum estado parcial persistido.
- **N6.** Atleta sem plano na data: comportamento atual do registro manual preservado.
- **N7.** Treino de prova concluído: campos de prova seguem como estão hoje.
- **N8.** Treino em `PARCIAL`: o pulo do dia é recusado.
- **N9.** Registro manual na data de um planejado em `PARCIAL`: o re-match não casa com ele (DoR
  2026-12-22 (a): `PARCIAL` fora dos `statusesElegiveis`, que seguem `PENDENTE` e `PERDIDO`,
  `TreinoServiceImpl.java:632-633`). O planejado continua `PARCIAL` com a fração intacta, e o realizado
  manual é gravado sem vínculo, como avulso.
- **N10.** Planejado com duração prescrita zero e sem etapas declarado parcial: grava `PARCIAL` sem
  fração (`fracao_execucao` nula). Nos leitores (aderência diária e `AdherenceCalculator`) esse treino
  vale 0,5 (DoR 2026-12-22 (c)).
- **N11.** Atividade importada no dia de um planejado em `PARCIAL`: a conciliação automática não o
  escolhe; ele continua `PARCIAL` com a fração, e o dia vale a fração (D16, D15).
- **N12.** Treinador vincula à mão uma atividade a um planejado em `PARCIAL`: o planejado vira
  `REALIZADO`, `fracao_execucao` fica nula e a auditoria guarda a fração anterior (D16).
- **N13.** Escrita do atleta fora das transições permitidas (`PARCIAL` → "Concluí", parcial depois de
  `REALIZADO`, treino `PERDIDO`, fração fora de (0, 1), etapas concluídas ≥ planejadas): 422 sem
  mudar estado (D17).
- **N14.** "Concluí" com atividade importada avulsa no mesmo dia: vincula o avulso elegível (mais de
  um: maior score, depois mais antigo), sem criar realizado nem dobrar volume; o "Como foi?" vai para
  ele (D22).
- **N15.** Parcial com avulso no dia: o avulso não é vinculado; o dia vale a fração (D22, D15).

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy:

- taxa de realizados com vínculo ao planejado, **só em dia com treino planejado**. Baseline recortado:
  8 de 12 nos 90 dias até 2026-12-20 (8 vinculados + 4 em dia planejado sem vínculo; as outras 59
  atividades sem vínculo caíram em dia sem plano). A razão bruta antiga (2/48 em 2026-12-05; 8/71 em
  2026-12-20) mede sobretudo dias sem plano e não serve de baseline;
- taxa semanal de `PARCIAL` entre os planejados da semana;
- divergência entre aderência e fila em dia com treino parcial = 0.

Limiar (Q6, decidido em 2026-12-21): vínculo ≥ 80% em 30 dias após o deploy, no recorte acima
(baseline 8/12 = 67%); divergência = 0; taxa semanal de `PARCIAL` > 0. Denominador: realizados a
partir do deploy. O gap não fecha no merge: fecha quando a leitura pós-deploy atingir o limiar.

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios
acima, não os substitui. Todas são do fundador. Todas decididas em 2026-12-21; as respostas já estão
no texto dos critérios.

- **Q1. Representação do parcial:** estado + fração (etapas concluídas ou duração feita ÷ planejada),
  ou só o estado? Recomendação do CPO: estado + fração; a aderência lê a fração e a fila separa parcial
  de perdido. Substitui a antiga decisão 0.2. Pelo HND-pulo-declarado-20261220, esta resposta fixa
  também o vocabulário de estado da onda Atleta (`fix-weekly-close-jump-reason` e
  `fix-analysis-block-reason` mexem no mesmo terreno); a recomendação ali é não criar valor novo no
  enum quando o estado puder ser derivado.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** estado + fração. Fração = etapas
  concluídas ÷ etapas planejadas; sem etapas no planejado, duração feita ÷ prescrita; ausente quando o
  prescrito é zero. Fixa o vocabulário da onda: `PARCIAL` (valor existente) + fração; nada novo no enum.
  → Escopo, A3, N10, D2 do design.
- **Q2. Qual leitor manda:** o mesmo treino parcial conta em aderência, na fila, ou em ambos? Ligada à
  exceção do "Fora de escopo". Vale para os três leitores: `MetricasAdesaoService`, a fila e o
  `AdherenceCalculator` (quatro semanas, semanal e progressão).
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** aderência diária e
  `AdherenceCalculator` leem a fração; a fila conta `PERDIDO` e `PARCIAL` separados na mesma razão e o
  parcial sai do "não cumprido". → Fora de escopo (exceção declarada), A7, D3 do design.
- **Q3. Importação:** cortar do escopo desta change (só o vínculo) ou definir critério de parcial?
  Recomendação do CPO: cortar e deixar só o vínculo.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** importação fora do escopo, só o
  vínculo. → Escopo, A8, A8b.
- **Q4. Conclusão direta:** o passo de RPE/wellness fica na mesma tela? Se for passo posterior, o
  "Como foi?" existente precisa passar a aceitar os quatro sinais de wellness.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** "Concluí o treino" mantém o
  passo de RPE e wellness na mesma tela, opcional e sem bloquear; o "Como foi?" aceita os cinco sinais
  (RPE, dor, fadiga, sono, recuperação). → Escopo, A9, D5 do design.
- **Q5. Fora do DoR.** A proposta derivada (handoff, seção 8: separar o sinal de atenção do parcial)
  vira candidata a Gate 3? É decisão de roadmap, não entra nesta change em nenhum caso, e o DoR não
  espera por ela.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** derivada **D1** (separar o sinal
  do parcial na fila do treinador) registrada como candidata a Gate 3 (T2), sem change aberta.
- **Q6. Limiar de fechamento do GAP-148** para a leitura de A10. Pergunta derivada de A4 do handoff,
  que pede o limiar sem fixá-lo. Inclui confirmar o recorte do denominador (só realizados a partir do
  deploy).
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** realizados em dia com treino
  planejado visível com vínculo ≥ 80% em 30 dias pós-deploy (baseline 8/12 = 67%); divergência
  aderência × fila em dia com parcial = 0; taxa semanal de `PARCIAL` > 0. Recorte do denominador
  confirmado (realizados a partir do deploy). → A10, Métrica de sucesso, tasks 5.1.
- **Q7. Quem declara o parcial:** o atleta marca na tela, ou o sistema infere (duração feita contra a
  planejada)? Muda a tela de A3 e o atrito. Pertence à mesma decisão da Q1. Pergunta acrescentada no
  refine, não está no handoff.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** o atleta declara na tela, o
  sistema não infere. → Escopo, A3.
- **Q8. O treinador vê o parcial e a fração na leitura do atleta** (o app do treinador está fora de
  escopo)? Sem isso, o ganho exception-first aparece só na fila. Resposta aceitável: adiar. Pergunta
  acrescentada no refine, não está no handoff.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** adiar; nesta change o mínimo é a
  fila distinguir (Q2). → Fora de escopo.

Premissas:

- **P1** (hipótese do handoff): parcial é minoria; não medido. Se não for, a escolha da Q1 pesa mais.
- **P2:** o modelo existente comporta a fração sem migration. A confirmar na 0.3; se não comportar,
  a migration entra nesta change (schema aditivo) e o tamanho continua M. *Conferido em 2026-12-21
  (backend `4596100`):* nenhuma coluna guarda a fração nem as etapas concluídas (`EtapaTreino` não tem
  campo de conclusão; `TreinoPlanejado` e `TreinoRealizado` não têm fração). Com a Q1 decidida (fração
  persistida, numerador em etapas), a premissa não se sustenta: entra coluna nova aditiva (permitida;
  valor de enum novo não). *Decidido no DoR (2026-12-22, (d)):* `fracao_execucao NUMERIC(4,3)` nula em
  `tb_treino_planejado`, migration V126 (V125 é a última em `develop` `621e6fd`; nenhuma change ativa
  reivindica V126). Sem backfill.

## Riscos

- **R1.** Escrita no caminho de conclusão afeta aderência e volume de quem já concluiu. Mitigação: sem
  backfill nesta change; o histórico não muda.
- **R2.** `PARCIAL` sem representação de "quanto" vira rótulo opaco. Mitigação: Q1 decidida antes de
  codar.
- **R3.** Gravar o parcial sem resolver os leitores faz aderência e fila se contradizerem no mesmo
  treino. Mitigação: A7 e Q2 antes do DoR.
- **R4.** Conclusão em um toque cria realizado sem RPE e degrada o readiness. Mitigação: A9.

Pre-mortem (Codex, 2026-12-20, conferido no código em `4596100`):

- **R5. Conclusão e importação geram dois realizados.** A importação persiste antes da conciliação
  (`IntervalsIcuActivityPersister.java:65`), e a seleção de candidato descarta planejado já ocupado
  (`CandidateSelector.java:75`); no Garmin, a conciliação roda depois do commit
  (`FitWorkoutReconciliationListener.java:37`). Concluir e depois importar deixa dois realizados mesmo
  sem corrida. Mitigação: definir a identidade da sessão e a fusão entre fontes (relato do atleta +
  dados do relógio); testar as duas ordens, a concorrência e a falha da conciliação Garmin. Data igual
  não basta para identificar duplicata. **Mitigado na ordem importar → concluir (fundador, DoR
  2026-12-22; design D22):** "Concluí" vincula o avulso elegível do dia (mesmo atleta e tenant, mesma
  data no fuso do atleta, sem vínculo, tipo compatível, não cancelado, não triado por humano; mais de
  um, maior score do `MatchingScoreCalculator`, depois `criadoEm` e `id`) em vez de criar outro; a
  importação que vinculou antes já era coberta pela linha idempotente do D17. **Resíduo: limite declarado
  (fundador, DoR 2026-12-22, resíduo R5):** concluir → importar continua gerando dois realizados e
  dobrando o volume, como hoje (o planejado ocupado é descartado e a atividade fica avulsa). A
  deduplicação vai para a change derivada sugerida `dedup-concluir-importar-reconciliacao` (ver "Fora
  de escopo"); a task 1.5 não testa essa ordem.
- **R6. N2 não vem de graça.** O `save` sem `externalId` não deduplica, e o `@Version` do planejado dá
  rollback/409, não "devolve a conclusão existente". Mitigação: idempotência por planejado, devolvendo
  o realizado vencedor; testar duas transações reais e o retry após resposta perdida.
- **R7. RPE gravado e não lido.** O readiness pega o último realizado por data sem desempate nem
  filtro de RPE. Mitigação: seleção determinística do RPE; testar vários realizados no dia, ausência de
  relato e presença de check-in; distinguir "RPE como fator" de "RPE altera o score".
- **R8. A7 corrigido em dois leitores e quebrado no terceiro.** Mitigação: Q2 cobre o
  `AdherenceCalculator`; teste do mesmo parcial em cada saída.
- **R9. Pulo apaga o parcial.** Mitigação: N8 e transição proibida no backend; preservar o filtro
  `PENDENTE` do lote; testar conclusão concorrente com o fechamento semanal.
- **R10. Fração sem definição.** Duração zero significa "não prescrita"
  (`AtletaTreinoHojeServiceImpl.java:96`) e a importação usa tempo em movimento ou zero
  (`IntervalsIcuActivityMapper.java:92`). Mitigação: na Q1, definir unidade, numerador, denominador,
  ausência e limites; se a fração não for derivável, migration aditiva (P2). *Resolvido pela Q1
  (2026-12-21):* numerador e denominador fixados; ausente com prescrito zero (N10).
- **R11. Re-match trata `PARCIAL` como perdido** (acréscimo do CPO, HND-decisoes-onda-atleta-20261221
  seção 4). Hoje o registro manual chama `findFirstForManualMatch` com `statusesElegiveis = PENDENTE,
  PERDIDO` (`TreinoServiceImpl.java:632-635`) e, ao casar, grava `REALIZADO` e limpa o pulo
  (`:664-666`); a consulta também exige `tp.treinoRealizado IS NULL`
  (`TreinoPlanejadoRepository.java:151`). **Requisito:** a spec declara o que o re-match faz com um
  planejado em `PARCIAL` e não pode tratá-lo como `PERDIDO` (nem promovê-lo a `REALIZADO` em silêncio,
  perdendo a fração). **Decidido no DoR (2026-12-22, (a)):** `PARCIAL` não entra nos elegíveis; o
  registro manual posterior fica avulso e o planejado mantém estado e fração. Com (e), o planejado
  parcial também não tem realizado vinculado, então o `tp.treinoRealizado IS NULL` sozinho não o
  protegeria: a exclusão é pelo status.

## Rollback

Reverter o PR. O vínculo novo é aditivo. As contagens decimais (DoR 0.2c) voltam a inteiro com o
revert do backend; o front novo aceita os dois formatos (formata inteiro sem casa), então a ordem de
revert entre os repositórios não quebra a tela. A coluna da fração (`fracao_execucao`, V126, DoR (d)) é
aditiva e nula: reverter o código deixa a coluna sem leitor, sem perda de dado, e ela pode ficar;
dropar a coluna exige confirmação (gate de migration destrutiva).

**Deploy coordenado** (decomposição, 2026-12-22): backend e front vão para `main` juntos, na mesma
promoção `develop → main`. O front tolera os dois formatos, mas só o par completo entrega a fração na
tela; promover um sem o outro deixa produção com metade da change.
