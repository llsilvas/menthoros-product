**Tamanho:** S · **Trilha:** Fast

# Proposal — deepen-pace-validator-teto-invariante

O `PaceValidator` passa a ser o único lugar que corrige **e** verifica o ritmo do treino planejado
gerado contra o teto de pace. Hoje o corretor vive em `NormalizacaoDeTreino` e em `PaceValidator`, e o
verificador vive em `PlanQualityChecker`, com parser próprio. É um refactor sem mudança de
comportamento: a grade do invariante de `fix-pace-teto-invariante` é a prova.

## Status

- draft (2026-11-25): aberta a partir da revisão de arquitetura do backend (candidato 1, "prescrição de
  ritmo"). Decisões Q1–Q5 fechadas com o founder.
- revisada (2026-11-27): DoR reprovada pelo `spec-reviewer` e pelo Codex; achados incorporados; D1–D4
  decididas.
- dividida (2026-11-28, `/change`): a grade do invariante e os fixes de comportamento (D1–D4) saíram
  para `fix-pace-teto-invariante` (M·Full). Esta change ficou só com o move e as limpezas, e **depende
  daquela**.
- backlog (2026-11-28): decisão do founder depois da revisão ponytail. Com a grade de
  `fix-pace-teto-invariante` no CI, divergência entre corretor e verificador já quebra o build; o que
  sobra aqui é estrutura. Retomar só se a grade pegar divergência real ou se outro trabalho precisar
  mexer nos dois lados ao mesmo tempo.

## Why

A regra do teto foi corrigida aos pedaços em sete commits recentes (`91c9978`, `35758af`, `929a414`,
`f2854cf`, `39182f2`, `bf3b82c`, `556e48e`), cada um num lado diferente da regra. Depois de
`fix-pace-teto-invariante`, os dois lados concordam, mas continuam em classes diferentes e com dois
parsers. O próximo ajuste num lado volta a divergir do outro. Juntar os dois lados fecha a causa.

Há também duas cópias menores da mesma regra:
- o arredondamento "segundo de cima", escrito duas vezes em `PaceValidator` (`:66` e `:169`);
- `EvalDeterministicGrader.tetoDasRegras` (`:113-127`), que decodifica à mão o que
  `Constraint.tetoPorTipo()` (`Constraint.java:89`) já devolve.

## What Changes

Só `apps/menthoros-backend`. Sem classe nova, sem migration, sem mudança de contrato de API, de prompt
ou de schema da LLM, e sem mudança de comportamento.

1. **Corrigir e verificar na mesma classe.** O corpo de `corrigirPaceTetoPiso` e de `corrigirPaceZona`
   muda para `PaceValidator`, incluído o desfazer da correção que acelerou aquecimento ou
   desaquecimento além da PRINCIPAL. `NormalizacaoDeTreino` mantém os dois passos **nas mesmas
   posições da receita** (`corrigir-pace-zona` no começo, `corrigir-pace-teto-piso` no fim) e só
   delega.
2. **Um parser só.** A leitura do pace mais rápido e a comparação com o teto mudam para
   `PaceValidator`. `PlanQualityChecker.verificarPaceTeto` delega e continua dono da
   `ViolacaoQualidade`. O checker ganha a dependência de `PaceValidator`, então as construções manuais
   em testes e em `EvalDeterministicGrader` (`:70`) são atualizadas.
3. **Limpezas.** `EvalDeterministicGrader.tetoDasRegras` sai, e o eval agrega `Constraint.tetoPorTipo()`
   de todas as regras `PACE_TETO`. Diferença aceita: fixture com tipo ou pace inválido passa a falhar
   alto em vez de ser ignorada. (O helper de arredondamento "segundo de cima" já sai em
   `fix-pace-teto-invariante`, task 1.7.)

## Non-goals

- Qualquer mudança de comportamento de corretor ou verificador: escopo de `fix-pace-teto-invariante`.
- Módulo novo "Prescrição de ritmo" ou operação que gere texto para o prompt. O teto já tem uma
  implementação só (`calcularTetoPorTipo`).
- Mudar a ordem dos passos da receita.

## Critérios de aceite

- **CA1 — invariante preservado.** Given `NormalizacaoDeTreinoInvarianteTetoTest` (de
  `fix-pace-teto-invariante`), When roda depois do move, Then passa sem mudança de expectativa.
- **CA2 — comportamento preservado.** Given a suíte existente (`PaceValidatorTest`,
  `NormalizacaoDeTreino*Test`, `PlanQualityCheckerTest`, caracterização e golden do prompt), When roda
  depois do move, Then passa sem mudança de expectativa. A exceção única é `EvalDeterministicGraderTest`,
  na parte da fixture inválida (item 3), que vai listada no PR.
- **CA3 — ordem da receita.** Given as quatro famílias de treino, When a receita é montada, Then a
  sequência de nomes de passo é idêntica à de `develop`.
- **CA4 — um parser só.** `PlanQualityChecker` não tem mais `PACE_TOKEN` nem `parsePaceMaisRapido`.
  `NormalizacaoDeTreino` não tem mais lógica de teto, só delegação.

## Métrica de sucesso

- Indicador de engenharia: nenhum `fix(plano)` sobre teto de pace nas quatro semanas seguintes ao merge.

## Riscos e mitigações

- **Mover código muda a ordem sem querer.** O CA3 afirma a sequência de passos, e a grade "card =
  editor" (5.042 cenários) roda inalterada.
- **Conflito com worktrees ativos** que mexem em `NormalizacaoDeTreino`. Rebase sobre `develop` antes
  da task 1.2, que só move código.

## Dependências

- **Depende de** `fix-pace-teto-invariante` mergeada em `develop`. Sem a grade dela, não há prova de que
  o move preservou o comportamento.

## Open Questions & Assumptions

- **A5.** O eval continua sem zonas de FC e sem piso, porque não tem banco.
