---
seq: 26
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 2
reviewer: code-reviewer
verdict: não informado
commit: 38a888d7f888a8eecc4673e213dde078367bea42
date: 2026-12-28
---
**Rodada 2, commit 38a888d: nenhum achado Crítico nem Importante.** Revisão só por leitura; não rodei build nem testes, então a compilação e os resultados não foram confirmados.

**Verificado**
- **Lesão** (`OnboardingServiceImpl.java:322-334`): descrição, data e histórico vazios não apagam mais o que está gravado. A guarda de lesão ativa e a de primeira conclusão continuam. `detalheNaoPreenchidoPreservaHistorico` falharia sem a correção.
- **CA7/CA8** (`CadastroMinimoConsumidoresIT`): `conclusaoEncerra` e `edicaoEncerraENaoReabre` falhariam se a chamada a `encerrarSePronto` saísse da conclusão ou do `PUT`, ou se a pendência reabrisse. O mock de `AuthenticatedAtletaResolver` cobre o caminho real, porque `AtletaProgressServiceImpl:395` delega a ele.
- **Posse nas escritas:** o controller já passava `false`, então a remoção do flag não muda o comportamento. Os GETs mantêm o acesso do treinador. Não achei chamada com a assinatura antiga.

**Menor**
1. `OnboardingServiceImpl.java:213` e `:279`: o flag morto saiu da interface, mas ficou como literal em `validarPosseOuCoach(atletaId, false)`. Correção: extrair `validarPosse(atletaId)` para as escritas e deixar o `OuCoach` só nas leituras. Do mesmo tipo, `OnboardingController` sempre chama `toDraftInput(input, false)` (parâmetro `preenchidoPorCoach`, `OnboardingMapper.java:20`).
2. `OnboardingServiceImpl.java:303`: objetivo em branco passou a não sobrescrever o gravado, mas nenhum teste cobre isso; `respostaDoAtletaPrevaleceSemApagar` usa só `null`. Com o antigo `!isBlank()` o comportamento já era o mesmo, então é cobertura e não regressão. Os testes novos também não cobrem descrição e histórico preenchidos substituindo os antigos.
3. `OnboardingServiceImpl.java:332-333`: um `historicoLesoes` preenchido no rascunho substitui todo o histórico gravado, inclusive as linhas que `InjuryClearanceRule.java:67` acrescenta (ex.: "... liberada"). Cenário: atleta sem lesão ativa, com histórico do sistema, escreve "torci o pé em 2023" na primeira conclusão e as linhas anteriores somem. Isso já existia antes deste commit e o CA10 só proíbe apagar com vazio. Se o histórico deve ser acumulativo, concatenar.
4. `InjuryClearanceConcurrencyIT.java:370-373`: o comentário ("senão a conclusão recusa por 'atleta editado depois'") e o `setRestricoes("toque")` que ele justifica estão mortos, já que a recusa por `updatedAt` foi removida. Correção: apagar o bloco.
