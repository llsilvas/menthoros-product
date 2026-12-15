# Spec delta: prova-crud

> Capability: o treino planejado `PROVA` é espelho do registro da Prova e não é editável como
> treino comum. Change: `fix-prova-treino-somente-leitura`.
>
> Depende do spec `prova-crud` atual (CRUD da Prova) e do `coach-approved-plan-edit`.

## Requirement: O treino PROVA é somente leitura na API de treinos

A API de treinos planejados NÃO DEVE permitir editar, mover ou excluir um treino `PROVA` vinculado
a uma Prova. A recusa vale em qualquer status de plano.

#### Scenario: P1 — PATCH em treino PROVA
- **Given** um treino `PROVA` vinculado a uma Prova, em plano `AGUARDANDO_REVISAO` ou `APROVADO`
- **When** o coach envia PATCH alterando distância, ritmo, descrição ou data
- **Then** a API responde 422 com mensagem que aponta o cadastro da Prova
- **And** o treino, o volume planejado e o volume alvo ficam inalterados

#### Scenario: P2 — exclusão de treino PROVA
- **Given** um treino `PROVA` vinculado em plano `AGUARDANDO_REVISAO`
- **When** o coach tenta excluir o treino
- **Then** a API responde 422
- **And** o treino e a Prova permanecem

#### Scenario: P3 — editabilidade no plano aprovado
- **Given** um plano `APROVADO` com treino `PROVA` vinculado
- **When** o coach lista o plano
- **Then** o treino vem com `editable = false`
- **And** `editRejection = PROVA_VINCULADA`

## Requirement: A tela não oferece edição do treino PROVA

O card do treino `PROVA` NÃO DEVE oferecer lápis, alteração de data ou exclusão; ele indica que a
edição acontece no cadastro da Prova.

#### Scenario: P4 — card do treino PROVA
- **Given** um plano com treino `PROVA` em `AGUARDANDO_REVISAO` ou `APROVADO`
- **When** o coach vê o card do treino
- **Then** lápis, alteração de data e exclusão não estão disponíveis
- **And** o card orienta a editar a Prova, com caminho para a tela de Provas do atleta

## Requirement: O treino PROVA reflete a Prova

Salvar uma alteração na Prova DEVE atualizar o treino vinculado e o volume planejado da semana.

#### Scenario: P5 — alteração da Prova
- **Given** uma Prova com treino `PROVA` em semana com plano
- **When** o coach altera data, distância, nome ou ritmo da Prova
- **Then** o treino vinculado reflete exatamente os novos valores da Prova
- **And** o volume planejado da semana é recalculado
