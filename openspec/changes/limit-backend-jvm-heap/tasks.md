# Tasks — limit-backend-jvm-heap

## 1. Flags da JVM (backend)

- [ ] 1.1 Trocar as flags do `CMD` de `docker/Dockerfile.cloud` pelas de `design.md`.
- [ ] 1.2 Validar a imagem: `docker build -f docker/Dockerfile.cloud -t mth-jvm .` e
  `docker run --rm --memory=8g mth-jvm`; no log, `[gc,init]` mostra heap máximo de 1024M e há linhas
  de coleta com antes, depois e commitado (o boot pode falhar por falta de banco). Registrar o trecho.
- [ ] 1.3 `./mvnw clean test`.
- [ ] 1.4 Antes do merge, registrar a linha de base em `develop`: duração de 2 lotes simultâneos de 20 atletas
  (exige 40 atletas elegíveis em `develop`).

## Validação pós-deploy

- [ ] V1 (A1) · `develop`, backend: boot completo e o log do deployment mostra as linhas de GC.
- [ ] V2 (A5) · `develop`, backend: geração de plano, análise pós-treino e ingestão funcionam.
- [ ] V3 (A5) · `develop`, backend, **antes de promover a `main`**: 2 lotes simultâneos de 20 atletas terminam
  sem `OutOfMemoryError`; registrar pico de heap, pausas e duração frente à
  linha de base (1.4).
- [ ] V4 (A1, A5) · `production`, backend: linhas de GC no log e os três fluxos funcionando.
- [ ] V5 (A4) · `production`, backend: num ciclo com lote, registrar heap usado/commitado, metaspace,
  residente (Railway) e o não-heap estimado. Dentro da retenção de log.
- [ ] V6 (A3) · `production`, backend, 30 dias após o deploy: pico residente ≤ 1,5 GB, sem OOMKill;
  registrar média de 30 dias e custo de memória, antes e depois.
- [ ] V7 (A2) · `production`, backend, 7 dias após o deploy: heap commitado ≤ teto, `/actuator/health`
  200, nenhum reinício por memória, nenhum `OutOfMemoryError` no log.
