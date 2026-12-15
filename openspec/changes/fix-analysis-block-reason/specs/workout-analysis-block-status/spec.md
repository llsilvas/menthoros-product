# Spec delta: workout-analysis-block-status

> Capability: o produto distingue por que um bloco de análise está ausente — bloqueado, vazio ou
> falho — e declara isso ao atleta em vez de não renderizar nada.
>
> **Gap:** GAP-153. **Change:** `fix-analysis-block-reason`.

## Requirement: O desfecho do bloco é persistido e legível

O sistema DEVE gravar o desfecho do bloco de análise (bloqueado, vazio ou falha) em campo próprio e
expô-lo na leitura do atleta.

#### Scenario: A1 — bloco bloqueado
- **Given** uma análise cujo bloco foi bloqueado pelo validador
- **When** a leitura do atleta é consultada
- **Then** o estado é bloqueado e o motivo do bloqueio é devolvido

#### Scenario: A2 — bloco vazio
- **Given** uma geração que retornou bloco vazio
- **When** a leitura é consultada
- **Then** o estado é vazio, distinguível de bloqueado

#### Scenario: A3 — falha de geração
- **Given** uma geração que falhou
- **When** a leitura é consultada
- **Then** o estado é falha, distinguível de vazio

## Requirement: O atleta vê o estado, não o vazio

A tela do atleta DEVE exibir o estado distinguível em vez de não renderizar nada.

#### Scenario: A4 — front renderiza o estado
- **Given** uma análise em estado bloqueado, vazio ou falha
- **When** o atleta abre o treino
- **Then** a tela mostra o estado correspondente com texto público, sem detalhe interno do validador

#### Scenario: N1 — em processamento
- **Given** uma análise em processamento
- **When** a leitura é consultada
- **Then** o comportamento atual (204 sem corpo) é preservado

#### Scenario: N2 — análise anterior à change
- **Given** uma análise sem o campo novo
- **When** a leitura é consultada
- **Then** a resposta não quebra e o estado cai no comportamento atual

#### Scenario: N4 — motivo interno não vaza
- **Given** uma análise bloqueada
- **When** o atleta lê a resposta
- **Then** o texto público não contém detalhe interno do validador
