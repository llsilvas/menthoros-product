---
seq: 3
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 2
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 34a7dc34b864b3bc2f08659aed03173d1329e8aede94f7fb839ff325c52a3dbe
spec_files: proposal.md=f18e379ba03a design.md=c7939674fd88 specs/athlete-minimum-registration/spec.md=084a20ad3a8b
commit: ba10eb2d
date: 2026-12-27
---
**DoR `add-athlete-minimum-registration`: NOT READY** (2 Major, nenhum Critical)

Referências conferidas: backend `d041b35`, front `98b594f`. Não li `reviews/`.
Bases: `B` = `/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend`; `F` = `.../apps/menthoros-front/src`; spec em `.../menthoros-product/openspec/changes/add-athlete-minimum-registration`.

## Major

**M1. Os campos novos não saem na exclusão do atleta.**
- Spec: `design.md:147` diz "saem na exclusão do atleta".
- Código: a exclusão é soft delete (`B/services/impl/AtletaServiceImpl.java:186-209`). No rascunho, só `descricaoLesao` e `historicoLesoes` são anulados (`B/services/impl/InjuryClearanceServiceImpl.java:179-188`).
- Efeito: nascimento, sexo, peso, altura, `athlete_base` e `coach_divergences` (com objetivo em texto livre) ficam gravados.
- Correção: definir quais campos o `deleteAtleta` anula, na mesma transação, com task e teste.

**M2. O front antigo não funciona com o backend novo.**
- Spec: `design.md:39-43` diz que funciona e usa isso no deploy e no rollback só do front.
- Cadastro: o diálogo atual não exige e-mail (`F/components/features/atleta/AtletaDialog.tsx:146-158`) e envia `email: ""` (`:76`). Com `@NotBlank` em `OnCreate` (`design.md:26`), cadastrar sem e-mail passa a dar 400.
- Onboarding antigo: não coleta dia longo, e a conclusão nova exige o dia longo contido nos dias (`design.md:66-67`). Atleta que desmarca esse dia recebe 422, vê só um toast genérico (`F/features/athlete/pages/AthleteOnboardingPage.tsx:144-145`) e não tem como corrigir. Atleta sem nascimento também fica preso.
- Correção: reescrever a janela de deploy e o rollback com esses efeitos, aceitando-os ou mitigando.

## Minor
- `design.md:23`: o `@Pattern` de `objetivo` (`B/dto/input/AtletaInputDto.java:36`) rejeita branco. Dizer que sai para "branco vira nulo".
- D6: a conclusão limpa `athlete_base`. Dizer que base nula significa sem conflito, inclusive numa reconclusão por proxy sem salvar antes (só via API).
- Dizer se a resposta da conclusão também omite o nível para `ATLETA`.
- `tasks.md`: critérios sem nível de teste e comando próprios; E2E sem fixture nem isolamento; falta teste do erro de `/me`.
- Registrar se a divisão em mais de uma change foi avaliada.

## Lentes
**L1 aplica.**
- L1.1: `AtletaServiceImpl.java:133`; onboarding `OnboardingServiceImpl.java:206,267`. `createAtleta` (`:98-110`) só usa a transação do `save`.
- L1.2: `criarOuAtualizarProvaAlvo` e `montarContexto` rodam na mesma transação (`:335,337`); `registrarLiberacaoPeloCadastro` é `MANDATORY`.
- L1.3: no delete, o ledger usa `REQUIRES_NEW` (`AtletaServiceImpl.java:207-208`, comentário). Na conclusão, nada encontrado.
- L1.4: uma conexão, pelo que li.

**L2 aplica.**
- L2.1: escritores: `AtletaServiceImpl:109,165,203`; `InjuryClearanceServiceImpl:76,127`; `AthleteInviteServiceImpl:262`; `UsuarioSyncServiceImpl:166`; `OnboardingServiceImpl:322`; updates em `AtletaRepository:197,202,232,244,256,271,282`.
- L2.2: os saves de atleta existente travam. Os updates dirigidos não travam, mas não tocam campos da `version`.
- L2.3: sim (`OnboardingServiceImpl:214`); D6 pede `lockRow` + `refresh`.
- L2.4: o PUT ignora nulos (`AtletaMapper:24`). A conclusão é coberta por D5.
- L2.5: coberto por `version`.
- L2.6: não conferido; a spec não exige Postgres no teste de trava.

**L3 aplica.**
- L3.1: carteira, perfil, prompt, geração, carga.
- L3.2: não conferido.
- L3.3: proxy tratado em D5.
- L3.4: não se aplica.
- L3.5: exclusão falha (M1).
- L3.6: N+1 de dias e convite previsto (D1, D9).
- L3.7: `objetivo` já chega cru ao prompt (`PlanoTreinoPromptBuilder:498`); a change não cria caminho novo.

**L4 aplica.**
- L4.1: transacional (`AtletaServiceImpl:187`).
- L4.2: M1; regravação de rascunho após o delete não conferida.
- L4.3: gate de consentimento não conferido.

**L5 aplica.**
- L5.1: 409 com `code` e 422 declarados; corpo não conferido.
- L5.2: não conferido.
- L5.3: não conferido.
- L5.4: segunda conclusão dá 409.
- L5.5: `current-data` com posse e tenant.
- L5.6: capability nova.
- L5.7: `useOnboarding:69-70` propaga o erro; a página o troca por toast (D6 cria a tela de conflito). `useCurrentUser:102-103` guarda o erro em `error`, que a guarda precisa ler. E2E na task 5.5.

**L6 aplica.**
- L6.1: relógio de `registration_completed_at` não definido; sem impacto de ordem.
- L6.2: limites do convite não conferidos.
- L6.3: usa `inviteExpiresAt` absoluto.

**L7 aplica.**
- L7.1: não conferido.
- L7.2: D5 prevê nova tentativa; o rascunho é mantido no conflito.
- L7.3: onboarding não é lazy (`F/App.tsx:39`).
- L7.4: comportamento do Hibernate documentado em `AtletaRepository:101-109`; não medi.

**L8.**
- L8.1: "pendente" definido em D1.
- L8.2: incompleto (Minor).
- L8.3: os critérios descrevem efeito.
- L8.4: não conferido.
- L8.5: repetições e ordens cobertas em "Testes".
- L8.6: incompleto (Minor).
- L8.7: não achei divergência entre proposal, design e delta.
- L8.8: V1-V5 têm ambiente, sem responsável; V1, V3 e V5 sem data.

**L9.**
- L9.1: sete lentes; divisão não registrada.
- L9.2: dependência presente no código.
- L9.3: V128 é a última entre as V12x.
- L9.4: M2 descreve mal a janela de deploy.

## Decisões conferidas
- **Sustentam:** D1 (validação em `PlanGenerationContextLoader:233-256`); D2; D5 (conclusão atual copia nulos, `:305-312`); D6 (defeito do `updatedAt`, `:296-303`); D10 (fonte indicada).
- **Não sustentam:** D3, deploy e rollback (M2); Retenção (M1).
- **Não conferidas:** `NOT NULL` em produção e contagens de produção; D7; D8 (implementação nova); D9 (modelo do convite só parcialmente).

VEREDITO: NOT READY
