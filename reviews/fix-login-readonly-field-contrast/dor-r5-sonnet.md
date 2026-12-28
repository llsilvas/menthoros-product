---
seq: 11
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 5
reviewer: sonnet
verdict: READY
spec_hash: a1cd0b180dbdf0c0e6ab6c8e7d8dafcffddf928bf59678a69bd9a725bddedfbc
spec_files: proposal.md=17d22f7899a9
commit: 662813cd
date: 2026-12-28
---
**DoR: `fix-login-readonly-field-contrast`**

Nenhum achado Critical ou Major.

**Conferido no código**
- HEAD `e435036`; sha256 e 604 linhas do `menthoros.css` batem.
- O override de `--m-readonly--BackgroundColor` deve funcionar nos dois modos. As regras do PatternFly, inclusive a `:where(.pf-v5-theme-dark)`, têm especificidade 0,1,0 e o tema carrega depois.
- `.pf-v5-c-form-control > :disabled` (0,2,0) vence `> input`. Vale também para o input de perfil, que leva a própria classe `pf-v5-c-form-control` dentro do `span`.
- O campo somente leitura, os `disabled` de `user-profile-commons.ftl` e o `darkMode=true` conferem com a proposta.

**Minor**
1. **Task 1.1 não sobe nesta máquina como está escrita.** `docker-compose.yml` fixa `container_name`, e já existem `menthoros-db` (rodando), `menthoros-keycloak`, `menthoros-redis` e `menthoros-app`, todos do projeto `menthoros-backend`.
   - Do worktree, o projeto compose muda, e a expectativa é conflito de nome. O `--dry-run` não o detecta.
   - "A partir de volume novo" não diz como obter esse volume, e contradiz "pular se o banco já existe".
   - Há risco de o executor apagar o banco de dev para destravar. Convém proibir `down -v` e indicar um override de nomes, portas e volume, ou o reuso do banco existente.
2. **A3 não tem limiar próprio.** "Fundo segue escuro e texto legível" é subjetivo, e a 3.4 e a V.2 só pedem "resultado". A2 já exige 4,5:1 para campo preenchido pelo navegador, então bastaria A3 citar esse número e o fundo `--mth-painel`. O autofill real pode não expor a cor efetiva no estilo computado; nesse caso, diga como julgar (por exemplo, pelo print).
3. **A hipótese do autofill é fraca.** Ela supõe que um engine descarta a lista `:-webkit-autofill, :autofill`. Pelo que sei, as versões atuais de Chrome, Safari e Firefox reconhecem os dois seletores (não testei). A spec já condiciona a mudança à verificação real, então não bloqueia. O campo de senha branco relatado pode continuar sem causa após a entrega.

Não subi o ambiente nem medi em navegador; contrastes e cascata foram avaliados só por leitura de CSS e templates. Rodei apenas `docker compose config` e `--dry-run` numa cópia do compose no scratchpad. Nada foi editado no repositório.

VEREDITO: READY
