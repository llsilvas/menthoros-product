# Feature Radar (CPO)

> Fila de candidatas a feature. **Não é roadmap**: o Radar oficial é `openspec/SPRINTS.md` e só o founder escreve nele.
> Pontuação: `ROI = impacto (1–5) × confiança (0–100%) ÷ esforço (1–5)`. Confiança sempre rastreável a evidência; sem evidência, o item é hipótese e a confiança cai para 30%.
> Baldes: Fazer agora / Fazer em seguida / Experimentar depois / Não fazer agora.
> Criado em 2026-11-21 (primeira execução do cron). Última atualização: 2026-12-25.
> A numeração das fichas é **estável** e não segue a ordem da tabela: o artifact e as auditorias semanais citam candidatas por número.

## Leitura da semana (2026-12-25)

Medição em produção hoje, depois de um deploy que levou a `main` a família de fixes de 12-20 a 12-24 (`flyway_schema_history`: V126 `add fracao execucao to treino planejado` e V127 `add atleta desfecho to tb analise workout`, instaladas em 2026-12-24 22:44). `fix-athlete-partial-execution`, `fix-analysis-block-reason`, `fix-prova-treino-somente-leitura`, `fix-weekly-close-jump-reason` e `fix-push-resend-disconnected` estão em produção.

| Caminho | 2026-12-25 | 12-18 |
|---|---|---|
| Sugestões da IA | 10: 8 `PENDING` (todas expiradas), 1 `APPROVED` (04/10), **1 `REJECTED` em 24/12 com `reviewed_by`** | 9 PENDING, 0 `reviewed_by` |
| Revisão semanal | `tb_revisao_semanal` 0 linhas; `NOT_CONSUMED` em 16/16 planos | 0 |
| Planos | 16 (era 13): 5 abertos, 10 encerrados `AUTOMATICO`, 1 `ON_DEMAND`; 10/16 com `origem_aprovacao = COACH` | 13 |
| Treinos realizados | 77 (era 64), em 2 atletas; **68 de 77 sem `treino_planejado_id`** (57 `NO_CANDIDATES`, 5 `ORPHANED`, 1 `AMBIGUO`) | 64 |
| Etapas realizadas | 599, **0 com `etapa_planejada_id`** | não medido |
| Edições pós-aprovação | 7 (era 5), `reason` nulo **7/7** | 5 |
| Provas | 6, **0 realizadas**; 5 com data passada, 1 com atividade compatível (Venus) | 0 |
| `tb_season_week` | 0 linhas | 0 |

Duas coisas mudaram desde 12-18, e nenhuma delas é o loop. A primeira: **existe uma decisão registrada** — a conta Menthoros rejeitou em 24/12 uma sugestão criada em 09/11 e expirada em 16/11, sem motivo escrito (`rejection_reason` nulo). A listagem filtra `expiresAt > agora` e a transição de status não checa expiração, então o caminho por id funciona e a fila continua sem listar nada. A segunda: **a produção recebeu os fixes** e o resultado é o mesmo: 43 dias sem sugestão nova (última em 12/11), 0 revisões semanais, 0 delta com motivo. A dúvida que isso deixa para o founder é se a rejeição de 24/12 foi teste dele.

O buraco do lado do atleta também tem número novo: 68 de 77 treinos realizados não têm planejado no dia para comparar (57 `NO_CANDIDATES`), e as 599 etapas realizadas não têm uma única ligação com a etapa prescrita. O motivo do `NO_CANDIDATES` é ausência de plano cobrindo a data, não falha de reconciliação.

## Leitura da semana (2026-12-18) — anterior

Medição de leitura em produção, hoje. O quadro de 2026-12-11 se repete, com uma linha nova que é a mais importante da semana: **os três outros treinadores nunca voltaram**. `tb_usuario` tem 4 contas `TECNICO`; 3 estão `ativo = false` e com `ultimo_acesso` igual ao dia da entrada (03/10, 05/10, 03/11), `owner = true` e `onboarding_concluido = true` nas 4. A única conta ativa é a Menthoros (último acesso 15/12). Cada uma das 3 tem 1 plano, 3 sugestões e 0 treino realizado.

| Caminho | Estado em produção (2026-12-18) | Em 12-11 |
|---|---|---|
| Sugestões da IA | 10 no total, 9 `PENDING` todas expiradas, 0 `reviewed_by`, 0 `summary_original` | igual |
| Revisão semanal | `tb_revisao_semanal` 0 linhas; `consumed_review_outcome` = `NOT_CONSUMED` | igual |
| Planos | 13 (era 11), 10 no tenant do founder, 1 em cada uma das 3 outras | 11 |
| Treinos realizados | 64 (era 58), em 2 de 10 atletas; 88 linhas de `tb_metricas_diarias`, 2 atletas | 58 |
| Provas | 6 cadastradas, **0 realizadas**; só 1 (20/12) tem treino `PROVA` no plano | não medido |
| Temporada | `tb_season_week` 0 linhas | 0 |

Duas consequências. A primeira: nada das candidatas 1 e 3 é testável hoje, porque depende de decisão registrada. A segunda é um buraco próprio, medido nesta rodada: o atleta correu **10,031 km em 51:38** no dia da prova de 29/11 (Garmin, `CONTINUO`, `treino_planejado_id` nulo), a prova segue `foi_realizada = false` e o limiar por prova nunca roda, porque `findProvasRealizadasRecentes` exige `foiRealizada = true`. É a ficha 12.

## Leitura da semana (2026-12-11) — anterior

Medição em produção nesta execução: **o delta do coach não existe, e o motivo não é falta de instrumentação.** 10 sugestões no total, 9 `PENDING` todas expiradas, 0 `reviewed_by`, 0 editadas, última criada em 12/11. `tb_revisao_semanal` com **0 linhas** apesar de 9 planos encerrados pelo caminho automático. `consumed_review_outcome` = `NOT_CONSUMED` nos 11 planos. Edit pós-aprovação: 5 linhas, motivo nulo em 5/5. O log de decisão está gravado no código e vazio na operação.

Duas correções de captura (fichas 4 e 10) destravam o loop inteiro e custam dias, não semanas. Sem elas, as candidatas 1, 3 e 7 não têm dado para testar, e a métrica do North Star não tem o que medir.

## Resumo (ordenado por ROI)

| Candidata | Balde | ROI | Compass | Status | Criada | Último reforço |
|---|---|:---:|:---:|:---:|:---:|:---:|
| 1. Minutos de revisão por atleta (abertura → decisão) | Fazer agora | 3,40 | Enabler | **stale** (4 semanas); pedida pela 6ª vez | 2026-11-27 | 2026-11-27 |
| 13. Motivo do ajuste derivado do diff | Fazer em seguida | 1,95 | Enabler | **nova** | 2026-12-25 | 2026-12-25 |
| 4. Fila de decisão que funciona (expirada não queima a vaga) | Fazer agora | 1,80 | Enabler | reforçada (1ª decisão em 43 dias, sem motivo) | 2026-12-04 | **2026-12-25** |
| 10. Revisão semanal que nunca nasce em produção | Fazer agora | 1,80 | Enabler | reverificada (0 revisões, 16 planos) | 2026-12-11 | 2026-12-11 |
| 11. Teto de sessão ancorado no longão de 30 dias | Fazer em seguida | 1,30 | Core | sem mudança | 2026-12-11 | 2026-12-11 |
| 2. Saúde da temporada por assessoria (rollup do macrociclo) | Experimentar depois | 1,30 | Core | **stale** (`tb_season_week` 0 linhas) | 2026-11-21 | 2026-11-27 |
| 3. Relatório de aderência ao método do coach | Fazer em seguida | 0,90 | Core | reforçada (1ª decisão tem motivo nulo) | 2026-11-27 | **2026-12-25** |
| 5. "Revisado pelo seu treinador" no treino do atleta | Fazer em seguida | 0,90 | Core | sem mudança (10/16 planos `COACH`) | 2026-12-04 | 2026-12-04 |
| 12. Prova sem resultado fechado (o dia da prova não fecha a prova) | Fazer em seguida | 0,90 | Core | reverificada (0/6; 1 caso com atividade) | 2026-12-18 | 2026-12-18 |
| 15. "Por que este treino" ao atleta (justificativa assinada) | Experimentar depois | 0,75 | Core | **nova** | 2026-12-25 | 2026-12-25 |
| 6. Fidelidade por etapa (planejado × executado) | Fazer em seguida | 0,73 | Core | **recalculada** (599 etapas, 0 ligadas) | 2026-12-04 | 2026-12-04 |
| 14. Aprovar a fila em lote (diff por atleta) | Experimentar depois | 0,73 | Core | **nova** (bloqueada por 4 e 10) | 2026-12-25 | 2026-12-25 |
| 8. Atleta sem canal de ingestão na fila de atenção | Não fazer agora | 0,53 | Core (mecanismo bloqueado) | **stale** | 2026-11-21 | 2026-11-21 |
| 9. Plano-modelo por coorte (replicar a semana aprovada) | Experimentar depois | 0,50 | Core | **stale** | 2026-11-27 | 2026-11-27 |

---

## Fichas

### 1. Minutos de revisão por atleta (abertura → decisão)

**Problema.** A métrica do North Star, ratificada em 2026-11-20, não é medida. `SugestaoCoach` grava `reviewedAt` (quando o coach decidiu), nunca o instante em que ele abriu a sugestão. Sem o intervalo abertura → decisão, todo ganho de tempo que o produto promete é opinião.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-23.md` §8.1: proposta explícita, ROI 5 × 80% ÷ 1 = 4,0; §5 registra "nenhuma change cobre a medição do próprio North Star".
- Código (`/workspace/apps/menthoros-backend`, `develop` d4ae47d3, verificado 2026-11-27, 2026-12-04 e 2026-12-11): `entity/SugestaoCoach.java` tem `createdAt`, `reviewedAt`, `reviewedBy`, `rejectionReason`, `summaryOriginal`, `editadoPeloCoach`, `editedAt`, `versao`, nenhum campo de abertura. `CoachSugestaoController` expõe `GET /api/v1/coach/sugestoes/{id}`, que é o call natural de "abrir a sugestão".
- `knowledge/product/north-star.md:42-47` (proxy abertura → revisão apontado no próprio documento).
- **Pedida ao founder em 6 execuções seguidas** (11-16 no CPO weekly; 11-27, 12-04, 12-11 e 12-18 neste radar; 12-14 no CPO weekly) sem resposta.
- **Dependência medida em 2026-12-11:** não há decisão nenhuma em produção para medir (0 `reviewed_by`, 0 editadas). A instrumentação só produz número depois das fichas 4 e 10.

**Eixo North Star.** Tempo do coach (critério 1) e qualidade das decisões (2). Compass: **Enabler**, mede o gate de todos os outros itens.

**Métrica do momento.** É a própria métrica do North Star (minutos por atleta por semana), com o par de controle: aderência do atleta igual ou melhor.

**ROI: 4 × 85% ÷ 1 = 3,40.** Sem mudança em 2026-12-11 (reverificação de código e dependência declarada, não reforço). **Stale desde 2026-12-25**: 4 semanas sem evidência nova — o que falta não é evidência, é resposta do founder (6 pedidos).
- Impacto 4: não muda a vida do coach diretamente, mas é a condição para provar e ordenar todo ganho de tempo.
- Confiança 85%: código verificado três vezes (ausência do campo e presença do endpoint de detalhe) + documento do North Star + quatro auditorias convergindo.
- Esforço 1: uma coluna anulável, sem backfill, carimbada no `GET /{id}` que já existe.

**Porta.** Two-way (coluna anulável; desligar não perde dado histórico de decisão).

**Menor teste (≤3 dias).** Carimbar `openedAt` no `GET /{id}` em `develop` e conferir, na sessão de revisão de uma assessoria fundadora, se o intervalo medido bate com o que o coach relata. Caveat: se o coach decide pela lista sem abrir o detalhe, o intervalo fica nulo e a instrumentação precisa carimbar também na listagem.

**Critério de morte.** Em 2 semanas de uso real, mais de 60% das decisões sem `openedAt` e o intervalo não reproduz o relato dele: a instrumentação mede o clique, não a revisão.

**Balde.** Fazer agora.

---

### 2. Saúde da temporada por assessoria (rollup do macrociclo)

**Problema.** Com o plano de temporada no ar, quem decide é o dono da assessoria, e ele abre atleta por atleta para descobrir quem está desviando do próprio macro. Desvio acumulado e marcos em risco só aparecem quando já viraram problema semanal.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-16.md` §8.1: proposta original, impacto 4 × confiança 55% ÷ esforço 2 = 1,1, Core. §6.1: o épico estava em código sem linha de sprint.
- Reforço de 2026-11-27. `openspec/SPRINTS.md:5-21`: `add-season-plan-start-volume` arquivada em 11-26 e `add-season-plan-load-enforcement` em 11-25.
- **Fechamento do épico em 2026-11-30** (`SPRINTS.md:5-13`): tickets 1 a 9 entregues, specs promovidas a canônicas. Resta o ticket 10 (`add-season-plan-replanning`, 0/9).
- Código (verificado em 11-27): `V119__add_season_week_to_plano_semanal.sql` grava `season_week_id` e `target_deviation_pct` em `tb_plano_semanal`. O desvio por semana já está materializado; o rollup é leitura agregada.
- **Ressalva honesta:** nenhum coach do piloto pediu o painel. Em produção (2026-12-11) há apenas 11 planos em 7 atletas, e nenhum com `season_week_id` preenchido que sustente um rollup hoje.

**Eixo North Star.** Escala sem perder personalização (3) + risco e progresso visíveis (4). Compass: **Core**, direções 1 e 3.

**Métrica do momento.** Retenção de coach (renovação da assessoria) e tempo do coach, pelo mecanismo de uma tela substituir N drilldowns antes da revisão semanal.

**ROI: 4 × 65% ÷ 2 = 1,30.** Sem mudança em 2026-12-11. **Stale desde 2026-12-25** (4 semanas; `tb_season_week` segue com 0 linhas).
- Impacto 4: move escala e risco visível para o decisor econômico (o dono), efeito plausível na retenção do contrato.
- Confiança 65%: viabilidade alta (o desvio por semana está gravado desde a V119); demanda continua sem sinal de coach.
- Esforço 2: leitura agregada sobre `tb_plano_semanal` + `tb_season_week`; nenhum modelo novo.

**Porta.** Two-way (leitura agregada).

**Menor teste (≤3 dias).** Com a flag ligada em uma assessoria fundadora, montar o rollup à mão em planilha por 2 semanas e observar se o dono abre antes da revisão semanal e age em cima de 1 atleta.

**Critério de morte.** Dono não abre a planilha em 2 semanas seguidas, ou abre e não age.

**Balde.** Experimentar depois (bloqueada pela flag `season-plan.enabled`, default `false`, e pelo ticket 10 do épico).

---

### 3. Relatório de aderência ao método do coach

**Problema.** O coach não tem como saber onde o motor não fala a língua dele. Ele edita, edita de novo, e a informação de que aquilo é padrão (e não caso isolado) morre na semana. O guardrail da bússola exige que "% aceito sem edição" nunca seja reportado sozinho, sempre pareado com desfecho, e hoje ele não é reportado de forma alguma.

**Evidência.**
- `knowledge/product/strategic-compass.md:93-97`: o log de decisão é Enabler não negociável e "% accepted without edit" nunca é reportado sozinho.
- **Correção de 2026-12-04:** a captura existe. `add-coach-suggestion-decision-audit` (arquivada 2026-10-09) entrega `reviewedBy` + `rejectionReason`; `add-coach-suggestion-edit-delta` (arquivada 2026-10-22) entrega `summaryOriginal` + `editedAt`. `north-star.md:39-40` registra "Decisão do coach: Capturado".
- **Evidência nova de 2026-12-25 (produção):** a única decisão registrada na base é uma rejeição de 24/12 (atleta `19973300`, `reviewed_by` da conta Menthoros, criada em 09/11 e expirada em 16/11) e ela tem `rejection_reason` nulo e `summary_original` nulo. 1 decisão em 43 dias sem sugestão nova, 0 motivo escrito: a base do relatório continua vazia, agora por um caminho que já funciona.
- **Correção de 2026-12-11 (medida em produção):** o dado está capturado **no código** e vazio **na operação**. `tb_sugestao_coach` tem 10 linhas, 0 com `reviewed_by`, 0 com `summary_original`, 9 `PENDING` expiradas, última criada em 12/11. O caminho sugerido como alternativa, `consumed_review_outcome`, está `NOT_CONSUMED` em 11/11 planos porque `tb_revisao_semanal` tem 0 linhas. **Não existe hoje nenhuma base com volume para o relatório.**

**Eixo North Star.** Qualidade das decisões (critério 2). Compass: **Core**, direção 2.

**Métrica do momento.** % de `WeekSuggestion` aceito sem edição pareado com aderência do atleta, por família de treino.

**ROI: 3 × 60% ÷ 2 = 0,90** (era 3 × 70% ÷ 2 = 1,05). Recalculado em 2026-12-11 por correção de premissa, não por reforço. Reforçada em 2026-12-25: a primeira decisão em 43 dias chegou sem motivo escrito, então o denominador do relatório segue zero.
- Impacto 3: melhora a qualidade de decisão do coach sobre o próprio motor, sem link causal direto com retenção.
- Confiança 60% (era 70%): o guardrail e as colunas continuam verificados, mas a base de leitura que dava sentido ao teste está vazia; o valor do relatório passa a depender de as fichas 4 e 10 voltarem a produzir decisão.
- Esforço 2: agregação sobre colunas existentes + uma tela de leitura; sem schema novo.

**Relação com a 4.** Não duplica: a 4 faz a fila produzir decisão; esta lê o agregado depois que existir volume.

**Porta.** Two-way (leitura pura).

**Menor teste (≤3 dias).** **Reescrito em 2026-12-11.** Sobre o que existe hoje, e não sobre a fila: exportar os 5 registros de `tb_planned_workout_post_approval_edit` (snapshot antes/depois) e as 8 aprovações de plano com `origemAprovacao = COACH`, montar à mão a tabela "o que o coach mudou e em que direção" e mostrar a ele. Se ele nomear um padrão com 5 registros, o relatório paga antes de a fila voltar. Se precisar de mais volume, o teste espera a 4.

**Critério de morte.** O coach olha a tabela e não reconhece nenhum padrão ("edito caso a caso") em 2 de 3 leituras: o delta não é método, é ruído.

**Balde.** Fazer em seguida.

---

### 4. Fila de decisão que funciona (expirada não queima a vaga)

**Problema.** O gerador de sugestões trata sugestão expirada como decisão pendente. Cada par atleta/tipo queima a vaga na primeira sugestão e nunca gera outra, e a sugestão vencida não aparece para o coach decidir. Resultado medido: **o loop "a IA aponta, o treinador decide com delta" nunca aconteceu em produção**, e o guardrail da bússola ("every week without it is lost moat data") está violado desde 12/11/2026. Quando a fila voltar a gerar, o segundo defeito aparece: a rejeitada volta igual no ciclo seguinte, porque o `rejectionReason` que o coach digitou nunca é lido.

**Evidência.**
- **Medição em produção (2026-12-11, leitura):** `tb_sugestao_coach` com 10 linhas, 9 `PENDING` e todas com `expires_at` no passado, 1 `APPROVED` de 04/10, 0 com `reviewed_by`, 0 com `summary_original`, última criada em 12/11. 29 dias sem sugestão nova.
- `20-Engineering/Technical-Debt/Bug - Fila de Sugestoes da IA Travada (2026-12-02)`: medição original de 02/12 com os mesmos números, `status: open`.
- **Reverificação de 2026-12-18:** 13 planos (era 11), ainda 9 `PENDING` expiradas, 0 `reviewed_by`, 0 `summary_original`, última sugestão criada em 12/11. O estado de 12-11 persiste; nada mudou no código.
- **Medição de 2026-12-25 — a primeira decisão em 43 dias confirma o defeito em vez de refutá-lo:** 10 linhas, 8 `PENDING` (todas expiradas), 1 `APPROVED` de 04/10 e **1 `REJECTED` em 24/12** (`reviewed_by` = conta Menthoros), criada em 09/11 e expirada em 16/11, com `rejection_reason` nulo. `SugestaoCoachRepository` transita `PENDING → REJECTED` sem checar `expiresAt`, então o caminho **por id** funciona; a listagem filtra `expiresAt > :agora` e a geração continua parada. 16 planos (era 13), 0 revisões, 43 dias sem sugestão nova; ficou pendente saber se a rejeição de 24/12 foi teste do founder.
- Código (verificado hoje, `develop` d4ae47d3): `jobs/SugestaoCoachGeneratorJob.java:126` checa `existsByAtletaIdAndTipoAndStatus(atletaId, tipo, PENDING)` **sem filtrar `expiresAt`** e grava `expiresAt = agora + 7 dias`; `enums/StatusSugestao.java` tem só `PENDING`, `APPROVED`, `REJECTED` (sem estado `EXPIRED`); `repository/SugestaoCoachRepository.java:64` filtra `expiresAt > :agora`, então a expirada não chega ao coach. `rejectionReason` é gravado e não é lido por nenhum gerador ou filtro.
- `openspec/SPRINTS.md` e `openspec/changes/` **não têm** nenhuma change para isso: está órfão desde 12/02.
- `knowledge/product/strategic-compass.md:93-96`: log de decisão é Enabler não negociável.

**Eixo North Star.** Tempo do coach (1) e qualidade de decisão (2). Compass: **Enabler** de toda a direção 2 (o copiloto que aprende o coach).

**Métrica do momento.** % aceito sem edição (hoje inexistente) e minutos de revisão por atleta. Mecanismo: sem fila viva não há decisão, e sem decisão não há delta para o motor aprender.

**ROI: 4 × 90% ÷ 2 = 1,80** (era 3 × 65% ÷ 2 = 0,98 em 2026-12-04). Reforçada em 2026-12-11 e de novo em 2026-12-25: a primeira decisão em 43 dias só existiu pelo caminho por id, que a fila não descobre.
- Impacto 4 (era 3): subiu porque a falha não é ruído de fila, é a ausência do único mecanismo que produz o delta; não é 5 porque não move retenção sozinha.
- Confiança 90% (era 65%): medida em produção hoje, código lido hoje no HEAD, causa raiz documentada com índice e constraint. A magnitude da repetição de rejeitadas segue não medida, porque não há rejeição nenhuma.
- Esforço 2: `EXPIRED` no enum + migração da constraint + passo de expiração no job (opção B do bug report). A opção A (marcar como `REJECTED`) é XS e corrompe o histórico de rejeição; não recomendo.

**Porta.** Two-way na regra de supressão; one-way na migração do enum (migração de constraint, sem perda de dado).

**Menor teste (≤3 dias).** Não precisa de teste de hipótese: a falha é medida e a correção é conhecida. O teste é operacional, em `develop`: rodar o job, confirmar que a primeira sugestão nova aparece para o coach e que aprovar/rejeitar grava `reviewed_by`. Depois, com 2 semanas de fila viva, medir quantas rejeitadas reaparecem em 14 dias e o que o coach faz na segunda vez.

**Critério de morte.** Não se aplica à correção (é defeito, não hipótese). O critério de morte vale para a supressão de rejeitadas: menos de 10% das rejeitadas reaparecem em 14 dias, ou o coach aprova na segunda vez na maioria dos casos, e a supressão não se constrói.

**Balde.** Fazer agora.

**Nota de roteamento.** É correção de defeito, não feature. Se o founder preferir, vai direto para a fila de dívida técnica; está no radar porque invalida o teste da 3 e a métrica da 1.

---

### 5. "Revisado pelo seu treinador" no treino do atleta

**Problema.** O atleta recebe o plano como se fosse do app. O trabalho do coach que aprovou e ajustou aquela semana não aparece em lugar nenhum do lado dele. A bússola manda tornar o valor do coach visível e assinado (direção 4), e o dado de quem aprovou já existe.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-30.md` §8.2: proposta, ROI 3 × 60% ÷ 2 = 0,90, Core, direção 4, tamanho XS.
- Código (verificado em 12-04): `entity/PlanoSemanal.java:87-88` tem `origemAprovacao` com enum `OrigemAprovacao { COACH, AUTO_CONFIANCA_ALTA }`, criado para distinguir "revisão manual do coach" de "auto-approve de confiança".
- **Confirmado em produção (2026-12-11):** 8 dos 11 planos têm `origem_aprovacao = COACH`, 3 `NULL`. O selo tem dado real para ler.
- **Reverificado em 2026-12-25:** 10 de 16 planos `COACH` (era 8 de 13). Não conta como reforço: a condição já estava verificada e nenhum coach ou atleta pediu.
- **Ressalva honesta:** `PlanoSemanal` não tem `revisadoPor` nem `revisadoEm`. O selo pode dizer "revisado pelo seu treinador" contra "gerado automaticamente", mas não pode dizer quando nem por quem, e o "N ajustes" não é calculável hoje.

**Eixo North Star.** Risco e progresso visíveis (critério 4). Compass: **Core**, direção 4.

**Métrica do momento.** Retenção de atleta, pelo mecanismo de o atleta atribuir a semana a uma pessoa e não ao aplicativo.

**ROI: 3 × 60% ÷ 2 = 0,90.** Sem mudança em 2026-12-11 (a confirmação em produção era pré-condição já verificada no código; não conta como reforço).
- Impacto 3: melhora a percepção de valor de uma persona, sem link causal medido com retenção.
- Confiança 60%: campo verificado e 8/11 planos com `COACH`; nenhum atleta ou coach pediu, e nenhum dado mostra que o atleta hoje atribui o plano ao app.
- Esforço 2: expor `origemAprovacao` no DTO do plano + selo no card do atleta, dois repos, sem schema.

**Porta.** Two-way (campo de leitura; remover o selo não muda o dado).

**Menor teste (≤3 dias).** Numa fundadora, o coach envia ao atleta a diferença entre "plano gerado" e "plano revisado pelo seu treinador" por mensagem, e observamos em 1 semana se o atleta reage e se o coach usa isso como argumento de renovação.

**Critério de morte.** Em 2 semanas, nem o coach nem o atleta citam o selo espontaneamente: o valor não é percebido.

**Balde.** Fazer em seguida.

---

### 6. Fidelidade por etapa (planejado × executado)

**Problema.** A aderência é medida por treino, não por prescrição. O atleta que faz o aquecimento e pula os tiros aparece como "feito". O coach decide a semana seguinte sobre um "feito" que esconde a parte que importava, e o motor aprende com o mesmo sinal falso.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-30.md` §8.1: proposta, ROI 4 × 65% ÷ 3 = 0,87, Core, direção 3, tamanho S.
- Código (verificado em 12-04): `entity/EtapaRealizada.java:36-37` tem `@JoinColumn(name = "etapa_planejada_id")` para `EtapaTreino`, FK opcional já ligando realizado a planejado por etapa. `EtapaRealizadaResumo` só alimenta o texto das skills de análise.
- `knowledge/product/strategic-compass.md` §3, direção 3: "block-level comparison from fine-grained data".
- Contexto, não reforço: `openspec/changes/add-activity-time-series` (2/14, bloqueada) é série temporal para o card Curva.
- **Medição de 2026-12-25 (corrige premissa, derruba o ROI):** em produção, das **599 linhas de `tb_etapa_realizada` nenhuma tem `etapa_planejada_id`** preenchido, e dos **77 treinos realizados 68 não têm `treino_planejado_id`** (57 `NO_CANDIDATES`, 5 `ORPHANED`, 1 `AMBIGUO`). O `NO_CANDIDATES` é ausência de plano cobrindo a data, não falha de reconciliação. Ou seja: a FK existe e não é populada, e a comparação por etapa não tem par para comparar — a ficha precisa do casamento construído **e** de plano vivo. `fix-athlete-partial-execution` (em produção desde 12-24) dá a fração no treino, não na etapa.

**Eixo North Star.** Qualidade das decisões (2) e risco e progresso visíveis (4). Compass: **Core**, direção 3.

**Métrica do momento.** % aceito sem edição (o motor passa a aprender sobre o que foi executado) e minutos de revisão por atleta.

**ROI: 4 × 55% ÷ 3 = 0,73** (era 4 × 65% ÷ 3 = 0,87 em 2026-12-04). Recalculada em 2026-12-25 pela medição: o par planejado não existe em 68 de 77 realizados.
- Impacto 4: alimenta direto a direção 3 e melhora o insumo do copiloto; não é 5 porque o efeito na retenção é indireto.
- Confiança 55% (era 65%): o modelo existe (FK `etapa_planejada_id`), mas a medição de hoje mostra que a ligação nunca acontece e que 88% dos treinos não têm planejado no dia — sem o loop fechado, não há amostra para o teste.
- Esforço 3: feature nova sobre modelo existente (casamento etapa planejada × realizada, tolerância por tipo, leitura no perfil e na fila).

**Porta.** Two-way (leitura; nenhuma escrita nova).

**Menor teste (≤3 dias).** Numa fundadora, comparar em 10 treinos intervalados "treino feito" contra "etapas prescritas executadas" numa planilha, e mostrar ao coach: ele muda a decisão da semana em pelo menos 1 dos 10? **Atenção:** em produção há 58 treinos realizados em 2 atletas (2026-12-11), então a amostra de 10 intervalados pode não existir hoje. Se não existir, o teste espera volume.

**Critério de morte.** Em 10 treinos, a divergência só aparece em casos que o coach já sabia por outro caminho.

**Balde.** Fazer em seguida.

---

### 8. Atleta sem canal de ingestão na fila de atenção

**Problema.** O treinador não sabe quais atletas estão cegos no sistema. Atleta com canal `MANUAL` (ou Garmin não conectado) não tem atividade ingerida, logo não tem métrica diária, logo não entra no loop de progresso. E a fila de atenção, em vez de dizer "este atleta não tem canal", entrega `INATIVIDADE` e `ADERENCIA`: o coach lê "sumiu" quando o problema é de canal.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-09.md` §8.1 (fora da caixa), ROI 1,2 estimado.
- `knowledge/product/strategic-compass.md:76` (guardrail de dados): o onboarding deve empurrar watch direto → intervals.icu "and flag stub-only athletes to the coach".
- Código (`develop`, 2026-12-11): `enums/MotivoAtencao.java` traz 8 motivos (DOR_RECORRENTE, FADIGA, PROVA_ATLETA, SOBRECARGA, SEM_PLANO, ADERENCIA, INATIVIDADE, ZONAS_VENCIDAS) e nenhum cobre ausência de canal; `CanalIntegracao` já persiste `MANUAL`/`INTERVALS_ICU`/`GARMIN`.
- **Contraevidência decisiva, encontrada em 2026-12-04:** `openspec/changes/add-attention-reason-sem-sincronizacao/proposal.md` cria `MotivoAtencao.SEM_SINCRONIZACAO` **apenas** para atleta com saúde `COM_ERRO`, e registra a decisão do founder: "`OK` e `SEM_INTEGRACAO` seguem como `INATIVIDADE` (atleta só manual fica como hoje)".
- **Medição nova de 2026-12-11, que quantifica a dor:** 10 atletas, 58 treinos realizados por apenas 2 atletas, 74 linhas de `tb_metricas_diarias`, 6 de 58 treinos com feedback preenchido, 2 de 10 atletas com prova futura. O cano está vazio e é a raiz do resto: sem ingestão não há PMC, não há sinal de dor (0 treinos com `nivel_dor`), não há fidelidade.
- A decisão vigente não é afetada por essa medição: o mecanismo bloqueado continua bloqueado, e o resíduo vivo segue em `import-atletas-csv` (zumbi) e no onboarding, como o próprio critério de morte desta ficha já dizia.

**Eixo North Star.** Risco e progresso visíveis (critério 4). Compass: **Core**, direção 1. O problema é Core; o mecanismo escolhido aqui é que está bloqueado.

**Métrica do momento.** Ativação na semana 1 (quantos canais o coach conecta na primeira sessão).

**ROI: 3 × 35% ÷ 2 = 0,53.** Balde e ROI mantidos em 2026-12-11; a medição reforça a dor, não o mecanismo. **Stale desde 2026-12-25.**
- Impacto 3: o sinal ainda mente, mas o efeito na retenção via fila depende de reabrir uma decisão do founder.
- Confiança 35%: há evidência explícita **contra** o mecanismo proposto.
- Esforço 2: reusa `SinalAtencao`/`CoachAttentionSignalEvaluator` e `CanalIntegracao`.

**Porta.** Two-way.

**Menor teste (≤3 dias).** Rodar a query manual de atletas cujo último registro veio por canal manual ou por nenhum nas últimas 4 semanas e mandar a lista ao fundador de uma assessoria fundadora. Medir se ele age na semana.

**Critério de morte.** A lista é enviada e o coach não age em 2 semanas, ou age mas pelo onboarding e não pela fila.

**Balde.** Não fazer agora (decisão vigente do founder no item vizinho).

---

### 9. Plano-modelo por coorte (replicar a semana aprovada)

**Problema.** Numa assessoria de 10 a 50 atletas, vários compartilham objetivo e fase. O coach revisa 12 planos semana a semana, um por um, e a maior parte das decisões é a mesma nos 12. O tempo dele por atleta não cai porque cada atleta é um ciclo de revisão independente.

**Evidência.**
- Transplante de mercado adjacente: no software de personal trainer, o mecanismo de escala é o **programa mestre** ("once a program exists as a Master Program template, every new client with a matching goal profile gets subscribed to it in a few clicks... you're maintaining three programs, not writing 30"): `https://trainerize.com/blog/personal-trainer-client-management-software`, leitura 2026-11-27.
- Interno: `coach-batch-plan-generation` gera N planos, mas cada um é revisado individualmente; o épico de temporada dá `target_tss` comparável por semana.
- **Hipótese declarada:** nenhum coach do piloto pediu isso. Em produção há 7 atletas com plano (2026-12-11), então a coorte homogênea que a candidata pressupõe ainda não existe na amostra.

**Eixo North Star.** Escala sem perder personalização (3) e tempo do coach (1). Compass: **Core**, direções 1 e 3.

**Métrica do momento.** Minutos de revisão por atleta por semana, com aderência igual ou melhor.

**ROI: 4 × 50% ÷ 4 = 0,50.** Sem mudança em 2026-12-11. **Stale desde 2026-12-25.**
- Impacto 4: ataca direto a métrica do North Star em assessorias com coorte homogênea; não é 5 porque depende de a coorte existir no piloto.
- Confiança 50%: analogia de mercado sólida e documentada, sem validação interna.
- Esforço 4: novo modelo de dados (modelo → assinatura → desvio) e mudança no caminho de geração; com um engenheiro, trava semanas.

**Porta.** One-way (modelo de dados novo e vínculo plano ↔ coorte).

**Menor teste (≤3 dias).** Simulação manual com uma assessoria fundadora: o coach aponta 5 atletas com o mesmo objetivo e a mesma semana de carga; entregamos uma única semana revisada para os 5 copiarem à mão e medimos o tempo economizado e quantas exceções ele abriu individualmente.

**Critério de morte.** Menos de 30% de tempo economizado, ou mais de 2 exceções por coorte de 5.

**Balde.** Experimentar depois.

---

### 10. Revisão semanal que nunca nasce em produção

**Problema.** A revisão semanal é o artefato da decisão semanal do coach, e é dela que sai o delta do plano (`ConsumedReviewOutcome`: `NO_ADJUSTMENT`, `ADJUSTED`, `PLAN_REJECTED`). Em produção ela não existe: 9 planos foram encerrados pelo caminho automático e `tb_revisao_semanal` tem **0 linhas**. Sem revisão, o desfecho do plano nunca resolve (`consumed_review_outcome` = `NOT_CONSUMED` em 11/11) e a única leitura de método do coach que não depende da fila de sugestões fica vazia.

**Evidência.**
- **Medição em produção (2026-12-11, leitura):** `tb_revisao_semanal` = 0 linhas; `tb_plano_semanal` = 11 planos, 10 `CONCLUIDO`, 9 com `origem_encerramento = AUTOMATICO` (semanas encerradas entre 13/09 e 15/11), 11 com `consumed_review_id` nulo e `consumed_review_outcome = NOT_CONSUMED`.
- Código (`develop` d4ae47d3): `EncerramentoSemanaServiceImpl:156` publica `SemanaEncerradaEvent` quando `fechouAgora || !perdidos.isEmpty()`; `RevisaoSemanalListener` escuta em `AFTER_COMMIT` e **engole a exceção** com `log.warn`, sem reconciliação ("falha aqui deixa a revisão ausente até o próximo encerramento do mesmo plano"). O gerador é idempotente (insert-if-absent).
- **Reverificação de 2026-12-18:** `tb_revisao_semanal` continua com 0 linhas, com 13 planos (era 11); `consumed_review_outcome` segue `NOT_CONSUMED`; 9 `CONCLUIDO`/`AUTOMATICO`.
- **Reverificação de 2026-12-25:** 0 linhas com 16 planos (5 abertos, 10 encerrados `AUTOMATICO`, **1 `ON_DEMAND`**) e `NOT_CONSUMED` em 16/16. O encerramento sob demanda também não gerou revisão, e os fixes de 12-20 a 12-24 estão em produção (V126/V127) sem efeito neste caminho.
- `openspec/SPRINTS.md:2779-2781`: as três fatias de `add-weekly-review-*` estão entregues e arquivadas em 2026-07. Nenhuma change aberta cobre o fato de não rodarem em produção.
- Consequência registrada no próprio código: `ConsumedReviewOutcomeResolver` devolve `NO_COACH_IN_LOOP`/`NOT_CONSUMED` sem revisão, então o sinal de método do coach nunca tem denominador.

**Eixo North Star.** Qualidade das decisões (2) e tempo do coach (1). Compass: **Enabler** da direção 2 (o delta do plano é a metade do moat que não depende de sugestão).

**Métrica do momento.** % de planos aprovados sem ajuste (pareado com aderência), pelo mecanismo de a revisão semanal passar a existir e a registrar o desfecho de quem aprovou.

**ROI: 4 × 90% ÷ 2 = 1,80** (nova).
- Impacto 4: é a metade do log de decisão que a bússola chama de não negociável; não é 5 porque não move retenção por si só.
- Confiança 90%: 9 encerramentos automáticos e 0 revisões é medição, não inferência; o código confirma que a falha é engolida e que não há reconciliação. A causa raiz ainda não é conhecida (três hipóteses: exceção engolida, guarda que retorna cedo, ou planos encerrados antes do listener existir), e é isso que o teste resolve.
- Esforço 2: investigar (uma linha de log em produção já diz qual das três é) + corrigir + reconciliar os planos já encerrados; sem schema novo.

**Porta.** Two-way (geração idempotente; reprocessar não duplica).

**Menor teste (≤3 dias).** Ler `log.warn("[revisao-semanal] falha ao gerar revisão do plano ...")` no ambiente de produção para os 9 planos encerrados. Uma linha responde qual das três hipóteses é a causa. Se o log estiver limpo, rodar `gerarNoEncerramento` manualmente em um plano `CONCLUIDO` de `develop` e ver se a linha nasce.

**Critério de morte.** A revisão nasce quando forçada e o coach não a abre em 2 semanas: o problema não era a geração, era o valor. Aí a candidata morre e o que sobra é a 3.

**Balde.** Fazer agora.

**Nota de roteamento.** Como a 4: é correção de defeito. Está no radar porque é a condição da 3 e porque cada semana sem ela é uma semana de delta perdida.

---

### 11. Teto de sessão ancorado no longão de 30 dias

**Problema.** O produto avisa sobrecarga pela régua semanal (TSS do plano, ACWR), e a evidência mais forte de 2026 diz que a régua semanal não é a que precede lesão. O que precede é a **sessão isolada** comparada ao treino mais longo do próprio atleta nos últimos 30 dias. Hoje nenhum sinal da fila olha a sessão: o atleta que dobra o longão sem estourar o TSS da semana não aparece em lugar nenhum, e o coach só descobre na lesão.

**Evidência.**
- `BJSM 2025;59:1203-1210` (via `/knowledge/menthoros-vault/60-Growth/Trends/2026-12-07.md`, tema 3): coorte prospectiva de **5.205 corredores de 87 países**, 18 meses, 588 mil sessões, >35% com lesão autorreportada. Pico de sessão contra o treino mais longo dos 30 dias anteriores: +10 a 30% eleva a taxa em **64%** (HRR 1,64); +30 a 100%, em **52%** (1,52); mais que dobrar, em **128%** (2,28). ACWR e variação semana a semana: **sem associação clara**. Limite da fonte: observacional, lesão autorreportada, sem intervenção.
- Código (`develop` d4ae47d3): `CoachAttentionSignalEvaluator.avaliarSobrecarga` deriva de flags do plano (`PlanoMetaDados.alertaSobrecarga`, `alertaNecessitaDescanso`, `alertaRampAlto`, `alertaDiasConsecutivos`), todos de semana. `MotivoAtencao` não tem motivo de sessão. `SkeletonComplianceChecker.checarTetoDeLongo` usa teto de **40% do TSS semanal**, que é distribuição, não histórico do atleta; `LONGAO_DIVERGENTE_DA_TEMPORADA` compara com o alvo da temporada (±15%), não com o que o atleta já correu.
- Dado que já existe: `tb_treino_realizado` (58 sessões em produção, `distancia_km` e `duracao_min`) e `PerfilOnboardingAtleta.maiorTreinoRecenteKm`, que já guarda o maior treino recente declarado no onboarding e não é usado por nenhum sinal.
- **Viabilidade medida hoje:** aplicando a regra sobre os 58 treinos de produção, 2 de 56 sessões com janela válida passaram de 120% do teto de 30 dias e 1 passou de 130%. A regra roda em SQL hoje, sem código.
- Urgência competitiva: MyAlbatross vende "injury prevention" com o GSI (30+ variáveis, incluindo sessões ainda não executadas): `https://www.myalbatross.ai/en/blog/best-ai-tools-running-coaches-2026/`, leitura 2026-12-11. Caixa-preta contra um mecanismo que a literatura sustenta é a nossa vantagem, não o contrário.

**Eixo North Star.** Risco e progresso visíveis (4) e qualidade de decisão (2). Compass: **Core**, direções 1 (exception-first) e 3 (fidelidade planejado × executado).

**Métrica do momento.** Retenção de atleta (menos lesão, menos interrupção) e % aceito sem edição no tipo LONGO, pelo mecanismo de o coach ver antes a sessão que foge do histórico do próprio atleta.

**ROI: 4 × 65% ÷ 2 = 1,30** (nova).
- Impacto 4: ataca a causa de interrupção mais citada (lesão) com um sinal que ninguém no mercado brasileiro mostra; não é 5 porque o efeito na retenção é indireto e o piloto não tem amostra para provar.
- Confiança 65%: evidência externa forte (5.205 corredores, peer-reviewed) e viabilidade de dados verificada hoje; a validação interna é impossível no piloto (58 sessões, 2 atletas, 0 dor registrada), e é por isso que não passa de 65%.
- Esforço 2: função pura sobre `tb_treino_realizado` + um `MotivoAtencao` novo, reusando `CoachAttentionSignalEvaluator`; sem modelo novo.

**Guardrail.** O sinal é descritivo ("esta sessão é 38% maior que a sua maior sessão dos últimos 30 dias"), o coach decide, e a sugestão leva o "por quê". Nada de "prevê lesão": a literatura mede associação em coorte, não predição individual.

**Porta.** Two-way (sinal novo sobre dado existente; desligar o motivo não perde dado).

**Menor teste (≤3 dias).** Já rodou parcialmente hoje: sobre os 58 treinos de produção, listar as sessões acima de 120% do teto de 30 dias e cruzar com `tb_treino_realizado_sensacao` (dor) e `nivel_dor`. O teste completo precisa de coorte: pedir a uma assessoria fundadora os últimos 3 meses de treinos e ver quantas dores relatadas foram precedidas por uma sessão acima do teto. Custa planilha, não código.

**Critério de morte.** Na coorte da fundadora, nenhuma dor relatada é precedida por sessão acima do teto em 3 meses, ou o coach recebe a lista e não muda nenhuma prescrição em 2 semanas.

**Balde.** Fazer em seguida.

---

### 12. Prova sem resultado fechado (o dia da prova não fecha a prova)

**Problema.** A prova do atleta só fecha resultado se existir um treino `PROVA` na semana e um realizado vinculado a ele. Quando a prova está no calendário e não no plano, o atleta corre, o relógio entrega a atividade, e a prova continua "não realizada" para sempre. O treinador vê a prova em aberto e decide a semana seguinte sem o resultado; e a fonte mais confiável de limiar do produto (limiar por prova, `infer-threshold-from-race-result`) nunca roda, porque exige `foiRealizada = true`.

**Evidência.**
- **Medição em produção (2026-12-18, leitura):** 6 provas cadastradas, **0 com `foi_realizada = true`**, `tempo_prova` nulo em todas. Só **1 das 6** tem treino `PROVA` no plano (a de 20/12, `PENDENTE`). A prova "Venus" (10 km, 29/11, atleta `38629a37`) tem, no dia exato, um realizado de **10,031 km em 51:38** (`46ec6361`, fonte `GARMIN`, `tipo_treino = CONTINUO`, `treino_planejado_id` nulo). Nenhum treino `PROVA` existe para essa prova em nenhuma semana do plano. Causa provável (não investigada): a prova foi cadastrada depois da geração da semana.
- Código (`develop` 20fa9c7f, lido hoje): `services/plano/ProvaResultadoSyncer.aoVincular` só fecha a prova quando recebe um `TreinoPlanejado` do tipo `PROVA` com `Prova` vinculada, e copia apenas `duracaoMin` (não a distância do realizado). `repository/ProvaRepository.findProvasRealizadasRecentes` exige `p.foiRealizada = true AND p.tempoRealizado IS NOT NULL`, então `ThresholdInferenceService.inferirPaceLimiarDeProva` (lido hoje) não tem entrada.
- `knowledge/product/strategic-compass.md` §3, direção 3: fidelidade planejado × executado; a prova é o ponto onde o realizado tem mais valor.
- **Vizinho, não duplicata:** o Radar do `SPRINTS.md` tem "Upload `.fit` e Strava passarem pela reconciliação (vincular `TreinoPlanejado`)" (cortada em 2026-08-27). Mesmo assim o caso de hoje não seria resolvido por aquilo: aqui **não existe treino planejado para vincular**.
- Mecanismo de mercado adjacente: plataformas de resistência plotam o upload automaticamente contra o planejado (`https://rundreamachieve.com/trainingpeaks-review/`, leitura 2026-12-18). O que falta aqui é o passo coach-in-the-loop: dizer "esta atividade é a prova?".
- Tendência do vault (`60-Growth/Trends/2026-12-14.md`, tema 2): percurso de 10 km marcando 10,76 km no relógio. Reforça o guardrail de exibir as duas distâncias quando divergirem (ver abaixo).
- **Reverificação de 2026-12-25:** 6 provas, 0 `foi_realizada`; 5 com data passada, e só a Venus tem atividade compatível. O único treino `PROVA` da base (20/12, `10k`, atleta `75b4db7a`) está `PERDIDO` e não tem realizado — não é segundo caso do mecanismo. `fix-prova-treino-somente-leitura`, em produção desde 12-24, regula a edição do treino da prova, não o fechamento do resultado.

**Eixo North Star.** Qualidade das decisões (critério 2) e risco e progresso visíveis (4). Compass: **Core**, direção 3.

**Métrica do momento.** % de provas com data passada e resultado fechado (hoje 0/6), pelo mecanismo de a prova fechar sem depender de o treino da prova ter sido planejado.

**ROI: 3 × 60% ÷ 2 = 0,90** (nova).
- Impacto 3: melhora o insumo de decisão (limiar, previsão, próxima temporada), sem link causal direto com retenção; não é 4 porque prova é evento raro e hoje há um caso real.
- Confiança 60%: o buraco é medição (0/6 provas realizadas, 1 caso com tempo e distância no banco); o ganho é hipótese com um caso.
- Esforço 2: regra sobre data e distância (realizado do dia da prova) + confirmação do coach reusando `ProvaResultadoSyncer`; sem schema novo.

**Guardrail.** Quem confirma é o coach (ou o atleta, no card da prova), uma vez. Ao fechar, mostrar `distanciaKm` do realizado contra a da prova quando divergirem >3% — não usar o tempo para limiar sem isso.

**Porta.** Two-way (fechar um resultado é escrita reversível; o vínculo pode ser refeito para outro realizado, `ProvaResultadoSyncer` já é idempotente).

**Menor teste (≤3 dias).** Query em produção: para cada prova com data passada, listar realizados do atleta entre 1 dia antes e 1 dia depois com distância ≥ 90% da prova. Hoje retorna 1 linha (10,031 km, 29/11). Mandar ao coach: "é a prova Venus?" e medir se ele confirma e se o resultado entra na decisão da semana. Custa query, não código.

**Critério de morte.** O coach recebe 2 casos e não confirma nenhum, ou confirma e não usa o tempo para nada: o gap é de uso, não de sistema.

**Balde.** Fazer em seguida.

---

### 13. Motivo do ajuste derivado do diff (o delta ganha rótulo sem pedir nada)

**Problema.** O delta do coach está gravado e mudo: 7 edições pós-aprovação em produção, `reason` nulo em 7 de 7, e a única rejeição da base também veio sem motivo. O treinador não foi perguntado de um jeito que respondesse: os 4 chips existem no diálogo e são opcionais, e nenhum dos 7 os tocou. Sem o porquê, o relatório de método (ficha 3) só sabe "mudou", não "mudou porque", e o copiloto não distingue corte de carga de troca de dia.

**Evidência.**
- Medição 2026-12-25: `tb_planned_workout_post_approval_edit` com 7 linhas, `reason` nulo 7/7 (era 5/5 em 12-04). Os snapshots mostram o padrão: 21/12 dois treinos com distância e duração idênticas e só o dia movido (TER→QUA, SEG→TER); 11-06 LONGO 6,0 → 10,2 km; 11-09 FARTLEK 4,7 → 6,0 km (TSS 22 → 29); 08/12 CONTINUO 4,61 → 8,1 km. Dois dos sete são troca pura de dia, inferível sem ambiguidade.
- Código: `menthoros-front` `TreinoEditDialog.tsx:105-110` (MOTIVOS `Dor/lesão`, `Agenda`, `Carga`, `Outro`) e `:288` (`if (aviso && motivo) patch.editReason = motivo`); `menthoros-backend` `TreinoPlanejadoPatchDto.java:59` com `editReason` opcional e `TreinoPlanejadoServiceImpl.java:186` gravando via `PostApprovalEditCoordinator`.
- O mesmo padrão na rejeição: `tb_sugestao_coach.rejection_reason` nulo na única decisão registrada (24/12).

**Eixo North Star.** Qualidade das decisões (2). Compass: **Enabler** da direção 2 (o copiloto que aprende o coach) e da ficha 3.

**Métrica do momento.** % aceito sem edição pareado com aderência, pelo mecanismo de o delta passar a ter categoria — hoje 7 de 7 sem rótulo.

**ROI: 3 × 65% ÷ 1 = 1,95** (nova).
- Impacto 3: melhora a leitura do delta e destrava o relatório da ficha 3; não move retenção por si.
- Confiança 65%: 7/7 nulos medidos hoje, 2 dos 7 são troca de dia (inferência determinística) e a UI dos 4 chips existe; o não validado é o coach reconhecer o rótulo derivado.
- Esforço 1: função pura sobre `snapshot_before`/`snapshot_after` com o enum `WorkoutEditReason` que já existe; sem schema novo se o rótulo for calculado na leitura.

**Porta.** Two-way.

**Menor teste (≤3 dias).** Rodar um script sobre as 7 linhas e derivar o rótulo de cada uma (dia movido → `SCHEDULE`; distância/duração/TSS para cima ou corte → `LOAD`), e mostrar a tabela ao founder: ele reconhece como o que decidiu? Custa script, não código de produto.

**Critério de morte.** Em 3 de 7 ele diz que o rótulo não corresponde ao que fez, ou não reconhece `SCHEDULE` em nenhuma das 2 trocas de dia.

**Balde.** Fazer em seguida.

---

### 14. Aprovar a fila em lote (diff por atleta)

**Problema.** Numa assessoria de 10 a 50 atletas o coach enfrenta N sugestões da mesma família de prescrição na mesma semana, uma por atleta, e cada uma custa um ciclo de revisão inteiro. O ganho de tempo que o North Star mede não escala se toda decisão continua individual.

**Evidência.**
- `artifacts/cpo-weekly/2026-12-21.md` §8.1: proposta, ROI 4 × 55% ÷ 3 = 0,73, Core, direções 1 e 3, tamanho S.
- Distinta da ficha 9 (replica a geração) e da 4 (faz a fila existir): esta agrupa a decisão.
- Precedente: `prd/prd-inbox-inteligente-validacoes-pendentes.md` RF12 previa ação em lote genérica; o PRD foi **arquivado em 2026-11-20** por não ser específico do Menthoros — território conhecido, não spec vigente.
- Bloqueio medido em 2026-12-25: 8 `PENDING`, todas expiradas, 43 dias sem sugestão nova. Não há o que agrupar.

**Eixo North Star.** Tempo do coach (1) e escala sem perder personalização (3). Compass: **Core**, direções 1 e 3.

**Métrica do momento.** Minutos de revisão por atleta por semana, com aderência igual ou melhor.

**ROI: 4 × 55% ÷ 3 = 0,73** (nova).
- Impacto 4: ataca direto a métrica do North Star; não é 5 porque depende de a fila voltar a produzir.
- Confiança 55%: analogia de mercado adjacente (revisão em bloco é padrão em fila de aprovação), sem validação interna e sem a fila viva.
- Esforço 3: agrupamento por família, diff por atleta e decisão em lote sobre `WeekSuggestion`; sem schema novo.

**Porta.** Two-way.

**Menor teste (≤3 dias).** **Não testável hoje** — depende das fichas 4 e 10. Com 2 semanas de fila viva: agrupar à mão as sugestões por família e comparar tempo de revisão em bloco contra individual, com o coach de uma fundadora.

**Critério de morte.** Com fila viva, o lote não economiza 30% do tempo ou o coach continua abrindo uma a uma.

**Balde.** Experimentar depois (bloqueada pelas fichas 4 e 10).

---

### 15. "Por que este treino" ao atleta (justificativa assinada pelo coach)

**Problema.** O atleta recebe o treino sem o porquê. A justificativa que o motor escreve (`justificativa_ia`) só é lida pelo treinador; o treino chega ao atleta como se viesse do aplicativo. A direção 4 pede valor visível e assinado, e o insumo existe.

**Evidência.**
- `artifacts/cpo-weekly/2026-12-21.md` §8.2: proposta, ROI 3 × 50% ÷ 2 = 0,75, Core, direção 4, tamanho XS.
- Medição 2026-12-25: `tb_treino_planejado` 54 linhas, **51 com `justificativa_ia` preenchida** (43 a 151 caracteres; exemplo: "Treino leve para reintroduzir corrida e construir base aeróbica."), sem consumo pelo lado do atleta.
- Distinta da ficha 5: aquela é selo de autoria, esta é o racional. Empilhar as duas é decisão do founder.

**Eixo North Star.** Risco e progresso visíveis (4). Compass: **Core**, direção 4.

**Métrica do momento.** Retenção de atleta, pelo mecanismo de o atleta entender a razão do treino e atribuí-la a uma pessoa.

**ROI: 3 × 50% ÷ 2 = 0,75** (nova).
- Impacto 3: valor percebido na ponta, sem link causal medido com retenção.
- Confiança 50%: o campo existe e está preenchido em 51 de 54, mas é texto do motor e não do coach; nenhum atleta pediu.
- Esforço 2: expor `justificativaIa` no DTO do treino do atleta + um bloco no card; dois repos, sem schema.

**Guardrail.** A linha só é assinada pelo coach quando a semana foi aprovada por ele (`origemAprovacao = COACH`, 10/16 planos). Sem isso, é o aplicativo falando com o atleta.

**Porta.** Two-way.

**Menor teste (≤3 dias).** Mandar por mensagem a justificativa de 2 treinos da semana a um atleta de fundadora ativa e ver em 1 semana se ele comenta ou se o coach a cita como argumento.

**Critério de morte.** Em 2 semanas nenhum atleta nem treinador cita a justificativa: o atleta não lê racional.

**Balde.** Experimentar depois.

---

## Ficaram de fora em 2026-12-25 (não pontuadas como novas)

**Avaliadas e descartadas em 2026-12-25:**
- **Atleta treinando sem plano no dia** (68 de 77 realizados sem `treino_planejado_id`, 57 deles `NO_CANDIDATES`): o mecanismo já existe — `MotivoAtencao.SEM_PLANO` (35, ALTA) é avaliado em `CoachAttentionSignalEvaluator.avaliarSemPlano` e `SugestaoCoachGeneratorJob:67` mapeia `SEM_PLANO → NEW_PLAN`. É sintoma do loop, não candidata: entra como evidência das fichas 4 e 10.
- **Sinal de abandono do coach** (12-14 §8.1, 4 × 55% ÷ 2 = 1,10): segue sem eixo North Star — é ativação de conta. Mesma conclusão de 12-18.
- **Painel "tempo economizado"** (12-14 §8.2, 0,60): consumidor das fichas 1, 4 e 10, todas vazias em produção.
- **Canal de retorno do treinador (email de decisão pendente)**: `SmtpEmailSender` já existe, custo baixo, mesma falta de eixo.
- **Reserva de treino do Athletica** ("how close an athlete is to their best during a session", `https://athletica.ai/blog/athletica-for-coaches-december-2026`, leitura 2026-12-25): mede se a sessão entregou o estímulo prescrito; método publicado (`EJSS 2026`) e já em plataforma concorrente — parity, não diferenciação, e esforço 4 sobre um dado que aqui existe só em 2 atletas. Fica como leitura de concorrência: a Atletica anunciou para 2027 exatamente "automation: the parts of a coach's week a machine can carry".

**Fontes vazias nesta semana:** Fonte 5 (`13-Reviews/Weekly/2026-W52.md`, pergunta 5): "Existe algo que deveria virar Discovery? — **Não**" (7ª semana seguida). Fonte 6 (`60-Growth/Trends/2026-12-21.md`): "**Sem dor operacional nesta edição**".

**Fontes 3 e 4:** a fonte 3 (alavanca do delta) gerou a ficha 13 — primeiro uso possível do histórico de decisão, com 7 edições e snapshot em produção. A fonte 4 entrou como leitura de concorrência, não como candidata própria.

## Ficaram de fora em 2026-12-18 (não pontuadas como novas)

**Avaliadas e descartadas em 2026-12-18:**
- **Sinal de abandono do coach** (`artifacts/cpo-weekly/2026-12-14.md` §8.1, 4 × 55% ÷ 2 = 1,10): a medição de hoje dá a dor (3 das 4 contas `TECNICO` com `ultimo_acesso` no dia da entrada, 0 treino realizado), mas **não tem eixo North Star**: é ativação de conta, não tempo, decisão, escala ou risco do atleta. A superfície é relatório do founder (ops), a mesma conclusão de "leitura de ativação da turma fundadora" em 12-11. E o dado não distingue assessoria que abandonou de conta de teste. Foi para a decisão 2.
- **Painel "tempo economizado" para o coach** (`artifacts/cpo-weekly/2026-12-14.md` §8.2, 3 × 60% ÷ 3 = 0,60): é consumidor das fichas 1, 4 e 10, todas vazias em produção. Reabrir quando houver 4 semanas de decisão registrada.
- **Canal de retorno do treinador (aviso de decisão pendente por email)**: `SmtpEmailSender`, `EmailTemplateRenderer` e `EmailProperties` já existem no backend (usados por waitlist e convites), então o custo seria baixo. Cai na mesma falta de eixo: mexe em ativação, não nas quatro direções. Volta com eixo definido pelo founder se a decisão 2 confirmar assessorias reais.
- **Fechar o resultado da prova pela distância realizada**: absorvido como guardrail da ficha 12, não é candidata separada.

**Sem item das fontes 3 e 4 como ideia própria:** a fonte 3 (alavanca do delta) não gerou candidata porque o histórico de decisão tem 0 registros; a fonte 4 entrou como mecanismo na ficha 12 (auto-match do upload ao planejado), não como candidata nova.

## Ficaram de fora em 2026-12-11 (não pontuadas como novas)

**Avaliadas e descartadas em 2026-12-11:**
- **Atleta sem próximo objetivo (transplante do recall odontológico)**: "recall is a scheduled future maintenance visit" e o KPI é o comparecimento (`https://cast-hub.com/dental-practice-revenue/recall-and-hygiene-retention/`, `https://www.curvedental.com/dental-blog/dental-recall-system-the-complete-guide-to-building-one-that-actually-works`, leitura 2026-12-11). Em corrida o equivalente seria "atleta sem prova futura", e a medição de hoje mostra 2 de 10 atletas com prova futura. **Descartada por duplicidade:** o mecanismo já está em `add-retention-radar-lite` (Radar do `SPRINTS.md`, `RISCO_RETENCAO` com fase D1-D120 e lembrete D90, parada em 1/28 desde 2026-07-24). A decisão é retomar aquela change, não criar outra.
- **Check-in semanal disparado pelo coach (transplante do personal training)**: no mercado adjacente o check-in é iniciado pelo profissional, e "automated reminders and notifications cut no-show rates... built-in messaging enable quick check-ins" (`https://coachcatalyst.com/must-have-features-online-personal-training-software-2026`, leitura 2026-12-11, marketing de fornecedor). **Descartada nesta rodada:** a medição de hoje derruba a premissa de fricção do formulário. O card já existe e é bem desenhado (`TodayFeedbackCard.tsx`: RPE de 1 a 10 em um toque, chips de sensação, comentário opcional) e ainda assim só 6 de 58 treinos têm feedback. O problema é canal (o atleta não abre o app), e o produto não tem push (grep `webpush`/`vapid` no backend só acha waitlist). Depende de `add-athlete-coach-messaging` (Sprint 28). ROI estimado se destravasse: 4 × 55% ÷ 3 = 0,73.
- **Edição pós-aprovação como insumo do motor**: 5 registros, `reason` nulo em 5/5, sem padrão (2 reduzem, 3 aumentam). Sem volume não há o que aprender. Volta quando houver 4+ semanas de fila viva.
- **Desvio do próprio atleta na fila (anomalia pessoal)**: `artifacts/cpo-weekly/2026-12-07.md` §8.2, 3 × 50% ÷ 3 = 0,50. Abaixo do corte desta rodada; o eixo (direção 1) já está coberto pela 11 em parte.
- **Fidelidade da semana ao atleta**: `artifacts/cpo-weekly/2026-12-07.md` §8.1, 3 × 55% ÷ 3 = 0,55. Continuação da 6 pelo lado do atleta; empilhar as duas sem evidência não se justifica.

**Mantidas fora de rodadas anteriores:**
- **Relatório de progresso mensal assinado pelo coach** (direção 4, ROI 3 × 55% ÷ 3 = 0,55, *Experimentar depois*): no health coaching o relatório periódico é o mecanismo de renovação ("clients no longer settle for generic encouragement. They demand proof of transformation": `https://dietmastersoftware.com/best-client-progress-tracking-software-for-health-coaches-in-2026/`, leitura 2026-12-04). Em corrida o mês do atleta são treinos soltos. Continuação da 5: construir antes de saber se o selo é percebido empilha duas peças da mesma direção.
- **Carga cega à modalidade** (~0,45): a ingestão rejeita atividade que não é corrida, então o PMC já é só corrida. Somar bike ao TSS de corrida corromperia a métrica. Off-compass (triatlo fora do horizonte).
- **Modelo de lesão por autorrelato** (sem pontuação): já especificado em `add-pain-attention-signal` (mergeado 12-03) e `add-regra-dor-lesao-prompt`. A medição de hoje mostra 0 de 58 treinos com dor registrada: o sinal existe e não tem dado, o que reforça a 8, não esta.
- **Frequência real vs. prescrita** (~0,60): amostra B2C e sobreposição com `ADERENCIA`.
- **Leitura de ativação da turma fundadora** (~1,05): relatório operacional do founder, sem eixo de coach ou atleta. Lugar é o backlog de ops.
- **Chave de modelo por tenant** (~1,05): Enabler de `migrate-openai-retired-models`, decisão dentro daquela change.
- **Push ack do treino ao relógio** (~0,87): em produção há semanas sem sinal de coach.
- **Risco de positive split na prova** (~0,80): sobrepõe `artifacts/race-evaluation-skill.openspec.yaml`.
- **Volume e resumo da semana na visão do atleta**: adiado no inventário do épico de temporada (`SPRINTS.md:5-13`). Já rastreado.

## Arquivadas

- **7. Registro do delta de edição por etapa (o que o coach mudou)** — arquivada em 2026-12-11. **Motivo: premissa refutada.** A ficha (criada 11-21, corrigida 12-04) afirmava que "nenhuma entidade ou tabela registra a edição de `TreinoPlanejado`/`EtapaTreino`". Existe desde 2026-11-04 (commit `90a96331`, `coach-editar-treino-aprovado` D7): `tb_planned_workout_post_approval_edit` com `snapshot_before` e `snapshot_after` em JSONB, `edited_by`, `edited_at` e `reason` (`WorkoutEditReason { PAIN_INJURY, SCHEDULE, LOAD, OTHER }`), gravado por `PostApprovalEditRecorder`. Em produção: 5 linhas, `reason` nulo em 5/5. **O que falta não é instrumentação, é volume e uso.** O uso está na 3 e nas correções 4 e 10; não se reabre como ideia nova.
