# Design

## D1 — Medir antes de escolher

A causa não é conhecida. A task 1.1 registra, no ambiente de testes, os campos de rede **num filtro que roda
antes do `ForwardedHeaderFilter`** (depois dele os cabeçalhos não estão mais visíveis) (`remoteAddr` original, `Forwarded`, cadeia `X-Forwarded-For`, `X-Real-IP`, `CF-Connecting-IP`, `X-Envoy-External-Address`)
em log temporário, com IP mascarado, para requisições normais e com cabeçalhos forjados. O log sai antes do
merge.

## D2 — Candidatos, escolhidos pelo resultado

1. Um cabeçalho que a borda sempre sobrescreve e o cliente não controla: o filtro lê dele.
2. Cadeia `X-Forwarded-For` com número fixo de saltos confiáveis: usar a posição a partir da direita.
3. Se nenhum for confiável, parar e levar ao fundador (limite na borda).

Se Q3 mostrar acesso direto ao Railway, cabeçalho do Cloudflare não é confiável.

A resolução do IP fica em um ponto, capturada antes do processamento dos forwarded headers. `Forwarded` tem
precedência sobre `X-Forwarded-For` no Spring: a borda precisa sobrescrever ou o cabeçalho ser ignorado. Não trocar a estratégia global de forwarded headers sem
conferir OAuth (`redirect_uri`) e URLs geradas, que dependem dela.

## D3 — Teste

Unitário com as cadeias observadas em 1.1: mesmo cliente com bordas diferentes cai na mesma chave;
cabeçalho forjado não muda a chave; clientes diferentes, chaves diferentes. Mais um teste de integração com
servidor real (a cadeia inteira), com cabeçalhos conflitantes e caminho codificado.

## Rollback

Reverter o PR. Sem migration.
