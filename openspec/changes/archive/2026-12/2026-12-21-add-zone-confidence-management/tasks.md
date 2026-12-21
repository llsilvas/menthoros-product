## 1. Modelo

- [ ] 1.1 Definir status de confiança das zonas
- [ ] 1.2 Definir critérios mínimos para `confiável`, `estimada` e `desatualizada`
- [ ] 1.3 Definir contrato mínimo com motivo principal e indicação de fallback

## 2. Lógica

- [ ] 2.1 Detectar zonas estimadas por fallback
- [ ] 2.2 Detectar zonas vencidas ou inconsistentes com histórico recente
- [ ] 2.3 Gerar recomendação de reteste quando necessário
- [ ] 2.4 Definir janela inicial de recência e critério inicial de incoerência

## 3. Integração

- [ ] 3.1 Expor status de confiança no contexto de prescrição
- [ ] 3.2 Integrar status ao fluxo de revisão do treinador

## 4. Testes

- [ ] 4.1 Criar testes unitários para classificação de confiança
- [ ] 4.2 Criar testes unitários para recomendação de reteste
- [ ] 4.3 Criar testes para marcação explícita de fallback

## Arquivamento (2026-12-21)

Arquivada sem implementação, por decisão do fundador (Q1 de `fix-zone-estimated-disclosure`,
HND-decisoes-onda-atleta-20261221): 0/12 tasks em cinco meses e design apoiado num modelo de confiança
nunca medido. A spec delta `zone-confidence-management` **não** foi aplicada às specs canônicas.

- Absorvido por `fix-zone-estimated-disclosure`: só a fatia mínima da 2.1 ("detectar zonas estimadas
  por fallback"), restrita ao limiar de FC ausente e levada ao atleta (`zonesEstimated`).
- Não feito e não absorvido: 1.x (status de confiança), 2.2-2.4 (vencimento, incoerência com o
  histórico, recomendação de reteste), 3.x e 4.x. Se voltarem, nascem como change nova e menor.
