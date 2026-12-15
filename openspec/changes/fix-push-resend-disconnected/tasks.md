# Tasks: fix-push-resend-disconnected

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

Backend: `src/main/java/br/com/menthoros/backend`.

---

## 0. DoR / premissas

- [ ] 0.1 Conferir em `develop` `IntervalsIcuPushListener.java:70-82` e
      `IntervalsIcuRetrySchedulerImpl.java:26`.
- [ ] 0.2 Decidir no DoR o estado persistido novo (ou reuso de `NAO_SINCRONIZADO`) e onde gravar.
- [ ] 0.3 Pre-mortem (trilha Full).

## 1. RED — backend

- [ ] 1.1 Teste: aprovação sem canal grava estado persistido (A1).
- [ ] 1.2 Teste: conectar canal reenvia os treinos nesse estado (A2, N3).
- [ ] 1.3 Teste: retry dos três estados atuais inalterado (A3).
- [ ] 1.4 Teste: reenvio idempotente (A4, N3).
- [ ] 1.5 Teste: plano não aprovado não entra (N4).

## 2. GREEN — backend

- [ ] 2.1 Gravar estado no descarte por ausência de canal.
- [ ] 2.2 Varredura no scheduler ao conectar o canal.
- [ ] 2.3 Estado exposto distinguível de erro temporário (A5).

## 3. Verificação

- [ ] 3.1 `clean verify` verde.
- [ ] 3.2 Nenhum backfill; contagem de treinos entregues inalterada pelo PR.
