# Spec delta: athlete-activity-link-visibility

> Capability: o atleta vê como a atividade importada se relaciona com o treino planejado. Leitura
> apenas (opção A); a contestação é outra change.
>
> **Gap:** GAP-159. **Change:** `fix-athlete-activity-link-visibility`.

## Requirement: O atleta vê o estado do vínculo da atividade

A leitura da atividade do atleta DEVE informar se ela está vinculada a um treino planejado e, quando
estiver, qual planejado é.

#### Scenario: A1 — atividade vinculada
- **Given** uma atividade do atleta vinculada a um treino planejado do mesmo atleta
- **When** o atleta abre a atividade
- **Then** a tela mostra o estado vinculado e o treino planejado correspondente

#### Scenario: A2 — atividade sem vínculo
- **Given** uma atividade sem `treino_planejado_id`
- **When** o atleta abre a atividade
- **Then** a tela mostra explicitamente "não vinculada"

## Requirement: Nada de outro atleta é exposto

A leitura DO atleta NÃO DEVE expor vínculo, planejado ou atividade de outro atleta ou tenant.

#### Scenario: N1 — vínculo de outro atleta
- **Given** um vínculo cujo planejado pertence a outro atleta
- **When** o atleta consulta a própria atividade
- **Then** nenhum dado do outro atleta é retornado

## Requirement: Endpoints de conciliação inalterados

Esta change NÃO DEVE criar endpoint de escrita nem afrouxar o papel exigido pelos endpoints de
conciliação.

#### Scenario: A3 — papéis preservados
- **Given** os endpoints de `/api/v1/reconciliation`
- **When** um `ATLETA` tenta acessá-los
- **Then** o acesso continua negado como hoje

#### Scenario: N2 — planejado removido
- **Given** uma atividade cujo planejado foi removido
- **When** o atleta abre a atividade
- **Then** a tela mostra "não vinculada", sem erro
