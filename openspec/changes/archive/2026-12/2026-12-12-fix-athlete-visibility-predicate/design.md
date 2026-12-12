# Design: fix-athlete-visibility-predicate

Referências de linha são de `develop` em `d4ae47d`.

## D1 — O predicado é uma constante JPQL, e só ela

A regra "plano visível ao atleta" vira uma constante nomeada, com alias fixo `ps`, no
`PlanoSemanalRepository` (onde a regra já mora):

```java
/** Único ponto da regra de visibilidade ao atleta. Alias obrigatório: ps. Decisão P-01 mora aqui. */
String VISIVEL_AO_ATLETA = """
        (ps.reviewStatus = br.com.menthoros.backend.enums.PlanoReviewStatus.APROVADO
         OR (ps.reviewStatus = br.com.menthoros.backend.enums.PlanoReviewStatus.AGUARDANDO_REVISAO
             AND ps.motivoReabertura IS NOT NULL))
        """;
```

`findVisiveisParaAtletaOrderBySemanaInicioDesc` (`M5`) passa a concatenar a constante; a consulta nova
de treinos (`D2`) também. Concatenação de constante em `@Query` é resolvida em compilação.

**Proibido:** um gêmeo em memória (`plano.isVisivelAoAtleta()`, `if (reviewStatus == ...)` em service).
Duas implementações da mesma regra é exatamente o defeito que a change conserta. Se algum ponto
precisar da resposta para uma entidade já carregada, ele consulta o repositório.

Alternativas descartadas:

- **JPA `Specification`**: exigiria `JpaSpecificationExecutor` nos dois repositórios e reescrever as
  consultas com `@Query` em Criteria. Mais código para o mesmo efeito.
- **Filtro em memória no service** (`stream().filter(tp -> tp.getPlanoSemanal()...)`): carrega o plano
  de cada treino por lazy load e deixa a regra em dois lugares (a consulta de plano continua em JPQL).
- **`@Filter` do Hibernate**: gate implícito, fácil de esquecer de ligar — o mesmo modo de falha atual.

## D2 — Consulta nova de treinos visíveis; a antiga fica para o treinador

```java
@Query("""
   select tp from TreinoPlanejado tp
   join tp.planoSemanal ps
   where tp.atleta.id = :atletaId
     and ps.assessoria.id = :tenantId
     and tp.dataTreino between :dataInicio and :dataFim
     and """ + PlanoSemanalRepository.VISIVEL_AO_ATLETA + """
   order by tp.dataTreino ASC, tp.criadoEm ASC, tp.id ASC
   """)
List<TreinoPlanejado> findVisiveisParaAtletaNoPeriodo(atletaId, tenantId, dataInicio, dataFim);
```

- Mesma ordenação de `M1`, para não mudar qual treino é "o primeiro" quando o plano é visível.
- Tenant explícito na consulta, como `M5` — hoje `M1` depende só da validação prévia do atleta.
- Trocam para ela: `AtletaTreinoHojeServiceImpl.planejadoDeHoje` (`:85-88`, atende `M2` e `M3`) e
  `AtletaProgressServiceImpl.getHome` (`:221-225`).
- `findByAtletaIdAndDataBetween` permanece para `MetricasAdesaoService`, `CandidateSelector`,
  `CoachAttentionQueueServiceImpl` e `ReconciliacaoPendentesServiceImpl`, com javadoc: "sem predicado
  de aprovação — não usar em superfície do atleta".

`N8` (plano mais novo não aprovado, anterior aprovado, mesmo dia) cai da consulta: só entram treinos
de plano visível, então o do plano anterior é o primeiro. Sem lógica adicional.

## D3 — Pulo sobre treino não visível é indistinguível de "sem treino hoje"

`pularHoje` já lança `DomainRuleViolationException("Não há treino planejado para hoje")` quando
`planejadoDeHoje` volta vazio. Com `D2`, o treino não visível cai nesse mesmo ramo: mesma exceção,
mesma mensagem, mesmo status HTTP. Nada é gravado e o contador `atleta_treino_pulo_total` não
incrementa, porque a exceção sai antes dos dois.

Não criar mensagem própria ("treino em revisão"): revelaria ao atleta a existência do conteúdo.
`getTreinoHoje` devolve `Optional.empty()` — a resposta atual de "dia sem treino". Sem mudança de
contrato.

## D4 — `P-01` em um ponto

A decisão sobre plano reaberto está inteira dentro da constante de `D1`:

| Opção | O que muda |
|---|---|
| Estado atual (esta change) | nada — semântica de `M5` |
| `A` esconder | remover o ramo `AGUARDANDO_REVISAO` da constante |
| `B` marcar e congelar por treino (ratificada 2026-12-11) | change 2 acrescenta cláusula por treino nas consultas que devolvem ou checam treino (`D2`, `D6`, `D7`); a constante não muda |
| `C` versão da semana | fora de `M`; escopo reaberto antes |

Os critérios `A1`–`A4` e `A6`–`A9` não dependem da opção.

## D5 — Documentação que afirmava a garantia

- Javadoc de `findVisiveisParaAtletaOrderBySemanaInicioDesc`: a frase "um plano nunca aprovado
  continua invisível ao atleta" passa a apontar para a constante e a dizer que vale para as consultas
  que a usam.
- Javadoc de `PlanoService.buscarPlanoPorAtleta` (`@param apenasAprovados ... só vê APROVADO`):
  corrigir para a regra real.
- `PlanoReviewStatus` **não** é tocado (restrição do handoff §2).
- A descrição `@Operation` do `PlanoTreinoController` ("ATLETAs recebem apenas planos APROVADOS") fica
  como está: mexer no texto regenera o cliente OpenAPI do front, e o front está fora da change.

## D6 — Escrita por ID: só treinador escapa do gate

`marcar-realizado` e `marcar-perdido` chegam ao treino por ID, não pela consulta de `D2`. São usados
pelo treinador (`PlanosDialog`), que precisa continuar operando em qualquer plano.

- Consulta nova, usando a mesma constante de `D1`:
  `TreinoPlanejadoRepository.existsVisivelParaAtleta(treinoId, tenantId)`.
- `AuthenticatedAtletaResolver.atuaComoTreinador()`: `true` para `TECNICO` ou `ADMIN`. O gate é
  `!atuaComoTreinador()`, e não `atuaComoAtleta()`: este último é falso para `VISUALIZADOR` e para token
  sem papel, que passariam.
- Em `TreinoServiceImpl`, um método privado ao lado de `exigirPosseDoAtleta`: se não atua como treinador
  e o treino não é visível, lança `DomainNotFoundException("Treino planejado não encontrado")` — a mesma
  resposta de ID inexistente, para não revelar o conteúdo oculto.
- `marcarTreinoPerdido`: o gate vem logo após `findByIdAndTenantId`, **antes** da posse e da checagem de
  status. Depois da posse, o `404` "Atleta não encontrado" (diferente do de ID inexistente) revelaria o
  treino oculto de outro atleta; depois do status, o erro de "já realizado" também.
- `resolveTreinoPlanejado`: o gate vem logo após `findByIdAndTenantId` e **antes** de "não pertence ao
  atleta". Senão um atleta que envia o próprio `atletaId` com o ID de um treino oculto de outro atleta
  recebe um erro diferente de ID inexistente, e descobre que o treino existe.
- `addTreino`, nova ordem: atleta no tenant → posse → planejado com o gate → duplicidade por
  `externalId` → gravação. Hoje a duplicidade vem primeiro e devolve o realizado sem checar nada. Para o
  treinador, o service continua devolvendo a duplicata; a única diferença é que um ID de planejado
  inexistente passa a dar `404` também nesse caso. **Correção (2026-12-11, seção 3):** a resposta HTTP
  da duplicata nunca foi `201`: o controller converte o realizado fora da sessão e falha com
  `LazyInitializationException` em `etapasRealizadas` (`500`), antes e depois desta change. Defeito
  pré-existente, fora do GAP-142; ver "Resultado da implementação" no `proposal.md`.

A checagem pergunta ao repositório; não há `if (reviewStatus == ...)` no service (`D1`).

## D7 — Registro manual: o gate fica na busca do planejado

`findFirstForManualMatch` ganha `JOIN tp.planoSemanal ps` e a constante de `D1` no `WHERE`. Assinatura,
ordenação e `LIMIT 1` não mudam; nenhuma linha de `TreinoServiceImpl.registrarTreinoManualAtleta` muda.

- Sem planejado visível, o método já segue pelo ramo "sem match": grava o realizado, recalcula a carga e
  não toca planejado, plano nem resultado de prova. O atleta não perde o registro nem recebe erro.
- Com planejado visível e não visível no mesmo dia e tipo, o visível vence, mesmo que o outro seja mais
  antigo ou seja o `PROVA` vinculado: o filtro age antes da ordenação.
- Sem condição por papel: o único chamador de produção é `AtletaTreinoController`.

## Plano de teste

Tudo local, com fixture sintética. Nada roda contra produção.

| Nível | Arquivo | Cobre |
|---|---|---|
| Repositório (mesmo estilo de `PlanoSemanalVisibilidadeAtletaTest`) | `TreinoPlanejadoVisibilidadeAtletaTest` (novo) | `N1`, `N2` (os 15 dias, parametrizado), `N4`, `N5`, `N6`, `N8`, `N9` (atleta dono consultado com outro tenant) contra `findVisiveisParaAtletaNoPeriodo` |
| Repositório | `PlanoSemanalVisibilidadeAtletaTest` (existente) | não regressão de `M5` depois da extração da constante |
| Service (Mockito, existentes) | `AtletaTreinoHojeServiceImplTest`, `AtletaProgressServiceImplTest` | stubs migrados para o método novo; `never()` sobre o método antigo; `N10` na home, onde a janela é definida |
| Integração (banco real) | `AtletaTreinoNaoAprovadoIT` (novo) | `A1`, `A2`, `A3` ponta a ponta: `GET hoje`, `GET home`, `POST pular` com plano `AGUARDANDO_REVISAO`; relê a linha e confere `status_treino`, `motivo_pulo`, `pulado_em` e o contador |
| Integração (banco real) | `TreinoPorIdNaoVisivelIT` (novo, ao lado de `TreinoPosseAtletaAccessIT`) | `A3b`: token de atleta dono + plano `AGUARDANDO_REVISAO` → `404` nos dois endpoints, linha inalterada, nenhum `TreinoRealizado` criado; token de treinador → as duas operações funcionam; plano `APROVADO` + atleta → funcionam; `VISUALIZADOR` → `404` (`N3f`); `externalId` existente → `404` (`N3g`); ID de treino oculto de outro atleta → `404` (`N3h`); `externalId` de atleta de outro tenant → `404` (`N3i`) |
| Repositório | `TreinoPlanejadoVisibilidadeAtletaTest` (o mesmo, novo) | `A3c` contra `findFirstForManualMatch`: plano não visível → vazio; visível → encontra; os dois no mesmo dia → o visível |
| Repositório | `TreinoPlanejadoManualMatchProvaTest` (existente) | não regressão da preferência por `PROVA` vinculado; a fixture já usa plano `APROVADO` |
| Integração (banco real) | `RegistroManualNaoVisivelIT` (novo) | `A3c`: `POST /me/treinos` com plano `AGUARDANDO_REVISAO` → realizado gravado sem vínculo, planejado relido inalterado (casos `PENDENTE` e `PERDIDO` com pulo); plano `APROVADO` → vincula e marca `REALIZADO` |
| Estrutural | `VisibilidadeAtletaPredicadoUnicoTest` (novo, JUnit puro, lê `src/main`) | `A6`: `PlanoReviewStatus` não aparece em `AtletaTreinoHojeServiceImpl`, `AtletaProgressServiceImpl` nem `TreinoServiceImpl`; a constante é referenciada pelas quatro consultas (plano, `findVisiveisParaAtletaNoPeriodo`, `existsVisivelParaAtleta`, `findFirstForManualMatch`) |

`A1`, `A2` e `A3` têm asserção própria no IT — os três testes de não exposição exigidos pela
iniciativa.

## Rollback

Reverter o commit de merge. Sem migration, sem dado gravado pela change, sem mudança de contrato: o
rollback devolve o comportamento anterior (com o defeito) sem passo manual.
