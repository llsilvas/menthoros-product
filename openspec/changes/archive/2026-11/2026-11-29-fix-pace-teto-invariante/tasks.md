# Tasks — fix-pace-teto-invariante

Repo: `apps/menthoros-backend`. Validação de cada bloco: `./mvnw clean test`. Antes do PR:
`./mvnw clean verify`. Sequência: 0 (descobrir), depois 1 (corrigir). A grade vem antes de qualquer
fix, para catalogar todos os desacordos e não só os que foram lidos no código. Nenhum código muda de
classe nesta change.

## 0. Grade do invariante "normalizado não viola PACE_TETO"

- [x] 0.1 Criar `NormalizacaoDeTreinoInvarianteTetoTest` (novo, `@ParameterizedTest` + `@MethodSource`,
      sem dependência nova). Ele testa pela interface `NormalizacaoDeTreino#normalizar`, com
      colaboradores reais, no molde de `NormalizacaoDeTreinoInvarianteTotalTest`. Grade:
      - tipo: REGENERATIVO, FACIL, CONTINUO, LONGO, FARTLEK, TEMPO_RUN, INTERVALADO, TIRO e SUBIDA.
        PROVA fica fora, porque a PROVA real não passa por `normalizar`; o CA4 tem teste próprio;
      - tipo escrito em minúscula e com espaço, para um tipo (D6);
      - atleta: com zonas de pace (limiar) e sem zonas (`zonasPace == null`);
      - teto e piso: derivados de `PaceHistoricoFormatter.calcularTetoPorTipo`/`calcularPisoPorTipo`
        sobre histórico sintético, com teto para todo tipo. Sem teto ou sem ritmo não há o que acusar, e
        o invariante vale trivialmente, por isso essas dimensões ficam fora;
      - ritmo do cabeçalho e de cada etapa: mais rápido que o teto, igual, mais lento;
      - formato: faixa canônica ("5:00-5:30/km"), faixa leniente ("5:00 - 5:30/km", "5:00-5:30") e
        ritmo único ("5:00/km");
      - amplitude: estreita, e larga o bastante para teto e piso não caberem juntos (D1);
      - teto mais lento que a zona inteira, e teto dentro da zona.
      Invariante, para todo cenário aceito (sem `LLMException`): `PlanQualityChecker.check(plano,
      [PACE_TETO com o mesmo teto])` não contém violação `PACE_TETO`.
      Cada violação encontrada em `develop` entra numa lista `EXCECOES_CONHECIDAS` no próprio teste, com
      nome legível, e o teste espera a violação nesses cenários. Assim a grade é commitada verde. Cada
      fix da 1.x remove as suas entradas.
      O teste imprime o denominador, os rejeitados e os aceitos por tipo. Os nomes dos cenários
      rejeitados em `develop` ficam congelados numa constante `REJEITADOS_EM_DEVELOP`, e o teste falha se
      o conjunto de rejeitados ficar diferente dela. Um cenário aceito antes não pode passar a ser
      rejeitado, nem trocar de lugar com outro. **Um tipo com zero aceitos é falha.** Texto
      livre não entra na grade (o CA8 tem teste próprio, na task 1.6).
      verify: `./mvnw test -Dtest=NormalizacaoDeTreinoInvarianteTetoTest` verde em `develop`, com a lista
      de exceções preenchida.
- [ ] 0.2 Registrar em "Achados da grade":
      - os desacordos confirmados (A1);
      - se os dois chamadores de `calcularTetoPorTipo` recebem o mesmo histórico (A2);
      - o valor de partida de `violacoes_plano{key=PACE_TETO}` e a confirmação ou o ajuste da meta
        provisória;
      - a frequência de texto livre (A6);
      - se o baseline de aceitação é medido sobre o plano depois da normalização.
      Um desacordo que não é da regra de teto, ou que vem dos fatores Z2/Z1, vira exceção catalogada com
      follow-up e não é corrigido aqui.
      verify: seção preenchida; meta anotada no `proposal.md`.
      **Adiada no arquivamento (2026-11-29):** desacordos (A1) registrados em "Achados da grade". Os
      itens de produção (baseline de `PACE_TETO`, frequência de texto livre, ponto de medida) ficaram
      sem dados. O PR #273 foi mergeado com a meta provisória de -50% por plano, a medir em 2 semanas
      ou 30 planos.

## 1. Fechar os desacordos

Escrever um teste antes de cada fix. Quando o CA fala em normalizar, o teste de comportamento entra
por `NormalizacaoDeTreino#normalizar`. As bordas ficam em `PaceValidatorTest`. Cada fix tira as suas
entradas de `EXCECOES_CONHECIDAS`.

- [x] 1.0 Rebase sobre `origin/develop`.
      verify: `./mvnw clean test` verde depois do rebase.
- [x] 1.1 Teto sem zonas de pace (CA2): teste via `normalizar` com `zonasPace == null` e etapa
      PRINCIPAL mais rápida que o teto. Fix no guard de `corrigirPaceZona`
      (`NormalizacaoDeTreino.java:667`) e na saída cedo de `validarZonaEtapa`
      (`PaceValidator.java:149`): sem zonas, a etapa só é deslocada para o teto. Mesmo tratamento para
      zonas incompletas e para tipo de etapa fora da tabela: o teto é aplicado, a correção por zona não.
      verify: `./mvnw test -Dtest='PaceValidatorTest,NormalizacaoDeTreinoTest,NormalizacaoDeTreinoInvarianteTetoTest'`
- [x] 1.2 Tipo do treino canônico (CA12, D6): `corrigirPaceTetoPiso` e `corrigirPaceZona` leem o tipo
      com `trim().toUpperCase()`. Casos "facil" e " FACIL ".
      verify: `./mvnw test -Dtest='NormalizacaoDeTreinoTest,NormalizacaoDeTreinoInvarianteTetoTest'`
- [x] 1.3 PROVA isenta no verificador (CA4, D4): caso novo em `PlanQualityCheckerTest`;
      `verificarPaceTeto` pula PROVA.
      verify: `./mvnw test -Dtest=PlanQualityCheckerTest`
- [x] 1.4 Teto vence o piso (CA5, D1): em `PaceValidator.validar`, depois do piso, limitar a borda
      rápida ao teto. Casos:
      - 5:00–7:00 com teto 4:54 e piso 6:15;
      - teto igual ao piso (a faixa vira ponto, escrito "m:ss-m:ss/km");
      - teto mais lento que o piso (o teto vence e o piso é ignorado);
      - só teto;
      - só piso (comportamento atual preservado).
      verify: `./mvnw test -Dtest='PaceValidatorTest,NormalizacaoDeTreinoInvarianteTetoTest'`
- [x] 1.5 Faixa leniente e ritmo único no caminho do teto (CA6, CA7, CA10, CA11, D2, D3, D5).
      - Em `validar` e `validarZonaEtapa`, quando `parsear` não reconhece o ritmo, tentar antes a
        gramática de `FAIXA_LENIENTE`. Se reconhecer, seguir como faixa e escrever canônico só se o
        ritmo mudar.
      - Se não reconhecer, tentar ritmo único (`m:ss` com ou sem `/km`). Se for mais rápido que o teto,
        sai o teto como ritmo único. Senão, o ritmo sai intacto. Ritmo único nunca recebe piso nem
        correção por zona.
      - `parsear` e `calcularPaceMedia` não mudam (a distância derivada não muda).
      - `sanear` descarta ritmo único fora de 2:30–12:00/km. Casos de borda: 2:30 e 12:00 exatos ficam;
        2:29 e 12:01 saem.
      - CA10: ritmo único "8:00/km" com piso 6:15 sai intacto. Ritmo único fora da zona e mais lento
        que o teto sai intacto. A distância derivada do treino é igual à de `develop`.
      verify: `./mvnw test -Dtest='PaceValidatorTest,NormalizacaoDeTreinoTest,NormalizacaoDeTreinoInvarianteTetoTest,NormalizacaoDeTreinoInvarianteTotalTest'`
- [x] 1.6 Texto livre (CA8): teste que afirma que o texto fica inalterado e que a violação `PACE_TETO`
      é emitida.
      verify: `./mvnw test -Dtest='NormalizacaoDeTreinoTest,PlanQualityCheckerTest'`
- [x] 1.7 Arredondamento "segundo de cima" (`PaceValidator.java:66` e `:169`): vira um helper privado,
      porque a 1.4 e a 1.5 já mexem nessas linhas. Teto fracionário já tem cobertura em
      `PaceValidatorTest` (`:133`, `:259`); não entra teste novo.
      verify: `./mvnw test -Dtest=PaceValidatorTest`
- [x] 1.8 Demais desacordos de teto catalogados na 0.2: um teste por desacordo, antes do fix.
      verify: `EXCECOES_CONHECIDAS` contém só as exceções declaradas (Z2/Z1 e regras que não são de teto,
      cada uma com follow-up).
- [x] 1.9 Gate final.
      verify: `./mvnw clean verify`; conjunto de rejeitados igual a `REJEITADOS_EM_DEVELOP`;
      CA1, CA2 e CA4–CA12 conferidos um a um; o PR lista todo teste cuja expectativa mudou e a decisão
      (D1–D6) que o justifica (CA9).

## Resultado da seção 1 (2026-11-28)

- `a39ee18`: as quatro exceções fecharam e a grade roda com 1.680 cenários, 0 pulados, 0 rejeitados.
  `EXCECOES_CONHECIDAS` foi removida da grade.
- 1.0 sem rebase: `origin/develop` não andou desde `9ba2f61`.
- 1.8 sem trabalho extra: a grade não achou desacordo além dos quatro.
- CA9: **nenhum teste existente mudou de expectativa**. A `InvarianteTotal` continua com 489 pulados,
  o mesmo número de `develop`, então os totais de distância e duração não mudaram (CA10).
- `./mvnw clean verify`: 15.518 testes unitários e 367 de integração, 0 falhas.

## Achados da grade

Medidos em `develop` (`9ba2f61`), em 2026-11-28, com `NormalizacaoDeTreinoInvarianteTetoTest`.

- **Denominador:** 1.680 cenários. Composição: 10 tipos (9 + FACIL em minúscula) × com/sem zonas × 4
  históricos × 3 posições × 7 combinações de formato e amplitude.
- **Rejeitados:** 0. A grade trata rejeição como falha, igual à `InvarianteTotal`. Uma constante
  `REJEITADOS_EM_DEVELOP` ficaria vazia, por isso não existe. A primeira versão da grade escrevia os
  intensivos com `repeticoes=6`, e a receita rejeitava os 672; a entrada foi corrigida para etapas
  expandidas.
- **Violações:** 578, todas explicadas por quatro causas, que viraram `EXCECOES_CONHECIDAS`. Nenhuma
  violação ficou sem causa:

  | Exceção | Cenários | Desacordo | Fecha em |
  |---|---|---|---|
  | `SEM_ZONAS` | 280 | 1 confirmado: a etapa não é corrigida contra o teto | 1.1 |
  | `TIPO_NAO_CANONICO` | 28 | 5 confirmado: " facil " escapa da correção do cabeçalho | 1.2 |
  | `PISO_DESFAZ_TETO` | 126 | 3 confirmado: com teto 4:54, "4:24-6:54" vira "3:51-6:21" | 1.4 |
  | `FORMATO` | 144 | 4 confirmado: faixa leniente, faixa sem `/km` e ritmo único | 1.5 |

  A contagem é da primeira exceção que casa, na ordem da lista.
- **Desacordo 2 (PROVA)** fica fora da grade, porque a PROVA real não passa por `normalizar`. Ele é
  coberto pelo teste do checker na 1.3.
- **Z2/Z1:** aquecimento, desaquecimento e recuperação saem da normalização sem ritmo. O fator Z2 só
  deriva a distância, não escreve ritmo, então não há o que o teto acuse e não existe exceção Z2/Z1.
- **A2 confirmada:** o prompt (`PlanoTreinoPromptBuilder.java:262` → `:380`) e a normalização
  (`PlanoLlmValidator.java:283-284`) chamam o mesmo `TreinoHistoricoProvider.prepararContexto`, com a
  mesma consulta de 4 semanas (`TreinoHistoricoProvider.java:56-58`). Só divergem se um treino entrar
  entre as duas chamadas.
- **Pendente, depende de dado de produção:** o valor de partida de `violacoes_plano{key=PACE_TETO}`, a
  frequência de texto livre (A6) e onde o baseline de aceitação é medido. Até lá vale a meta
  provisória de -50%.
