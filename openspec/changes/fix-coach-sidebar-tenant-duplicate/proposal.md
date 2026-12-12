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

- Proposta inicial (2026-12-11) — aguardando DoR em `/menthoros-workflow:implement init`.
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.**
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

- Suprimir a linha redundante **quando as duas strings coincidirem**, preservando a informação de
  assessoria em um único lugar.
- Quando **diferirem**, manter as duas com rótulo que diga qual é qual — hoje nenhuma das duas linhas
  é rotulada, e a ambigüidade existe mesmo com nomes diferentes.
- Preservar o `TenantSwitcher` para quem tem mais de um tenant: a função de troca não pode ser
  perdida junto com o texto duplicado.

## Fora de escopo

- **Não** altera o backend, `getNomeCompleto()`, o mapper nem o contrato de `me`.
- **Não** altera o `LogoutButton`.
- **Não** redesenha o rodapé da sidebar além do necessário para a correção.
- **Não** muda nada no app do atleta.
- **Não** normaliza dados no banco.

## Decisão de produto a fechar no DoR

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

- **A1.** Sendo os dois nomes iguais sob o critério de `Q2`, o rodapé exibe a string **uma única vez**.
- **A2.** Sendo os nomes diferentes, a assessoria **continua visível** — a correção não pode esconder
  informação de quem não tem o defeito.
- **A3.** O `TenantSwitcher` continua trocando de tenant para usuário com mais de um.
- **A4.** `LogoutButton` inalterado e ainda o último elemento do rodapé.
- **A5.** Teste cobre os quatro casos: iguais, diferentes, nome vazio/nulo em um dos dois, e usuário
  com múltiplos tenants.

## Cenários negativos

- **N1.** `me.assessoria.nome` nulo ou vazio: o rodapé não quebra e não fica em branco.
- **N2.** `coach.name` vazio: idem.
- **N3.** Nomes com acento/caixa divergentes que representam a mesma assessoria: tratados como iguais
  se `Q2` for normalizada.
- **N4.** Usuário com 2+ tenants e nome igual ao do tenant atual: o seletor continua funcional.
- **N5.** Sidebar colapsada: nenhuma regressão de layout em modo ícone.
- **N6.** Nome muito longo: sem overflow novo, truncamento preservado.

## Riscos

- **R1.** Suprimir a linha errada remove a única indicação de qual assessoria o usuário está vendo,
  justamente em conta multi-tenant. Mitigação: A2 e A3.
- **R2.** Comparação exata deixa o defeito passar com diferença de caixa. Mitigação: Q2.
- **R3.** Correção puramente visual em componente compartilhado pode afetar o layout mobile. Mitigação:
  N5 e a suíte de responsividade existente (`CoachSidebar.responsive.test.tsx`).
