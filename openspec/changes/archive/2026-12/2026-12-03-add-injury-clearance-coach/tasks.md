# Tasks — add-injury-clearance-coach

> Branch `fix/add-injury-clearance-coach`, worktree `.worktrees/backend-add-injury-clearance-coach`.
> Só backend. Ordem: 1.1 → 1.2 → 1.3 → 1.4 → 1.5 (depois do merge, 2.1).

## 1. Liberação na transição da lesão (backend)

- [x] 1.1 Testes vermelhos em `AtletaServiceImplTest` (`@Nested UpdateAtleta`), com `Clock` fixo em
      2026-11-28: CA1, CA2, CA3, CA4, CA4b, CA5, CA7 e CA8. Para CA4 e CA7, usar o mapper real
      (`new AtletaMapperImpl()` no lugar do `@Mock`; `updateEntity` não usa o `ProvaMapper`), porque
      a regressão vem do MapStruct copiar `descricaoLesao`. Com mock, o teste passaria sem a regra.
      verify: `./mvnw test -Dtest=AtletaServiceImplTest` falha nos casos novos.
- [x] 1.2 `AtletaServiceImpl.updateAtleta`: ler `temLesao` (null = false) e `descricaoLesao` antes do
      `updateEntity`. Na transição `true → false`: `dataUltimaLesao = LocalDate.now(clock)`, linha
      `AAAA-MM-DD — <descrição>` (ou `— lesão encerrada`) em `historicoLesoes`. Em `false → false` com
      descrição gravada: linha `AAAA-MM-DD — <descrição> (descrição sem lesão ativa)`. Com
      `temLesao = false` no resultado: `descricaoLesao = null`, seja qual for o payload. Atualizar o
      JavaDoc (efeito colateral novo; idempotência garantida por ignorar a descrição).
      verify: testes da 1.1 verdes.
- [x] 1.3 `AtletaInputDto.temLesao`: `boolean` → `@NotNull Boolean` (CA9). Afeta também o `POST`
      de criação, que usa o mesmo DTO. Teste `@WebMvcTest` (ou o `*ControllerTest` existente do
      `AtletaController`): `PUT` sem `temLesao` → `400`.
      verify: `./mvnw test -Dtest='Atleta*Test'`.
- [x] 1.4 CA6 em `InjuryPolicyResolverTest`: o caso de janela já existe (`:41`, `:51`). Acrescentar os
      limites com `referenceDate` = início da semana: liberação 28/11 → `RETURN_TO_TRAINING` para
      23/11, 30/11 e 28/12; fluxo normal para 04/01/2027.
      verify: `./mvnw test -Dtest=InjuryPolicyResolverTest`.
- [x] 1.5 Gate. verify: `./mvnw clean verify`.

## 2. Validação

- [ ] 2.1 **Adiada (pós-deploy, 2026-12-03):** PR #275 mergeado (`9640ec3`), validação no homelab depende do deploy e de o coach desmarcar a lesão do caso real. Homelab (leitura): depois do merge e do deploy, o coach desmarca a lesão do atleta do caso
      real. Conferir `data_ultima_lesao`, `historico_lesoes`, `descricao_lesao` vazia e a fase do
      próximo plano gerado (métrica de sucesso).
