# Tasks — fix-athlete-home-pain-entry-row

Front: `apps/menthoros-front`, branch `fix/athlete-home-pain-entry-row` (a partir de `develop`).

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
- [ ] 1.5 E2E: `tests/e2e/athlete/home.spec.ts` ("Senti dor ou lesão nova": a linha da Home abre o
      reporte). verify: `npm run test:e2e` verde.
- [ ] 1.6 Conferir no navegador os três estados (check-in pendente, feito e card inline aberto)
      contra `design/HomeEntradaDor.dc.html`.

## Validação pós-deploy

- [ ] Home do atleta em `production`, app do atleta: a entrada aparece como segunda linha do cartão
      do check-in e leva ao reporte em um toque (CA1, CA3).
- [ ] Métrica: eventos `REPORTED` de autor `ATHLETE` em `tb_injury_event`, 4 semanas antes e depois.
