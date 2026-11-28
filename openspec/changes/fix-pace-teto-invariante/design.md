# Design — fix-pace-teto-invariante

## Context

A regra do teto de pace tem dois lados que não compartilham código:

- **Corrigir:** `NormalizacaoDeTreino.corrigirPaceZona` (`:666`, passo `corrigir-pace-zona` no começo
  da receita, `:231-232`) e `corrigirPaceTetoPiso` (`:701`, passo `corrigir-pace-teto-piso` no fim da
  receita, `:152`). Os dois delegam o cálculo a `PaceValidator.validar` / `validarZonaEtapa`.
- **Verificar:** `PlanQualityChecker.verificarPaceTeto` (`:86-113`), com parser próprio
  (`PACE_TOKEN` `:42`, `parsePaceMaisRapido` `:170`).

Esta change mantém essa divisão. A consolidação é de `deepen-pace-validator-teto-invariante`. Aqui o
objetivo é que os dois lados **concordem**, e que um teste prove isso.

## Goals / Non-Goals

**Goals:**
- Invariante "normalizado não viola `PACE_TETO`" testado por grade, para faixa e ritmo único.
- Fechar os quatro desacordos lidos no código e os outros que a grade revelar, se forem da regra de teto.

**Non-Goals:**
- Mover código entre classes, unificar o parser, mexer no eval (`EvalDeterministicGrader`).
- Mudar a ordem dos passos da receita ou o cálculo do teto.

## Decisions

### Grade antes de qualquer fix

A task 0 roda a grade em `develop`, sem fix, e cataloga o que falha. Assim os fixes respondem ao que
foi reproduzido, não só ao que foi lido (A1). A grade usa a interface pública
`NormalizacaoDeTreino#normalizar` e `PlanQualityChecker#check` com colaboradores reais. Ela não chama
métodos privados, então continua válida depois que a change seguinte mover o código.

Alternativa descartada: testes unitários por desacordo, sem a grade. Cobrem só os casos já conhecidos,
e foi esse o padrão que produziu os sete commits de correção.

### Onde cada fix entra

| Desacordo | Lado | Ponto do código |
|---|---|---|
| Sem zonas de pace | corretor | guard de `corrigirPaceZona` (`NormalizacaoDeTreino.java:667`) e saída cedo de `validarZonaEtapa` (`PaceValidator.java:149`): sem zonas, só desloca para o teto |
| PROVA | corretor | `validar` e `validarZonaEtapa` não aplicam o teto em PROVA; piso e `sanear` continuam |
| PROVA | verificador | `verificarPaceTeto` pula PROVA |
| Piso desfaz teto (D1) | corretor | `validar`: depois do piso, a borda rápida é limitada ao teto |
| Ritmo único (D2) | corretor | `PaceValidator` reconhece ritmo único além de `RITMO_PATTERN` e desloca para o teto mantendo o formato |
| Sanidade de ritmo único (D3) | corretor | `sanear` aplica 2:30–12:00/km ao ritmo único |

### Formatos aceitos por cada lado

Até a change seguinte, os dois parsers continuam separados. Para o invariante valer, os dois precisam
ler igual:

- **Faixa** (`m:ss-m:ss/km`): o corretor lê; o verificador lê a borda rápida. Já concordam.
- **Ritmo único** (`m:ss/km`): o corretor passa a ler (D2). O verificador já lê.
- **Texto livre com `m:ss`**: só o verificador lê. É exceção declarada (CA8) e fica fora da grade.

Se a grade mostrar outra forma que o verificador acusa e o corretor ignora, ela entra como desacordo
catalogado na 0.2.

### Arredondamento

O teto de produção sai em segundo inteiro (A4), então "deslocar para o teto" e "comparar com o teto"
batem. O teto fracionário (só em fixture de eval) ganha um teste de unidade com teto injetado
(task 1.7). Unificar o helper de arredondamento fica para a change seguinte.

## Risks / Trade-offs

- **D1 encolhe faixas.** Uma faixa larga pode virar ponto quando teto e piso estão próximos. Aceito
  pelo founder.
- **D3 muda o comportamento para todo tipo.** Ritmo único implausível passa a ser descartado. O
  caminho downstream é o mesmo da faixa implausível, que já existe e tem teste.
- **Sem contrato novo.** Nenhum DTO, prompt ou schema muda. O rollback é reverter o PR.
