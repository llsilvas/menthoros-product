# Spec delta: workout-analysis-block-status

> Capability: o produto distingue por que o atleta não tem análise de um treino — sem relato,
> guardrail do treinador, bloco vazio ou falha — e declara isso ao atleta em vez de não renderizar
> nada; o diagnóstico fica com quem pode agir.
>
> **Gap:** GAP-153. **Change:** `fix-analysis-block-reason`. Critérios A6 a A9 vêm do handoff
> HND-bloco-analise-20261220 (lá A1 a A4). O A10 (lá A5) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. Respostas do fundador de 2026-12-21
> (HND-decisoes-onda-atleta-20261221) aplicadas: Q1, Q2, Q3, Q5, Q7 e Q8. A Q6 está em conflito com o
> código (ver `proposal.md`) e o cenário dela fica suspenso. Nada novo no enum de execução.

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

A tela do atleta DEVE exibir um estado distinguível em vez de não renderizar nada, no vocabulário
público da Q3: "aguardando relato", "em análise" ou "sem análise".

#### Scenario: A4 — front renderiza o estado
- **Given** um treino realizado cuja leitura devolve um dos estados
- **When** o atleta abre o treino
- **Then** a tela mostra o estado correspondente com texto público, sem detalhe interno

#### Scenario: A6 — estado público por caso (Q1, Q3)
- **Given** cinco treinos realizados dentro da janela de idade: um sem RPE, um em processamento, um
  com bloco bloqueado, um com bloco vazio e um com análise `FAILED`
- **When** o atleta consulta `GET /api/v1/atletas/me/realizados/{id}/analise` de cada um
- **Then** o sem RPE devolve "aguardando relato", o em processamento devolve "em análise" (`200
  PENDING`, como hoje) e os três últimos devolvem "sem análise"; nenhum fica sem estado

#### Scenario: N6 — relato fora da janela de idade (Q5)
- **Given** um treino realizado com RPE e com `data_treino` anterior a hoje menos `maxIdadeDias`
- **When** o atleta consulta a leitura
- **Then** o estado é "sem análise", nunca "aguardando relato" nem "em análise"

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
  que o treinador foi avisado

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

## Requirement: O diagnóstico chega a quem pode agir (Q2)

A leitura que o treinador já tem (`GET /api/v1/analises/treino/{id}` e o `ExecucaoAnaliseBanner`)
DEVE distinguir bloqueado, vazio, falha e sem relato (vocabulário de treinador e suporte da Q3), sem
fila nova. É a exceção declarada ao "não muda o fluxo do coach" do `proposal.md` (Q2 decidida em
2026-12-21).

#### Scenario: Sinal de mensagem retida por sugerir mudança de plano (SUSPENSO — Q6 em conflito)
- **Given** uma análise com `atleta_bloqueado_motivo = 'PRESCRICAO_CLASSIFICADOR'`
- **When** o treinador consulta a leitura que já tem
- **Then** *suspenso:* a resposta do fundador ("o treinador vê o pedido de mudança de plano") supõe um
  pedido do atleta; o classificador marca o texto da IA que sugeria mudar o plano
  (`AthleteMessageClassifier.java:40-50`). Aguarda nova decisão; não é critério de aceite

#### Scenario: A8 — treinador distingue o desfecho
- **Given** três análises do mesmo atleta: uma `FAILED`, uma bloqueada e uma com bloco vazio
- **When** o treinador consulta `GET /api/v1/analises/treino/{id}` de cada uma
- **Then** cada resposta traz um desfecho diferente (falha, bloqueado, vazio), e a bloqueada traz o
  motivo; a tela mostra cada um em vez de esconder a falha

#### Scenario: A8 — treinador vê "sem relato"
- **Given** um treino realizado sem RPE
- **When** o treinador abre a execução
- **Then** a tela mostra "sem relato" (o `semRpe` de hoje, `ExecucaoAnaliseBanner.tsx:29`, mantido)
