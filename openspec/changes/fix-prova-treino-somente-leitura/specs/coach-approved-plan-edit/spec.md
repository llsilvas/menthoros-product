# Spec delta: coach-approved-plan-edit

> **Change:** `fix-prova-treino-somente-leitura`. Exceção à edição de treino pendente em plano aprovado.

## ADDED Requirements

### Requirement: Treino da prova não é editável em plano aprovado

O sistema DEVE listar o treino vinculado a uma Prova como não editável em plano `APROVADO`, com motivo
próprio, qualquer que seja o status ou a data do treino.

#### Scenario: P3 — motivo próprio
- **Given** um plano `APROVADO` com o treino da prova pendente e futuro
- **When** o coach lista os planos ou abre o perfil do atleta
- **Then** o treino vem com `editable = false` e `editRejection = PROVA_VINCULADA`
