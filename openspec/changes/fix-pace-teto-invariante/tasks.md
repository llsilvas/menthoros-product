# Tasks — fix-pace-teto-invariante

Repo: `apps/menthoros-backend`. Validação de cada bloco: `./mvnw clean test`. Antes do PR:
`./mvnw clean verify`. Sequência: 0 (descobrir), depois 1 (corrigir). A grade vem antes de qualquer
fix, para catalogar todos os desacordos e não só os que foram lidos no código. Nenhum código muda de
classe nesta change: isso é escopo de `deepen-pace-validator-teto-invariante`.

## 0. Grade do invariante "normalizado não viola PACE_TETO"

- [ ] 0.1 Criar `NormalizacaoDeTreinoInvarianteTetoTest` (novo, `@ParameterizedTest` + `@MethodSource`,
      sem dependência nova). Ele testa pela interface `NormalizacaoDeTreino#normalizar`, com
      colaboradores reais, no molde de `NormalizacaoDeTreinoInvarianteTotalTest`. Grade:
      - tipo: REGENERATIVO, FACIL, CONTINUO, LONGO, FARTLEK, TEMPO_RUN, INTERVALADO, TIRO, SUBIDA, PROVA;
      - atleta: com zonas de pace (limiar) e sem zonas (`zonasPace == null`);
      - teto e piso: derivados de `PaceHistoricoFormatter.calcularTetoPorTipo`/`calcularPisoPorTipo`
        sobre histórico sintético, com teto para todo tipo. Sem teto ou sem ritmo não há o que acusar, e
        o invariante vale trivialmente, por isso essas dimensões ficam fora;
      - ritmo do cabeçalho e de cada etapa: mais rápido que o teto, igual, mais lento;
      - formato: faixa ("5:00-5:30/km") e ritmo único ("5:00/km");
      - amplitude: estreita, e larga o bastante para teto e piso não caberem juntos (D1);
      - teto mais lento que a zona inteira, e teto dentro da zona.
      Invariante, para todo cenário aceito (sem `LLMException`): `PlanQualityChecker.check(plano,
      [PACE_TETO com o mesmo teto])` não contém violação `PACE_TETO`.
      O teste imprime o denominador, os rejeitados e os aceitos por tipo. **Um tipo com zero aceitos é
      falha.** Texto livre não entra na grade (o CA8 tem teste próprio, na task 1.6).
      verify: roda em `develop` e lista os cenários que violam, com nome legível.
- [ ] 0.2 Registrar em "Achados da grade":
      - os desacordos confirmados (A1);
      - se os dois chamadores de `calcularTetoPorTipo` recebem o mesmo histórico (A2);
      - o valor de partida de `violacoes_plano{key=PACE_TETO}` e o alvo numérico da métrica;
      - a frequência de texto livre (A6);
      - se o baseline de aceitação é medido sobre o plano depois da normalização.
      Um desacordo que não é da regra de teto vira exceção catalogada com follow-up e não é corrigido
      aqui.
      verify: seção preenchida; alvo da métrica anotado no `proposal.md`.

## 1. Fechar os desacordos

Escrever um teste antes de cada fix. Quando o CA fala em normalizar, o teste de comportamento entra
por `NormalizacaoDeTreino#normalizar`. As bordas ficam em `PaceValidatorTest`.

- [ ] 1.0 Rebase sobre `origin/develop`.
      verify: `./mvnw clean test` verde depois do rebase.
- [ ] 1.1 Teto sem zonas de pace (CA2): teste via `normalizar` com `zonasPace == null` e etapa
      PRINCIPAL mais rápida que o teto. Fix no guard de `corrigirPaceZona`
      (`NormalizacaoDeTreino.java:667`) e na saída cedo de `validarZonaEtapa`
      (`PaceValidator.java:149`): sem zonas, a etapa só é deslocada para o teto. Mesmo tratamento para
      zonas incompletas e para tipo de etapa fora da tabela: o teto é aplicado, a correção por zona não.
      verify: `./mvnw test -Dtest='PaceValidatorTest,NormalizacaoDeTreinoTest'`
- [ ] 1.2 PROVA isenta do teto no corretor (CA3, D4): o teto não desloca o cabeçalho nem as etapas de
      PROVA. Piso e `sanear` continuam agindo, com um caso de teste para cada.
      verify: `./mvnw test -Dtest='PaceValidatorTest,NormalizacaoDeTreinoTest'`
- [ ] 1.3 PROVA isenta no verificador (CA4): caso novo em `PlanQualityCheckerTest`;
      `verificarPaceTeto` pula PROVA.
      verify: `./mvnw test -Dtest=PlanQualityCheckerTest`
- [ ] 1.4 Teto vence o piso (CA5, D1): em `PaceValidator.validar`, depois do piso, limitar a borda
      rápida ao teto. Casos:
      - 5:00–7:00 com teto 4:54 e piso 6:15;
      - teto igual ao piso (a faixa vira ponto);
      - só teto;
      - só piso (comportamento atual preservado).
      verify: `./mvnw test -Dtest=PaceValidatorTest`
- [ ] 1.5 Ritmo único (CA6, CA7, D2, D3): o corretor desloca o ritmo único mais rápido que o teto para
      o teto, mantendo o formato de ritmo único. `sanear` descarta ritmo único fora de 2:30–12:00/km.
      Casos de borda: 2:30 e 12:00 exatos ficam; 2:29 e 12:01 saem.
      Implementação: `PaceValidator.parsear` aceita ritmo único como faixa degenerada (min = max), e
      `formatar` devolve ritmo único quando min == max. Não há parser novo, e o caso "teto igual ao
      piso" da 1.4 sai no mesmo formato. Ritmo único recebe só o teto: `validarZonaEtapa` não aplica a
      correção por zona a ele (D2). Caso de teste: ritmo único fora da zona e mais lento que o teto sai
      intacto.
      verify: `./mvnw test -Dtest='PaceValidatorTest,NormalizacaoDeTreinoTest'`
- [ ] 1.6 Texto livre (CA8): teste que afirma que o texto fica inalterado e que a violação `PACE_TETO`
      é emitida.
      verify: `./mvnw test -Dtest='NormalizacaoDeTreinoTest,PlanQualityCheckerTest'`
- [ ] 1.7 Arredondamento "segundo de cima" (`PaceValidator.java:66` e `:169`): vira um helper privado,
      porque a 1.4 e a 1.5 já mexem nessas linhas. Teto fracionário já tem cobertura em
      `PaceValidatorTest` (`:133`, `:259`); não entra teste novo.
      verify: `./mvnw test -Dtest=PaceValidatorTest`
- [ ] 1.8 Demais desacordos de teto catalogados na 0.2: um teste por desacordo, antes do fix.
      verify: grade 0.1 verde, sem exceção de teto em aberto.
- [ ] 1.9 Gate final.
      verify: `./mvnw clean verify`; CA1–CA9 conferidos um a um; o PR lista todo teste cuja expectativa
      mudou e a decisão (D1–D4) que o justifica (CA9).

## Achados da grade

(preencher na task 0.2)
