---
seq: 11
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 6
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 12bb516c02afc3b53d876b7f5330eba8e5d73c5a6e01b9ba577b754a257d9a81
spec_files: proposal.md=a425e9af4133 design.md=e85c1166db30 specs/athlete-minimum-registration/spec.md=7d2c50fdf8c4
commit: a4c7d96a
date: 2026-12-27
---
**Veredito: NOT READY**, por duas lacunas Major, ambas corrigíveis no texto. Referência: backend `d041b35`. No front li o clone local, sem conferir o SHA `98b594f`. Não li `reviews/`. Passei das 500 palavras para responder cada pergunta das lentes.

## Major
**M1. O 404 de outro tenant é falso.** `design.md:22-23` pede `@RequireTenant` e "404 para inativo ou de outro tenant". O aspecto lança `AccessDeniedException` (`TenantValidationAspect.java:82-99`), que vira 403 (`GlobalExceptionHandler.java:561`). Correção: declarar 403, ou tirar a anotação e filtrar por tenant no service.

**M2. Faltantes de quem não está pendente estão indefinidos.** A função inclui `onboarding` (`design.md:12-13`), e a carteira avisa os atletas atuais com "Cadastro incompleto", sem ação (`design.md:59-60`; CA12, `proposal.md:81`). Não está dito se um antigo com os sete campos e sem onboarding, ou um atleta já liberado, tem faltante. Seguindo o texto, o aviso aparece e o treinador não consegue removê-lo: liberar não grava nada (`design.md:23`) e ele perde o onboarding. Correção: definir `pendingFields` para pendente, antigo e concluído, com um teste para cada.

## Minor
- `onboarding-marca.spec.ts:43` também clica "Pular"; a task 2.4 só cita `onboarding-fluxo`.
- Falta dizer se liberar um não pendente com campo faltando e `temLesao=true` grava ou dá 422 (`design.md:21-23`).
- `registrationBlocked` não tem definição, e `descricaoLesao` da liberação não tem limite (coluna de 1000).
- A métrica de sucesso não tem meta.
- A produção depende de uma change com spec desatualizada. Depois do merge em `develop`, isso prende qualquer promoção para `main`.
- CA4: o teste deve afirmar também que não houve chamada ao modelo.

## Lentes
**L1, aplica.**
- L1.1: `PUT` (`AtletaServiceImpl.java:133`) e conclusão (`OnboardingServiceImpl.java:267`); a liberação é nova.
- L1.2: prova e contexto são autoinvocação e ficam na mesma transação (`:335-337`); `registrarLiberacaoPeloCadastro` é `MANDATORY`.
- L1.3: só o ledger na exclusão (`AtletaServiceImpl.java:208`).
- L1.4: não verificado.

**L2, aplica.**
- L2.1: `AtletaServiceImpl.java:109` (insert), `:165`, `:203`; `AthleteInviteServiceImpl.java:262`; `UsuarioSyncServiceImpl.java:166`; `InjuryClearanceServiceImpl.java:76,127`; `OnboardingServiceImpl.java:322`; zonas por update dirigido (`Atleta.java:99-118`).
- L2.2: todos os updates travam a linha do atleta.
- L2.3: `lockRow` com `refresh` na conclusão (`:285-286`) e no sync.
- L2.4: o save é da linha inteira, coberto pela trava.
- L2.5: a geração em curso não se aplica, porque pendente não gera e não volta a pendente.
- L2.6: Postgres previsto na task 1.5.

**L3, aplica.**
- L3.1: carteira, geração, lote e prompt.
- L3.2 e L3.3: ver M2.
- L3.4: não se aplica.
- L3.5: exclusão e inativo tratados.
- L3.6: `diasDisponiveis` é lazy (`Atleta.java:154`); a task 1.3 conta as consultas.
- L3.7: o objetivo já vai ao prompt (`PlanoTreinoPromptBuilder.java:498`); a neutralização não foi verificada.

**L4, aplica.**
- L4.1: exclusão travada e transacional (`:187-209`).
- L4.2: a anonimização cobre o texto de lesão (`:201-204`); inativo dá 404.
- L4.3: consentimento não verificado.

**L5, aplica.**
- L5.1: 422 `{status,error,message}`; ver M1.
- L5.2: a mensagem de regra é ecoada (`GlobalExceptionHandler.java:436`).
- L5.3: não verificado.
- L5.4: repetição descrita para `false`.
- L5.5: ver M1.
- L5.6: capability nova.
- L5.7: o motivo do lote aparece (`BatchPlanDialog.tsx:245`).

**L6, aplica pouco.**
- L6.1: o relógio de `registration_completed_at` não é dito; a ordem não importa.
- L6.2 e L6.3: não se aplicam.

**L7, aplica.**
- L7.1: rota removida aberta em outra aba não verificada.
- L7.2: não verificado.
- L7.3 e L7.4: não se aplicam.

**L8.**
- L8.1: ver M2.
- L8.2: comandos definidos.
- L8.3: ver o Minor do CA4.
- L8.4: contraprova não descrita.
- L8.5: ordens cobertas (CA7, CA15, CA17).
- L8.6: E2E com API simulada.
- L8.7: ver M2.
- L8.8: V1 a V3 têm dono e prazo.

**L9.**
- L9.1: Full; a divisão foi feita (DEC-11).
- L9.2: a change dependente ficou fora deste DoR.
- L9.3: a maior migration vista é a V128.
- L9.4: limitações descritas; não medi o tamanho.

## Decisões conferidas
- **Sustentam:** D1 (escritores travados); D3 (o catch genérico conta falha, `BatchPlanProcessor.java:182-188`, e a validação fica em `PlanGenerationContextLoader.java:203`); D4 (a conclusão hoje grava nulos e nível, `OnboardingServiceImpl.java:305-312`); D5 (grupo `OnCreate`); `createAtleta` como único criador.
- **Não sustenta:** D2 (404 de outro tenant).
- **Não conferidas:** `NOT NULL` de `objetivo` em produção e unicidade entre assessorias no banco.

VEREDITO: NOT READY
