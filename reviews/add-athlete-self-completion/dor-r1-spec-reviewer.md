---
seq: 1
change: add-athlete-self-completion
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: e671e128f584b65254f1ffbf26369a5d17c0baf6035eca8ea1f96ce707d04196
spec_files: proposal.md=4e52b97012be design.md=3d8ed6020be5 specs/athlete-self-completion/spec.md=85525f810db6
commit: 12f23c3d
date: 2026-12-27
---
**NOT READY** (add-athlete-self-completion). Não li `reviews/`. Passei de 600 palavras por causa das lentes obrigatórias.

Siglas: SC = `menthoros-product/openspec/changes/add-athlete-self-completion`; MR = a change de origem; OS = `OnboardingServiceImpl.java`; AS = `AtletaServiceImpl.java`.

## Critical
- **C1. O rascunho não tem autoria, e a guarda `updatedAt` sai** (SC/design.md:8-11; OS:296-303).
  - Cenário: o treinador salva o rascunho com objetivo A, corrige o cadastro para B, e o atleta conclui sem tocar no campo. A conclusão grava A e o marca como resposta do atleta (D6). Isso viola CA4 e CA5.
  - Perfis `COMPLETO` antigos mantêm os campos espelhados. Uma nova conclusão pelo treinador (botão sempre visível, `CoachAthleteProfilePage.tsx:205-212`) sobrescreve o cadastro atual. A anulação de D1 só vale para conclusões novas.
  - Nível: um rascunho que já tenha nível é gravado quando o atleta conclui (OS:306), contra `spec.md:42`.
  - Definir a procedência por campo, o que acontece com rascunhos existentes e o nível.
- **C2. "A lesão mantém a regra atual"** (design.md:11; OS:315-321). Na primeira conclusão sem lesão ativa, pular "Saúde" grava `null` em `temLesao`, `descricaoLesao`, `dataUltimaLesao` e `historicoLesoes`. Apaga o histórico acumulado pelo cadastro e contradiz "grava apenas o que o rascunho tem".

## Major
- **M1. Dia do longo fora dos dias disponíveis.** O atleta troca os dias e mantém o longo do treinador. CA3 passa e a conclusão grava o par incoerente (OS:311). Só o `PUT` limpa (AS:154-157). Falta a regra.
- **M2. Resposta sobre lesão.** MR/proposal.md:27-28 diz que o onboarding concluído a exige. SC/proposal.md:28 e CA3 não a listam. O código exige só a marca (OS:292), e o front deixa pular (`AthleteOnboardingPage.tsx:66-70`).
- **M3. O rollback não funciona** (design.md:51-53; proposal.md:86). Com o front antigo, salvar um rascunho existente dá 409, e "Avançar" não passa da etapa (`AthleteOnboardingPage.tsx:118-125`). O treinador não consegue concluir justamente quem já começou.

## Minor
- D2 diz "`PUT` do rascunho", mas o endpoint é `POST` (`OnboardingController.java:47`).
- A conclusão não leva `version`: um salvamento alheio depois do último passo é aplicado sem 409.
- A migration precisa de `version NOT NULL DEFAULT 0`.
- Definir "tem acesso" e qual convite vale.
- `registration_completed_at` deve ser gravado uma só vez.
- A limpeza de divergência deve comparar o valor, não a presença no payload.
- A guarda de rota deve reler `/me` após concluir, para não entrar em loop.
- Um salvamento após a exclusão pode regravar dados pessoais.
- Falta o contrato de resposta de divergências e `current-data`.
- Não há registro de que dividir a change foi avaliado.

## Lentes
**L1 aplica**
- L1.1 `@Transactional` em OS:206 e OS:267, AS:133 e AS:187.
- L1.2 O resolvedor de atleta junta a transação (comentário em OS:281-284). `montarContexto` é autoinvocação. Demais: não verificado.
- L1.3 Ledger em `REQUIRES_NEW` na exclusão (AS:207-208).
- L1.4 Duas na exclusão; uma na conclusão (não medido).

**L2 aplica**
- L2.1 Perfil: OS:246, OS:325, `InjuryClearanceServiceImpl.java:186`, mais `ack` e `PUT` novos. Atleta: AS:109, 165, 203; `InjuryClearance` 76, 127; `UsuarioSync` 166; `AthleteInvite` 262; OS:322. Updates dirigidos: não verificados.
- L2.2 Hoje o rascunho não trava; D2 cobre. Atleta primeiro, depois perfil.
- L2.3 Coberto na conclusão (OS:285-286).
- L2.4 Sim: OS:228-244 substitui tudo (C1).
- L2.5 A conclusão não confere versão.
- L2.6 Postgres previsto; topologia não especificada.

**L3 aplica**
- L3.1 Tela, carteira, geração e prompt.
- L3.2 Não verificado.
- L3.3 Lesão (C2).
- L3.4 Uma linha por atleta (V61:30).
- L3.5 M1 e C1.
- L3.6 D7 pede lote.
- L3.7 `objetivo` já chega pelo onboarding (OS:305); neutralização no prompt não verificada.

**L4 aplica**
- L4.1 AS:187-208, transacional, ledger à parte.
- L4.2 Rascunho regravável (Minor).
- L4.3 Consentimento não verificado.

**L5 aplica**
- L5.1 409 e 422 definidos; corpo do 422 não.
- L5.2 Não verificado.
- L5.3 UUID tipado.
- L5.4 409 na repetição.
- L5.5 D1 prevê tenant e posse (OS:392-399).
- L5.6 Capability nova.
- L5.7 `useOnboarding.ts:54-58` propaga; a página troca por toast genérico, então 2.1 precisa tratar o código.

**L6 aplica**
- L6.1 Relógio de `registration_completed_at` não definido.
- L6.2 48 h sem limites definidos.
- L6.3 `expiresAt` absoluto existe.

**L7 aplica**
- L7.1 Falha do `/me` coberta; outras abas não.
- L7.2 `DRAFT_CHANGED` recarrega e descarta o digitado.
- L7.3 Onboarding não é lazy (`App.tsx:39`).
- L7.4 Sem decisão dependente de biblioteca.

**L8 aplica**
- L8.1 "Tem acesso" e "tocou" mal definidos.
- L8.2 Níveis e gates citados; fixtures não.
- L8.3 CA4 precisa afirmar o valor final gravado.
- L8.4 Não verificado.
- L8.5 Falta a ordem rascunho do treinador, edição, conclusão.
- L8.6 API simulada; isolamento não detalhado.
- L8.7 M2.
- L8.8 V1 e V2 têm dono e prazo.

**L9 aplica**
- L9.1 Sete lentes; divisão não registrada.
- L9.2 MR ainda ativa, sequenciada.
- L9.3 Número da migration não fixado.
- L9.4 Janela e rollback subdimensionados (M3).

## Decisões conferidas
- D1: não sustenta.
- D2: sustenta, com a ressalva do `POST`.
- D3: não sustenta quanto ao dia do longo.
- D4: não sustenta.
- D5: sustenta.
- D6: não sustenta (autoria).
- D7 e exclusão: sustenta a exclusão; estado do convite só parcialmente conferido (`AthleteInvite` tem `sentAt` e `expiresAt`).
- Rollback: não sustenta.
- Não conferidos: `/users/me`, maior treino no perfil e handlers de erro.

VEREDITO: NOT READY
