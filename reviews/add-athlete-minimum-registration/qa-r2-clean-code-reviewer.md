---
seq: 28
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 2
reviewer: clean-code-reviewer
verdict: não informado
commit: 38a888d7f888a8eecc4673e213dde078367bea42
date: 2026-12-28
---
**Rodada 2, desenho e manutenibilidade (38a888d, ceb799a): nenhum Crítico, nenhum Importante.** Revisão estática, sem build nem testes. Os dois commits simplificam o código: a flag some das escritas, a lesão segue a regra "não respondido não apaga" e a condição de `descricaoLesao` passa a viver só em `toPayload`.

Caminhos relativos a `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/`.

**Menor** (nenhum bloqueia o merge)

1. `backend-add-athlete-minimum-registration/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:213,279,411`
   - Princípio: clareza (flag booleana literal).
   - As escritas chamam `validarPosseOuCoach(atletaId, false)`. O nome diz "ou coach" e o `false` é opaco; trocar para `true` reabriria a escrita ao coach no service.
   - Refactor: extrair `validarPosse(atletaId)`, usado pelas escritas. `validarPosseOuCoach` passa a ser `if (!chamadorEhCoach) validarPosse(atletaId);`.

2. Mesmo arquivo, `:325-348`
   - Princípio: integridade da invariante no domínio.
   - Caso: atleta com `temLesao=false` e `descricaoLesao="canelite antiga"`. Um rascunho com `temLesao=true` e descrição em branco deixa a lesão ativa com a descrição antiga (o mesmo para a data).
   - O front do atleta exige a descrição (`AthleteOnboardingPage.tsx:65`), mas não vi essa validação no DTO nem no service. Portanto só ocorre por chamada direta à API.
   - Refactor, se quiserem fechar: recusar na conclusão `temLesao=true` sem descrição. Pode ficar para depois.

3. `backend-add-athlete-minimum-registration/src/test/java/br/com/menthoros/backend/services/impl/InjuryClearanceConcurrencyIT.java:211-222`
   - Princípio: teste representativo.
   - `concluirSemAtletaNoContexto` usa o resolver mockado, que não carrega o `Atleta`. Pelo próprio comentário do service (`:282`), em produção ele sempre está no contexto agora, então o cenário perdeu o par real (o antigo caminho do coach).
   - Refactor: remover o teste e o parâmetro `preCarregaAtleta`, ou manter sabendo que é só defensivo.

4. `front-add-athlete-minimum-registration/src/components/features/atleta/AtletaDialog.tsx:97` (comportamento anterior ao commit)
   - Princípio: consistência da regra "texto em branco não vai".
   - A exceção de `email` deixa passar `"   "` na edição, e não apenas `""`.
   - Correção: enviar `email: form.email.trim()`.

Os ajustes em `src/types/Atleta.ts` e no comentário de `OnboardingService.ts` estão coerentes com o uso atual; sem achados.
