---
seq: 8
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 4
reviewer: codex
verdict: NOT READY
spec_hash: c6f9aa73bda3f12613bb2eed4a98bc5bd9d2fee56f9668b5752bb69131910c3a
spec_files: proposal.md=0bd6ee7a3bd5 design.md=2eb4f584e748 specs/athlete-minimum-registration/spec.md=0cb07bcc07b6
commit: 12f23c3d
date: 2026-12-27
---
Revisei contra `origin/develop`: backend `d041b35`, frontend `98b594f`, considerando implementação na ordem informada e promoção conjunta. Nenhum arquivo foi editado; `menthoros-product/reviews/` não foi acessado.

- **Major — Bloquear geração não impede receber treino.** Após gerar um plano, alterar dias pode apagar o dia longo e tornar o atleta pendente novamente. A [aprovação](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/PlanoReviewServiceImpl.java:98) ainda publica treinos. A premissa do proposal é insuficiente: definir bloqueio contínuo ou apenas inicial e cobrir planos existentes.

- **Major — Há uma janela entre validação e persistência.** D3 verifica antes do modelo, mas o [persister](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/helper/PlanGenerationPersister.java:127) usa o atleta carregado anteriormente. Uma edição durante a geração pode torná-lo pendente e, mesmo assim, o plano será gravado. Exigir revalidação transacional sob trava e cenário de concorrência.

- **Major — A resposta sobre lesão não está garantida.** DEC-12 exige resposta, mas a criação injeta `temLesao=false`; a segunda change mantém a regra atual e omite lesão dos requisitos de conclusão. Hoje, [Saúde é opcional](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/features/athlete/pages/AthleteOnboardingPage.tsx:65). Distinguir resposta explícita do valor técnico inicial.

- **Major — Reconclusão pode ignorar uma lesão informada.** A segunda change permite concluir novamente quando reaparece pendência, preservando a regra que [copia lesão somente na primeira conclusão](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:313). Uma nova resposta positiva pode ser descartada enquanto o cadastro é liberado. Especificar tratamento seguro dessa transição.

- **Major — Versionamento não protege o conteúdo confirmado.** Self-completion D2 exige versão somente ao salvar; o [contrato de conclusão](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/dto/input/OnboardingConclusaoInputDto.java:20) não identifica o rascunho revisado. Outra pessoa pode salvá-lo entre revisão e conclusão. Trava serializa operações, mas não detecta confirmação obsoleta; exigir versão também ao concluir.

- **Major — Exclusão não impede repovoar o rascunho.** A segunda change promete apagar dados, porém a [consulta utilizada pelo onboarding](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/repository/AtletaRepository.java:94) também encontra inativos. Um salvamento posterior à exclusão pode reintroduzir informações. Exigir verificação de atividade sob a mesma trava.

- **Major — O rollback inviabiliza sua própria recuperação.** Self-completion prevê rollback apenas do front e conclusão pelo treinador, embora o front antigo receba 409 por não enviar `version`. O treinador compartilha o wizard, que [salva antes de avançar](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/features/athlete/pages/AthleteOnboardingPage.tsx:118). Definir uma recuperação compatível e conciliá-la com o rollback de backend previsto na primeira change.

- **Major — Completude não garante coerência entre dias e longão.** D1 verifica presença; a segunda change permite combinar dias do rascunho com longão antigo do cadastro. O [PUT atual](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AtletaServiceImpl.java:154) limpa essa inconsistência, mas concluir onboarding segue outro caminho. Exigir validação do conjunto resultante.

- **Minor — Os limites de nascimento referenciados não existem.** Self-completion CA11/D3 remete ao [AtletaInputDto](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/dto/input/AtletaInputDto.java:21), cujo nascimento é uma `String` sem limites declarados. Especificar datas admissíveis e resposta de erro.

- **Minor — Há divergência no método HTTP do rascunho.** Self-completion D2 descreve `PUT`, enquanto o [controller atual](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/controller/OnboardingController.java:47) usa `POST`. Declarar se haverá migração ou preservação do endpoint, incluindo compatibilidade do cliente.

VEREDITO: NOT READY
