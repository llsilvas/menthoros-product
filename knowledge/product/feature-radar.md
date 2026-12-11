# Feature Radar (CPO)

> Fila de candidatas a feature. **Não é roadmap**: o Radar oficial é `openspec/SPRINTS.md` e só o founder escreve nele.
> Pontuação: `ROI = impacto (1–5) × confiança (0–100%) ÷ esforço (1–5)`. Confiança sempre rastreável a evidência; sem evidência, o item é hipótese e a confiança cai para 30%.
> Baldes: Fazer agora / Fazer em seguida / Experimentar depois / Não fazer agora.
> Criado em 2026-11-21 (primeira execução do cron). Última atualização: 2026-12-11.
> A numeração das fichas é **estável** e não segue a ordem da tabela: o artifact e as auditorias semanais citam candidatas por número.

## Leitura da semana (2026-12-11)

Medição em produção nesta execução: **o delta do coach não existe, e o motivo não é falta de instrumentação.** 10 sugestões no total, 9 `PENDING` todas expiradas, 0 `reviewed_by`, 0 editadas, última criada em 12/11. `tb_revisao_semanal` com **0 linhas** apesar de 9 planos encerrados pelo caminho automático. `consumed_review_outcome` = `NOT_CONSUMED` nos 11 planos. Edit pós-aprovação: 5 linhas, motivo nulo em 5/5. O log de decisão está gravado no código e vazio na operação.

Duas correções de captura (fichas 4 e 10) destravam o loop inteiro e custam dias, não semanas. Sem elas, as candidatas 1, 3 e 7 não têm dado para testar, e a métrica do North Star não tem o que medir.

## Resumo (ordenado por ROI)

| Candidata | Balde | ROI | Compass | Status | Criada | Último reforço |
|---|---|:---:|:---:|:---:|:---:|:---:|
| 1. Minutos de revisão por atleta (abertura → decisão) | Fazer agora | 3,40 | Enabler | sem mudança (depende da 4 e da 10) | 2026-11-27 | 2026-11-27 |
| 4. Fila de decisão que funciona (expirada não queima a vaga) | Fazer agora | 1,80 | Enabler | **reforçada** | 2026-12-04 | **2026-12-11** |
| 10. Revisão semanal que nunca nasce em produção | Fazer agora | 1,80 | Enabler | **nova** | 2026-12-11 | 2026-12-11 |
| 11. Teto de sessão ancorado no longão de 30 dias | Fazer em seguida | 1,30 | Core | **nova** | 2026-12-11 | 2026-12-11 |
| 2. Saúde da temporada por assessoria (rollup do macrociclo) | Experimentar depois | 1,30 | Core | sem mudança | 2026-11-21 | 2026-11-27 |
| 3. Relatório de aderência ao método do coach | Fazer em seguida | 0,90 | Core | **corrigida** | 2026-11-27 | **2026-12-11** |
| 5. "Revisado pelo seu treinador" no treino do atleta | Fazer em seguida | 0,90 | Core | sem mudança | 2026-12-04 | 2026-12-04 |
| 6. Fidelidade por etapa (planejado × executado) | Fazer em seguida | 0,87 | Core | sem mudança | 2026-12-04 | 2026-12-04 |
| 8. Atleta sem canal de ingestão na fila de atenção | Não fazer agora | 0,53 | Core (mecanismo bloqueado) | evidência nova, balde mantido | 2026-11-21 | 2026-11-21 |
| 9. Plano-modelo por coorte (replicar a semana aprovada) | Experimentar depois | 0,50 | Core | sem mudança | 2026-11-27 | 2026-11-27 |

---

## Fichas

### 1. Minutos de revisão por atleta (abertura → decisão)

**Problema.** A métrica do North Star, ratificada em 2026-11-20, não é medida. `SugestaoCoach` grava `reviewedAt` (quando o coach decidiu), nunca o instante em que ele abriu a sugestão. Sem o intervalo abertura → decisão, todo ganho de tempo que o produto promete é opinião.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-23.md` §8.1: proposta explícita, ROI 5 × 80% ÷ 1 = 4,0; §5 registra "nenhuma change cobre a medição do próprio North Star".
- Código (`/workspace/apps/menthoros-backend`, `develop` d4ae47d3, verificado 2026-11-27, 2026-12-04 e 2026-12-11): `entity/SugestaoCoach.java` tem `createdAt`, `reviewedAt`, `reviewedBy`, `rejectionReason`, `summaryOriginal`, `editadoPeloCoach`, `editedAt`, `versao`, nenhum campo de abertura. `CoachSugestaoController` expõe `GET /api/v1/coach/sugestoes/{id}`, que é o call natural de "abrir a sugestão".
- `knowledge/product/north-star.md:42-47` (proxy abertura → revisão apontado no próprio documento).
- **Pedida ao founder em 4 execuções seguidas** (11-16 no CPO weekly, 11-27, 12-04 e 12-11 neste radar) sem resposta.
- **Dependência medida em 2026-12-11:** não há decisão nenhuma em produção para medir (0 `reviewed_by`, 0 editadas). A instrumentação só produz número depois das fichas 4 e 10.

**Eixo North Star.** Tempo do coach (critério 1) e qualidade das decisões (2). Compass: **Enabler**, mede o gate de todos os outros itens.

**Métrica do momento.** É a própria métrica do North Star (minutos por atleta por semana), com o par de controle: aderência do atleta igual ou melhor.

**ROI: 4 × 85% ÷ 1 = 3,40.** Sem mudança em 2026-12-11 (reverificação de código e dependência declarada, não reforço).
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

**ROI: 4 × 65% ÷ 2 = 1,30.** Sem mudança em 2026-12-11.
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
- **Correção de 2026-12-11 (medida em produção):** o dado está capturado **no código** e vazio **na operação**. `tb_sugestao_coach` tem 10 linhas, 0 com `reviewed_by`, 0 com `summary_original`, 9 `PENDING` expiradas, última criada em 12/11. O caminho sugerido como alternativa, `consumed_review_outcome`, está `NOT_CONSUMED` em 11/11 planos porque `tb_revisao_semanal` tem 0 linhas. **Não existe hoje nenhuma base com volume para o relatório.**

**Eixo North Star.** Qualidade das decisões (critério 2). Compass: **Core**, direção 2.

**Métrica do momento.** % de `WeekSuggestion` aceito sem edição pareado com aderência do atleta, por família de treino.

**ROI: 3 × 60% ÷ 2 = 0,90** (era 3 × 70% ÷ 2 = 1,05). Recalculado em 2026-12-11 por correção de premissa, não por reforço.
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
- Código (verificado hoje, `develop` d4ae47d3): `jobs/SugestaoCoachGeneratorJob.java:126` checa `existsByAtletaIdAndTipoAndStatus(atletaId, tipo, PENDING)` **sem filtrar `expiresAt`** e grava `expiresAt = agora + 7 dias`; `enums/StatusSugestao.java` tem só `PENDING`, `APPROVED`, `REJECTED` (sem estado `EXPIRED`); `repository/SugestaoCoachRepository.java:64` filtra `expiresAt > :agora`, então a expirada não chega ao coach. `rejectionReason` é gravado e não é lido por nenhum gerador ou filtro.
- `openspec/SPRINTS.md` e `openspec/changes/` **não têm** nenhuma change para isso: está órfão desde 12/02.
- `knowledge/product/strategic-compass.md:93-96`: log de decisão é Enabler não negociável.

**Eixo North Star.** Tempo do coach (1) e qualidade de decisão (2). Compass: **Enabler** de toda a direção 2 (o copiloto que aprende o coach).

**Métrica do momento.** % aceito sem edição (hoje inexistente) e minutos de revisão por atleta. Mecanismo: sem fila viva não há decisão, e sem decisão não há delta para o motor aprender.

**ROI: 4 × 90% ÷ 2 = 1,80** (era 3 × 65% ÷ 2 = 0,98 em 2026-12-04). Reforçada em 2026-12-11.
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

**Eixo North Star.** Qualidade das decisões (2) e risco e progresso visíveis (4). Compass: **Core**, direção 3.

**Métrica do momento.** % aceito sem edição (o motor passa a aprender sobre o que foi executado) e minutos de revisão por atleta.

**ROI: 4 × 65% ÷ 3 = 0,87.** Sem mudança em 2026-12-11.
- Impacto 4: alimenta direto a direção 3 e melhora o insumo do copiloto; não é 5 porque o efeito na retenção é indireto.
- Confiança 65%: o modelo de dados existe e foi verificado; falta sinal de coach de que a divergência muda decisão.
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

**ROI: 3 × 35% ÷ 2 = 0,53.** Balde e ROI mantidos em 2026-12-11; a medição reforça a dor, não o mecanismo.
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

**ROI: 4 × 50% ÷ 4 = 0,50.** Sem mudança em 2026-12-11.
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

## Ficaram de fora desta execução (não pontuadas como novas)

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
