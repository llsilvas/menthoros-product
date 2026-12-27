# Design — add-athlete-minimum-registration

Referências de linha: backend `7ab7b6fa`, front `c9cdb30`.

Identificadores novos em inglês (ADR-0007). Os campos espelhados de `Atleta` mantêm o nome em
português: renomeá-los (`CLAUDE.md` do backend, normalização de legado) atingiria contrato e telas
inteiras e fica fora desta change.

## D1. Pendência é derivada, não gravada

Uma função no backend devolve os campos que bloqueiam o plano, como strings (`objetivo`,
`nivelExperiencia`, `diasDisponiveis`). Sem enum, coluna ou flag. Usam-na a carteira
(`CoachAtletaResumoDto.pendingFields`), `/users/me` (`registrationPending`, só `ATLETA` com vínculo) e
`PlanGenerationContextLoader.validarEstadoAtleta` (`:233-256`), que passa a juntar os faltantes numa
mensagem só. A carteira já carrega as entidades (`CoachDashboardServiceImpl.java:103`); conferir que
`diasDisponiveis` (lazy) não gere N+1.

## D2. Contrato de atleta

- `POST`: `nome`, `email` e `temLesao` obrigatórios. `objetivo`, `nivelExperiencia`,
  `diasDisponiveis` opcionais. Objetivo em branco vira nulo.
- `PUT`: e-mail continua opcional (há 1 atleta sem e-mail). Para `objetivo`, `nivelExperiencia`,
  `diasDisponiveis`, `diaPreferidoLongo`, `dataNascimento`, `sexo`, `pesoKg` e `alturaCm`,
  **nulo ou vazio preserva o valor atual**. Motivo: o treinador que abriu o diálogo antes de o atleta
  concluir apagaria a resposta dele ao salvar. Custo: a API não limpa esses campos — a tela também não
  limpa hoje, porque os exige.
- Nulo preservado não basta contra formulário velho: o diálogo reenvia tudo o que está preenchido. Por
  isso o front manda no `PUT` **só os campos alterados** (mais `nome` e `temLesao`), sem mesclar com o
  atleta carregado (`CoachAthletesPage.tsx:278`, `useCrud.ts:66-81`).
- Quando o `PUT` altera os dias e o dia longo atual fica fora deles, o dia longo é limpo (hoje o diálogo
  já o limpa, e a preservação desfaria isso).
- `AtletaOutputDto.idade` passa de `int` para `Integer`: sem nascimento, hoje sai `0`.
- O e-mail obrigatório só no `POST` é regra do serviço ou grupo de validação, não `@NotBlank` no record.
- Schema do Swagger deixa de marcar peso, altura, objetivo, nível e dias como obrigatórios.

## D3. Banco

Nova migration (próximo número livre; `V127` é a última): `DROP NOT NULL` em `nivel_experiencia` e
`objetivo` (o segundo já aceita nulo pelas migrations; é idempotente). Entidade: remover
`nullable = false`. Em `tb_perfil_onboarding_atleta`: `data_nascimento`, `sexo`, `peso_kg`,
`altura_cm`, `dia_preferido_longo`, `athlete_version`, todas nuláveis. Em `tb_atleta`, para a métrica:
`created_pending boolean not null default false` e `registration_completed_at timestamptz`, gravada na
primeira vez em que um atleta criado pendente deixa de estar (edição ou conclusão).

**Rollback:** entrega em dois PRs de backend. O primeiro traz a migration e a tolerância a nulo (D4),
sem mudar contrato. O segundo abre o cadastro mínimo. Reverter só o segundo mantém um código que
tolera os atletas pendentes já criados; o primeiro não se reverte depois que eles existem. Inativar
não serve (o recálculo de métricas busca por ID, sem olhar status) e preencher por script viola DEC-2.

## D4. Nulos nos consumidores

- `TsbDiaPersister.obterCtlTimeConstant`/`obterAtlTimeConstant`: nível nulo usa a constante padrão do
  cálculo. Nada é gravado no atleta.
- `MetricasAlertaService` e `IntervaladoElegibilidadeService` já tratam nulo;
  `BaselineCalculatorImpl:56` lança com nível nulo, mas só é chamado depois da validação da geração e na
  conclusão (que passa a exigir nível). Os testes cobrem os dois caminhos.
- `RaceProjectionSkill.java:230` chama `nivelExperiencia().name()`: a projeção de atleta sem nível é
  recusada com a lista do que falta.
- A varredura cobre também quem busca o atleta por ID sem passar pela geração.
- Front: tipos `Atleta`/`CreateAtleta` com os campos opcionais; o payload **omite** vazios (hoje
  `toPayload` manda `""` e `NaN`); `useCrud.ts:75-78` perde os fallbacks.

## D5. Atleta completa pelo onboarding existente

Sem tela nova: `/athlete/onboarding` é a tela dedicada. ADR-0002 mantido — tudo passa pelo rascunho.

- `GET /api/v1/atletas/{id}/onboarding/current-data` (`ATLETA` dono, `TECNICO`, `ADMIN`;
  `@RequireTenant` + `validarPosseOuCoach`): os valores atuais do atleta que a conclusão grava, mais
  `version`. A tela preenche o que o rascunho não tem. O `GET /onboarding` não muda (204 sem rascunho).
- Passo "Você" ganha nascimento, sexo, peso e altura; "Rotina" ganha o dia do treino longo. Nascimento e dia longo
  obrigatórios (DEC-4); peso e altura opcionais, com aviso do que o motor perde sem eles.
- Conclusão: o servidor exige marca, objetivo, nível, dias, nascimento e dia longo contido nos dias
  (400/422 listando o que falta), valendo o rascunho ou, na falta dele, o valor do atleta. Os opcionais
  e `volumeSemanalMax` só sobrescrevem quando não nulos. A regra de lesão (`:315-321`) não muda.
- Guarda no front: atleta com `registrationPending` em `/athlete/home`, `/athlete/plan` ou
  `/athlete/workout/today` vai para `/athlete/onboarding`. As demais rotas ficam livres. Se `/me`
  falhar, não redireciona, mas mostra o erro com "tentar novamente" e o link do cadastro, para o atleta
  não ler só "aguarde o treinador". Depois de concluir, buscar `/me` de novo.

A pendência cobre três campos e a conclusão também pede o relógio: se o treinador preencher os três, o
atleta não é redirecionado e o onboarding continua disponível como hoje.

## D6. Conflito (CA6)

Substitui a comparação por `updatedAt` (`:296-303`).

- `version` = hash dos valores atuais de objetivo, nível, dias, volume semanal, dia longo, nascimento,
  sexo, peso, altura e **lesão** (`temLesao`, descrição, data e histórico).
- A base é a `version` **que o atleta viu**: a tela a recebe de `current-data` e a envia no primeiro
  salvamento; o servidor grava a recebida em `athlete_version`, não a corrente.
- Na conclusão, com a linha travada: se a `version` atual difere da gravada e da `seenVersion` enviada no
  corpo, 409 `DomainConflictCodeException` com `code = REGISTRATION_CHANGED`. Nada é gravado.
- A tela busca os dados atuais, mostra o que difere do rascunho e oferece concluir de novo enviando a
  `seenVersion`. O atleta pode trocar a resposta antes.
- Lesão: se o estado de lesão do atleta mudou desde a base, a conclusão **não grava** os campos de lesão,
  mesmo confirmada. Assim uma liberação do treinador não é desfeita pelo rascunho antigo.
- Rascunho sem `athlete_version` (anterior à migration; 0 em produção na leitura do handoff) pede a
  confirmação uma vez.

Alternativa descartada: manter `updatedAt` comparando com a criação do rascunho — dispara por gravações
que não tocam esses campos e não teria saída para o atleta.

## D7. Diálogo do treinador

Criação: exige nome e e-mail (e a descrição, se marcar lesão). Edição: não exige e-mail. Os demais
perdem o `*` e a validação de presença; a validação de faixa fica no backend. O subtítulo diz que o que
ficar vazio o atleta completa. A carteira mostra o chip "Cadastro pendente" com o que falta.

## D8. Divergência treinador x atleta (DEC-3, DEC-6, DEC-7)

Vale em **toda** conclusão feita pelo atleta, inclusive a de um onboarding já `COMPLETO` (possível pela
URL). O treinador concluindo como proxy grava o que informar.

- Nível já preenchido no `Atleta`: a conclusão não o sobrescreve. Vazio: entra o do atleta.
- Objetivo e dias: o rascunho sobrescreve.
- Cada campo dos três que diferir vai para `coach_divergences jsonb` no perfil de onboarding
  (`field`, `previousValue`, `athleteValue`). O perfil do atleta para o treinador o devolve e a tela
  mostra o que era, o que o atleta informou e qual vale.
- A lista é limpa quando um `PUT` **muda o valor** de objetivo, nível ou dias, ou por
  `POST /api/v1/atletas/{id}/onboarding/divergences/ack` ("Vi", `TECNICO`/`ADMIN`, `@RequireTenant`).
  `PUT` de nome, e-mail, lesão ou físicos não limpa.
- A tela de conclusão do atleta mostra o nível que vale, não o que ele digitou.
- O conflito de D6 continua valendo; a confirmação não muda esta precedência.

## D9. Estado do convite (DEC-5)

A carteira devolve, só para pendentes, `hasAccess` (`Atleta.usuario` presente), `inviteSentAt` e
`inviteExpiresAt` do convite aberto, numa consulta em lote filtrada por tenant. Sem enum: a tela deriva
"não convidado" (sem convite enviado), "aguardando aceite", "convite expirado" e "aguardando
preenchimento" (já tem acesso).

## Testes

Backend: criação mínima (o payload envia `temLesao=false`); re-conclusão pelo atleta mantém o
nível; `PUT` sem objetivo, nível ou dias não limpa a divergência; `ack` limpa e respeita o tenant; `PUT` com nulos preserva; geração com 1, 2 e 3 faltantes; TSB com nível nulo;
conclusão sem cada obrigatório; conflito com edição **entre** dois salvamentos; confirmação; gravação
não relacionada no atleta não gera 409; isolamento de tenant e posse no endpoint novo.
Front: diálogo só com nome e e-mail; payload sem vazios; chip da carteira; guarda de rota; tela de
conflito; telas com atleta mínimo. O fluxo de convite (CA2) é conferido com e-mail de teste no ambiente
de testes.
