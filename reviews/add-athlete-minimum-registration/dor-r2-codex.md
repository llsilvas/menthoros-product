---
seq: 4
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 2
reviewer: codex
verdict: NOT READY
spec_hash: 34a7dc34b864b3bc2f08659aed03173d1329e8aede94f7fb839ff325c52a3dbe
spec_files: proposal.md=f18e379ba03a design.md=c7939674fd88 specs/athlete-minimum-registration/spec.md=084a20ad3a8b
commit: ba10eb2d
date: 2026-12-27
---
Revisei a change contra as referências locais `origin/develop`: backend `d041b35`, frontend `98b594f`. Nenhum arquivo alterado; `menthoros-product/reviews/` não foi acessado. Os achados abaixo são lacunas da spec, não cobranças de implementação já concluída.

1. **Major — Edições concorrentes do rascunho continuam perdendo dados.** D6 versiona `Atleta`, mas treinador e atleta compartilham um rascunho substituído integralmente por [`salvarRascunho`](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:228). Serializar gravações não detecta formulário desatualizado: a segunda gravação apaga respostas da primeira sem mudar a versão comparada. Falta controle de concorrência do próprio rascunho e teste com duas sessões.

2. **Major — Nova base pode legitimar respostas antigas.** D6 limpa `athlete_base` após concluir, mas mantém os campos espelhados. Se o treinador editar o cadastro e reabrir o proxy, D5 prioriza o rascunho antigo; o primeiro salvamento associa essas respostas à versão atual. A conclusão pode desfazer a edição sem conflito. [`useOnboarding`](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/hooks/useOnboarding.ts:37) restaura esse perfil persistido. Definir reinicialização dos campos ou preservação da base correspondente.

3. **Major — Rollback apenas do frontend não preserva o fluxo.** D3 afirma compatibilidade, porém o onboarding antigo não coleta nascimento nem dia longo, agora obrigatórios. Um atleta mínimo continuará recebendo 422 sem conseguir fornecer esses campos; a tela apresenta apenas [erro genérico](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/features/athlete/pages/AthleteOnboardingPage.tsx:139). Falta estratégia de recuperação e teste frontend antigo/backend novo com atleta mínimo.

4. **Major — Retenção prometida não corresponde à exclusão existente.** O design diz que os novos dados saem na exclusão, mas [`deleteAtleta`](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AtletaServiceImpl.java:193) apenas inativa; a limpeza do onboarding remove textos de lesão. Nascimento, medidas e divergências permaneceriam armazenados. Especificar limpeza explícita ou corrigir a promessa, incluindo teste de exclusão.

5. **Major — Novos campos do onboarding não têm contrato de validação suficiente.** D5 exige presença, mas não define limites para medidas nem validade do nascimento. As restrições de peso/altura existem em [`AtletaInputDto`](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/dto/input/AtletaInputDto.java:23), outro caminho de entrada; não são automaticamente executadas pela conclusão. Exigir validação equivalente no rascunho e sobre os valores efetivamente aplicados.

6. **Minor — “Objetivo em branco vira nulo” conflita com a validação herdada.** Remover a obrigatoriedade de `OnCreate`, como orienta D2, mantém o [`@Pattern` do grupo padrão](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/dto/input/AtletaInputDto.java:36), que rejeita branco antes do serviço. Definir normalização anterior à validação sem relaxar indevidamente o PUT.

7. **Minor — Bloqueio de geração tem alcance ambíguo.** CA4 fala genericamente em plano; D1 modifica apenas o carregador semanal. [`SeasonPlanServiceImpl.generate`](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/SeasonPlanServiceImpl.java:145) segue outro caminho, sem verificar objetivo/dias. Delimitar o requisito ou aplicar a regra também à temporada.

8. **Minor — Revisão pelo proxy não resolve divergências.** D8 limpa avisos somente via PUT ou `ack`, embora o proxy continue podendo [reescrever objetivo e dias](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/onboarding/impl/OnboardingServiceImpl.java:305). O treinador pode corrigir o cadastro pelo onboarding e continuar vendo uma divergência obsoleta. Definir limpeza por campo nesse caminho.

9. **Minor — Métrica confunde conclusão pelo atleta com preenchimento pelo treinador.** `registration_completed_at` também nasce no PUT e pode anteceder o convite. V4 não define tratamento desses casos nem separação por autor; durações negativas poderiam contar como sucesso em 48h. O [envio do convite](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:163) tem timestamp independente. Fixar coorte, denominador e interpretação.

10. **Minor — Forma JSON dos novos enums está indefinida.** O cliente já precisa [normalizar enums serializados como objetos](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/api/services/OnboardingService.ts:8). D5 acrescenta `diaPreferidoLongo` e `current-data` sem explicitar essa adaptação. Exigir teste de carregar, salvar e retomar usando respostas reais do backend.

VEREDITO: NOT READY
