---
seq: 9
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 5
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 3e2d77982dcc64610d0d50104e94b0be38d5b07992db7e114491c5b6760c4ac2
spec_files: proposal.md=d31ebd11dc31 design.md=66f7fb23208c specs/athlete-minimum-registration/spec.md=df46fd565b75
commit: 6b88e53f
date: 2026-12-27
---
## DoR `add-athlete-minimum-registration`: NOT READY

Base: backend `d041b35`, front `98b594f`. `reviews/` não foi lido. Passei um pouco das 600 palavras por causa das lentes obrigatórias.

### Critical

**C1. A liberação pode descartar em silêncio uma lesão informada pelo treinador.**
- **Spec:** `design.md:20`, "Atleta não pendente: 204 sem efeito".
- **Cenário:** a carteira mostra "Liberar para treino" (só falta o onboarding). O atleta conclui respondendo "sem lesão". O treinador, com a tela antiga, envia `temLesao=true` e a descrição. Recebe 204 e nada é gravado. O plano é gerado sem a restrição.
- **Código:** a conclusão encerra a pendência e grava a resposta do atleta (`OnboardingServiceImpl.java:315-321`).
- **Correção:** `temLesao=true` grava a lesão mesmo sem pendência (com a linha travada), ou responde 409. Incluir CA e teste dessa ordem.

### Minor (ajustar antes ou durante)
- `proposal.md:74` exige resposta de lesão do atleta "criado sob a regra"; `design.md:32` e a spec, do "pendente". Escolher um.
- O bloqueio precisa vir antes de `validarEstadoAtleta` (`PlanGenerationContextLoader.java:239-248`). Senão o pendente sem dias recebe erro genérico e conta para o corte (CA5). D3 só diz "antes do modelo".
- D2 não pede limpeza dos caches `atletas`, `atletas-list` e `metadados-atleta`, como em `InjuryClearanceServiceImpl.java:59-63`.
- DEC-8 (nível só do treinador): o onboarding ainda coleta nível (`OnboardingSobreVoceStep.tsx:63`) e D4 o grava. Declarar que fica com `add-athlete-self-completion`.
- Editar o cadastro depois do rascunho gera 409 na conclusão (`OnboardingServiceImpl.java:296-303`), e isso ficará comum. Testar se regravar o rascunho sem mudanças destrava (não verificado).
- Usuário com papéis `ATLETA` e `TECNICO` passaria o `@PreAuthorize` e pularia a checagem de posse (`OnboardingController.java:141-144`).
- A métrica não tem meta.
- Falta teste de concorrência em Postgres.

### Lentes
**L1 aplica.**
- L1.1: `PUT` `AtletaServiceImpl.java:133`; conclusão `OnboardingServiceImpl.java:267`; liberação nova (D1); `createAtleta` usa a transação do `save`.
- L1.2: liberação de lesão pelo `PUT` e prova alvo na conclusão: não conferi a propagação da primeira; a segunda é chamada interna.
- L1.3: nada novo fora da transação.
- L1.4: uma conexão esperada (não medido).

**L2 aplica.**
- L2.1: gravam `Atleta`: `AtletaServiceImpl.java:109,165,203`, `OnboardingServiceImpl.java:322`, `InjuryClearanceServiceImpl.java:76,127`, `AthleteInviteServiceImpl.java:262`, `UsuarioSyncServiceImpl.java:166`. Os updates dirigidos (`AtletaRepository.java:196-281`) não tocam os campos novos.
- L2.2: os saves de atletas existentes travam a linha; a criação não precisa.
- L2.3: tratado em `OnboardingServiceImpl.java:285-286`.
- L2.4: coberto pelas travas; `PUT` parcial preserva.
- L2.5: a geração não precisa (a pendência não volta).
- L2.6: não previsto.

**L3 aplica.**
- L3.1: carteira, geração, lote, prompt, telas.
- L3.2: nenhum filtro que esconda o pendente foi verificado.
- L3.3: inativo dá 404.
- L3.4: não se aplica.
- L3.5: exclusão e lesão cobertas, exceto C1.
- L3.6: a carteira já consulta por atleta (`CoachDashboardServiceImpl.java:290-316`); D5 não acrescenta.
- L3.7: `objetivo` vai ao prompt (`PlanoTreinoPromptBuilder.java:498`); neutralização não conferida.

**L4 aplica.**
- L4.1: exclusão transacional (`AtletaServiceImpl.java:187-208`).
- L4.2: textos de lesão anulados; liberação de inativo dá 404.
- L4.3: gate de consentimento não conferido.

**L5 aplica.**
- L5.1: liberação 422/404; `POST` 400.
- L5.2: o 422 ecoa a mensagem de domínio (`GlobalExceptionHandler.java:436`).
- L5.3: não conferido.
- L5.4: repetir dá 204 (ver C1).
- L5.5: `@RequireTenant`, 404.
- L5.6: capability nova.
- L5.7: o motivo do lote chega à tela (`planGenerationStore.ts:188-200`, `BatchPlanDialog.tsx:245`).

**L6 aplica pouco.**
- L6.1: fonte do timestamp não dita; a ordem não importa.
- L6.2 e L6.3: não se aplicam.

**L7 não aplica** (sem service worker, sessão ou biblioteca nova); L7.1 a L7.4 ficam sem resposta.

**L8 aplica.**
- L8.1: ver o Minor "criado sob a regra".
- L8.2: tasks têm verificação, sem fixture detalhada.
- L8.3: CA4 confere a ausência de plano.
- L8.4: não conferido.
- L8.5: falta a ordem de C1.
- L8.6: E2E com API simulada; porta e isolamento não ditos.
- L8.7: divergência do CA10.
- L8.8: V1 a V3 têm dono e prazo.

**L9 aplica.**
- L9.1: cinco ou mais lentes; a divisão foi feita (DEC-11).
- L9.2: a irmã não está mergeada, vai na mesma promoção.
- L9.3: próxima migration é V129 (última V128).
- L9.4: limitações descritas; tamanho não medido.

### Decisões conferidas
- **Sustentam:**
  - D1, nunca volta a nulo (todos os saves existentes travam).
  - D3, subclasse de exceção com captura própria no lote (`BatchPlanProcessor.java:182`).
  - D4, papéis atuais e rota do treinador (`App.tsx:131`).
  - D5 e CA14: o diálogo já envia só o alterado (`AtletaDialog.tsx:100-110`).
  - D7, número da migration e `objetivo` `nullable = false` (`Atleta.java:59`).
- **Não sustenta:** D2, "204 sem efeito" (C1).
- **Não conferidas:** `NOT NULL` em produção; rollback com o Flyway; telas com campos vazios; cálculo de carga com atleta mínimo.

VEREDITO: NOT READY
