# Design — fix-pace-teto-invariante

## Context

A regra do teto de pace tem dois lados que não compartilham código:

- **Corrigir:** `NormalizacaoDeTreino.corrigirPaceZona` (`:666`, passo `corrigir-pace-zona` no começo
  da receita, `:231-232`) e `corrigirPaceTetoPiso` (`:701`, passo `corrigir-pace-teto-piso` no fim da
  receita, `:152`). Os dois delegam o cálculo a `PaceValidator.validar` / `validarZonaEtapa`.
- **Verificar:** `PlanQualityChecker.verificarPaceTeto` (`:86-113`), com parser próprio
  (`PACE_TOKEN` `:42`, `parsePaceMaisRapido` `:170`).

A PROVA real não passa por nenhum dos dois passos do corretor: `PlanoLlmValidator.inserirProvasDaSemana`
(`:95`) a insere depois da normalização.

Esta change mantém a divisão entre os dois lados. O objetivo é que eles **concordem**, e que um teste
prove isso.

## Goals / Non-Goals

**Goals:**
- Invariante "normalizado não viola `PACE_TETO`" testado por grade, para faixa canônica, faixa
  leniente e ritmo único.
- Fechar os cinco desacordos lidos no código e os outros que a grade revelar, se forem da regra de teto.

**Non-Goals:**
- Mover código entre classes, unificar o parser, mexer no eval (`EvalDeterministicGrader`).
- Mudar `parsear` ou `calcularPaceMedia`, e com isso a distância derivada.
- Mudar a ordem dos passos da receita ou o cálculo do teto.

## Decisions

### Grade antes de qualquer fix, commitada verde

A task 0 roda a grade em `develop`, sem fix, e cataloga o que falha numa lista
`EXCECOES_CONHECIDAS` dentro do teste. O teste espera a violação nesses cenários, então a grade entra
verde no CI e no `qa-gate`. Cada fix tira as suas entradas. No fim sobram só as exceções declaradas
(Z2/Z1 e regras que não são de teto).

A grade também congela os nomes dos cenários que `develop` rejeita (`REJEITADOS_EM_DEVELOP`). Um fix
que passasse a rejeitar cenários faria o invariante passar de forma vazia. Comparar o conjunto inteiro,
e não só a contagem, impede isso e impede também que dois cenários troquem de lugar.

A grade usa a interface pública `NormalizacaoDeTreino#normalizar` e `PlanQualityChecker#check` com
colaboradores reais.

Alternativa descartada: testes unitários por desacordo, sem a grade. Cobrem só os casos já conhecidos,
e foi esse o padrão que produziu os sete commits de correção.

### Onde cada fix entra

| Desacordo | Lado | Ponto do código |
|---|---|---|
| Sem zonas de pace | corretor | guard de `corrigirPaceZona` (`NormalizacaoDeTreino.java:667`) e saída cedo de `validarZonaEtapa` (`PaceValidator.java:149`): sem zonas, só desloca para o teto |
| PROVA (D4) | verificador | `verificarPaceTeto` pula PROVA |
| Piso desfaz teto (D1) | corretor | `validar`: depois do piso, a borda rápida é limitada ao teto; teto mais lento que o piso ignora o piso |
| Faixa leniente (D5) | corretor | `validar`/`validarZonaEtapa` tentam a gramática de `FAIXA_LENIENTE` quando `parsear` falha |
| Ritmo único (D2) | corretor | `validar`/`validarZonaEtapa` reconhecem `m:ss` sozinho: só o teto, sem piso nem zona |
| Sanidade de ritmo único (D3) | corretor | `sanear` aplica 2:30–12:00/km ao ritmo único |
| Tipo do treino (D6) | corretor | `corrigirPaceTetoPiso`/`corrigirPaceZona`: `trim().toUpperCase()` antes de `valueOf` |

### Leitura isolada no caminho do teto

`parsear` alimenta `calcularPaceMedia`, que `TreinoNormalizador` usa em cinco pontos para derivar
distância. Ampliar `parsear` faria ritmo único e faixa leniente passarem a contar para a distância,
que é outra mudança de comportamento. Por isso a leitura nova (faixa leniente e ritmo único) fica só
dentro de `validar` e `validarZonaEtapa`, como fallback depois de `parsear`.

Consequência aceita: a faixa leniente que o teto corrige sai canônica, e a partir daí conta para a
distância. Faixa leniente que não foi corrigida continua intacta e fora da distância, como hoje.

### Formatos aceitos por cada lado

- **Faixa canônica** (`m:ss-m:ss/km`): os dois lados leem.
- **Faixa leniente** (espaço, sem `/km`): o corretor passa a ler (D5). O verificador já lê os tokens.
- **Ritmo único** (`m:ss/km` ou `m:ss`): o corretor passa a ler (D2). O verificador já lê.
- **Texto livre com `m:ss`**: só o verificador lê. É exceção declarada (CA8) e fica fora da grade.

### Arredondamento

O teto de produção sai em segundo inteiro (A4), então "deslocar para o teto" e "comparar com o teto"
batem. O teto fracionário já tem cobertura do lado do corretor em `PaceValidatorTest` (`:133`, `:259`).
O helper privado de arredondamento (task 1.7) só junta as duas cópias que a 1.4 e a 1.5 já tocam.

## Risks / Trade-offs

- **D1 encolhe faixas.** Uma faixa larga pode virar ponto quando teto e piso estão próximos. Aceito
  pelo founder.
- **D3 muda o comportamento para todo tipo normalizado.** Ritmo único implausível passa a ser
  descartado. O caminho downstream é o mesmo da faixa implausível, que já existe e tem teste.
- **Sem contrato novo.** Nenhum DTO, prompt ou schema muda. O rollback é reverter o PR.
