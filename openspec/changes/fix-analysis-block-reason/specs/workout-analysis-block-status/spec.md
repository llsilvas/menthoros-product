# Spec delta: workout-analysis-block-status

> Capability: o produto distingue por que o atleta não tem análise de um treino — sem relato,
> guardrail do treinador, bloco vazio ou falha — e declara isso ao atleta em vez de não renderizar
> nada; o diagnóstico fica com quem pode agir.
>
> **Gap:** GAP-153. **Change:** `fix-analysis-block-reason`. Critérios A6 a A9 vêm do handoff
> HND-bloco-analise-20261220 (lá A1 a A4). O A10 (lá A5) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. Os trechos marcados "conforme Q<n>" dependem das
> perguntas abertas do `proposal.md` e são reescritos quando o fundador responder.

## Requirement: O desfecho do bloco é persistido e legível

O sistema DEVE gravar o desfecho do bloco de análise (bloqueado, vazio ou falha) em campo próprio e
expô-lo na leitura.

#### Scenario: A1 — bloco bloqueado
- **Given** uma análise cujo bloco foi bloqueado pelo validador ou pelo classificador
- **When** a leitura é consultada
- **Then** o estado é bloqueado e o motivo do bloqueio fica disponível ao diagnóstico, não ao atleta

#### Scenario: A2 — bloco vazio
- **Given** uma geração que retornou bloco ausente ou incompleto
- **When** a leitura é consultada
- **Then** o estado é vazio, distinguível de bloqueado

#### Scenario: A3 — falha de geração
- **Given** uma análise `FAILED`
- **When** a leitura é consultada
- **Then** o estado é falha, distinguível de vazio

## Requirement: O atleta vê o estado, não o vazio

A tela do atleta DEVE exibir um estado distinguível em vez de não renderizar nada, com texto público
definido na Q3.

#### Scenario: A4 — front renderiza o estado
- **Given** um treino realizado cuja leitura devolve um dos estados
- **When** o atleta abre o treino
- **Then** a tela mostra o estado correspondente com texto público, sem detalhe interno

#### Scenario: A6 — quatro casos distinguíveis (conforme Q1)
- **Given** quatro treinos realizados: um sem RPE, um com bloco bloqueado, um com bloco vazio e um
  com análise `FAILED`
- **When** o atleta consulta `GET /api/v1/atletas/me/realizados/{id}/analise` de cada um
- **Then** cada resposta traz um estado diferente; o treino sem RPE aparece como "sem relato" (se a Q1
  responder sim) e o relato posterior pelo "Como foi?" dispara a análise

#### Scenario: Caminho para o relato (conforme Q1 e Q7)
- **Given** um treino realizado sem RPE, dentro da janela de idade
- **When** o atleta vê o estado "aguardando relato"
- **Then** o estado leva ao "Como foi?" existente, sem pedido ativo do relato (só se a Q1 e a Q7
  responderem sim; acrescentado na revisão de 2026-12-21)

#### Scenario: A7 — guardrail não é "bloqueado" para o atleta
- **Given** uma análise com `atleta_bloqueado_motivo = 'PRESCRICAO_CLASSIFICADOR'`
- **When** o atleta lê o estado
- **Then** o texto público não diz "bloqueado" nem "falha" e encaminha ao treinador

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

## Requirement: O diagnóstico chega a quem pode agir (conforme Q2)

A leitura que o treinador já tem DEVE distinguir falha, bloqueio e vazio, sem fila nova. Este
requisito conflita com o "não muda o fluxo do coach" do `proposal.md` e sai da change se a Q2
responder não.

#### Scenario: Sinal de pedido de mudança de plano (conforme Q6)
- **Given** uma análise com `atleta_bloqueado_motivo = 'PRESCRICAO_CLASSIFICADOR'`
- **When** o treinador consulta a leitura que já tem
- **Then** a resposta indica que o atleta pediu mudança de plano, sem fila nova (só se a Q6 responder
  "sinal"; acrescentado na revisão de 2026-12-21)

#### Scenario: A8 — treinador distingue o desfecho
- **Given** três análises do mesmo atleta: uma `FAILED`, uma bloqueada e uma com bloco vazio
- **When** o treinador consulta `GET /api/v1/analises/treino/{id}` de cada uma
- **Then** cada resposta traz um desfecho diferente, e a bloqueada traz o motivo
