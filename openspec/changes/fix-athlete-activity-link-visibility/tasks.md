# Tasks: fix-athlete-activity-link-visibility

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. Depende da decisão P-01 (ver ou ver e
corrigir).

Backend: `src/main/java/br/com/menthoros/backend`. Front: `src/features/athlete`.

---

## 0. DoR / premissas

- [ ] 0.1 Decisão do fundador (P-01): opção A (ver) ou opção B (ver e contestar).
- [ ] 0.2 Conferir em `develop` `ManualReconciliationController.java:63,86,120,151` e o modelo de
      leitura existente do atleta para atividades.
- [ ] 0.3 Pre-mortem (trilha Full).

## 1. RED — backend

- [ ] 1.1 Teste: DTO do atleta expõe estado do vínculo e planejado (A1).
- [ ] 1.2 Teste: atividade sem vínculo devolve "não vinculada" (A2).
- [ ] 1.3 Teste: vínculo de outro atleta não é exposto (N1).

## 2. GREEN — backend

- [ ] 2.1 Expor o estado do vínculo na leitura da atividade do atleta.
- [ ] 2.2 Manter `hasAnyRole` dos endpoints de conciliação (A3).

## 3. GREEN — front

- [ ] 3.1 Tela da atividade mostra estado e planejado correspondente.
- [ ] 3.2 Estado "não vinculada" explícito.
- [ ] 3.3 Cobertura de teste para vínculo manual e vínculo ausente (N4, N2).

## 4. Verificação

- [ ] 4.1 `clean verify` e `npm run test:run` verdes.
- [ ] 4.2 Nenhum endpoint de escrita criado.
