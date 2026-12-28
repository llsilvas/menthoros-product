---
seq: 14
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 7
reviewer: kimi
verdict: NOT READY
spec_hash: ec1162aca70ec5ff84f27743c150bf8d1d62ebe327317faa56660c4c427a52b5
spec_files: proposal.md=a9a9d6071f6c design.md=8fd543057cec specs/athlete-minimum-registration/spec.md=7d2c50fdf8c4
commit: 822a4f08
date: 2026-12-27
---
### Major — dependência obrigatória sem contrato verificável

`proposal.md:26-30` diz que o preenchimento pelo atleta pertence a `add-athlete-self-completion` e que **“as duas vão para produção na mesma promoção”**. Porém, essa change não está entre os artefatos fornecidos. Além disso, `proposal.md:90-94` transfere para ela os dados físicos e a navegação ao onboarding. O onboarding atual só contempla objetivo, nível, dias, saúde, relógio e prova (`code-2/src/features/athlete/pages/AthleteOnboardingPage.tsx:51-80`).

Consequentemente, o fluxo completo de CA7 e a compatibilidade da promoção/rollback conjunto (`design.md:74-78`) não podem ser validados com os artefatos disponíveis. É necessário incluir a dependência com versão, contrato de campos, ordem de deploy e rollback do par.

### Minor — cenário de criação diverge do corpo efetivamente exigido

O cenário “Criação só com nome e e-mail” (`specs/athlete-minimum-registration/spec.md:7-9`) contrasta com CA1, que explicita **“`temLesao=false` no corpo”** (`proposal.md:62-63`), e com D5: **“`temLesao` permanece”** (`design.md:55`). Um corpo literalmente contendo apenas nome e e-mail é rejeitado pela validação atual (`code-1/src/main/java/br/com/menthoros/backend/dto/input/AtletaInputDto.java:52-55`). Proposal e design esclarecem a implementação esperada; falta alinhar o cenário da capability.

### Decisões conferidas

- **Sustenta:** validações `OnCreate`; unicidade de `createAtleta`; persistência de planos pelo fluxo previsto; tratamento genérico e corte de falhas no lote; temporada sem criação de treino; `objetivo` anulável em V1 e não anulável na entidade; `idade` como `int`; cópias e conflito de `updatedAt` no onboarding; autorização atual de treinador; rotas de onboarding; e-mail globalmente único e exclusão lógica.
- **Não sustenta:** nenhuma das premissas verificadas no código.
- **Não verificável:** constraint `NOT NULL` efetiva em produção, já explicitamente não reconferida; conteúdo e compatibilidade de `add-athlete-self-completion`; rollback executado em ambiente real.

VEREDITO: NOT READY
