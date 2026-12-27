---
seq: 1
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 1
reviewer: kimi
verdict: NOT READY
spec_hash: 2d77c04d769069ee3b35ff854485342e1851d12f4d372f9147e74525862c6bfe
spec_files: proposal.md=82cd4f1852da design.md=d7d7574f0bfa specs/athlete-minimum-registration/spec.md=596e891e9aa0
commit: 47751fe8
date: 2026-12-27
---
**Major**

- `spec/add-athlete-minimum-registration/design.md` **D8** + `proposal.md` **CA8/Non-goals**: o fluxo de divergência é inalcançável pela UI para atleta já completo. Só pendentes são redirecionados, e reparar o banner dos demais ficou fora do escopo. O backend aceita concluir novamente (`code-1/src/main/java/br/com/menthoros/backend/controller/OnboardingController.java:70-112`), mas não existe caminho de usuário descrito. É preciso criar entrada explícita para reabrir o onboarding.

- `design.md` **D6**: o protocolo de conflito não define onde `seenVersion` será enviada. O DTO atual de conclusão contém somente dados da prova (`code-1/src/main/java/br/com/menthoros/backend/dto/input/OnboardingConclusaoInputDto.java:20-36`), e o de rascunho também não possui versão. Sem contrato de request/response e semântica de expiração do reconhecimento, **CA6** não pode ser implementado e testado de ponta a ponta sem novas decisões.

- `design.md` **D3 — Deploy e rollback**: o rollback não trata atletas mínimos já persistidos. Ao retornar o backend anterior, o contrato volta a exigir objetivo, nível e dias (`code-1/src/main/java/br/com/menthoros/backend/dto/input/AtletaInputDto.java:33-44`), enquanto registros pendentes continuam sem esses dados; idade ausente também volta a sair como `0` (`code-1/src/main/java/br/com/menthoros/backend/dto/output/AtletaOutputDto.java:27-28`). Falta plano para completar, exportar ou manter esses registros durante a reversão.

- `proposal.md` **CA7** + `tasks.md` **5.4**: o aceite afirma que “nenhum cálculo de carga falha”, mas apenas abre telas; o atleta pendente é redirecionado antes das telas que poderiam disparar processamento. Assim, `TsbDiaPersister` não é exercido (`code-1/src/main/java/br/com/menthoros/backend/services/impl/TsbDiaPersister.java:394-425`). Falta teste direto com atividade e dados físicos ausentes.

**Minor**

- `design.md` **D9**: “não convidado” e “convite expirado” são ambíguos quando o SMTP falha: o convite permanece aberto, com `sent_at` nulo (`code-1/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:159-164`). Definir precedência de `sentAt` sobre validade e testar os quatro estados.

- `tasks.md` **2.4/V4**: não há teste da transição de `created_pending`/`registration_completed_at` pelos dois caminhos de conclusão, embora sustentem a métrica principal.

VEREDITO: NOT READY
