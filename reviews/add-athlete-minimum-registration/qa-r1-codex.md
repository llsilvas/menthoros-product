---
seq: 23
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 1
reviewer: codex
verdict: NOT READY
commit: 96df55b
date: 2026-12-28
---
**Passagem 1 — defeitos no diff**

- **Important — conclusão apaga histórico de lesão de atletas existentes.** [OnboardingServiceImpl.java:323](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:323). No primeiro onboarding, responder “Não” e deixar os detalhes opcionais vazios sobrescreve descrição, data da última lesão e histórico com nulos. Isso afeta atletas sem lesão ativa que já possuem histórico registrado. A nova condição protege apenas `temLesao` ausente; não preserva os demais campos. Viola CA10. Preservar individualmente os dados não respondidos e cobrir esse cenário com atleta existente.

- **Minor — tipo de criação diverge do contrato novo.** [Atleta.ts:28](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/front-add-athlete-minimum-registration/src/types/Atleta.ts:28). `CreateAtleta.email` continua opcional e documentado como dispensável, embora o backend agora o exija; inversamente, `nivelExperiencia` permanece obrigatório no tipo, embora o backend aceite ausência. O formulário atual valida e-mail, mas outros consumidores tipados podem construir requisições inválidas sem erro de compilação. Alinhar o tipo de criação, mantendo e-mail opcional na edição.

**Passagem 2 — adversarial**

- **Important — a trava do atleta não protege o rascunho usado para liberá-lo.** [OnboardingServiceImpl.java:332](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:332), em conjunto com [salvarRascunho:218](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:218). A conclusão pode ler `temLesao=false`; outra requisição salvar `true`; e a conclusão sobrescrever esse perfil com a versão antiga ao marcar `COMPLETO`. O perfil não tem trava nem versionamento. O atleta pode, então, receber `registrationCompletedAt` sem a lesão recém-informada. É uma lacuna de concorrência existente que compromete a nova liberação definitiva. Serializar salvamento e conclusão pelo mesmo bloqueio ou detectar conflito de versão.

- **Important — a limpeza da V129 pressupõe que a versão antiga nunca mais grave rascunhos.** [V129__add_athlete_minimum_registration.sql:22](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration/src/main/resources/db/migration/V129__add_athlete_minimum_registration.sql:22). Durante coexistência de versões ou após rollback, o backend antigo pode recriar rascunhos do treinador. Ao retornar à versão nova, Flyway não repete a exclusão, e a conclusão aceita esses dados sem verificar sua origem — justamente o cenário usado para justificar a limpeza antes de remover a proteção por `updatedAt`. É um risco condicionado à escrita nessa janela. Proteger o código contra esses rascunhos ou estabelecer uma transição que impeça sua recriação.

Não identifiquei bypass de multi-tenancy nos novos caminhos: liberação combina validação de tenant e consulta filtrada; onboarding mantém checagem de posse, inclusive com dupla role. Atletas anteriores ficam isentos do novo bloqueio. A exclusão destrutiva da V129 está prevista na DEC-21, e a FK dos dias usa cascata; sua irreversibilidade, isoladamente, não é defeito.

Revisão estática, sem alterações nem execução de testes. Os relatórios locais consultados registram 530 testes de integração sem falhas, incluindo os cinco testes das duas novas classes; isso não reproduz os cenários apontados.

VEREDITO: NOT READY
