# Spec delta: prova-atencao-coach

## MODIFIED Requirements

### Requirement: Prova alterada pelo atleta fica pendente de ciência do coach

Toda prova SHALL carregar o indicador `revisadaPeloCoach`, o motivo da pendência
(`motivoRevisao`: `NOVA`, `DATA_ALTERADA`, `ALVO_TROCADA`, `CANCELADA`, `TEMPO_ALTERADO`) e, quando o motivo é
`ALVO_TROCADA`, o nome da prova-alvo substituída. Quando um usuário com papel de atleta cria uma
prova, cancela uma prova, ou altera data, distância, tempo objetivo ou o indicador de prova-alvo, o sistema SHALL
colocar `revisadaPeloCoach = false` e gravar o motivo correspondente. Alteração só do tempo objetivo em prova já pendente MUST NOT
trocar o motivo nem o alvo anterior. Alteração restrita ao nome
MUST NOT alterar o indicador. Gravações feitas por treinador ou administrador MUST NOT alterar o
indicador. Provas existentes antes desta capability SHALL nascer com `revisadaPeloCoach = true`.

#### Scenario: Atleta cria prova
- **WHEN** um atleta cria uma prova
- **THEN** a prova fica com `revisadaPeloCoach = false` e `motivoRevisao = NOVA`

#### Scenario: Atleta troca a prova-alvo
- **WHEN** um atleta marca a prova B como alvo enquanto A era a alvo
- **THEN** B fica com `revisadaPeloCoach = false`, `motivoRevisao = ALVO_TROCADA` e o nome de A registrado como alvo anterior

#### Scenario: Atleta cria a prova já como alvo, substituindo outra
- **WHEN** um atleta cria a prova B com `provaAlvo = true` enquanto A era a alvo
- **THEN** B fica com `motivoRevisao = ALVO_TROCADA` (não `NOVA`) e o nome de A como alvo anterior

#### Scenario: Atleta muda a data
- **WHEN** um atleta altera a data de uma prova já vista pelo coach
- **THEN** `revisadaPeloCoach` volta a `false`

#### Scenario: Atleta muda só o nome
- **WHEN** um atleta altera apenas o nome de uma prova já vista pelo coach
- **THEN** `revisadaPeloCoach` permanece `true`

#### Scenario: Coach edita a prova
- **WHEN** um treinador altera a data de uma prova
- **THEN** `revisadaPeloCoach` não muda

#### Scenario: Atleta cancela
- **WHEN** um atleta cancela uma prova
- **THEN** a prova cancelada fica com `revisadaPeloCoach = false`

#### Scenario: P10 — atleta muda só o tempo objetivo
- **WHEN** um atleta altera só o tempo objetivo de uma prova já vista pelo coach
- **THEN** ela fica com `revisadaPeloCoach = false` e `motivoRevisao = TEMPO_ALTERADO`

#### Scenario: P10 — prova já pendente
- **WHEN** um atleta altera só o tempo objetivo de uma prova pendente por `ALVO_TROCADA`
- **THEN** o motivo e o nome da alvo anterior permanecem
