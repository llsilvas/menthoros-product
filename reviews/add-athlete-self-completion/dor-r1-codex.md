---
seq: 3
change: add-athlete-self-completion
gate: dor
kind: review
round: 1
reviewer: codex
verdict: NOT READY
spec_hash: e671e128f584b65254f1ffbf26369a5d17c0baf6035eca8ea1f96ce707d04196
spec_files: proposal.md=4e52b97012be design.md=3d8ed6020be5 specs/athlete-self-completion/spec.md=85525f810db6
commit: 12f23c3d
date: 2026-12-27
---
Revisei contra `origin/develop`: backend `d041b35`, frontend `98b594f`, considerando implementação sequencial e promoção conjunta. Nenhum arquivo alterado; `reviews/` não foi acessado.

- **Major — Rollback inviável (D2, Deploy).** O front anterior salva a cada avanço, inclusive no modo treinador ([AthleteOnboardingPage:118](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/features/athlete/pages/AthleteOnboardingPage.tsx:118)). Sem `version`, recebe 409 após existir rascunho. Portanto, “o treinador conclui por ele” não sustenta o rollback descrito. Exigir compatibilidade temporária ou uma versão de rollback compatível.

- **Major — Conclusão de respostas não revisadas (D2).** A versão é exigida somente no salvamento. Entre o último save e concluir, outra pessoa pode substituir o rascunho; o lock apenas serializa operações. [OnboardingConclusaoInputDto:20](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/dto/input/OnboardingConclusaoInputDto.java:20) não identifica a versão revisada. Exigir essa precondição também na conclusão.

- **Major — Exclusão permite recompor os dados apagados (D7).** O soft delete mantém o atleta, e [AtletaRepository:94](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/repository/AtletaRepository.java:94) encontra inativos. O onboarding não verifica atividade. Após excluir, um novo GET seguido de salvamento pode repovoar dados pessoais. Especificar bloqueio de escrita para inativos, inclusive após adquirir a trava.

- **Major — Nível legado pode contrariar CA8 (D1/D4).** D4 preserva o nível existente no rascunho; D1 aplica campos não nulos. Hoje, [OnboardingServiceImpl:306](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:306) copia esse nível. Um rascunho anterior ao deploy pode sobrescrever o nível do treinador na conclusão pelo atleta. Definir tratamento dos rascunhos legados e proteção na conclusão.

- **Major — Obrigatoriedade de lesão contraditória.** A DEC-12 da change anterior exige resposta sobre lesão; esta change omite-a dos campos obrigatórios e preserva a regra atual. A etapa continua opcional em [AthleteOnboardingPage:65](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/features/athlete/pages/AthleteOnboardingPage.tsx:65). Definir se `temLesao=false` do cadastro mínimo satisfaz a exigência ou se é necessária resposta explícita.

- **Major — Dias e longão podem ficar incompatíveis (D1/D3).** O atleta pode substituir os dias e herdar um longão fora deles. O cadastro já trata essa relação em [AtletaServiceImpl:154](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AtletaServiceImpl.java:154), mas a conclusão usa outro caminho. Exigir validação do conjunto final, com comportamento definido para incompatibilidade.

- **Major — Divergência atribui autoria sem evidência (D6).** O rascunho é compartilhado; [PerfilOnboardingAtleta:81](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/entity/PerfilOnboardingAtleta.java:81) guarda apenas um indicador global. Se o treinador altera objetivo no rascunho e o atleta conclui, D6 atribui a mudança ao atleta. Definir autoria por campo ou uma regra explícita de confirmação das respostas herdadas.

- **Minor — Limites de nascimento inexistentes na referência (D3/CA11).** [AtletaInputDto:21](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/dto/input/AtletaInputDto.java:21) declara nascimento como `String`, sem limites. “Usar os limites do cadastro” não define datas admissíveis. Especificar formato e intervalo.

- **Minor — Verbo HTTP divergente (D2).** O design menciona `PUT` do rascunho, mas [OnboardingController:47](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/controller/OnboardingController.java:47) e o cliente usam `POST`. Declarar se haverá migração ou correção documental, incluindo compatibilidade.

- **Minor — Métrica de 48 horas ambígua (D7).** [AthleteInviteServiceImpl:135](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:135) invalida o convite anterior e cria outro no reenvio. Falta definir qual envio inicia a contagem e como preenchimento misto treinador/atleta entra em “pelo próprio punho”.

VEREDITO: NOT READY
