# Tasks — limit-backend-railway-memory

## 1. Preparação (não altera o serviço)

- [ ] 1.1 Nos ambientes de testes e produção do Railway, registrar: limite atual de cada serviço
  backend; `dockerfilePath`/builder, política de reinício e número de tentativas no painel; nomes (**sem valores**) das variáveis do serviço e
  compartilhadas, onde `JAVA_OPTS_PROD` aparece e se algo a referencia; plano e retenção de log.
  verify: itens registrados aqui. Uso por outro serviço, ou `dockerfilePath` ausente no painel →
  parar e reportar.
- [ ] 1.2 Backend: remover `JAVA_OPTS_PROD` e o cabeçalho da seção do `.env.example`.
  verify: `git grep JAVA_OPTS_PROD` sem resultado; `./mvnw clean verify` com `BUILD SUCCESS`.
- [ ] 1.3 `menthoros-infra`: criar `docs/railway-servicos.md` com os limites e a política de reinício atuais (1.1), o comando de
  conferência do cgroup e o rollback.
  verify: documento no PR.

## Validação pós-deploy

Responsável: quem aplica. **Pré-condição de V1 a V7:** `limit-backend-jvm-heap` com V4, V5 e V7
marcados e pico de memória de produção desde o deploy dela ≤ 2.500 MB. Se não, parar. Aplicar sem lote
em andamento e fora da entrada das assessorias fundadoras.

- [ ] V1 (A1, A5) · testes, Railway: limite em 3 GB; cgroup `memory.max` registrado; geração de plano,
  análise pós-treino e ingestão funcionam.
- [ ] V2 (A3) · testes, Railway: remover `JAVA_OPTS_PROD`; serviço sobe e `/actuator/health` 200.
- [ ] V3 (A1, A5) · `production`, backend: limite em 3 GB; cgroup > 2.602 MB e ≤ 3221225472 no
  deployment ativo; os três fluxos funcionam; documento atualizado.
- [ ] V4 (A3) · `production`, Railway: remover `JAVA_OPTS_PROD`; conferir que não está nos nomes das
  variáveis, que não há start command, `JAVA_TOOL_OPTIONS` nem `JDK_JAVA_OPTIONS`, e que o log de boot
  mostra `Heap Max Capacity: 1G`.
- [ ] V5 (A2, A4) · `production`, 7 dias: conferência diária e após cada lote; nenhum OOMKill nem
  reinício não causado por deploy; `/actuator/health` 200; registrar a memória média (meta ≤ 800 MB).
- [ ] V6 (A4) · `production`, ciclo de fatura seguinte: registrar o custo de memória mensal **do
  backend** contra US$ 10,96 (projeção de 2026-12-28: média de 30 dias em GB × US$ 10), pela mesma fórmula.
- [ ] V7 (métrica) · `production`, 30 dias: conferência semanal, log exportado dentro da retenção,
  nenhum OOMKill.
