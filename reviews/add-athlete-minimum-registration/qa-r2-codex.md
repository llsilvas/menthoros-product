---
seq: 30
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 2
reviewer: codex
verdict: READY
commit: 38a888d7f888a8eecc4673e213dde078367bea42
date: 2026-12-28
---
- **[MINOR — residual] Contrato de conclusão ainda desatualizado:** [OnboardingService.ts:78](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/front-add-athlete-minimum-registration/src/api/services/OnboardingService.ts:78) continua documentando 409 e orientando reenviar o rascunho quando o treinador altera o cadastro. Nesse cenário, a implementação agora conclui e aplica a resposta do atleta, conforme DEC-20. O cliente também omite o novo 422 dessa documentação. A correção contratual ficou incompleta, mas não bloqueia o fluxo atual.

Não identifiquei regressão funcional introduzida pelos dois commits. A edição preserva o envio explícito de e-mail vazio e de `temLesao: false`; a limpeza dos demais campos já estava fora do escopo. Posse e isolamento por tenant permanecem exigidos.

Por inspeção, os novos testes de preservação do histórico e de payload detectariam o comportamento anterior. Os testes de CA7/CA8 verificam a persistência nas duas ordens e a manutenção do encerramento após remover o dia longo.

Revisão estática: nenhum build, teste ou edição executado.

VEREDITO: READY
