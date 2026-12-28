---
seq: 10
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 5
reviewer: kimi
verdict: NOT READY
spec_hash: 3e2d77982dcc64610d0d50104e94b0be38d5b07992db7e114491c5b6760c4ac2
spec_files: proposal.md=d31ebd11dc31 design.md=66f7fb23208c specs/athlete-minimum-registration/spec.md=df46fd565b75
commit: 6b88e53f
date: 2026-12-27
---
### Critical

- **Rollback reclassifica atletas novos como legados.** A spec define `requires_onboarding ... default false` e diz: **“Rollback: front e depois backend; o backend anterior ignora as colunas”** (`design.md:7,59-61`). Durante essa janela, o backend anterior cria atletas sem marcar a pendência (`code-1/src/main/java/br/com/menthoros/backend/services/impl/AtletaServiceImpl.java:100-109`); o banco grava `false`. Ao restaurar a versão nova, esses atletas ficam desbloqueados, violando DEC-14. Falta impedir criação na janela ou reconciliar registros criados após o deploy antes de reativar a regra.

### Major

- **DEC-8 contradiz o desenho do onboarding.** A decisão diz **“nível é só do treinador”** (`proposal.md:25`), mas D4 manda copiar o nível do rascunho do atleta (`design.md:32-34`). Hoje o atleta é obrigado a informá-lo (`code-2/src/features/athlete/pages/AthleteOnboardingPage.tsx:54-57`; `code-2/src/features/athlete/components/OnboardingSobreVoceStep.tsx:58-65`), e a conclusão o grava (`code-1/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:305-306`). As tarefas também não preveem remover essa etapa. É necessário decidir quem é a autoridade e alinhar D4, tarefas e telas.

- **A dependência obrigatória de promoção não é verificável.** DEC-11 afirma que `add-athlete-self-completion` e esta change **“vão para produção na mesma promoção”** (`proposal.md:26-27`; reforçado em `design.md:58`). Essa change não foi fornecida em `spec/` nem encontrada nos OpenSpec dos códigos; portanto, o contrato necessário para CA7/CA10 e a coordenação de deploy não puderam ser conferidos — **não verificado no código**.

### Decisões verificadas

- **DEC-1/DEC-2 — `sustains`:** validações e e-mail opcional conferem (`AtletaInputDto.java:35-46,61-64`).
- **DEC-12 — `sustains` nas premissas atuais:** geração individual usa lote no front; lote genérico e corte confirmados (`BatchPlanProcessor.java:182-188`).
- **DEC-15/DEC-17/DEC-18 — `sustains` no comportamento atual:** marca exigida, escrita permitida ao treinador e “Saúde” pulável confirmados.
- **DEC-8/DEC-14 — `does not sustain`:** pelos achados acima.
- **DEC-11 e `NOT NULL` de produção — não verificáveis:** dependência ausente e banco produtivo não acessado.

VEREDITO: NOT READY
