# Tasks: fix-zone-estimated-disclosure

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. Depende da decisão sobre a change zumbi
`add-zone-confidence-management`.

Front: `src/features/athlete`, `src/types`.

---

## 0. DoR / premissas

- [ ] 0.1 Decisão do fundador: absorver a fatia mínima aqui (e arquivar a zumbi) ou reanimar a zumbi.
- [ ] 0.2 Conferir em `develop` `AthleteTrainingZonesOutputDto.java:70` e
      `src/types/AthleteTrainingZones.ts:58`.
- [ ] 0.3 Mapear todas as telas do atleta que mostram zona para não deixar superfície de fora.

## 1. RED — front

- [ ] 1.1 Teste do adaptador: `estimada` propagado (A3).
- [ ] 1.2 Teste do bloco de zonas: aviso com `estimada = true` (A1) e sem aviso com `false` (A2).
- [ ] 1.3 Teste de resposta sem o campo (N1).

## 2. GREEN — front

- [ ] 2.1 Estender `AthleteZones` com o sinalizador.
- [ ] 2.2 Propagar no `zonesAdapter`.
- [ ] 2.3 Renderizar o aviso no `ZonesBlock` e no treino do dia quando mostrar tempo em zona.
- [ ] 2.4 Estado vazio preservado (N2).

## 3. Verificação

- [ ] 3.1 `npm run lint && npm run build && npm run test:run`.
- [ ] 3.2 Nenhuma alteração de valor de zona em snapshot de teste existente.
