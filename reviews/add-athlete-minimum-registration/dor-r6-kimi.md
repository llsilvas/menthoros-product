---
seq: 12
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 6
reviewer: kimi
verdict: NOT READY
spec_hash: 12bb516c02afc3b53d876b7f5330eba8e5d73c5a6e01b9ba577b754a257d9a81
spec_files: proposal.md=a425e9af4133 design.md=e85c1166db30 specs/athlete-minimum-registration/spec.md=7d2c50fdf8c4
commit: a4c7d96a
date: 2026-12-27
---
- **Critical — D4/CA17 permite perda de dados.** A spec determina que “salvar o rascunho de novo precisa destravá-la, mesmo sem mudança de valor” (`spec/add-athlete-minimum-registration/design.md:39`; CA17 em `proposal.md:79`), mas não exige reconciliar o rascunho com a edição posterior do treinador. Hoje o front reenvia o rascunho inteiro (`code-2/src/hooks/useOnboarding.ts:50`), o backend substitui seus campos (`code-1/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:228`) e a conclusão copia objetivo/dias/volume ao atleta (`.../OnboardingServiceImpl.java:305`). Assim, regravar um rascunho antigo destrava o 409 e sobrescreve a edição mais recente. Falta definir merge/preservação e um teste que prove que o valor do treinador sobrevive.

- **Minor — premissa literalmente falsa, sem fluxo alcançável encontrado.** A spec afirma: “`PlanoSemanal` novo só nasce em `PlanGenerationPersister`” (`proposal.md:44`). Entretanto, `TreinoServiceImpl.gravarTreino` também converte e persiste um plano (`code-1/src/main/java/br/com/menthoros/backend/services/impl/TreinoServiceImpl.java:407`). Não encontrei chamadores desse método em `src/main` ou `src/test`; portanto, isso não invalida o bloqueio planejado, mas a premissa deve ser corrigida ou o código morto removido.

**Decisões conferidas**
- **D1/D2 — sustains:** atualização trava a linha e limpa dia longo inválido (`AtletaServiceImpl.java:140-165`); conclusão também trava e relê (`OnboardingServiceImpl.java:279-286`).
- **D3 — sustains:** o lote transforma regras em erro genérico e incrementa o corte (`BatchPlanProcessor.java:182-188`).
- **D4 — does not sustain:** CA17 introduz a perda de dados acima.
- **D5/D6 — sustains:** validações e idade primitiva conferem (`AtletaInputDto.java:34-64`; `AtletaOutputDto.java:27-28`); formulário e rotas atuais também (`AtletaDialog.tsx:146-173`; `App.tsx:129-155`).
- **D7 — sustains:** `V1` permite objetivo nulo (`V1__Initial_schema_and_extensions.sql:26`) e o rollback mantém a coluna nova ignorável.

**Não verificado em código:** o `NOT NULL` de produção e a change dependente `add-athlete-self-completion`, ausente nos dois repositórios.

VEREDITO: NOT READY
