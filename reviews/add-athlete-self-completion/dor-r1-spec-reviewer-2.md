---
seq: 2
change: add-athlete-self-completion
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: e671e128f584b65254f1ffbf26369a5d17c0baf6035eca8ea1f96ce707d04196
spec_files: proposal.md=4e52b97012be design.md=3d8ed6020be5 specs/athlete-self-completion/spec.md=85525f810db6
commit: 12f23c3d
date: 2026-12-27
---
**DoR `add-athlete-self-completion`: NOT READY.** Não li `reviews/`. Backend conferido em `d041b35`, front em `develop` (assumido `98b594f`). Passei das 600 palavras para responder todas as lentes.

Abreviações: `OSI` = `backend/.../services/onboarding/impl/OnboardingServiceImpl.java`; `ASI` = `backend/.../services/impl/AtletaServiceImpl.java`; `page` = `front/src/features/athlete/pages/AthleteOnboardingPage.tsx`.

## Lacunas

**C1 (Critical). Rascunho antigo sobrescreve o treinador.**
- O `design.md:8-10` supõe que o que está no rascunho é do atleta, e remove a recusa por `updatedAt` (`OSI:296-303`).
- O rascunho é compartilhado, sem autoria por campo, e é reenviado inteiro (`OSI:228-244`).
- Caso: o treinador salva peso ou objetivo no rascunho, corrige depois no cadastro, e o atleta conclui sem tocar. Vale o valor velho, contra o CA4 (`proposal.md:49-50`), e o D6 o registra como `athleteValue`.
- O mesmo vale para o nível salvo no rascunho, contra `spec.md:40-42`.
- Correção: definir a proveniência por campo, ou o que o `PUT` do cadastro faz com o rascunho.

**M1 (Major). Anular os espelhados quebra um leitor** (`design.md:10-11`).
- A temporada lê `perfil.volumeSemanalMax` (`SeasonPlanServiceImpl.java:418-423`) quando não há treinos.
- Anulado, responde "Sem base de volume".
- Atinge perfis com volume no rascunho (o front atual não o coleta).

**M2 (Major). O rollback descrito não funciona** (`design.md:52-53`, `proposal.md:86`).
- O front anterior só avança se o salvamento passar (`page:118-125`) e não atualiza o `draft` depois de salvar (`front/src/hooks/useOnboarding.ts:54-55`).
- Ele envia sem `version`, ou com a versão velha. O segundo passo dá 409, e o treinador não consegue concluir no lugar do atleta.
- A janela de deploy é descrita menor do que é.

**M3 (Major). Resposta sobre lesão.**
- A origem exige (`add-athlete-minimum-registration/proposal.md:26-27`). O DEC-4/12 e o CA3 daqui não (`proposal.md:28,47`).
- A etapa Saúde é pulável (`page:65-68`) e o backend só exige a marca (`OSI:292`).
- Decidir se `temLesao` nulo bloqueia.

**M4 (Major). Dia longo fora dos dias do atleta.**
- O atleta muda os dias e a conclusão grava "só o que o rascunho tem". O dia longo do treinador pode ficar fora deles.
- O `PUT` impede isso limpando o campo (`ASI:154-157`). A conclusão não tem regra: gravar incoerente, limpar (volta a pendente) ou recusar.

**M5 (Major). Dados pessoais regraváveis após a exclusão.**
- `salvarRascunho` e `concluir` não checam `INATIVO` (`OSI:214-215,279-280`).
- A exclusão é lógica, e a guarda nova leva o atleta ao formulário.
- O CA10 e `spec.md:45` só cobrem o instante da exclusão. O precedente é `InjuryClearanceServiceImpl.java:201-206`.

**Minor**
- "Pendente" (bloqueado ou com item faltante) afeta a conclusão única de atletas antigos.
- O banner por `onboardingConcluido` (`AthleteHomePage.tsx:222`) não tem destino definido.
- `tests/e2e/athlete/onboarding-fluxo.spec.ts:51-53` vai quebrar e não está na task 2.4.
- Faltam os campos de `current-data`, onde o treinador lê divergências e o papel do `ack`.
- O front não tem critério para exibir a lista do 422 (`page:144-146`).
- Nível nulo legado faz `BaselineCalculatorImpl.java:56-57` lançar.

## Lentes
L1 a L9 se aplicam.
- **L1.1** `@Transactional` em `OSI:206,267` e `ASI:133,187`.
- **L1.2** Prova e contexto juntam a transação (`OSI:335-337`).
- **L1.3** Nada fora nos caminhos novos. Na exclusão, o ledger é `REQUIRES_NEW` (`ASI:207-208`).
- **L1.4** Uma conexão.
- **L2.1** Perfil: `OSI:246,325` e `InjuryClearanceServiceImpl.java:186`, mais `PUT`/`ack` novos. Atleta: `ASI:109,165,203`; `OSI:322`; `InjuryClearanceServiceImpl.java:76,127`; `AthleteInviteServiceImpl.java:262`; `UsuarioSyncServiceImpl.java:166`; limiares e zonas em `CoachAthleteZonesServiceImpl.java:87-132`.
- **L2.2** Trava do atleta antes do perfil. Convite e sync ficam fora da regra (Minor).
- **L2.3** `lockRow` seguido de `refresh` (`OSI:285-286`); o salvamento precisa do mesmo.
- **L2.4** Sim: C1 e M1.
- **L2.5** A conclusão não exige `version` (Minor).
- **L2.6** Postgres previsto (`tasks.md:9`); topologia não definida.
- **L3.1** Rascunho, temporada, score, carteira e perfil.
- **L3.2** Nada filtra `INATIVO` (M5).
- **L3.3** Atleta antigo (Minor).
- **L3.4** Um perfil por atleta, pela consulta.
- **L3.5** Exclusão e mudança de dias (M4, M5).
- **L3.6** Convite em lote (`design.md:44`).
- **L3.7** `objetivo` livre vai ao prompt; neutralização não conferida.
- **L4.1** Transacional (`ASI:187-208`).
- **L4.2** Regravável (M5).
- **L4.3** O interceptor LGPD cobre `/**` (`LgpdWebMvcConfig.java:42`); se vale para atleta, não conferido.
- **L5.1** 422 e 409 definidos.
- **L5.2** Eco de mensagem nos handlers novos: não conferido.
- **L5.3** UUID tipado no path (`OnboardingController.java:61`).
- **L5.4** Segunda conclusão: 409.
- **L5.5** `current-data` com tenant e posse; papel do `ack` ausente.
- **L5.6** Capability nova.
- **L5.7** O erro é engolido em toast genérico (`page:123-146`).
- **L6.1** Relógio não especificado.
- **L6.2** Bordas das 48 h não definidas.
- **L6.3** Expiração comparada na leitura.
- **L7.1** `/api` não passa pelo service worker (`vite.config.ts:22-25`).
- **L7.2** Tela de erro da guarda: não conferido.
- **L7.3** Onboarding não é lazy (`App.tsx:39`).
- **L7.4** Sem premissa nova de biblioteca.
- **L8.1** "Pendente" ambíguo.
- **L8.2** Só gates gerais, sem fixture por critério.
- **L8.3** Testar o valor gravado, não só o 200.
- **L8.4** Contraprova não descrita.
- **L8.5** Falta a ordem treinador-rascunho-cadastro (C1).
- **L8.6** E2E com API simulada; porta e isolamento não ditos.
- **L8.7** Divergem em M3.
- **L8.8** V1 e V2 têm dono e prazo.
- **L9.1** Sete lentes, trilha Full; divisão adicional não registrada.
- **L9.2** A dependência ainda não está implementada, mas está sequenciada.
- **L9.3** Número da migration não fixado; o último visto é V128.
- **L9.4** Janela e rollback subdimensionados (M2).

## Decisões conferidas
- **Sustenta:** rotas; rascunho substituído sem versão; recusa por `updatedAt`; só a marca exigida; link preso ao wizard do treinador; D2 (trava).
- **Não sustenta:** D1 (C1, M1); rollback (M2); D7 como garantia de apagamento (M5).
- **Não conferido:** `/users/me` com proxy; dados de convite em lote; formato de `sexo` e do dia longo; a change de origem como código.

VEREDITO: NOT READY
