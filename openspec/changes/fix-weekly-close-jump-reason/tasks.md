# Tasks: fix-weekly-close-jump-reason

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

Backend: `src/main/java/br/com/menthoros/backend`.

---

## 0. DoR / premissas

- [ ] 0.1 Conferir em `develop` `EncerramentoSemanaServiceImpl.java:176-180` e `:185-196`, e o único
      `setMotivoPulo` em `AtletaTreinoHojeServiceImpl.java:73`.
- [ ] 0.2 Decidir no DoR a janela de declaração retroativa (resto da semana? até o fechamento?) e o
      rótulo do estado distinguido.
- [ ] 0.3 Pre-mortem (trilha Full).

## 1. RED — backend

- [ ] 1.1 Teste: declarar pulo para dia passado dentro da janela grava `motivo_pulo` (A1, A5).
- [ ] 1.2 Teste: fora da janela é recusado sem gravar (N1).
- [ ] 1.3 Teste: treino `REALIZADO` não aceita declaração (N2).
- [ ] 1.4 Teste: declaração duplicada é idempotente (N3).
- [ ] 1.5 Teste: fechamento semanal distingue pulo declarado de não executado (A2, A4).

## 2. GREEN — backend

- [ ] 2.1 Escrita da declaração retroativa com validação de janela e de estado.
- [ ] 2.2 Leitura: rótulo/estado que distingue pulo declarado de não executado.
- [ ] 2.3 Aderência passa a ler a distinção (A3), sem mudar a fórmula.

## 3. Verificação

- [ ] 3.1 `clean verify` verde.
- [ ] 3.2 Nenhum backfill; contagem de `PERDIDO` históricos inalterada.
