---
seq: 7
change: add-athlete-self-completion
gate: dor
kind: review
round: 4
reviewer: spec-reviewer
verdict: READY
spec_hash: 9a0540fb0357c66cc553764ea744e76bc9944161bd2afc2df80e801f24a0e641
spec_files: proposal.md=07c2c723f549 design.md=030fe447fe6a specs/athlete-self-completion/spec.md=6522e14b0fb7
commit: 8636f457
date: 2026-12-27
---
## DoR `add-athlete-self-completion`: READY

Nenhum Critical ou Major. Não li `reviews/`. Passei um pouco das 500 palavras para responder cada lente.

### Lacunas Minor (resolver antes ou durante a implementação)
1. `design.md:40-41` manda mostrar o link na Home ao pendente, mas o CA1 redireciona a Home, então o link nunca aparece. Hoje também não aparece para atleta, porque `Usuario.java:127-129` nasce `true`; o CA11 só é alcançável pela URL.
2. Pendente com perfil `COMPLETO` (rollback do backend, ou `develop` só com a change de origem) fica preso no redirecionamento com 409 até o treinador completar o cadastro. Definir a saída na guarda.
3. Contrato incompleto: campos do `current-data`, DTO que entrega divergências e maior treino, status de sucesso do `ack`, status do CA10 (400 ou 422) e fuso de "hoje".
4. `salvarRascunho` precisa de `lockRow` + `refresh`, como em `OnboardingServiceImpl.java:281-286`, e não de consulta `FOR UPDATE`. Falta teste em Postgres de `ack` contra exclusão.
5. Métrica sem timestamp de conclusão: `atualizado_em` muda com `ack`/`PUT`, e `registration_completed_at` inclui a liberação.
6. O front precisa usar `registrationPending` para não exigir os campos novos de quem não é pendente (CA11).

### Lentes
Caminhos relativos a `backend/.../backend/` e `front/src/`.

**L1, aplica**
- L1.1: `@Transactional` em `OnboardingServiceImpl:206,267` e `AtletaServiceImpl:133,187`; o `ack` é novo.
- L1.2: prova e contexto são autochamadas, na mesma transação; o resolver junta-se a ela (`:281`).
- L1.3: ledger em `REQUIRES_NEW` na exclusão (`AtletaServiceImpl:207-208`).
- L1.4: uma conexão; duas na exclusão. Não medido.

**L2, aplica**
- L2.1: perfil em `OnboardingServiceImpl:246,325`, `InjuryClearanceServiceImpl:186`, `ack` e `PUT` (novos), todos cobertos. Atleta em `AtletaServiceImpl:109` (insert), `:165,203`, `InjuryClearanceServiceImpl:76,127`, `UsuarioSyncServiceImpl:166`, `AthleteInviteServiceImpl:262` e `OnboardingServiceImpl:322`, com trava nas atualizações que abri (os de lesão via `:194-197`). Updates dirigidos (`AtletaRepository:197-278`): não conferidos.
- L2.2: trava na linha do atleta, primeiro.
- L2.3: sim; ver lacuna 4.
- L2.4: o rascunho é substituído por inteiro (`:228-244`); o D1 cobre.
- L2.5: conclusão única e `INATIVO` sob trava; sem versão.
- L2.6: a task 1.3 pede Postgres; topologia não detalhada.

**L3, aplica**
- L3.1: perfil, carteira, `/me`, prompt.
- L3.2: não conferido.
- L3.3: anteriores à regra, coberto (CA11).
- L3.4: não se aplica.
- L3.5: `PUT`, exclusão e liberação tratados.
- L3.6: o D6 pede consulta em lote.
- L3.7: objetivo entra cru no prompt (`PlanoTreinoPromptBuilder:498`), comportamento já existente.

**L4, aplica**
- L4.1: exclusão transacional com trava.
- L4.2: D2 anulado; escrita posterior responde 404.
- L4.3: o gate LGPD vale só para `TECNICO` (`LgpdConsentInterceptor:102`); consentimento do atleta não conferido.

**L5, aplica**
- L5.1: 422, 409 com `code` e 404 definidos; lacuna 3.
- L5.2: eco de mensagens não conferido.
- L5.3: UUID tipado no path.
- L5.4: repetir a conclusão dá 409.
- L5.5: papéis e tenant definidos no D1 e D5.
- L5.6: capability declarada nova; `openspec/specs/` não conferido.
- L5.7: `useOnboarding:70` propaga o erro, mas a página mostra toast genérico (`AthleteOnboardingPage:144-145`); a task 2.1 cobre.

**L6, aplica**
- L6.1: `sentAt` vem do relógio da aplicação (`AthleteInviteServiceImpl:163`).
- L6.2: fuso não definido.
- L6.3: expiração absoluta.

**L7, aplica**
- L7.1: login cai na Home (`LoginPage:19`); sem `runtimeCaching`.
- L7.2: erro de `/me` tratado; texto não salvo na etapa não conferido.
- L7.3: não conferido.
- L7.4: nenhuma decisão depende de comportamento novo de biblioteca.

**L8, aplica**
- L8.1: termos definidos.
- L8.2: tasks têm nível e gates, sem fixture por critério.
- L8.3: os critérios descrevem efeitos.
- L8.4: não conferido.
- L8.5: repetição coberta; `ack` contra exclusão não (lacuna 4).
- L8.6: E2E com API simulada.
- L8.7: sem divergência relevante além da lacuna 1.
- L8.8: V1 e V2 têm dono e prazo.

**L9, aplica**
- L9.1: sete lentes, trilha Full, já dividida em duas changes.
- L9.2: a origem ainda está em `changes/`, sequenciada.
- L9.3: número não declarado; a última é V128.
- L9.4: aceitações proporcionais.

### Decisões conferidas no código
- **Sustentam:** rascunho substituído e aceitando nulos; conclusão exige só a marca; `PUT` já trava o atleta; exclusão limpa só textos de lesão; onboarding não checa `INATIVO`; `dataNascimento` `String` sem limites; link da Home guiado por `onboardingConcluido`.
- **Não conferido:** perfil do treinador, DTO da carteira e specs E2E a atualizar.

VEREDITO: READY
