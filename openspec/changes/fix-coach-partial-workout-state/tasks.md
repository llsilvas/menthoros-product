# Tasks: fix-coach-partial-workout-state

## 1. Frontend

- [x] 1.1 Perfil: `PARCIAL` em `estadoDeExecucao` (rótulo e ícone novos), no ícone de
      `TreinoPlanejadoCard` e no tipo de `AtletaPerfilCoach`, com teste de texto e ícone (A1, A4).
- [x] 1.2 Planos: `PARCIAL` em `TreinoCard` e em `DetalheTreinoDialog`, com teste usando
      `statusTreino: { value: 'PARCIAL', label: 'Parcial' }`; o teste confere que "Realizado" e "Perdido"
      continuam (A2, A4).
- [x] 1.3 Cadeado: `PARCIAL` em `ROTULO_EXECUCAO` de `watchChannel.ts`, com teste (A3).
- [x] 1.4 Validar: `npm run lint && npm run test:run && npm run build`.

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

PR front #268 mergeado em `develop` em 2026-12-27 (`1a94eda`). Deploy em testes não observado. Prazo de 2.1:
2027-01-03.

- [ ] 2.1 A1/A2 · testes (Railway) · front · fundador, até 7 dias após o merge em `develop`: atleta
      declara um parcial; o treinador vê "Feito em parte" no perfil, no card e no detalhe de Planos.
