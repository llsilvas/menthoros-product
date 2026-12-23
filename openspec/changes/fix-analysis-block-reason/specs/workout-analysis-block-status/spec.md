# Spec delta: workout-analysis-block-status

> Capability: o produto distingue por que o atleta não tem análise de um treino — sem relato,
> guardrail do treinador, bloco vazio ou falha — e declara isso ao atleta em vez de não renderizar
> nada; o diagnóstico fica com quem pode agir.
>
> **Gap:** GAP-153. **Change:** `fix-analysis-block-reason`. Critérios A6 a A9 vêm do handoff
> HND-bloco-analise-20261220 (lá A1 a A4). O A10 (lá A5) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. Respostas do fundador de 2026-12-21
> (HND-decisoes-onda-atleta-20261221) aplicadas: Q1, Q2, Q3, Q5, Q7 e Q8. Q6 decidida em 2026-12-22
> sobre a pergunta reformulada (mensagem da IA retida, não pedido do atleta): cenário A13. Nada novo no
> enum de execução.

## Requirement: O desfecho do bloco é persistido e legível

O sistema DEVE gravar o desfecho do bloco de análise (publicado, bloqueado, vazio ou falha) em campo
próprio (`atleta_desfecho`, decidido no DoR 0.4) e expô-lo na leitura.

#### Scenario: A1 — bloco bloqueado
- **Given** uma análise cujo bloco foi bloqueado pelo validador ou pelo classificador
- **When** a leitura é consultada
- **Then** o estado é bloqueado e o motivo do bloqueio fica disponível ao diagnóstico, não ao atleta

#### Scenario: A2 — bloco vazio
- **Given** uma geração que retornou bloco ausente ou incompleto
- **When** a leitura é consultada
- **Then** o estado é vazio, distinguível de bloqueado

#### Scenario: A3 — falha de geração
- **Given** uma análise `FAILED`, ou uma análise `COMPLETED` cujo gerador do bloco falhou
- **When** a leitura é consultada
- **Then** o estado é falha, distinguível de vazio

## Requirement: O atleta vê o estado, não o vazio

A tela do atleta DEVE exibir um estado distinguível em vez de não renderizar nada, no vocabulário
público da Q3: "aguardando relato", "em análise" ou "sem análise".

#### Scenario: A4 — front renderiza o estado
- **Given** um treino realizado cuja leitura devolve um dos estados
- **When** o atleta abre o treino
- **Then** a tela mostra o estado correspondente com texto público, sem detalhe interno

#### Scenario: A4.1 — card pós-registro (manual e .fit)
- **Given** o atleta acabou de registrar um treino manual ou importar um .fit
- **When** a leitura devolve `estado = AGUARDANDO_RELATO` (.fit sem RPE) ou `SEM_ANALISE` (bloco
  bloqueado, vazio ou falha de geração)
- **Then** o card pós-registro mostra "aguardando relato" (com o "Como foi?", A11) ou "sem análise",
  nunca "Analisando…", e não reconsulta

#### Scenario: A6 — estado público por caso (Q1, Q3)
- **Given** cinco treinos realizados dentro da janela de idade: um sem RPE, um em processamento, um
  com bloco bloqueado, um com bloco vazio e um com análise `FAILED`
- **When** o atleta consulta `GET /api/v1/atletas/me/realizados/{id}/analise` de cada um
- **Then** o sem RPE devolve "aguardando relato", o em processamento devolve "em análise" (`200
  PENDING`, como hoje) e os três últimos devolvem "sem análise"; nenhum fica sem estado
- **Escopo (Q10, decidida em 2026-12-22):** vale para realizado vinculado a treino planejado e para o
  avulso do dia; o avulso de dia passado fica fora (não há caminho no app; derivada D6). Também
  fica fora a análise anterior à change sem bloco publicado (`atleta_desfecho` nulo): segue em `204`,
  como hoje (N2). O avulso do dia vale com RPE vindo do relato ou da importação
- **And** a resposta "aguardando relato" e "sem análise" traz `estado` (`AGUARDANDO_RELATO`,
  `SEM_ANALISE`) com `status` nulo; "em análise" e a análise pronta seguem só com `status`

#### Scenario: N6 — relato fora da janela de idade (Q5)
- **Given** um treino realizado com RPE, com `data_treino` anterior a hoje menos `maxIdadeDias` e sem
  análise `COMPLETED` com bloco publicado
- **When** o atleta consulta a leitura
- **Then** o estado é "sem análise", nunca "aguardando relato" nem "em análise"

#### Scenario: N8 — sem relato fora da janela de idade (0.9, decidida em 2026-12-22)
- **Given** um treino realizado sem RPE, com `data_treino` anterior a hoje menos `maxIdadeDias`
- **When** o atleta consulta a leitura
- **Then** o estado é "sem análise", nunca "aguardando relato"; o treinador vê "sem relato", como hoje

#### Scenario: N7 — análise pronta depois da janela (Q11, decidida em 2026-12-22)
- **Given** um treino realizado com `data_treino` anterior a hoje menos `maxIdadeDias` e análise
  `COMPLETED` com bloco publicado
- **When** o atleta consulta a leitura
- **Then** a análise é devolvida como antes da janela; a janela corta só o disparo da análise

#### Scenario: A11 — caminho para o relato (Q1, Q7)
- **Given** um treino realizado sem RPE, dentro da janela de idade
- **When** o atleta vê o estado "aguardando relato"
- **Then** o estado abre o "Como foi?" existente (`POST /api/v1/atletas/me/realizados/{id}/feedback`),
  sem endpoint novo e sem pedido ativo do relato; depois do envio, a leitura passa a "em análise"

#### Scenario: A12 — o estado não chama LLM (Q8)
- **Given** qualquer treino realizado
- **When** o atleta ou o treinador consulta a leitura
- **Then** nenhuma chamada de LLM é feita; só o relato dispara a análise, como hoje

#### Scenario: A7 — guardrail não é "bloqueado" para o atleta
- **Given** uma análise com `atleta_bloqueado_motivo = 'PRESCRICAO_CLASSIFICADOR'`
- **When** o atleta lê o estado
- **Then** o estado público é "sem análise"; o texto não diz "bloqueado" nem "falha" e não promete
  que o treinador foi avisado (ele vê a retenção na leitura que já tem, A13, sem notificação)

#### Scenario: A9 / N4 — motivo interno não vaza
- **Given** uma análise bloqueada pelo validador ou pelo classificador
- **When** o atleta lê a resposta
- **Then** nem o corpo nem o texto público contêm o motivo interno (`PRESCRICAO_CLASSIFICADOR` ou o
  motivo do validador)

#### Scenario: A5 / N1 — em processamento
- **Given** uma análise em processamento, ou um realizado elegível ainda sem linha de análise
- **When** a leitura é consultada
- **Then** o atleta recebe `200 PENDING`, como hoje, e o treinador recebe `204`, como hoje

#### Scenario: N2 — análise anterior à change
- **Given** uma análise sem o campo novo
- **When** a leitura é consultada
- **Then** a resposta não quebra e o estado cai no comportamento atual

#### Scenario: N3 — falha de tradução não define o estado do bloco
- **Given** uma análise `COMPLETED` com `translation_failed = true` e bloco do atleta completo
- **When** o atleta consulta a leitura
- **Then** o bloco é mostrado normalmente

#### Scenario: N5 — recurso desligado
- **Given** `athlete-message.enabled = false`
- **When** o atleta consulta a leitura
- **Then** o comportamento atual é preservado, sem estado novo
- **And** o desfecho continua sendo gravado na análise (o switch só corta a leitura do atleta); ao
  reativar, a leitura mostra o desfecho gravado no período desligado

## Requirement: O custo da análise por atleta é vigiado contra o teto (Q8, 0.7)

O sistema DEVE emitir um alerta quando as análises do atleta no mês civil passam do teto de
US$ 1,00 (análises × custo de referência), sem cortar a análise. O mês é o do `analyzed_at` gravado
na análise, em `America/Sao_Paulo`. A reanálise que reaproveita a linha conta uma vez (limite aceito).

#### Scenario: N11 — virada de mês
- **Given** uma análise cujo LLM começa em 31/12 às 23:59 e que conclui em 01/01 (horário de Brasília)
- **When** a contagem roda
- **Then** a análise conta em janeiro, junto com as de janeiro, e não em dezembro

#### Scenario: A15 — alerta acima do teto
- **Given** um atleta cujas análises no mês corrente já valem mais de US$ 1,00 pelo custo de referência
- **When** uma nova análise é disparada
- **Then** o alerta é emitido (counter por tenant e log com tenant e atleta)

#### Scenario: N9 — o teto não corta
- **Given** o mesmo atleta acima do teto
- **When** a análise roda
- **Then** ela é gravada e lida como seria abaixo do teto, e uma falha no cálculo do teto não a impede
  (a contagem roda depois do commit da análise)

#### Scenario: N10 — análises concorrentes na fronteira do teto
- **Given** um atleta com 26 análises no mês e duas análises dele rodando ao mesmo tempo
- **When** as duas são gravadas
- **Then** o alerta é emitido ao menos uma vez (pode sair duas); nunca deixa de sair

## Requirement: O diagnóstico chega a quem pode agir (Q2)

A leitura que o treinador já tem (`GET /api/v1/analises/treino/{id}` e o `ExecucaoAnaliseBanner`)
DEVE distinguir bloqueado, vazio, falha, sem relato e fora da janela de análise (vocabulário de
treinador e suporte da Q3; o quinto rótulo por decisão de 2026-12-22), sem fila nova. É a exceção declarada ao "não muda o fluxo do coach" do `proposal.md` (Q2 decidida em
2026-12-21).

#### Scenario: A13 — mensagem da IA retida por sugerir mudança de plano (Q6, decidida em 2026-12-22)
- **Given** uma análise com `atleta_bloqueado_motivo = 'PRESCRICAO_CLASSIFICADOR'` (o classificador
  reteve o texto gerado pela IA para o atleta, `AthleteMessageClassifier.java:40-50`; não é pedido do
  atleta) e outra bloqueada pelo validador
- **When** o treinador consulta `GET /api/v1/analises/treino/{id}` e abre o `ExecucaoAnaliseBanner`
- **Then** a primeira aparece como mensagem ao atleta retida por sugerir mudança de plano, distinta da
  bloqueada pelo validador; sem o texto retido (não é persistido), sem fila nova e sem notificação

#### Scenario: A8 — treinador distingue o desfecho
- **Given** três análises do mesmo atleta: uma `FAILED`, uma bloqueada e uma com bloco vazio
- **When** o treinador consulta `GET /api/v1/analises/treino/{id}` de cada uma
- **Then** cada resposta traz um desfecho diferente (falha, bloqueado, vazio), e a bloqueada traz o
  motivo; a tela mostra cada um em vez de esconder a falha

#### Scenario: A14 — treinador vê "Fora da janela de análise" (0.9, decidida em 2026-12-22)
- **Given** um treino realizado com RPE, com `data_treino` anterior a hoje menos `maxIdadeDias` e sem
  análise `COMPLETED` nem `FAILED` (sem linha, ou com linha `PENDING` presa)
- **When** o treinador consulta `GET /api/v1/analises/treino/{id}` e abre o `ExecucaoAnaliseBanner`
- **Then** a resposta traz o desfecho "fora da janela", derivado de `data_treino` sem coluna nova, e a
  tela mostra "Fora da janela de análise" já na primeira consulta, sem polling e sem "indisponível";
  um treino da mesma idade com análise `COMPLETED` ou `FAILED` é mostrado como hoje

#### Scenario: A8 — treinador vê "sem relato"
- **Given** um treino realizado sem RPE
- **When** o treinador abre a execução
- **Then** a tela mostra "sem relato" (o `semRpe` de hoje, `ExecucaoAnaliseBanner.tsx:29`, mantido)
