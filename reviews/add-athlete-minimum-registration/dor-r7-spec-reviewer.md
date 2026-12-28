---
seq: 13
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 7
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: ec1162aca70ec5ff84f27743c150bf8d1d62ebe327317faa56660c4c427a52b5
spec_files: proposal.md=a9a9d6071f6c design.md=8fd543057cec specs/athlete-minimum-registration/spec.md=7d2c50fdf8c4
commit: 822a4f08
date: 2026-12-27
---
**DoR `add-athlete-minimum-registration`: NOT READY, por uma lacuna Major.** Não li `menthoros-product/reviews/`. Passei do limite de 500 palavras por causa das lentes obrigatórias.

## Lacunas

**Major 1: a edição do treinador pode ser desfeita em silêncio (D4, CA17).**
- **Spec:** `design.md:43-46` diz que gravar o valor do PUT no rascunho impede o rascunho antigo de desfazer a edição, contando com o 409 para forçar a recarga.
- **Código:** o 409 só existe em `concluir` (`OnboardingServiceImpl.java:296-302`). O salvamento substitui todos os campos, sem versão (`:228-246`), e o front envia o rascunho inteiro que carregou, a cada etapa (`useOnboarding.ts:54`, `AthleteOnboardingPage.tsx:121,132`).
- **Cenário:** o atleta abre o formulário com objetivo "10 km"; o treinador muda para "meia"; o PUT grava "meia" no rascunho; o atleta toca "Avançar" e regrava "10 km". `atualizado_em` fica posterior à edição, `concluir` responde 200 e o atleta volta a "10 km".
- O CA17 só cobre o caso em que o atleta recarrega, e nada o obriga a isso.
- **Correção:** definir como o salvamento com rascunho obsoleto é recusado ou mesclado (por exemplo, versão no `POST /onboarding`), e um CA com a aba aberta, sem recarga.

**Minor**
- Liberar com `temLesao=true` quando já há lesão ativa sobrescreve a descrição reportada pelo atleta e não cancela o pedido de liberação pendente. O reporte cancela (`InjuryClearanceServiceImpl.java:77-81`).
- A métrica não tem meta nem item pós-deploy para o tempo "depois" (só V1 mede o antes).
- O corpo e o `code` do 422 da liberação não estão definidos.
- `add-athlete-self-completion` está desatualizada. Não há dependência de código, mas a promoção conjunta (DEC-11) fica presa a ela.

## Lentes
**L1 aplica.**
- L1.1: PUT (`AtletaServiceImpl.java:133`), exclusão (`:187`), conclusão (`OnboardingServiceImpl.java:267`). `createAtleta` usa só a transação do `save` (`:98-110`).
- L1.2: `registrarLiberacaoPeloCadastro` é `MANDATORY` (`InjuryClearanceServiceImpl.java:167`); `montarContexto` roda na transação de quem chama.
- L1.3: só o ledger na exclusão (`REQUIRES_NEW`), que não muda.
- L1.4: não verificado.

**L2 aplica.**
- L2.1: escritores de `Atleta`: `AtletaServiceImpl:109` (insert), `:165`, `:203`; `InjuryClearanceServiceImpl:76,127`; `AthleteInviteServiceImpl:262`; `UsuarioSyncServiceImpl:166`; `OnboardingServiceImpl:322`; a liberação nova. Escritores do rascunho: `OnboardingServiceImpl:246,325`, `InjuryClearanceServiceImpl:186`, o PUT novo.
- L2.2: os updates de `Atleta` usam trava. `salvarRascunho` não tem trava nem versão (Major 1). Ordem: atleta, depois rascunho.
- L2.3: a conclusão já faz `refresh` (`:285-286`).
- L2.4: sim no rascunho (Major 1); não em `Atleta`.
- L2.5: geração em voo não é problema, porque a pendência nunca reabre.
- L2.6: a task 1.5 pede Postgres.

**L3 aplica.**
- L3.1: carteira, geração, prompt, fila de atenção, perfil.
- L3.2: nenhum filtro que esconda o estado foi visto.
- L3.3: atletas anteriores à regra são tratados.
- L3.4: não se aplica.
- L3.5: exclusão e reporte de lesão tratados.
- L3.6: a task 1.3 conta consultas.
- L3.7: `descricaoLesao` chega ao prompt, com limite de 1000; neutralização não verificada.

**L4 aplica.**
- L4.1: exclusão transacional (`AtletaServiceImpl:186-208`).
- L4.2: o rascunho é anonimizado; regravação após a exclusão não verificada.
- L4.3: gate de consentimento não verificado.

**L5 aplica.**
- L5.1: 400, 403, 404 e 422 declarados; `code` ausente.
- L5.2 e L5.3: não verificados.
- L5.4: repetir `false` não tem efeito; repetir `true` regrava.
- L5.5: outro tenant e inexistente dão 403 (`TenantValidationAspect:82-98`).
- L5.6: capability nova.
- L5.7: o motivo do lote chega ao front (`planGenerationStore.ts:188-202`); a task 2.2 testa.

**L6 aplica.**
- L6.1: o 409 compara `updatedAt` da auditoria com `atualizadoEm` de `@PreUpdate`. O PUT grava os dois na mesma transação e a spec não fixa a ordem (parte do Major 1).
- L6.2 e L6.3: não se aplicam.

**L7 aplica.**
- L7.1: outra aba com formulário aberto é o Major 1.
- L7.2: erro vira toast e o formulário fica montado.
- L7.3: não verificado.
- L7.4: comportamento do Hibernate não medido em probe.

**L8 aplica.**
- L8.1: termos definidos.
- L8.2: gates e verificações por task.
- L8.3 e L8.4: não verificáveis antes dos testes.
- L8.5: falta a ordem do Major 1.
- L8.6: E2E com API simulada.
- L8.7: documentos coerentes.
- L8.8: V1 a V3 têm dono e prazo.

**L9 aplica.**
- L9.1: mais de quatro lentes; a divisão em duas changes foi feita.
- L9.2: a self-completion está só em `changes/`.
- L9.3: a última migration é V128, então a próxima é V129.
- L9.4: limitações descritas.

## Decisões conferidas
- **Sustentam:**
  - D1 (todos os updates de `Atleta` travam).
  - D2.
  - D3 (`BatchPlanProcessor:182-188`, `PlanGenerationContextLoader:203`).
  - D4 quanto a papéis, lesão e nível.
  - D5 (`AtletaInputDto`).
  - D7.
  - Premissas: `gravarTreino` sem chamador; acesso do treinador só pelo botão e pela rota.
- **Não sustenta:** D4 quanto a proteger a edição do treinador (Major 1).
- **Não verificadas:** `objetivo` `NOT NULL` em produção; D6 em todas as telas; specs E2E existentes.

VEREDITO: NOT READY
