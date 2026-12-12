# Proposal: fix-coach-pending-plans-500

**Tamanho:** XS · **Trilha:** Fast (backend-only, uma anotação num service + um IT. Sem contrato de
API, sem migration, sem dependência nova, sem mudança de autorização ou de tenant)
**Iniciativa:** nenhuma — fix corretivo de regressão, fora do portfólio ratificado do G5
**Gaps:** nenhum
**Evidências:** V1 da `fix-athlete-visibility-predicate` (2026-12-12): `GET /api/v1/coach/planos/pendentes`
respondeu 500 em `develop` com o coach logado, enquanto `GET /api/v1/coach/planos/revisao?status=AGUARDANDO_REVISAO`
respondeu 200 com o mesmo plano.

## Status

Autorizada pelo fundador em 2026-12-12 ("siga"). `IMPLEMENTATION_AUTHORIZATION = GRANTED` para o
escopo abaixo.

## Achado

- `PlanoReviewServiceImpl.listarPlanosPendentes` não tem `@Transactional` e delega para
  `listarPlanosPorStatus` por chamada interna (`this`). A chamada interna não passa pelo proxy do
  Spring, então o `@Transactional(readOnly = true)` de `listarPlanosPorStatus` não se aplica.
- Com `spring.jpa.open-in-view: false` (todos os profiles), não há sessão Hibernate na requisição:
  `inicializarAssociacoes` → `Hibernate.initialize(plano.getTreinosPlanejados())` lança
  `LazyInitializationException`, traduzida em 500.
- Só falha com ≥ 1 plano `AGUARDANDO_REVISAO` na janela da query; lista vazia responde 200.
- Regressão de `dfc66d9` (2026-06-20, "refactor(review): elimina duplicação em listarPlanosPendentes…"),
  que removeu a anotação ao trocar a query própria pela delegação.
- Causa inferida do código e do contraste `/pendentes` 500 × `/revisao` 200 — o stack trace não foi
  lido. O IT do item 1.1 é o que a confirma (vermelho antes da correção).

## Impacto

Nenhum consumidor conhecido: o front tem `CoachPlanoReviewService.listarPendentes()` gerado, mas
nenhuma tela o chama (a fila usa `/revisao`); nenhuma referência nas skills do Hermes, nos testes do
backend ou nas specs. O endpoint segue público no contrato OpenAPI, então quebrado é pior que ausente.

## Escopo

- Restaurar `@Transactional(readOnly = true)` em `PlanoReviewServiceImpl.listarPlanosPendentes`.
- IT do endpoint com plano real (treinos e etapas) em `AGUARDANDO_REVISAO`.
- A janela da query (`semanaFim >= hoje`) não muda: plano pendente de semana encerrada continua fora
  da resposta, como hoje.

## Fora do escopo

- Remover o endpoint `/pendentes` ou o método gerado no front (muda contrato; decisão separada).
- Varredura de outras auto-invocações transacionais no backend.

## Critérios de aceite

- **A1** — `GET /api/v1/coach/planos/pendentes`, com JWT `ROLE_TECNICO` do tenant e ≥ 1 plano
  `AGUARDANDO_REVISAO` com treino e etapa, responde 200 e devolve exatamente esse plano, com o `id` do
  plano, o `id` do treino e a etapa conferidos.
- **A2** — planos de outro tenant e planos `APROVADO` não aparecem na resposta (comportamento atual
  preservado), conferido pela lista exata de IDs devolvidos.

## Processo (TDD — não é critério de aceite)

- **Vermelho com causa identificada:** antes da correção, o mesmo IT falha com 500 e a exceção
  resolvida é `LazyInitializationException` (capturada via `MvcResult.getResolvedException()` ou log do
  teste) — registrada no `tasks.md`. Depois, o mesmo IT, sem nenhuma outra alteração além da anotação,
  fica verde.
- O IT e sua classe-base **não** podem ser `@Transactional` (abriria sessão e mascararia o defeito);
  fixtures persistidas e commitadas antes da requisição, como em `AtletaTreinoNaoAprovadoIT`.

## Riscos

- **R1** — a causa real ser outra (o stack trace não foi lido em ambiente). Mitigação: o vermelho
  precisa mostrar `LazyInitializationException`; se o IT não ficar vermelho, ou falhar por outro
  motivo, parar e reabrir a investigação antes de corrigir.

## Rollback

Reverter o commit. Sem dado nem contrato afetado.
