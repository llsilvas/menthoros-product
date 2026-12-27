**Tamanho:** S · **Trilha:** Full
**Iniciativa:** nenhuma — correção de perda de dado na edição de atleta
**Gaps:** nenhum
**Evidências:** Definition of Ready de `add-athlete-minimum-registration` em 2026-12-27 (commit `6c812c7b`)

## Why

`PUT /api/v1/atletas/{id}` substitui o registro inteiro: campo ausente vira nulo
(`AtletaMapper.updateEntity`, sem estratégia para nulos, `@7ab7b6fa`). E o diálogo de edição reenvia tudo o
que carregou (`AtletaDialog.tsx:73-89@1a94eda`). Se o atleta informa uma lesão sem evento de reporte (a
conclusão do onboarding não grava evento) com o diálogo aberto, salvar qualquer outro campo envia o
`temLesao=false` antigo e libera a lesão (`AtletaServiceImpl.updateAtleta`).

## What Changes

1. No `PUT`, campo ausente ou nulo preserva o valor atual, inclusive `temLesao`, e-mail e descrição da lesão.
   Única exceção: o dia longo que ficar fora dos dias novos é limpo (CA4).
2. O diálogo de edição envia só o que o treinador alterou (e `nome`).
3. O `POST` não muda.

## Critérios de aceite

- **CA1:** Dado um atleta com e-mail e lesão ativa descrita, quando chega um `PUT` só com `nome`, então
  nenhum outro campo muda e não há liberação de lesão.
- **CA2:** Dado o diálogo aberto antes de o atleta registrar lesão, quando o treinador salva outro campo,
  então a lesão permanece.
- **CA3:** Dado um atleta lesionado, quando o treinador desmarca a lesão e salva, então ela é liberada como
  hoje, inclusive a recusa quando há reporte não visto.
- **CA4:** Dado um `PUT` que muda os dias e deixa o dia longo atual fora deles, então o dia longo é limpo.
- **CA5:** Dado o treinador, quando apaga o e-mail no diálogo, então o e-mail é enviado vazio e gravado
  vazio, como hoje.
- **CA6:** Dado um atleta sem lesão ativa que tem descrição gravada, quando chega um `PUT` sem `temLesao` nem
  descrição, então a descrição e o histórico não mudam.
- **CA7:** Dado um `PUT` com `objetivo` em branco, então ele é recusado (400), como hoje.

## Non-goals

- Cadastro mínimo (`add-athlete-minimum-registration`, que depende desta change).
- Controle de versão no `PUT`; duas edições do mesmo campo continuam valendo a última.

## Impact

- **Repos:** backend e front. **Schema:** nenhum.
- **API:** `PUT` passa a aceitar ausência de qualquer campo exceto `nome`.
- **Ordem:** publicar o backend primeiro; reverter o front primeiro. O front antigo funciona com o backend
  novo; o contrário não.

## Métrica de sucesso

Nenhuma liberação de lesão registrada pelo cadastro sem o treinador ter desmarcado a caixa (coberta por
teste; sem medição em produção).
