---
seq: 25
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 1
reviewer: clean-code-reviewer-front
verdict: não informado
commit: 72558fa
date: 2026-12-28
---
# Revisão de design e manutenibilidade — front, add-athlete-minimum-registration (`98b594f...HEAD`)

Sem achados Critical. O desenho geral está adequado: adapter puro para o aviso de cadastro, diálogo de liberação isolado e montado só enquanto aberto, e remoção completa do fluxo coach-como-proxy. Nenhuma over-engineering relevante. Revisão estática: não rodei lint, build nem testes.

## Important

### 1. Texto só com espaços passa pela validação e vai no payload
`src/components/features/atleta/AtletaDialog.tsx:56-57`, `:92-95` e `:166`

Princípio: fail fast; o código contradiz o próprio comentário ("Campo vazio não vai: o backend recusa texto em branco").

`vazio()` só reconhece `''`, então `"   "` conta como preenchido:
- Criação: nome e e-mail válidos, Objetivo `"   "`. Nada bloqueia, o payload leva `objetivo: "   "` e o `@Pattern` do backend recusa.
- Edição: trocar um objetivo gravado por espaços. `apagou('objetivo')` é falso e o resultado é a mesma recusa.

É regressão: antes havia `!formData.objetivo.trim()`.

Refactor: tratar string em branco como vazia, o que corrige payload e validação de uma vez, e acrescentar um teste com objetivo só de espaços.
```ts
const vazio = (valor: unknown): boolean =>
    valor === undefined || (typeof valor === 'string' && !valor.trim()) || (Array.isArray(valor) && valor.length === 0);
```

## Minor

### 2. O aviso do que falta some quando a geração falha
`src/features/coach/components/AthleteNameCell.tsx:71`

Princípio: estado de erro legível. Com `!gen`, a recusa por cadastro pendente troca "Cadastro pendente: falta ..." por "Falha ao gerar", e o motivo fica só no `title` (hover; pouco acessível no toque). A entrada `erro` também continua escondendo o aviso, ou a ausência dele, depois que o treinador completa o cadastro ou libera, enquanto ela existir no store.

Refactor: esconder o aviso só durante `gerando` e `concluido` (`(!gen || erro)`). Se três linhas ficarem apertadas, no erro mostrar o aviso no lugar de "Falha ao gerar".

### 3. Cast duplo esconde o contrato do payload
`src/components/features/atleta/AtletaDialog.tsx:78-95`

Princípio: null-safety e tipos explícitos. `Object.fromEntries(...) as unknown as CreateAtleta` desliga a checagem: `sexo: ''` ou um campo renomeado compilam sem erro, e `CreateAtleta` ainda declara `nivelExperiencia` obrigatório, que o filtro pode remover na edição.

Refactor: montar o objeto tipado, com `undefined` explícito (`objetivo: form.objetivo.trim() ? form.objetivo : undefined`, `sexo: form.sexo || undefined`, etc.). O axios/JSON já omite `undefined`, e `vazio` fica só para a validação. Resolve junto o item 1. Cuidado: `toAlteracoes` (`:107-116`) itera as chaves do payload, e os testes com `toStrictEqual` precisam ser ajustados, porque chaves com `undefined` passam a existir. Se preferir não mexer agora, pode esperar.

### 4. Mensagem de "campo apagado" não explica a regra
`src/components/features/atleta/AtletaDialog.tsx:163-168`

Princípio: nomes e mensagens dizem o porquê. Na edição, limpar a data mostra "Data de nascimento é obrigatória", num formulário em que o campo não tem asterisco e a criação o dispensa. O motivo real é que o sistema ainda não permite apagar um valor gravado.

Refactor: uma mensagem única para `apagou(...)`, por exemplo "Não é possível apagar um valor já salvo; informe outro", mantendo "Informe o peso/altura" para valor inválido.

### 5. Comentário obsoleto sobre coach-como-proxy
`src/api/services/OnboardingService.ts:30-32`

Princípio: comentário que mente é pior que nenhum. Ele ainda diz que `TECNICO`/`ADMIN` acessam como proxy, mas a escrita passou a ser só do atleta.

Refactor: "Escrita somente pelo próprio atleta; leitura também por TECNICO/ADMIN do tenant (enforçado no backend)".
