---
seq: 15
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 8
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 8248638e4f9b3547b2417be7e8a1fdd94e991aa9904fbc2f4f06359ad4b6a72c
spec_files: proposal.md=50a68d5af8d7 design.md=05c5fb9354a2 specs/athlete-minimum-registration/spec.md=bf97d8c80347
commit: 63699c48
date: 2026-12-27
---
**DoR `add-athlete-minimum-registration`: NOT READY**, por uma única lacuna Major. Não li `reviews/`. Li o working tree em `develop`, sem conferir se o HEAD é `d041b35`/`98b594f`. Passei de 500 palavras por causa das lentes obrigatórias.

Caminhos relativos a `/Users/leandrosilva/dev/workspace/menthoros-workspace/`. `OSI` = `OnboardingServiceImpl.java`, `ASI` = `AtletaServiceImpl.java`.

## Major

**M1. Rascunho antigo preenchido pelo treinador sobrescreve o cadastro.** Em `design.md:45-47`, sai a recusa por `updatedAt` e afirma-se que "o que o atleta não respondeu não é gravado, então o valor do treinador permanece".
- O treinador hoje salva rascunho (`OnboardingController.java:48`).
- A tela carrega o rascunho inteiro e o reenvia (`useOnboarding.ts:37,54`).
- A conclusão copia esses campos para o atleta (`OSI:305-312`).
- Cenário: o treinador salva o rascunho com objetivo X e depois edita o cadastro para Y. O atleta abre, informa o relógio e conclui: X substitui Y sem aviso. Hoje isso dá 409 (`OSI:296-303`).
- `add-athlete-self-completion/design.md:8-11` ("só o que o atleta alterou") não fala desses rascunhos. Para retomar o próprio rascunho, a tela tende a reenviá-los.
- Não sei quantos existem em produção.
- **Correção:** decidir o destino dos rascunhos `RASCUNHO` com `preenchido_por_coach=true` (descartar ou zerar na migration) e criar um critério para isso. Precisa ser antes do primeiro save do atleta, que desliga a marca.

## Minor
1. `design.md:26-29`: dizer que pendente com campo faltando e `temLesao=true` recebe 422 sem gravar a lesão. "Sempre grava" é ambíguo.
2. D2: dizer se a liberação com lesão cria `InjuryEvent`.
3. D1 usa "pedido de liberação" para a liberação do cadastro, e D2 usa o mesmo termo para a de lesão.
4. CA7, segunda parte: com o CA3 de self-completion, o pendente não conclui com campo faltando. O teste exigirá estado montado à mão.

## Lentes
**L1 (aplica)**
- L1.1: PUT `ASI:133`, conclusão `OSI:267`; a liberação é nova e D1 exige transação.
- L1.2: `montarContexto` e prova-alvo são chamadas internas, na mesma transação. `registrarLiberacaoPeloCadastro` é `MANDATORY`.
- L1.3: o ledger em `REQUIRES_NEW` (`ASI:208`) não é afetado.
- L1.4: uma conexão nos caminhos novos.

**L2 (aplica)**
- L2.1: escritores de `Atleta`:
  - `ASI:109` (criação)
  - `ASI:165,203`
  - `InjuryClearanceServiceImpl:76,127`
  - `UsuarioSyncServiceImpl:166`
  - `AthleteInviteServiceImpl:262`
  - `OSI:322`
  - updates dirigidos em `AtletaRepository:197-278`
- L2.2: os saves de atleta existente usam lock. Não vi risco de apagar `registration_completed_at`.
- L2.3: `lockRow` seguido de `refresh` (`OSI:285-286`).
- L2.4: o PUT ignora nulos (`AtletaMapper:24`); o rascunho é o caso M1.
- L2.5: geração em voo não se aplica, porque a pendência nunca volta.
- L2.6: corrida em Postgres prevista na task 1.5.

**L3 (aplica)**
- L3.1: carteira, perfil, `/atletas`, Home, prompt e lote.
- L3.2: a recusa vem antes de `validarEstadoAtleta` (`PlanGenerationContextLoader:203`).
- L3.3: inativo e atleta anterior à regra estão cobertos.
- L3.4: não se aplica.
- L3.5: exclusão e lesão cobertas.
- L3.6: contagem de consultas na task 1.3.
- L3.7: `descricaoLesao` tem limite de 1000; a neutralização no prompt não foi checada.

**L4 (aplica)**
- L4.1: exclusão transacional (`ASI:187-208`).
- L4.2: a anonimização cobre o rascunho (`InjuryClearanceServiceImpl:179-188`); regravação após exclusão é tratada em self-completion D3.
- L4.3: nenhum consentimento novo identificado; não checado.

**L5 (aplica)**
- L5.1: 422, 403 e 404 declarados.
- L5.2: a mensagem leva nomes de campos.
- L5.3: id UUID.
- L5.4: repetir a liberação em não pendente com `false` dá 204.
- L5.5: `@RequireTenant` responde 403; recurso inexistente não checado.
- L5.6: capability nova.
- L5.7: exibição do motivo do lote e do 422 da liberação no front não checada; task 2.2.

**L6 (aplica)**
- L6.1: a ordem entre linhas não importa.
- L6.2 e L6.3: não se aplicam.

**L7 (aplica)**
- L7.1: URL antiga da rota removida não checada.
- L7.2: não checado.
- L7.3: não se aplica.
- L7.4: nenhuma decisão depende de biblioteca.

**L8**
- L8.1: ver Minor 3.
- L8.2: nível, fixture e comando nas tasks.
- L8.3: os testes verificam efeito (sem plano gravado).
- L8.4: contraprova não especificada.
- L8.5: ordem coberta (CA7, CA15).
- L8.6: E2E com API simulada.
- L8.7: coerentes, salvo M1.
- L8.8: V1 a V3 têm dono e prazo.

**L9**
- L9.1: trilha Full, já dividida em duas changes.
- L9.2: self-completion depende desta; sem pai pendente.
- L9.3: última migration é V128, então a próxima é V129.
- L9.4: tamanho do caso M1 não descrito.

## Decisões conferidas
**Sustentam:**
- Obrigatoriedades `OnCreate` e `@Pattern` (`AtletaInputDto:35-55`).
- `objetivo` `nullable=false` (`Atleta.java:59`).
- `idade` é `int` (`AtletaOutputDto:28`).
- Plano novo só nasce no persister; `gravarTreino` não tem chamador.
- O lote troca a mensagem e conta a falha (`BatchPlanProcessor:182-188`).
- Acesso do treinador ao onboarding (`CoachAthleteProfilePage.tsx:208`, `App.tsx:131`).
- Edição envia só o alterado (`AtletaDialog.tsx:100-110`).

**Não sustenta:** "o valor do treinador permanece" (M1).

**Não checadas:** `NOT NULL` em produção e o E2E.

VEREDITO: NOT READY
