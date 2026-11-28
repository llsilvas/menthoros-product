# Tasks — deepen-pace-validator-teto-invariante

Repo: `apps/menthoros-backend`. Validação de cada bloco: `./mvnw clean test`. Antes do PR:
`./mvnw clean verify`. Pré-requisito: `fix-pace-teto-invariante` mergeada em `develop`. Nenhuma
expectativa de teste muda, exceto a fixture inválida do eval (task 2.1).

## 1. Corrigir e verificar na mesma classe

- [ ] 1.0 Rebase da branch sobre `origin/develop`, já com `fix-pace-teto-invariante` dentro.
      verify: `NormalizacaoDeTreinoInvarianteTetoTest` existe e `./mvnw clean test` está verde.
- [ ] 1.1 Teste de caracterização da ordem (CA3): sequência de nomes de passo de cada família de
      receita, afirmada contra a lista de `develop`. Antes, conferir se
      `NormalizacaoDeTreinoCaracterizacaoTest` já afirma isso. Se sim, a task é só citar o teste aqui.
      verify: passa em `develop` antes de mover qualquer linha.
- [ ] 1.2 Mover o corpo de `corrigirPaceTetoPiso` e de `corrigirPaceZona` para `PaceValidator`,
      incluído o desfazer do aquecimento/desaquecimento acelerado. Em `NormalizacaoDeTreino` os dois
      passos ficam nas mesmas posições e só delegam. O tratamento de tipo de treino inválido vai junto,
      sem mudança.
      verify: `./mvnw test -Dtest='NormalizacaoDeTreino*Test,PaceValidatorTest'` sem mudança de expectativa.
- [ ] 1.3 Verificação de teto em `PaceValidator`: um parser só (faixa, ritmo único e `m:ss` em texto
      livre para o verificador), que devolve o que `PlanQualityChecker` precisa para montar a
      `ViolacaoQualidade` com as mesmas mensagens. `PlanQualityChecker.verificarPaceTeto` delega, e
      `PACE_TOKEN` e `parsePaceMaisRapido` saem do checker. Atualizar as construções manuais de
      `PlanQualityChecker` (testes e `EvalDeterministicGrader.java:70`).
      verify: `./mvnw test -Dtest='PlanQualityCheckerTest,EvalDeterministicGraderTest,NormalizacaoDeTreinoInvarianteTetoTest'`
      sem mudança de expectativa.
- [ ] 1.5 Validação do bloco.
      verify: `./mvnw clean test`

## 2. Limpezas

- [ ] 2.1 `EvalDeterministicGrader`: apagar `tetoDasRegras` e agregar `Constraint.tetoPorTipo()` de
      todas as regras `PACE_TETO`. Sem regra, o mapa fica vazio, como hoje. Fixture com tipo ou pace
      inválido passa a falhar alto (diferença aceita no proposal).
      verify: `./mvnw test -Dtest=EvalDeterministicGraderTest`. Todas as fixtures do eval carregam
      (`./mvnw -Peval test -Dtest=EvalRunnerTest` em modo auditoria, se rodar sem `OPENAI_API_KEY`;
      senão, registrar que não foi rodado).
- [ ] 2.2 JavaDoc de `PaceValidator` (dono de corrigir e verificar ritmo contra teto, piso e zona, com
      D1–D4) e remoção, em `NormalizacaoDeTreino`, dos comentários que descreviam a regra movida.
      verify: revisão do diff.
- [ ] 2.3 Gate final.
      verify: `./mvnw clean verify`; CA1–CA4 conferidos.
