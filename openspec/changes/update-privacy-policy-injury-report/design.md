## Context

- Texto da Política: `apps/menthoros-front/src/pages/waitlist/politicaPrivacidadeConteudo.ts`
  (`POLITICA_VERSAO`, `POLITICA_ATUALIZADA_EM`, `POLITICA_SECOES`), renderizado por `PrivacidadePage`
  via `DocumentoLegal`.
- Versão no backend: `app.lgpd.policy-version` (`LgpdProperties`, `@Validated`), default
  `${LGPD_POLICY_VERSION:2026-11-15}` em `application.yml`. O cliente ecoa a versão que renderizou
  e o servidor rejeita divergência (`409 CONSENT_VERSION_STALE`).
- Gate de aceite só para `TECNICO` (`add-coach-lgpd-consent`, A4), com
  `app.lgpd.consent-enforcement` (`report-only` por default).

## Decisions

### D1 — Só texto e versão, sem consentimento novo
O relato de lesão é dado de saúde já previsto na Política (2.1, 4 e 5) com consentimento explícito.
A mudança é de transparência: dizer de onde vem o dado, para onde vai e quanto tempo fica. Um
consentimento específico exigiria tela, tabela e gate para atletas, que hoje não existem. Fica para
quando houver exigência jurídica.

### D2 — O texto descreve o código, não o plano
Cada frase nova é conferida contra o código antes de publicar (task 1.1): o que entra no prompt da
geração de planos (`AlertasPromptFormatter.formatarRestricoesLesoes`), o que não entra
(`WorkoutAnalysisPromptDataBuilder`, observação do treinador, evidências da fila) e a
anonimização de `tb_injury_event`. Se a flow ainda não estiver mergeada, as frases sobre ela
descrevem a spec da flow, e a flow não vai a produção antes desta change.

### D3 — Ordem de publicação
1. Front com texto e `POLITICA_VERSAO` novos, mergeado e publicado em `develop` e depois em `main`.
2. Backend: default de `LGPD_POLICY_VERSION` no `application.yml`. Sem variável no Railway, o
   deploy do backend é o bump: mergear (e promover) o backend **logo** depois que o front do mesmo
   ambiente está no ar. Nesse intervalo todo aceite novo de trajeto toma 409 (proposal, Impact).
3. Só então o deploy da `add-injury-clearance-flow` que habilita o relato do atleta. O gate vale
   nos dois sentidos: o PR `develop → main` que levar a flow só abre depois da task 4.2 desta
   change, e a frase de anonimização desta change descreve a task 2.2c da flow, que entra junto.

## Rollback

Só antes de a flow chegar a produção. Depois disso a Política **não volta**: relatos e históricos
já gravados continuam indo ao prompt, e o texto precisa seguir informando esse uso. Correção de
texto, a partir daí, é um bump novo para frente. Antes da flow: voltar a variável do backend e
então o front. Voltar a
versão reabre o aceite dos treinadores e desliga de novo o trajeto de quem aceitou a versão nova;
os aceites gravados com ela continuam como registro histórico.
