**Tamanho:** S · **Trilha:** Full

> Full porque toca dois repos: o texto da Política no front e `app.lgpd.policy-version` no backend.
> O código é pequeno; o risco é o texto dizer algo diferente do que o sistema faz.

# update-privacy-policy-injury-report — Política informa o relato de lesão pelo atleta

## Why

`add-injury-clearance-flow` estava bloqueada na task 0.1 (LGPD): o atleta passa a escrever sobre a
lesão a qualquer momento, e esse texto vira `descricaoLesao`, que vai ao prompt da geração de
planos. Quando a lesão é encerrada, o texto vai para `historicoLesoes` e segue no prompt de todas
as gerações seguintes. O founder decidiu em 03/12 desbloquear a flow **informando esse uso na
Política de Privacidade**, e esta change faz isso.

A Política vigente (`2026-11-15`) já declara que "informações sobre lesões e histórico" vão à
OpenAI na geração de planos (seção 3.1) e trata lesão como dado de saúde com consentimento
explícito (seções 2.1, 4 e 5). Faltam quatro pontos:

1. **Fonte nova.** A seção 2.1 lista lesão como dado de saúde, mas diz que condições de saúde
   "devem ser registradas exclusivamente no check-in de prontidão". Com a flow, o atleta também
   relata dor ou lesão nova, sinaliza melhora ("sem dor", "liberado pelo médico") e recebe a
   decisão do treinador.
2. **Texto livre do atleta na IA.** A seção 3.1 não deixa claro que a descrição escrita pelo
   próprio atleta vai ao modelo, nem que o histórico de lesões encerradas continua indo.
3. **O que não vai à IA.** A observação do treinador sobre a liberação, o comentário do feedback
   pós-treino e o sinal de dor recorrente (`add-pain-attention-signal`) não são enviados a modelos.
   Dizer isso reduz o que o titular precisa presumir.
4. **Retenção da trilha.** A tabela da seção 10 não cobre os eventos de lesão (`tb_injury_event`):
   relatos, pedidos e decisões, com autor e data. Eles são anonimizados quando o atleta é excluído.

## What Changes

**Front (`apps/menthoros-front`)**, em `src/pages/waitlist/politicaPrivacidadeConteudo.ts`:
- **2.1:** acrescentar aos dados de saúde o relato de dor ou lesão pelo atleta (texto livre, a
  qualquer momento), os sinais de melhora e as decisões do treinador sobre a liberação, com data
  e autor. Trocar "exclusivamente no check-in de prontidão" por "no check-in de prontidão ou no
  relato de lesão do aplicativo".
- **3.1, geração de planos:** a descrição da lesão escrita pelo atleta, no onboarding ou num relato
  posterior, vai ao modelo enquanto a lesão estiver ativa; o histórico de lesões encerradas vai em
  todas as gerações seguintes (`AlertasPromptFormatter.formatarRestricoesLesoes`). Também vai o
  início (até 50 caracteres) da observação de um treino realizado, quando é um intervalado ou
  fartlek, qualquer que seja a origem do registro (`VariabilidadePromptFormatter`, conferido na task 1.1 em 04/12 e corrigido no /qa). Em seguida, a
  lista do que não é enviado (item 3 do `Why`): o comentário do "Como foi?" é o `feedbackAtleta`,
  não essa observação.
- **10, tabela de retenção:** linha "Relatos e decisões sobre lesão": enquanto o atleta estiver
  ativo; na exclusão do atleta, o texto é apagado e fica só o registro do evento (tipo, autor e
  data); justificativa: trilha da decisão de liberação.
- `POLITICA_VERSAO` e `POLITICA_ATUALIZADA_EM` com a data de publicação. Atualizar o comentário de
  histórico no topo do arquivo, como nas versões anteriores.

**Backend (`apps/menthoros-backend`):** `app.lgpd.policy-version` passa para a mesma data
(`application.yml`, default de `LGPD_POLICY_VERSION`). Nenhum ambiente do Railway define a
variável (04/12), então o default é o valor vigente e o bump acontece no deploy do backend.

**Ordem do bump** (procedimento de `add-coach-lgpd-consent`, descrito em `PrivacidadePage.tsx`):
publicar a página primeiro, só então mudar a versão no backend. Na ordem inversa, todo aceite toma
`409 CONSENT_VERSION_STALE`.

Fora de escopo: consentimento específico novo para o relato de lesão (a base é o consentimento
explícito de dados de saúde que já existe); revisão jurídica do restante da Política; manual do
atleta em `menthoros-docs` (ele só aponta para a Política).

## Impact

- O bump de versão reabre o aceite de **todos os treinadores** (CA16 de `add-coach-lgpd-consent`).
  O diálogo aparece em qualquer modo de `app.lgpd.consent-enforcement`: o `CoachLayout` o abre
  sempre que `granted` é `false`. O modo só decide se as APIs respondem 403 antes do aceite.
- **Trajeto do atleta.** O consentimento de compartilhamento de trajeto só vale na versão vigente
  (`TrajetoShareConsentServiceImpl`), então o bump o desliga: quem compartilhava precisa aceitar de
  novo. E o front envia a constante `POLITICA_VERSAO`, não a do servidor: entre o deploy do front
  e a troca da variável no backend, todo aceite novo de trajeto toma 409. Mitigação: trocar a
  variável logo depois de o front do ambiente estar no ar (minutos, não dias).
- **Bundle antigo em cache** (PWA só atualiza no cold start) aceita a versão nova vinda do `me`
  mostrando o texto antigo. Risco aceito: é o mesmo de todo bump anterior, e o link do diálogo
  abre `/privacidade`, que já é a página nova assim que o app recarrega.
- Sem migration, sem contrato novo.
- Rollback: reverter o texto e a versão, na ordem inversa do bump.

## Critérios de aceite

- **CA1** — **Dado** a página `/privacidade` publicada, **quando** o titular lê a seção 2.1,
  **então** ela lista o relato de dor ou lesão, os sinais de melhora e as decisões do treinador
  como dados de saúde, e não diz mais "exclusivamente no check-in".
- **CA2** — **Dado** a seção 3.1, **quando** o titular lê o item de geração de planos, **então**
  ele informa que a descrição escrita pelo atleta, o histórico de lesões encerradas e o início da
  observação de treino intervalado ou fartlek vão à OpenAI, e que a observação do treinador, o comentário pós-treino e o sinal de dor recorrente não vão a
  nenhum modelo.
- **CA3** — **Dado** a seção 10, **quando** o titular lê a tabela, **então** existe a linha de
  relatos e decisões sobre lesão, com anonimização na exclusão.
- **CA4** — **Dado** o front publicado com a versão nova e o backend ainda na antiga, **quando** um
  treinador aceita, **então** o aceite é gravado com a versão antiga (o diálogo envia a versão do
  `me`). **Dado** o backend com a versão nova, **quando** o treinador abre o app, **então** vê o
  diálogo de aceite e o aceite é gravado com a versão nova; com um `me` defasado, toma
  `409 CONSENT_VERSION_STALE`, o `CoachLayout` recarrega o `me` e o aceite seguinte passa.
- **CA5** — `PrivacidadePage.test.tsx` afirma a data de vigência nova e estes trechos: "relato de
  dor ou lesão" (CA1), "histórico de lesões encerradas" e "não são enviados" (CA2), "Relatos e
  decisões sobre lesão" (CA3); e que "exclusivamente no check-in" não aparece mais.
- **CA6** — **Dado** o backend com a versão nova, **quando** um atleta que compartilhava trajeto
  abre o app, **então** o compartilhamento aparece desligado até ele aceitar de novo, e o aceite
  grava a versão nova.

## Métrica de sucesso

Rotina do treinador: zero treinador bloqueado por versão defasada depois do bump (`409
CONSENT_VERSION_STALE` só de clientes antigos, sumindo após o deploy). Produto: `add-injury-clearance-flow`
entra em produção com a Política que descreve o fluxo; nenhum relato de lesão é gravado antes dela.

## Open Questions & Assumptions

- **Decidido (03/12, founder):** o consentimento explícito de dados de saúde da Política cobre o
  relato de lesão enviado à IA, desde que a Política informe o uso. Sem consentimento novo.
- **Conferido (04/12, task 1.1):** o comentário do "Como foi?" não chega a prompt; a observação
  do treinador ainda não existe. A observação do treino intervalado ou fartlek chega (até 50
  caracteres) e entrou no texto. O modo de enforcement em produção é o default `report-only`
  (nenhuma variável `LGPD_*` no Railway): o bump não gera 403.
- **Premissa:** a anonimização de `tb_injury_event` na exclusão é feita por `add-injury-clearance-flow`
  (task 2.2c). Se a flow mudar isso, esta frase muda junto.
- **Lacuna conhecida, fora desta change (04/12, founder):** o app não coleta consentimento do
  atleta para dados de saúde nem para IA. Não há aceite no onboarding, no check-in nem em
  Configurações; só o treinador aceita (`CoachConsentDialog`) e o atleta só consente o trajeto. A
  Política já afirma esse consentimento (seções 2.1, 4 e 5) antes desta change. Decisão: publicar
  o texto agora e tratar a coleta do consentimento do atleta numa change própria.
- **Data de publicação:** `POLITICA_VERSAO` recebe a data do dia do merge do PR do front em
  `develop`; o backend repete essa mesma string.
