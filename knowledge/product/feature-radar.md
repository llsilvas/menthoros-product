# Feature Radar (CPO)

> Fila de candidatas a feature. **Não é roadmap**: o Radar oficial é `openspec/SPRINTS.md` e só o founder escreve nele.
> Pontuação: `ROI = impacto (1–5) × confiança (0–100%) ÷ esforço (1–5)`. Confiança sempre rastreável a evidência; sem evidência, o item é hipótese e a confiança cai para 30%.
> Baldes: Fazer agora / Fazer em seguida / Experimentar depois / Não fazer agora.
> Criado em 2026-11-21 (primeira execução do cron). Última atualização: 2026-12-04.

## Resumo (ordenado por ROI)

| Candidata | Balde | ROI | Status | Criada | Último reforço |
|---|---|:---:|:---:|:---:|:---:|
| Minutos de revisão por atleta (abertura → decisão) | Fazer agora | 3,40 | sem mudança | 2026-11-27 | 2026-11-27 |
| Saúde da temporada por assessoria (rollup do macrociclo) | Experimentar depois | 1,30 | sem mudança | 2026-11-21 | 2026-11-27 |
| Relatório de aderência ao método do coach | Fazer em seguida | 1,05 | corrigida | 2026-11-27 | 2026-11-27 |
| Sugestão rejeitada não volta igual | Fazer em seguida | 0,98 | nova | 2026-12-04 | 2026-12-04 |
| "Revisado pelo seu treinador" no treino do atleta | Fazer em seguida | 0,90 | nova | 2026-12-04 | 2026-12-04 |
| Fidelidade por etapa (planejado × executado) | Fazer em seguida | 0,87 | nova | 2026-12-04 | 2026-12-04 |
| Registro do delta de edição por etapa (o que o coach mudou) | Experimentar depois | 0,80 | corrigida | 2026-11-21 | 2026-11-21 |
| Atleta sem canal de ingestão na fila de atenção | Não fazer agora | 0,53 | rebaixada | 2026-11-21 | 2026-11-21 |
| Plano-modelo por coorte (replicar a semana aprovada) | Experimentar depois | 0,50 | sem mudança | 2026-11-27 | 2026-11-27 |

---

## Fichas

### 1. Minutos de revisão por atleta (abertura → decisão)

**Problema.** A métrica do North Star — minutos de revisão por atleta por semana, ratificada em 2026-11-20 — não é medida. `SugestaoCoach` grava `reviewedAt` (quando o coach decidiu), nunca o instante em que ele abriu a sugestão. Sem o intervalo abertura → decisão, todo ganho de tempo que o produto promete é opinião: não se sabe se o coach gasta 40 segundos ou 4 minutos por atleta, nem se a fila de atenção está reduzindo ou aumentando esse tempo conforme cresce.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-23.md` §8.1: proposta explícita, "a métrica foi ratificada em 20/11 mas segue não medida", ROI 5 × 80% ÷ 1 = 4,0; §5 registra "nenhuma change cobre a medição do próprio North Star".
- Código (`/workspace/apps/menthoros-backend`, `develop`, verificado 2026-11-27 e novamente em 2026-12-04): `entity/SugestaoCoach.java` tem `createdAt`, `reviewedAt`, `reviewedBy`, `rejectionReason`, `summaryOriginal`, `editadoPeloCoach`, `editedAt`, `versao` — nenhum campo de abertura. `CoachSugestaoController` já expõe `GET /api/v1/coach/sugestoes/{id}`, que é o call natural de "abrir a sugestão": o ponto de captura existe, falta a coluna.
- `knowledge/product/north-star.md:42-47` (proxy abertura → revisão apontado no próprio documento).
- **Pedida ao founder em 3 execuções seguidas** (11-16 no CPO weekly, 11-27 e 12-04 neste radar) sem resposta, e reafirmada como pendência em `artifacts/cpo-weekly/2026-11-30.md` §5 e §7.3.

**Eixo North Star.** Tempo do coach (critério 1) e qualidade das decisões (2). Compass: **Enabler** — mede o gate de todos os outros itens; sem ela, nenhuma candidata de "economiza tempo" pode ser provada.

**Métrica do momento.** É a própria métrica do North Star (minutos por atleta por semana), com o par de controle: aderência do atleta igual ou melhor. Mecanismo: instrumentar o intervalo abertura → decisão permite comparar semanas e medir o efeito de cada entrega da fila.

**ROI: 4 × 85% ÷ 1 = 3,40.** Sem mudança em 2026-12-04 (reverificação do código, não reforço).
- Impacto 4: não muda a vida do coach diretamente, mas é a condição para provar e ordenar todo ganho de tempo; efeito forte e direto na métrica primária.
- Confiança 85%: código verificado (ausência do campo e presença do endpoint de detalhe) + documento do North Star + três auditorias semanais convergindo na mesma lacuna.
- Esforço 1: uma coluna anulável, sem backfill, carimbada no `GET /{id}` que já existe; sem endpoint novo, sem tela nova.

**Porta.** Two-way (coluna anulável; desligar não perde dado histórico de decisão).

**Menor teste (≤3 dias).** Carimbar `openedAt` no `GET /{id}` em `develop` e conferir, na sessão de revisão de uma assessoria fundadora, se o intervalo medido bate com o que o coach relata. Caveat a fechar no teste: se o coach decide pela lista sem abrir o detalhe, o intervalo fica nulo e a instrumentação precisa carimbar também na listagem.

**Critério de morte.** Em 2 semanas de uso real, mais de 60% das decisões sem `openedAt` (o coach decide pela lista) e o intervalo não reproduz o relato dele: a instrumentação mede o clique, não a revisão. Voltar à prancheta antes de expor a métrica.

**Balde.** Fazer agora.

---

### 2. Saúde da temporada por assessoria (rollup do macrociclo)

**Problema.** Com o plano de temporada no ar, quem decide é o dono da assessoria, e ele abre atleta por atleta para descobrir quem está desviando do próprio macro. Desvio acumulado e marcos em risco só aparecem quando já viraram problema semanal.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-16.md` §8.1: proposta original, impacto 4 × confiança 55% ÷ esforço 2 = 1,1, Core. §6.1: o épico estava em código sem linha de sprint.
- Reforço de 2026-11-27. `openspec/SPRINTS.md:5-21`: `add-season-plan-start-volume` arquivada em 11-26 e `add-season-plan-load-enforcement` em 11-25 — com `season-plan.enforcement.enabled`, a temporada ACTIVE vira base e teto da carga semanal, com `LONGAO_DIVERGENTE_DA_TEMPORADA` a ±15% e "delta da aprovação em métrica".
- **Fechamento do épico em 2026-11-30** (`SPRINTS.md:5-13`): tickets 1 a 9 entregues, specs promovidas a canônicas (`season-plan-macrocycle`, `season-plan-ui`, `season-plan-weekly-integration`). Resta o ticket 10 (`add-season-plan-replanning`, 0/9), que depende de 1 ciclo no piloto com a flag ligada. O inventário de adiados inclui "volume e resumo da semana na visão do atleta" e "realizado/previsto no mapa" — itens do lado do atleta, não deste rollup.
- Código (verificado em 11-27, `develop`): `V119__add_season_week_to_plano_semanal.sql` grava `season_week_id` e `target_deviation_pct` em `tb_plano_semanal`. O desvio por semana já está materializado; o rollup é leitura agregada.
- **Ressalva honesta:** o que mudou em 11-30 foi o estado do épico, não a demanda. Nenhum coach pediu o painel. Não conto como reforço: a data segue 2026-11-27.

**Eixo North Star.** Escala sem perder personalização (critério 3) + risco e progresso visíveis (4). Compass: **Core**, direções 1 e 3.

**Métrica do momento.** Retenção de coach (renovação da assessoria) e tempo do coach, pelo mecanismo de uma tela substituir N drilldowns antes da revisão semanal.

**ROI: 4 × 65% ÷ 2 = 1,30.** Sem mudança em 2026-12-04.
- Impacto 4: move escala e risco visível para o decisor econômico (o dono), efeito plausível na retenção do contrato.
- Confiança 65%: viabilidade alta (o desvio por semana está gravado desde a V119); demanda continua sem sinal de coach, por isso não passa de 65%.
- Esforço 2: leitura agregada sobre `tb_plano_semanal` (`target_deviation_pct`, `season_week_id`) + `tb_season_week`; nenhum modelo novo.

**Porta.** Two-way (leitura agregada).

**Menor teste (≤3 dias).** Com a flag ligada em uma assessoria fundadora, montar o rollup à mão em planilha por 2 semanas e observar se o dono abre antes da revisão semanal e age em cima de 1 atleta.

**Critério de morte.** Dono não abre a planilha em 2 semanas seguidas, ou abre e não age: morre como relatório que ninguém lê.

**Balde.** Experimentar depois (bloqueada pela flag `season-plan.enabled`, default `false`, e pelo ticket 10 do épico).

---

### 3. Relatório de aderência ao método do coach

**Problema.** O coach não tem como saber onde o motor não fala a língua dele. Ele edita, edita de novo, e a informação de que aquilo é padrão (e não caso isolado) morre na semana. O guardrail da bússola exige que "% aceito sem edição" nunca seja reportado sozinho, sempre pareado com desfecho — hoje ele não é reportado de forma alguma, nem pareado nem solto.

**Evidência.**
- `knowledge/product/strategic-compass.md:96-97`: "The coach decision log (accepted / edited / rejected + diff) is a non-negotiable Enabler" e "'% accepted without edit' is never reported alone — always paired with an outcome signal (adherence, injury, race result)".
- **Correção de 2026-12-04:** a captura que faltava está fechada. `add-coach-suggestion-decision-audit` (arquivada 2026-10-09) entrega `reviewedBy` + `rejectionReason` com UPDATE atômico; `add-coach-suggestion-edit-delta` (arquivada 2026-10-22) entrega `summaryOriginal` (snapshot da primeira edição) + `editedAt`. `north-star.md:39-40` já registra "Decisão do coach: Capturado" e "Diff da edição do coach: Capturado". O que falta é **só a agregação e a tela**: nenhum endpoint agrega isso por coach.
- Código (verificado hoje, `develop`): `SugestaoCoach.java` tem `status`, `editadoPeloCoach`, `reviewedAt`, `summaryOriginal`, `summary`; aderência e carga vêm de `tb_plano_semanal`/`tb_metricas_diarias`.

**Eixo North Star.** Qualidade das decisões (critério 2). Compass: **Core**, direção 2.

**Métrica do momento.** % de `WeekSuggestion` aceito sem edição (tendência de alta) pareado com aderência do atleta, por família de treino. Mecanismo: o coach vê onde o motor erra para ele e corrige o método na origem, não treino a treino.

**ROI: 3 × 70% ÷ 2 = 1,05.** Confiança mantida, evidência corrigida em 2026-12-04 (correção não é reforço; data segue 2026-11-27).
- Impacto 3: melhora a qualidade de decisão do coach sobre o próprio motor, sem link causal direto com retenção.
- Confiança 70%: guardrail escrito na bússola + captura confirmada por duas changes arquivadas + colunas verificadas hoje; falta evidência de coach.
- Esforço 2: agregação sobre colunas existentes + uma tela de leitura; sem schema novo.

**Relação com a candidata 4.** Não duplica: esta lê o agregado (por família, ao longo do tempo); a 4 impede que a sugestão rejeitada volte igual. A 4 é a intervenção, esta é a leitura.

**Porta.** Two-way (leitura pura).

**Menor teste (≤3 dias).** Exportar as sugestões de 4 semanas de uma assessoria fundadora e montar a tabela à mão: % aceito sem edição por família de treino, ao lado da aderência da mesma semana. Mostrar ao coach e ver se ele reconhece o padrão e nomeia uma causa.

**Critério de morte.** O coach olha a tabela e não reconhece nenhum padrão ("edito caso a caso") em 2 de 3 leituras: o delta não é método, é ruído. Arquivar junto com a candidata 4.

**Balde.** Fazer em seguida.

---

### 4. Sugestão rejeitada não volta igual

**Problema.** O gerador de sugestões só deduplica contra o que está `PENDING`. Rejeitada, a mesma sugestão volta no ciclo seguinte, e o motivo da rejeição (que o coach digitou) nunca é lido. O coach aprende a varrer a fila por cima, e a fila é o mecanismo central da direção 1. Cada repetição cobra tempo dele sem cobrar nada do motor.

**Evidência.**
- Código (verificado hoje, `develop`): `jobs/SugestaoCoachGeneratorJob.java:121` chama `existsByAtletaIdAndTipoAndStatus(atletaId, tipo, StatusSugestao.PENDING)` e grava `expiresAt = agora + 7 dias`. Não há consulta a `REJECTED`.
- `rejectionReason` é gravado (`services/impl/SugestaoCoachServiceImpl.java:133-136`), exposto ao front (`dto/output/SugestaoCoachOutputDto.java:49`) e não é lido por nenhum gerador ou filtro: grep por `rejectionReason` em `src/main/java` retorna só escrita, DTO e controller.
- `knowledge/product/strategic-compass.md:93-96`: o log de decisão é Enabler não negociável, e "every week without it is lost moat data". O dado está lá desde 2026-10-09; o uso não.

**Eixo North Star.** Tempo do coach (1) e qualidade de decisão (2). Compass: **Core**, direção 2 (o copiloto que aprende o coach).

**Métrica do momento.** Minutos de revisão por atleta por semana e % aceito sem edição, pelo mecanismo de a fila parar de repetir o que já foi decidido: menos itens para ler no mesmo tempo, e os itens que sobram são os que o coach ainda não julgou.

**ROI: 3 × 65% ÷ 2 = 0,98** (nova).
- Impacto 3: corta ruído na fila, que é onde o coach decide; não muda o desfecho do atleta diretamente.
- Confiança 65%: código verificado hoje (dedupe só contra PENDING, motivo gravado e não lido) + guardrail do compass. A magnitude da repetição ainda não foi medida, e é isso que o teste resolve.
- Esforço 2: regra de supressão no gerador existente, sobre colunas que já existem; sem schema novo.

**Porta.** Two-way (regra de filtro; desligar volta ao comportamento atual sem perda de dado).

**Menor teste (≤3 dias).** Query nas sugestões de 4 semanas de uma assessoria fundadora: quantas foram rejeitadas e voltaram (mesmo atleta, mesmo tipo) dentro de 14 dias, e o que o coach fez na segunda vez (aprovou, rejeitou de novo, ignorou). Simulação manual basta.

**Critério de morte.** Menos de 10% das rejeitadas reaparecem em 14 dias, ou o coach aprova na segunda vez na maioria dos casos: a repetição não é o problema. Não construir.

**Balde.** Fazer em seguida.

---

### 5. "Revisado pelo seu treinador" no treino do atleta

**Problema.** O atleta recebe o plano como se fosse do app. O trabalho do coach que aprovou e ajustou aquela semana não aparece em lugar nenhum do lado dele. A bússola manda tornar o valor do coach visível e assinado (direção 4: "athletes stay because they see the coach's work paying off"), e o dado de quem aprovou já existe.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-30.md` §8.2: proposta, ROI 3 × 60% ÷ 2 = 0,90, Core, direção 4, tamanho XS.
- Código (verificado hoje, `develop`): `entity/PlanoSemanal.java:87-88` tem `origemAprovacao` com enum `OrigemAprovacao { COACH, AUTO_CONFIANCA_ALTA }` (`enums/OrigemAprovacao.java`), criado justamente para distinguir "revisão manual do coach" de "auto-approve de confiança". O campo existe e não chega ao atleta.
- **Ressalva honesta:** `PlanoSemanal` **não** tem `revisadoPor` nem `revisadoEm`. O selo pode dizer "revisado pelo seu treinador" contra "gerado automaticamente", mas não pode dizer quando nem por quem, e o "N ajustes" citado no §8.2 não é calculável hoje (o delta está na sugestão, não no plano). O escopo honesto é o selo, não o contador.

**Eixo North Star.** Risco e progresso visíveis (critério 4). Compass: **Core**, direção 4.

**Métrica do momento.** Retenção de atleta, pelo mecanismo de o atleta atribuir a semana a uma pessoa e não ao aplicativo, e o coach ganhar um argumento de renovação.

**ROI: 3 × 60% ÷ 2 = 0,90** (nova).
- Impacto 3: melhora a percepção de valor de uma persona, sem link causal medido com retenção.
- Confiança 60%: campo verificado no código + direção 4 escrita na bússola; nenhum atleta ou coach pediu, e nenhum dado mostra que o atleta hoje atribui o plano ao app.
- Esforço 2: expor `origemAprovacao` no DTO do plano + selo no card do atleta, dois repos, sem schema.

**Porta.** Two-way (campo de leitura; remover o selo não muda o dado).

**Menor teste (≤3 dias).** Numa fundadora, o coach envia ao atleta a diferença entre "plano gerado" e "plano revisado pelo seu treinador" por mensagem, e a gente observa em 1 semana se o atleta reage e se o coach usa isso como argumento de renovação.

**Critério de morte.** Em 2 semanas, nem o coach nem o atleta citam o selo espontaneamente: o valor não é percebido. Não construir o relatório de progresso que viria depois (ver "Proposta nova" abaixo).

**Balde.** Fazer em seguida.

---

### 6. Fidelidade por etapa (planejado × executado)

**Problema.** A aderência é medida por treino, não por prescrição. O atleta que faz o aquecimento e pula os tiros aparece como "feito". O coach decide a semana seguinte sobre um "feito" que esconde a parte que importava, e o motor aprende com o mesmo sinal falso. É a direção 3 da bússola (fidelidade planejado × executado) ainda não honrada no nível em que a decisão acontece.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-30.md` §8.1: proposta, ROI 4 × 65% ÷ 3 = 0,87, Core, direção 3, tamanho S.
- Código (verificado hoje, `develop`): `entity/EtapaRealizada.java:36-37` tem `@JoinColumn(name = "etapa_planejada_id")` para `EtapaTreino`, FK opcional já ligando realizado a planejado por etapa. `EtapaRealizadaResumo` (`skills/analysis/`) só alimenta o texto das skills de análise; nenhuma comparação etapa a etapa chega à aderência ou ao coach.
- `knowledge/product/strategic-compass.md` §3, direção 3: "block-level comparison from fine-grained data. Better data → better suggestions → fewer edits."
- Contexto, não reforço: `openspec/changes/add-activity-time-series` (2/14, bloqueada) é série temporal para o card Curva; `eval-progression-adherence-rollout` é janela de progressão. Nenhuma toca fidelidade por etapa.

**Eixo North Star.** Qualidade das decisões (2) e risco e progresso visíveis (4). Compass: **Core**, direção 3.

**Métrica do momento.** % aceito sem edição (o motor passa a aprender sobre o que foi executado, não sobre o que foi marcado como feito) e minutos de revisão por atleta, pelo mecanismo de o coach decidir a semana com a parte prescrita que realmente aconteceu.

**ROI: 4 × 65% ÷ 3 = 0,87** (nova).
- Impacto 4: alimenta direto a direção 3 e melhora o insumo do copiloto; não é 5 porque o efeito na retenção é indireto.
- Confiança 65%: o modelo de dados existe e foi verificado hoje, e a direção está escrita na bússola; falta sinal de coach de que a divergência muda decisão.
- Esforço 3: feature nova sobre modelo existente (casamento etapa planejada × realizada, tolerância por tipo, leitura no perfil e na fila).

**Porta.** Two-way (leitura; nenhuma escrita nova).

**Menor teste (≤3 dias).** Numa fundadora, comparar em 10 treinos intervalados "treino feito" contra "etapas prescritas executadas" numa planilha, e mostrar ao coach: ele muda a decisão da semana em pelo menos 1 dos 10?

**Critério de morte.** Em 10 treinos, a divergência só aparece em casos que o coach já sabia por outro caminho: a leitura não muda decisão. Não construir.

**Balde.** Fazer em seguida.

---

### 7. Registro do delta de edição por etapa (o que o coach mudou)

**Problema.** O moat declarado é o delta: a diferença entre o que a IA sugeriu e o que o treinador decidiu. O delta de **texto** da sugestão já é capturado. O que não existe é o delta da **edição do plano**: qual etapa mudou, de quanto para quanto, em que dia. `TreinoPlanejado.versao` incrementa na mesma linha, então a versão anterior não é recuperável. Sem isso não dá para dizer "este coach sempre corta o longão em 20%" nem "sempre troca tiro de 800 por 1000".

**Evidência.**
- `knowledge/product/strategic-compass.md:93-94`: "The coach decision log (suggestion accepted / edited / rejected + diff) is a non-negotiable Enabler: every week without it is lost moat data."
- **Correção de 2026-12-04:** a metade do texto está honrada. `add-coach-suggestion-edit-delta` (arquivada 2026-10-22) grava `summaryOriginal` + `editedAt`; `north-star.md:40` marca "Diff da edição do coach: Capturado". A ficha anterior dizia que "busca por entidade/tabela de auditoria de edição não retorna nada", o que era verdade só para a etapa e induzia a ler o guardrail inteiro como não cumprido.
- Código (verificado hoje): `SugestaoCoach.java` tem `summaryOriginal`, `editadoPeloCoach`, `editedAt`, `versao`; nenhuma entidade ou tabela registra a edição de `TreinoPlanejado`/`EtapaTreino`.

**Eixo North Star.** Qualidade das decisões (2). Compass: **Enabler**, destrava a direção 2.

**Métrica do momento.** % aceito sem edição, sempre pareado com aderência, e retenção de coach pelo mecanismo de sugestão que acerta mais e exige menos edição.

**ROI: 4 × 60% ÷ 3 = 0,80** (era 4 × 70% ÷ 3 = 0,93 em 2026-11-27). Recalculado por correção de premissa, não por reforço; data segue 2026-11-21.
- Impacto 4: é o ativo que sustenta a diferenciação de longo prazo e destrava o aprendizado por coach.
- Confiança 60% (era 70%): o gap é verificável, mas o valor **marginal** do delta por etapa sobre o delta de texto que já existe é hipótese. O teste abaixo resolve isso antes de qualquer schema.
- Esforço 3: append-only com JSONB antes/depois no caminho de edição, sem mudar o contrato de leitura.

**Porta.** One-way (schema novo; erro de modelagem custa migração).

**Menor teste (≤3 dias).** Rodar agora, sobre o dado que já existe: exportar as sugestões editadas de 4 semanas de uma fundadora e comparar `summaryOriginal` com `summary`. Se a mudança de texto não disser **o que** mudou no plano ("reduzi o volume" sem dizer quanto), o delta por etapa se justifica. Se disser, o schema novo não paga.

**Critério de morte.** Em ≥70% das edições, o texto já expressa a mudança de plano e o coach reconhece o padrão por ali: não construir o log por etapa.

**Balde.** Experimentar depois (esforço 3, e o teste roda sobre dado existente, sem código).

---

### 8. Atleta sem canal de ingestão na fila de atenção

**Problema.** O treinador não sabe quais atletas estão cegos no sistema. Atleta com canal `MANUAL` (ou Garmin não conectado) não tem atividade ingerida, logo não tem métrica diária, logo não entra no loop de progresso. E a fila de atenção, em vez de dizer "este atleta não tem canal", entrega `INATIVIDADE` e `ADERENCIA`: o coach lê "sumiu" quando o problema é de canal.

**Evidência.**
- `artifacts/cpo-weekly/2026-11-09.md` §8.1 (fora da caixa), ROI 1,2 estimado.
- `knowledge/product/strategic-compass.md:76` (guardrail de dados): o onboarding deve empurrar watch direto → intervals.icu "and flag stub-only athletes to the coach".
- Código (`develop`): `enums/MotivoAtencao.java` traz FADIGA, SEM_PLANO, ADERENCIA, INATIVIDADE e nenhum motivo cobre ausência de canal; `enums/CanalIntegracao.java` já persiste `MANUAL`/`INTERVALS_ICU`/`GARMIN`.
- **Contraevidência decisiva, encontrada em 2026-12-04:** `openspec/changes/add-attention-reason-sem-sincronizacao/proposal.md` (M · Full, aguardando `add-sync-health-signal`) cria `MotivoAtencao.SEM_SINCRONIZACAO` **apenas** para atleta com saúde `COM_ERRO`, e registra a decisão do founder: "`OK` e `SEM_INTEGRACAO` seguem como `INATIVIDADE` (decisão do founder: atleta só manual fica como hoje)". O mecanismo que esta candidata pede foi parcialmente construído no vizinho, e o caso dela foi explicitamente deixado fora por decisão vigente. A ficha de 11-27 citava essa change como "contexto, não reforço" sem ler o recorte.
- A dor continua medida: `north-star.md:59-65` (leitura de 2026-11-10): 8 de 10 atletas sem nenhum treino realizado ingerido, e 3 de 5 sem retorno após o cadastro. O dado é de 24 dias atrás, re-citado em `artifacts/cpo-weekly/2026-11-30.md` §6.1.

**Eixo North Star.** Risco e progresso visíveis (critério 4). Compass: **Core**, direção 1. O problema é Core; o **mecanismo** escolhido aqui é que está bloqueado.

**Métrica do momento.** Ativação na semana 1 (quantos canais o coach conecta na primeira sessão), pelo mecanismo de o atleta sem canal nunca entrar no PMC nem no loop de progresso.

**ROI: 3 × 35% ÷ 2 = 0,53** (era 4 × 60% ÷ 2 = 1,20 em 2026-11-27). Rebaixada em 2026-12-04.
- Impacto 3 (era 4): o sinal ainda mente, mas o efeito na retenção via fila depende de reabrir uma decisão do founder, e isso não é deste item.
- Confiança 35% (era 60%): há evidência explícita **contra** o mecanismo proposto. Confiança abaixo de 50% obriga a tratar como hipótese.
- Esforço 2: reusa `SinalAtencao`/`CoachAttentionSignalEvaluator` e `CanalIntegracao`.

**Porta.** Two-way.

**Menor teste (≤3 dias).** Rodar a query manual de atletas cujo último registro veio por canal manual ou por nenhum nas últimas 4 semanas e mandar a lista ao fundador de uma assessoria fundadora. Medir se ele age na semana (conecta canal ou fala com o atleta). Custa horas de ops, não código, e serve às duas leituras possíveis.

**Critério de morte.** A lista é enviada e o coach não age em 2 semanas, ou age mas o caminho que ele escolhe é o onboarding e não a fila: a candidata como está morre. O que sobra vive em `import-atletas-csv` e no onboarding, não em `MotivoAtencao`.

**Balde.** Não fazer agora (decisão vigente do founder no item vizinho). Reabrir só com o teste acima mostrando o coach agindo **e** querendo o sinal dentro do produto.

---

### 9. Plano-modelo por coorte (replicar a semana aprovada)

**Problema.** Numa assessoria de 10 a 50 atletas, vários compartilham objetivo e fase (12 atletas para a mesma meia de outubro). O coach revisa 12 planos semana a semana, um por um, e a maior parte das decisões é a mesma nos 12. O tempo dele por atleta não cai porque cada atleta é um ciclo de revisão independente.

**Evidência.**
- Transplante de mercado adjacente (fonte 4 do garimpo): no software de personal trainer, o mecanismo de escala é o **programa mestre** — "once a program exists as a Master Program template, every new client with a matching goal profile gets subscribed to it in a few clicks. If you train 30 clients across three goal profiles, you're maintaining three programs, not writing 30" (`https://trainerize.com/blog/personal-trainer-client-management-software`, leitura 2026-11-27).
- Interno: `coach-batch-plan-generation` gera N planos, mas cada um é revisado individualmente; o épico de temporada (fechado em 11-30) dá `target_tss` comparável por semana, a base para dizer "estes atletas estão na mesma semana de carga".
- **Hipótese declarada:** nenhum coach do piloto pediu isso.

**Eixo North Star.** Escala sem perder personalização (3) e tempo do coach (1). Compass: **Core**, direções 1 e 3.

**Métrica do momento.** Minutos de revisão por atleta por semana, com aderência igual ou melhor. Mecanismo: uma decisão revisada serve N atletas do mesmo perfil, e só as exceções voltam para revisão individual.

**ROI: 4 × 50% ÷ 4 = 0,50.** Sem mudança em 2026-12-04.
- Impacto 4: ataca direto a métrica do North Star em assessorias com coorte homogênea; não é 5 porque depende de a coorte existir no piloto.
- Confiança 50%: analogia de mercado sólida e documentada, sem validação interna.
- Esforço 4: novo modelo de dados (modelo → assinatura → desvio) e mudança no caminho de geração; com um engenheiro, trava semanas.

**Porta.** One-way (modelo de dados novo e vínculo plano ↔ coorte).

**Menor teste (≤3 dias).** Simulação manual com uma assessoria fundadora: o coach aponta 5 atletas com o mesmo objetivo e a mesma semana de carga; entregamos uma única semana revisada para os 5 copiarem à mão e medimos o tempo economizado e quantas exceções ele abriu individualmente.

**Critério de morte.** Menos de 30% de tempo economizado, ou mais de 2 exceções por coorte de 5: a coorte é ficção.

**Balde.** Experimentar depois (esforço 4; só entra depois do teste manual).

---

## Ficaram de fora desta execução (não pontuadas como novas)

- **Proposta nova: relatório de progresso mensal assinado pelo coach** (transplante, direção 4, ROI 3 × 55% ÷ 3 = **0,55**, *Experimentar depois*). No mercado de health coaching o mecanismo de renovação é o relatório periódico que prova o valor do profissional ao cliente: "clients no longer settle for generic encouragement. They demand proof of transformation", e o relatório "serves as a powerful catalyst for both re-enrollment and organic referrals" (`https://dietmastersoftware.com/best-client-progress-tracking-software-for-health-coaches-in-2026/`, leitura 2026-12-04). Em corrida isso não existe: o mês do atleta são treinos soltos. **Por que não entrou como candidata:** é a continuação da candidata 5 (selo). Construir o relatório antes de saber se o selo é percebido empilha duas peças da mesma direção sem evidência. Menor teste: pegar um mês de um atleta de fundadora, montar o relatório à mão (PMC, aderência, 3 treinos-chave, uma frase do coach) e medir se o coach o envia sem ser lembrado. Critério de morte: o coach não envia em 2 meses ou o atleta não reage.
- **Carga cega à modalidade** (~0,45): o Trends de 11-30 diz que "a leitura de carga hoje não separa modalidade" (`/knowledge/menthoros-vault/60-Growth/Trends/2026-11-30.md`, tema 2). Verificado: a ingestão **rejeita** atividade que não é corrida (filtro de modalidade sobre a listagem do `intervals-icu-activity-sync-scheduler`), então o PMC já é só corrida. O problema real é o inverso, a bike do atleta de entressafra não entra em carga nenhuma, e somar bike ao TSS de corrida corromperia a métrica. Off-compass (triatlo fora do horizonte).
- **Modelo de lesão / autorrelato** (sem pontuação): Trends 11-30 tema 4 mostra que o melhor preditor da primeira lesão é o relato da semana anterior, não o log. Já especificado em `add-pain-attention-signal` (mergeado em 12-03, PR backend #276) e `add-regra-dor-lesao-prompt`.
- **Frequência real vs. prescrita** (~0,60, de 11-27): segue fora pelo mesmo motivo, amostra B2C e sobreposição com `ADERENCIA`.
- **Leitura de ativação da turma fundadora** (~1,05): relatório operacional do founder, sem eixo de coach ou atleta. Lugar dela é o backlog de ops.
- **Chave de modelo por tenant** (~1,05): Enabler de `migrate-openai-retired-models`, decisão dentro daquela change.
- **Push ack do treino ao relógio** (~0,87): em produção há semanas sem sinal de coach.
- **Risco de positive split na prova** (~0,80): sobrepõe `artifacts/race-evaluation-skill.openspec.yaml` (draft com splits, fade e desvio de pace desde 2026-05-21).
- **Volume e resumo da semana na visão do atleta**: adiado no inventário do épico de temporada (`SPRINTS.md:5-13`). Já rastreado, não é candidata nova.

## Arquivadas

Nenhuma.
