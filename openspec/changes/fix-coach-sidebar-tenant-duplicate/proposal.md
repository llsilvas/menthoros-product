# Proposal: fix-coach-sidebar-tenant-duplicate

**Tamanho:** XS · **Trilha:** Fast (front-only, um componente, uma condição de renderização; sem
contrato, sem migration, sem dependência nova. O único risco é de produto, não de engenharia: o que
exibir quando os dois nomes **diferem**)
**Iniciativa:** nenhuma — fix corretivo, fora do portfólio ratificado do G5
**Gaps:** GAP-187 (P3 · CONFIRMED · FRAGMENTED · HIGH · TWO_ROUTES)
**Evidências:** EV-20261211-526, EV-20261211-527, EV-20261211-528, EV-20261211-529
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/treinador/05-Gap Register.csv`
**Handoff de origem:** `HND-GAP-187-20261211.md` (rascunho local, `NOT_PUBLISHED`). O gap register é
a fonte canônica.

## Status

- Proposta em 2026-12-11; decisões e DoR em 2026-12-12.
- **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-12), com Q1 = (c) e Q2 = normalizada.
- Premissas conferidas em `develop` em 2026-12-12: o componente mudou de pasta e hoje está em
  `src/features/coach/layout/CoachSidebar.tsx`. As linhas batem: coach em `:666`, assessoria em `:259`
  (com "N atletas" em `:261-267`), `TenantSwitcher` em `:672` e `LogoutButton` em `:680`.
- Gap **não** fecha no merge.

## Problema

O rodapé da sidebar do treinador mostra duas linhas de nome, uma acima da outra, antes do botão Sair.
Para o coach cujo nome completo coincide com o nome da assessoria, as duas linhas exibem a mesma
string.

Não é o mesmo campo renderizado duas vezes. São dois fatos diferentes que coincidem textualmente:

- `CoachSidebar.tsx:666` renderiza `coach.name`, que vem de `me.nome`, montado no backend por
  `Usuario.getNomeCompleto()` = `nome + " " + sobrenome` (`Usuario.java:178-186`, via
  `UsuarioMapper.java:52`).
- `CoachSidebar.tsx:259`, dentro do `TenantSwitcher`, renderiza `currentTenant.name`, que vem de
  `me.assessoria.nome` (`useCurrentUser.ts:86`).

Ordem no DOM: nome do coach (666) → `TenantSwitcher` (672) → `LogoutButton` (680). O `TenantSwitcher`
renderiza o gatilho sempre, com ou sem opção de troca, então o nome da assessoria aparece para
qualquer coach.

Medido em produção: 4 usuários `TECNICO`, **1** com nome completo idêntico ao da assessoria
(`Menthoros Run`, nome `Menthoros`, sobrenome `Run`). Nos outros 3 as strings diferem. O bundle
publicado `index-DGor1l5m.js` confirma a mesma ordem no artefato no ar — não é divergência entre
repositório e produção.

Consequência: não quebra função; quebra a leitura de identidade. Quem é o usuário e qual é a
assessoria deixam de ser distinguíveis justamente para quem tem os dois nomes iguais.

## Escopo

- Rotular as duas linhas do rodapé ("Treinador" e "Assessoria"), sempre, sem suprimir nenhuma (D1).
  Hoje nenhuma é rotulada, e a ambiguidade existe mesmo com nomes diferentes.
- Nome vazio vira "—" sob o rótulo.
- Rótulos e fallback ficam **dentro da `CoachSidebar`**: o `useCurrentUser` também atende a
  `AthleteHomePage`, e nada muda nele.
- O `TenantSwitcher` mantém o comportamento atual. Hoje a troca **não está ligada em produção**: o
  único consumidor, `CoachLayout.tsx:223`, não passa `availableTenants` nem `onTenantSwitch`, então o
  seletor nunca tem opções. Ligar a troca está fora de escopo.

## Fora de escopo

- **Não** altera o backend, `getNomeCompleto()`, o mapper nem o contrato de `me`.
- **Não** altera o `LogoutButton`.
- **Não** redesenha o rodapé da sidebar além do necessário para a correção.
- **Não** muda nada no app do atleta.
- **Não** normaliza dados no banco.

## Decisões (fundador, 2026-12-12)

- **D1 (Q1 = c).** O rodapé mostra **sempre** as duas linhas, cada uma com um rótulo curto acima do
  valor: "Treinador" sobre o nome do coach e "Assessoria" sobre o nome da assessoria, no gatilho do
  `TenantSwitcher`. Nada é suprimido. No caso medido (`Menthoros Run`), a string continua aparecendo
  duas vezes, mas cada uma com o seu papel declarado. Isso resolve a ambiguidade de identidade, que é
  o defeito do GAP-187, sem esconder informação.
- **D2 (Q2 = normalizada).** Registrada para o caso de Q1 mudar: a igualdade, se um dia for usada,
  ignora caixa, acentos, espaços nas pontas e espaços repetidos. **Com D1 ela não é usada nesta
  change**, e nenhum código de comparação é escrito agora.
- Sidebar colapsada: nada muda. Os rótulos só existem no modo expandido, e os tooltips seguem
  mostrando o nome.

## Histórico: as perguntas como estavam antes da decisão

- **Q1 — O que fazer quando os nomes diferem.** (a) Suprimir a linha do coach e deixar o nome da
  assessoria, que é o que o seletor mostra; (b) suprimir a linha da assessoria quando idêntica e
  rotular ambos os papéis quando diferente; (c) manter as duas linhas sempre, apenas rotuladas.
  **Recomendação: (b)** — resolve o caso medido sem esconder informação legítima e sem custo de
  layout quando os nomes diferem. A escolha é do fundador; (c) é a mais conservadora e pode ser
  preferida enquanto não houver uso real do rodapé por coaches externos.
- **Q2 — Critério de igualdade.** Comparação exata, ou normalizada (trim, caixa, acentos, espaços
  múltiplos)? `"Menthoros Run"` e `"menthoros run"` são o mesmo nome para quem lê. **Recomendação:**
  normalizada, porque a comparação exata deixa passar o mesmo defeito com diferença de caixa.

## Critérios de aceite

- **A1.** No modo expandido, o nome do coach aparece sob o rótulo "Treinador" e o nome da assessoria
  sob o rótulo "Assessoria", nomes iguais ou não. Com nomes iguais, cada ocorrência tem o seu rótulo.
- **A2.** Nenhuma das duas linhas é suprimida: a assessoria continua visível em qualquer caso.
- **A3.** Com `availableTenants` e `onTenantSwitch` passados por props (teste controlado), o seletor
  continua abrindo, chama o callback com o id escolhido e exibe o nome do `currentTenant` recebido.
- **A4.** `LogoutButton` inalterado e ainda o último elemento do rodapé.
- **A5.** Teste cobre: nomes iguais, nomes diferentes, nome vazio em um dos dois, seletor com opções
  (A3) e sidebar colapsada (sem rótulos). A associação rótulo↔valor é asserida dentro do bloco de cada
  um (`within` do bloco do coach e do gatilho do seletor).
- **A6.** Layout em tela baixa: E2E com viewport desktop baixo (1280×600), sidebar expandida e nomes de
  60 caracteres — o rodapé não se sobrepõe ao último item de navegação e os nomes seguem truncados
  numa linha.

## Cenários negativos

- **N1.** Nome da assessoria vazio: o rodapé não quebra; o rótulo "Assessoria" aparece com "—" no
  lugar do valor, em vez de uma linha em branco.
- **N2.** Nome do coach vazio: idem, com "—" sob "Treinador".
- **N3.** Não se aplica com D1 (nada é comparado).
- **N4.** Seletor com opções e nome do coach igual ao do tenant atual: o seletor continua funcional
  (teste controlado, como A3).
- **N5.** Sidebar colapsada: nenhuma regressão de layout em modo ícone.
- **N6.** Nome muito longo (60 caracteres): sem overflow novo, truncamento preservado (A6).

## Riscos

- **R1.** Correção visual no rodapé pode afetar o layout mobile/colapsado. Mitigação: N5 e a suíte
  `CoachSidebar.responsive.test.tsx` (que cobre recolhimento, não overflow).
- **R2.** O rótulo adiciona altura ao rodapé, que não encolhe (`flexShrink: 0`, `CoachSidebar.tsx:614`),
  e pode encostar na navegação em telas baixas. Mitigação: fonte da contagem de atletas (`0.6875rem`)
  e o E2E do A6.

## Rollback

Reverter o PR. É só front, sem contrato nem dado.
