# Spec delta: coach-approved-plan-edit

## ADDED Requirements

### Requirement: Treino da prova não é editável como treino aprovado

O treino `PROVA` vinculado a uma Prova DEVE ser informado como não editável, com motivo próprio.
Execução encerrada (realizado, perdido ou pulado) prevalece sobre esse motivo.

#### Scenario: P3 — motivo da recusa
- **GIVEN** um plano `APROVADO` com treino `PROVA` pendente vinculado
- **WHEN** o coach consulta o plano ou o perfil do atleta
- **THEN** o treino vem com `editable = false` e `editRejection = PROVA_VINCULADA`

#### Scenario: P3 — perfil com plano em revisão
- **GIVEN** um plano em revisão com treino `PROVA` vinculado
- **WHEN** o coach consulta o perfil do atleta
- **THEN** o treino da prova vem com `editable = false` e os demais continuam editáveis
