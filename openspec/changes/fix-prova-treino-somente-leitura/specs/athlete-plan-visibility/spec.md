# Spec delta: athlete-plan-visibility

> **Change:** `fix-prova-treino-somente-leitura`. Substitui, do delta de `add-reopened-plan-workout-freeze`,
> o cenário `N7i'` e a parte de `N7i''` sobre converter o treino vinculado em outro tipo: a API passa a
> recusar as duas edições. Arquivar aquela change antes desta. `N7i` e o restante de `N7i''` seguem valendo.

## MODIFIED Requirements

### Requirement: Treino da prova acompanha a prova

Em plano reaberto, o treino vinculado a uma Prova DEVE mudar só pela Prova e continuar visível ao atleta. O
treino tipo `PROVA` sem vínculo segue a regra de treino em revisão.

#### Scenario: N7i — prova editada durante a reabertura
- **Given** um plano reaberto com treino `PROVA` vinculado
- **When** o atleta ou o treinador edita a prova sem mudar a data
- **Then** o treino `PROVA` é atualizado e continua visível ao atleta

#### Scenario: N7i' — treinador tenta editar ou converter o treino vinculado
- **Given** um plano reaberto com treino `PROVA` vinculado
- **When** o treinador envia edição do treino, inclusive de tipo
- **Then** a API responde 422
- **And** o treino continua visível ao atleta, sem marcador de revisão

#### Scenario: N7i'' — `PROVA` sem prova vinculada
- **Given** um plano reaberto
- **When** o treinador converte um treino comum em `PROVA`, ou cria um treino `PROVA` sem prova vinculada
- **Then** o treino entra em revisão e fica oculto ao atleta até a re-aprovação
