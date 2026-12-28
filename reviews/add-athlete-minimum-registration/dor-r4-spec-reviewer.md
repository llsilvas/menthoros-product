---
seq: 7
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 4
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: c6f9aa73bda3f12613bb2eed4a98bc5bd9d2fee56f9668b5752bb69131910c3a
spec_files: proposal.md=0bd6ee7a3bd5 design.md=2eb4f584e748 specs/athlete-minimum-registration/spec.md=0cb07bcc07b6
commit: 12f23c3d
date: 2026-12-27
---
**DoR — add-athlete-minimum-registration: NOT READY.** Não li `menthoros-product/reviews/`. Base: backend `.../apps/menthoros-backend` e front `.../apps/menthoros-front`; a referência informada é d041b35 / 98b594f e li a árvore atual, sem conferir o HEAD.

## Lacunas

**Major 1. O onboarding não exige a resposta sobre lesão.**
- A spec afirma que exige (`proposal.md:26-27`, DEC-12), mas D1 só olha o perfil `COMPLETO` (`design.md:8-9`).
- A etapa "Saúde" é opcional, com botão "Pular" (`AthleteOnboardingPage.tsx:65-70`). O DTO não obriga `temLesao` (`AtletaOnboardingInputDto.java:35`), e a conclusão só exige a marca (`OnboardingServiceImpl.java:292`).
- Cenário: o treinador pula "Saúde" e o atleta é liberado sem resposta. A conclusão ainda grava `temLesao=null` sobre o `false` do cadastro. Também apaga `historicoLesoes` e `dataUltimaLesao` preenchidos antes, quando não há lesão ativa (`:315-320`).
- D7 (`design.md:52`) e CA8 não cobrem esses campos.
- Correção: decidir se `temLesao` nulo no rascunho bloqueia a conclusão (ou vira item pendente), estender D7 aos campos de saúde e criar o critério.

**Minor**
- A conclusão troca os dias sem limpar `diaPreferidoLongo` fora deles, ao contrário do PUT (`AtletaServiceImpl.java:154-157`). O rascunho nasce vazio e o treinador redigita os dias, então o atleta pode contar como completo com o longão num dia indisponível.
- Editar o atleta depois de salvar o rascunho gera 409 na conclusão (`OnboardingServiceImpl.java:296-303`), e a tela mostra erro genérico. Não medi se reenviar um rascunho igual atualiza `atualizadoEm`. Testar a ordem rascunho, edição, conclusão.
- O spec delta não tem cenários para CA2 (edição), CA5 (três ou mais pendentes) e CA9.
- E2E (2.4) sem comando.

## Lentes
- **L1 aplica.** 1: `updateAtleta` e `concluirOnboarding` são `@Transactional`; `createAtleta` usa só a do `save`. 2: `montarContexto` entra por autoinvocação na mesma transação; propagação dos demais colaboradores não conferida. 3: nada novo fora dela. 4: não conferido.
- **L2 aplica.** 1: writers de `Atleta`: `AtletaServiceImpl:109,165,203`, `OnboardingServiceImpl:322`, `AthleteInviteServiceImpl:262`, `UsuarioSyncServiceImpl:166`, `InjuryClearanceServiceImpl:76,127`; zonas por update dirigido. A flag só é escrita na criação. 2: update, delete e conclusão travam a linha; os demais não conferidos. 3: a conclusão já faz `lockRow` e `refresh`. 4: a conclusão sobrescreve (Major 1). 5: geração em voo não revalida; sem efeito relevante aqui. 6: a task 1.1 usa Postgres; não há teste de lock novo.
- **L3 aplica.** 1: carteira, perfil, `/atletas`, fila de atenção, prompt, carga e lote. 2: nenhum filtro visto esconde o pendente. 3: atletas anteriores têm regra própria. 4: não se aplica. 5: a conclusão é o vizinho descoberto acima. 6: D1 proíbe N+1 e a task 1.3 conta consultas. 7: nenhum texto livre novo.
- **L4 aplica (saúde).** 1: exclusão transacional, inalterada. 2: inalterado. 3: nenhum gate novo; consentimento não conferido.
- **L5 aplica.** 1: 400 e 422; o 409 de e-mail duplicado não conferido. 2: a mensagem lista só campos. 3: nenhum id novo. 4: repetir o POST com o mesmo e-mail colide na unicidade. 5: não conferido. 6: capability nova. 7: o motivo chega à tela (`planGenerationStore.ts:200`, `BatchPlanDialog.tsx:245`).
- **L6 aplica (409 da conclusão).** 1: `updatedAt` contra `atualizadoEm`. 2 e 3: não se aplicam.
- **L7 aplica pouco.** 1 e 3: não conferidos. 2: não se aplica. 4: comportamento do Hibernate no 409 não medido.
- **L8.** 1: "onboarding concluído" diverge do código (Major 1). 2: nível e comando dados; fixtures genéricas. 3: CA4 exige que nada seja gravado. 4: não especificado. 5: ordem rascunho e edição faltando. 6: API simulada em `tests/e2e/coach`; porta não dita. 7: ver Minor do delta. 8: V1 a V3 têm dono e prazo.
- **L9.** 1: trilha Full; a divisão foi feita (self-completion). 2: a irmã sobe junta, revisada à parte. 3: "próximo número livre". 4: o limite de e-mail entre assessorias está descrito.

## Decisões conferidas
**Sustentam:**
- D2 (criação só por `createAtleta`).
- D3 (o lote hoje troca a mensagem e conta a falha, `BatchPlanProcessor.java:182-188`; a validação vem antes do modelo).
- D4 (grupo `OnCreate`; `idade` é `int`).
- D7, para os quatro campos citados.
- DEC-15 (`OUTRO` existe).

**Não sustenta:** a parte de DEC-12 sobre a resposta de lesão.

**Não conferidas:** `objetivo NOT NULL` em produção e o rollback em execução.

VEREDITO: NOT READY
