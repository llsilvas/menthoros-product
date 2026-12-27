# Design — add-athlete-minimum-registration

Referências de linha: backend `7ab7b6fa`, front `c9cdb30`, anteriores ao merge de
`fix-athlete-update-preserves-fields` (estado atual: `d041b35` / `98b594f`).

Identificadores novos em inglês (ADR-0007). Os campos espelhados de `Atleta` mantêm o nome em
português: renomeá-los (`CLAUDE.md` do backend, normalização de legado) atingiria contrato e telas
inteiras e fica fora desta change.

## D1. Pendência é derivada, não gravada

Uma função no backend devolve os campos que bloqueiam o plano, como strings (`objetivo`,
`diasDisponiveis`). Sem enum, coluna ou flag. Usam-na a carteira
(`CoachAtletaResumoDto.pendingFields`), `/users/me` (`registrationPending`, só `ATLETA` com vínculo) e
`PlanGenerationContextLoader.validarEstadoAtleta` (`:233-256`), que passa a juntar os faltantes numa
mensagem só. A carteira já carrega as entidades (`CoachDashboardServiceImpl.java:103`); conferir que
`diasDisponiveis` (lazy) não gere N+1.

## D2. Contrato de atleta

- `POST`: `nome`, `email` e `temLesao` obrigatórios. `objetivo`, `nivelExperiencia`,
  `diasDisponiveis` opcionais; nível ausente é gravado `INICIANTE` (DEC-8). Objetivo em branco vira nulo.
- `PUT`: a preservação de campos ausentes e o envio só do alterado vêm de
  `fix-athlete-update-preserves-fields`. E-mail continua opcional na edição (há 1 atleta sem e-mail).
- `AtletaOutputDto.idade` passa de `int` para `Integer`: sem nascimento, hoje sai `0`.
- O e-mail obrigatório só no `POST` entra no grupo `AtletaInputDto.OnCreate`, já acionado pelo controller;
  objetivo, nível e dias saem desse grupo. `temLesao` permanece nele.
- Schema do Swagger deixa de marcar peso, altura, objetivo, nível e dias como obrigatórios.

## D3. Banco

Nova migration (próximo número livre; `V128` é a última): `DROP NOT NULL` em `objetivo` (`NOT NULL` em
produção, embora as migrations não o declarem). Na entidade, `objetivo` perde `nullable = false`. `nivel_experiencia`
segue obrigatório. Em `tb_perfil_onboarding_atleta`: `data_nascimento`, `sexo`, `peso_kg`, `altura_cm`,
`dia_preferido_longo`, `athlete_base jsonb`, `coach_divergences`, todas nuláveis. Em `tb_atleta`, para a
métrica: `created_pending boolean not null default false` e `registration_completed_at timestamptz`,
gravada na primeira vez em que um atleta criado pendente deixa de estar.

**Deploy e rollback:** publicar o backend antes do front. Enquanto não houver atleta mínimo criado, reverte-se
front e depois backend. **Depois do primeiro atleta mínimo, reverte-se só o front** e o backend é corrigido para
frente: o anterior exige objetivo e dias e devolve idade `0`. O front antigo continua funcionando com o backend
novo (cria com todos os campos; para salvar a edição de um atleta mínimo o treinador precisa preenchê-los). A
coluna `objetivo` relaxada permanece.

## D4. Nulos nos consumidores

Objetivo, dias e dados físicos podem faltar; o nível não. A varredura cobre carteira, perfil, fila de
atenção e `GET /atletas` com atleta mínimo. Front: tipos `Atleta`/`CreateAtleta` com os campos opcionais;
o payload **omite** vazios (hoje `toPayload` manda `""` e `NaN`). Os fallbacks de `useCrud` já saíram na change de
que esta depende. `PlanoTreinoPromptBuilder` não escreve idade `null`.

## D5. Atleta completa pelo onboarding existente

Sem tela nova: `/athlete/onboarding` é a tela dedicada. ADR-0002 mantido — tudo passa pelo rascunho.

- `GET /api/v1/atletas/{id}/onboarding/current-data` (`ATLETA` dono, `TECNICO`, `ADMIN`;
  `@RequireTenant` + `validarPosseOuCoach`): os valores atuais do atleta que a conclusão grava, mais
  `version`. A tela preenche o que o rascunho não tem. O `GET /onboarding` continua respondendo 204 sem rascunho
  e passa a omitir o nível para `ATLETA`.
- O atleta não vê o nível: o passo "Você" perde "Há quanto tempo você corre?" e a conclusão perde a
  linha "Experiência"; `current-data` e o rascunho não devolvem nível para `ATLETA`, e o enviado por ele é
  ignorado, sem apagar o nível que o treinador tenha posto no rascunho. O proxy do treinador mantém a
  pergunta.
- Passo "Você" ganha nascimento, sexo, peso e altura; "Rotina" ganha o dia do treino longo. Nascimento e dia longo
  obrigatórios (DEC-4); peso e altura opcionais, com aviso do que o motor perde sem eles.
- Conclusão: o servidor exige marca, objetivo, dias, nascimento e dia longo contido nos dias
  (422 listando o que falta), valendo o rascunho ou, na falta dele, o valor do atleta. Os opcionais
  e `volumeSemanalMax` só sobrescrevem quando não nulos. A regra de lesão (`:315-321`) continua valendo,
  e passa a não gravar descrição, data ou histórico vazios, nem `temLesao` nulo, por cima de dado existente.
- Guarda no front: atleta com `registrationPending` em `/athlete/home`, `/athlete/plan` ou
  `/athlete/workout/today` vai para `/athlete/onboarding`. As demais rotas ficam livres. Se `/me`
  falhar, não redireciona, mas mostra o erro com "tentar novamente" e o link do cadastro, para o atleta
  não ler só "aguarde o treinador". Depois de concluir, buscar `/me` de novo.

- **Onboarding concluído não se refaz (DEC-10):** para chamador `ATLETA`, rascunho e conclusão de um perfil
  `COMPLETO` cujo atleta não está pendente respondem 409 `ONBOARDING_ALREADY_COMPLETED`; a tela leva à Home.
  O proxy do treinador segue como hoje.

A pendência cobre dois campos e a conclusão também pede o relógio: se o treinador preencher os dois, o
atleta não é redirecionado e o onboarding continua disponível como hoje.

## D6. Conflito (CA6)

Substitui a comparação por `updatedAt` (`:296-303`).

- A base tem três partes, cada uma um hash: **dados** (objetivo, dias como conjunto ordenado, volume
  semanal, dia longo, nascimento, sexo, peso, altura), **lesão** (`temLesao`, descrição, data e histórico)
  e **nível**. A `version` que a API troca é a composição das três, opaca para o front.
- **Contrato:** `GET current-data` devolve `version`. O corpo do rascunho e o da conclusão ganham
  `seenVersion` opcional (string). No rascunho, é a `version` recebida do `current-data`; na conclusão, só é
  enviada depois da tela de conflito e é a `version` mostrada nela.
- **Base:** o primeiro salvamento de um rascunho, de treinador ou de atleta, grava `athlete_base` com a
  `seenVersion` recebida (sem ela, com a `version` atual). Salvamentos seguintes não a mudam. A conclusão
  bem-sucedida volta `athlete_base` a nulo, então uma nova conclusão pelo proxy parte de uma base nova.
- Na conclusão, com a linha travada: há conflito se a `version` atual difere da base e da `seenVersion`
  (dados ou lesão; o nível só conta quando quem conclui é o treinador). Resposta 409
  `DomainConflictCodeException` com `code = REGISTRATION_CHANGED`. Nada é gravado e `seenVersion` não é
  persistida: se o atleta mudar de novo, o 409 se repete.
- A tela busca os dados atuais, mostra o que difere do rascunho e oferece concluir de novo enviando a nova
  `seenVersion`. O atleta pode trocar a resposta antes.
- Lesão: se a parte de lesão mudou desde a base, a conclusão **não grava** os campos de lesão, mesmo
  confirmada, e a tela de conflito diz que o registro atual permanece.
- Rascunho anterior à migration não tem base até o próximo salvamento; risco aceito porque havia 0 em produção
  na leitura do handoff, a conferir antes do deploy (V5).
- **Trava:** `salvarRascunho`, a conclusão, o `ack` e o `PUT` que limpa divergência travam a linha do
  atleta antes de ler o perfil de onboarding (mesmo padrão de `lockRow` + `refresh`, `:281-286`).

Alternativa descartada: manter `updatedAt` comparando com a criação do rascunho — dispara por gravações
que não tocam esses campos e não teria saída para o atleta.

## D7. Diálogo do treinador

Criação: exige nome e e-mail (e a descrição, se marcar lesão). Edição: não exige e-mail. Os demais
perdem o `*` e a validação de presença; a validação de faixa fica no backend. O subtítulo diz que o que
ficar vazio o atleta completa. O nível vem pré-selecionado em "Iniciante" na criação, para o
treinador ver o que está sendo gravado. A carteira mostra o chip "Cadastro pendente" com o que falta.

## D8. Divergência treinador x atleta (DEC-3, DEC-7)

Vale na conclusão feita pelo atleta (uma só, DEC-10). Objetivo e dias: o rascunho sobrescreve e cada campo que
diferir de um **valor gravado** vai para `coach_divergences jsonb` (`field`, `previousValue`, `athleteValue`),
devolvido no perfil do atleta para o treinador. Valor anterior nulo não é divergência. Dias são comparados como
conjunto. A limpeza é **por campo**: um `PUT` que muda o valor de objetivo ou de dias remove só a divergência
daquele campo. Tudo é limpo por `POST /api/v1/atletas/{id}/onboarding/divergences/ack` ("Vi",
`TECNICO`/`ADMIN`, `@RequireTenant`).

O nível não entra: o atleta não o informa (DEC-8).

## D10. Maior treino recente para o treinador (DEC-9)

A pergunta já existe (`OnboardingRotinaStep.tsx`, `maiorTreinoRecenteKm`, opcional). O perfil do atleta
para o treinador passa a devolver o valor do onboarding e a mostrá-lo junto do nível. Sem sugestão
automática de nível. O valor não depende de haver marca de relógio no perfil. A fonte é `tb_perfil_onboarding_atleta.maior_treino_recente_km`, que permanece
depois da conclusão (`PerfilOnboardingAtleta.java:66-67`), na linha que o perfil do treinador já lê para o
relógio (`CoachAthleteProfileServiceImpl.java:225-227`).

## D9. Estado do convite (DEC-5)

A carteira devolve, só para pendentes, `hasAccess` (`Atleta.usuario` presente), `inviteSentAt` e
`inviteExpiresAt` do convite aberto, numa consulta em lote filtrada por tenant. Sem enum: a tela deriva
o estado nesta ordem: "aguardando
preenchimento" (já tem acesso); "não convidado" (sem convite aberto com `sentAt`, mesmo vencido, que é o caso da
falha de SMTP); "convite expirado"; "aguardando aceite".

## Retenção

Os campos novos do rascunho têm o mesmo ciclo de vida dos dados do atleta (saem na exclusão do atleta).
`coach_divergences` é limpo pelo `ack` ou pelo `PUT`; `athlete_base`, pela conclusão.

## Testes

Backend: criação mínima (o payload envia `temLesao=false`); conclusão pelo atleta não muda o
nível, mesmo se enviado; `POST` sem nível grava `INICIANTE`; `PUT` sem objetivo ou dias não limpa a divergência;
com divergência nos dois, mudar só o objetivo mantém a dos dias; `ack` limpa e respeita o tenant; `PUT` com nulos preserva; geração com 1 e 2 faltantes;
conclusão sem cada obrigatório; conflito com edição **entre** dois salvamentos; rascunho salvo pelo treinador como proxy seguido de edição do atleta
e conclusão; nova edição depois da tela de conflito; segunda conclusão pelo atleta recusada; `registration_completed_at`
gravado pelo `PUT` e pela conclusão, uma vez só; carga (`TsbDiaPersister`) de atleta com atividade e sem dados físicos;
os quatro estados do convite, incluindo envio falho; confirmação; gravação
não relacionada no atleta não gera 409; isolamento de tenant e posse no endpoint novo.
Front: diálogo só com nome e e-mail; payload sem vazios; chip da carteira; guarda de rota; tela de
conflito; telas com atleta mínimo. O fluxo de convite (CA2) é conferido com e-mail de teste no ambiente
de testes.
