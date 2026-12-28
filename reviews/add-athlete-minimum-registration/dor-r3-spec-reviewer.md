---
seq: 5
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 3
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 8125a592a624521ec30490470034b1287c2b4876c11249240f4a519ce9509e0b
spec_files: proposal.md=3cfe72045bdc design.md=bbd66eb46b33 specs/athlete-minimum-registration/spec.md=d9145767c40d
commit: eb2e013f
date: 2026-12-27
---
**DoR `add-athlete-minimum-registration`: NOT READY (1 Major).** Referência: backend `develop` = origin = d041b35; o HEAD do front não foi conferido. Não li `reviews/`.

## Major

**M1. A recusa que lista o que falta não chega ao treinador.**
- A spec promete a lista (`proposal.md:19,50-51`, `spec.md:22-27`, `design.md:7-8`).
- O front não usa o endpoint síncrono: toda geração vai pelo lote, mesmo de um atleta (`usePlanoSemanal.ts:62-65`).
- O lote descarta a mensagem da `DomainRuleViolationException` e devolve "Erro ao gerar plano — tente novamente" (`BatchPlanProcessor.java:46,182-188`), que o front exibe (`planGenerationStore.ts:200-202`).
- CA4 passaria no teste de service e o treinador continuaria sem saber o que preencher.
- A falha também conta para o corte de lote (`:187`). Como as tarefas começam em paralelo, o corte depende de corrida (não medido).
- Correção: definir o motivo por atleta no lote para cadastro pendente, se ele conta no corte, e um critério com teste por esse caminho.

## Minor
- `design.md` D4/D5 só define a omissão de vazios na criação. Na edição, apagar objetivo ou dias envia `""`/`[]` e recebe 400 (`AtletaDialog.tsx:100-110`); apagar o e-mail grava `""`.
- Sem nascimento, o prompt sai "Idade: null anos" (`plano-treino-user.txt:3`). A task 1.4 cobre; se mexer no template, vale o gate de eval.
- `proposal.md:28` ("quem completa é o treinador"): o onboarding do atleta já existe (`App.tsx:155`) e grava esses campos. Li a frase como escopo de produto.
- Rollback: o backend anterior, na conclusão do onboarding, pode gravar objetivo nulo na coluna já relaxada (`OnboardingServiceImpl.java:305`).
- Métrica sem alvo. E2E 2.4 não diz se a API é simulada.

## Lentes
**L1 aplica.**
1. `updateAtleta`, `concluirOnboarding` e `load` são `@Transactional`; `createAtleta` usa só a do `save`.
2. Onboarding chama prova e contexto por auto-invocação, na mesma transação.
3. Nada novo fora da transação.
4. Não conferido.

**L2 aplica.**
1. Escritores: `AtletaServiceImpl:109,165,203`; `AthleteInviteServiceImpl:262`; `UsuarioSyncServiceImpl:166`; `InjuryClearanceServiceImpl:76,127`; `OnboardingServiceImpl:322`; updates dirigidos em `AtletaRepository:196-283`. A change não cria regra de concorrência.
2. Update, delete e onboarding travam a linha; os demais não conferidos.
3. Onboarding já faz lock e `refresh` (`:285-286`).
4. PUT ignora nulos. D6 fecha o apagamento de objetivo, nível, dias e volume.
5. Onboarding compara `updatedAt` (`:296-303`).
6. Sem teste de lock novo.

**L3 aplica.**
1. Carteira, perfil, prompt, onboarding, `/atletas`, Home.
2. A carteira lista só ativos, sem esconder pendentes.
3. Nada.
4. Não se aplica.
5. Lote não tratado (M1).
6. A carteira já consulta por atleta (`CoachDashboardServiceImpl:293-315`); os dias lazy somariam mais uma, e a task 1.3 prevê o teste.
7. Objetivo entra cru no prompt (`PlanoTreinoPromptBuilder:498`); a change não amplia isso.

**L4 aplica (e-mail passa a obrigatório).**
1. Delete inalterado.
2. O e-mail permanece após o soft delete (`:200-203`).
3. Gate legal: não conferido.

**L5 aplica.**
1. 400 com `fields`, 409 genérico, 422 com `message`.
2. O 422 ecoa a mensagem de domínio, sem input.
3. Não conferido.
4. POST repetido dá 409 por e-mail único.
5. POST exige `TECNICO`/`ADMIN`; outro tenant não conferido.
6. Capability declarada nova; não conferida.
7. Falha em M1.

**L6 não aplica.** **L7 não aplica** (sem cache, sessão ou service worker novos).

**L8 aplica.**
1. "Pendente" definido em D1.
2. Há verify por task, sem fixture por CA.
3. CA4 prova o endpoint, não o efeito na tela.
4. Contraprova não descrita.
5. Ordens do onboarding não cobertas além de CA7.
6. Pasta Playwright definida; mock ou real não.
7. Coerentes.
8. V1-V3 têm dono e prazo.

**L9 aplica.**
1. Cinco lentes além de L8/L9; a divisão foi feita (DEC-11).
2. Sem dependência pendente declarada.
3. Próxima migration: V129.
4. Limitações descritas.

## Decisões conferidas
- **Sustentam:**
  - obrigatórios só em `OnCreate`;
  - `createAtleta` como único criador;
  - `validarEstadoAtleta` falha um campo por vez;
  - `idade` `int`;
  - onboarding copia nulos;
  - `DROP NOT NULL` seguro (`V1:26` já é nulável).
- **Não sustenta:** D1, no sentido de que juntar a mensagem no validador a faria chegar ao treinador.
- **Não conferidas:** `NOT NULL` em produção; temporada sem objetivo nem dias (só busca parcial).

VEREDITO: NOT READY
