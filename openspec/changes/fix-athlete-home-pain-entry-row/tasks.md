# Tasks — fix-athlete-home-pain-entry-row

Front: `apps/menthoros-front`. Parte 1 na branch `fix/athlete-home-pain-entry-row` (PR #254, mergeado em
`develop`); parte 2 na `fix/athlete-home-injury-return-inline` (PR #255).

## 1. Front

- [x] 1.1 `PainEntryRow`: linha com ícone, rótulo e "Avisar" decorativo; variantes `card` e
      `embutida` (CA4).
- [x] 1.2 `CheckInStatusRow`: `onAvisarDor` opcional mostra a entrada como segunda linha do cartão
      (CA1, CA2, CA6). Testes novos em `CheckInStatusRow.test.tsx`.
- [x] 1.3 `AthleteHomePage`: entrada dentro do cartão da linha de estado; abaixo do card inline
      quando ele está aberto (CA3, CA5).
- [x] 1.4 Validação: `npx eslint src tests`, `tsc -b`, `vite build` e `vitest run
      src/features/athlete` verdes em 20/12 (fora do repositório, numa cópia com dependências de
      Linux). O `npm run lint` completo acusa 2 erros em `.claude/worktrees/…/LoginPage.tsx`, que
      não é desta change.
- [x] 1.5 E2E (rodado na 2.5): `tests/e2e/athlete/home.spec.ts` ("Senti dor ou lesão nova": a linha da Home abre o
      reporte). verify: `npm run test:e2e` verde.
- [ ] 1.6 Conferir no navegador os três estados (check-in pendente, feito e card inline aberto)
      contra `design/HomeEntradaDor.dc.html`.

## 2. Front — lesão ativa (PR #255)

- [x] 2.1 `InjuryReturnBlock`: dois sinais lado a lado com rótulos curtos, sem o botão vermelho e
      sem `onAvisarDor` (CA7, CA9).
- [x] 2.2 `PainEntryRow`: `apoio` opcional por `aria-describedby`. `InlineCheckIn`: `linhaFinal` de
      borda a borda (CA7, CA8).
- [x] 2.3 `AthleteHomePage`: entrada como `linhaFinal` do card inline; sem linha solta (CA8).
- [x] 2.4 Validação em 20/12, num clone limpo: `npm run lint`, `tsc -b`, `vite build` e
      `npm run test:run` (332 arquivos, 3414 testes) verdes.
- [x] 2.5 E2E em 20/12: `tests/e2e/athlete/home.spec.ts` e `tests/e2e/coach/liberacao-lesao.spec.ts`
      verdes (8 testes), com o Chrome do ambiente no lugar do Chromium do Playwright. Cobre também a
      1.5. A suíte E2E completa não foi rodada.
- [x] 2.6 Conferir no navegador a Home com lesão ativa contra `design/HomeLesaoAtivaInline.dc.html`.
      Conferido em 20/12 pelo print da Home no ar, enviado pelo fundador: dois sinais lado a
      lado, entrada de dor uma vez só, como última linha do card, com o texto de apoio.

## Validação pós-deploy

- [ ] Home do atleta em `production`, app do atleta: a entrada aparece como segunda linha do cartão
      do check-in e leva ao reporte em um toque (CA1, CA3).
- [ ] Métrica: eventos `REPORTED` de autor `ATHLETE` em `tb_injury_event`, 4 semanas antes e depois.
