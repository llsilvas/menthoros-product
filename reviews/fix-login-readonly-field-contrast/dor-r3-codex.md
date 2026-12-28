---
seq: 5
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 3
reviewer: codex
verdict: NOT READY
spec_hash: a1cd0b180dbdf0c0e6ab6c8e7d8dafcffddf928bf59678a69bd9a725bddedfbc
spec_files: proposal.md=17d22f7899a9
commit: 662813cd
date: 2026-12-28
---
A correção de `readonly` é coerente com o PatternFly fornecido: especificidade e ordem de carregamento sustentam a proposta. O bloqueio está na correspondência entre aceite e verificação. Referências: [proposal.md](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/fix-login-readonly-field-contrast/proposal.md) e [tasks.md](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/fix-login-readonly-field-contrast/tasks.md).

1. **Major — A2 pode ficar sem comprovação mesmo com todas as tarefas concluídas.** A2 exige contraste em autofill também na recuperação e redefinição; 3.1 simula apenas usuário/senha, e 3.4/V.2 verificam login. Incluir esses cenários ou restringir explicitamente A2, identificando combinações não aplicáveis. (`proposal.md:65`; `tasks.md:31–34,42,54`)

2. **Minor — O seletor excede o “input desabilitado” descrito.** `.pf-v5-c-form-control > :disabled` também alcança `textarea` e `select`, presentes em `user-profile-commons.ftl:124–140`. A fixture de 3.2 não especifica tipo. Delimitar a cobertura ou verificar os três controles.

3. **Minor — O inventário de somente leitura está incompleto.** Além de `username`, `field.ftl:112` usa a mesma classe no macro `clipboard`, chamado por `code.ftl:14`. A alteração também chega ali. Registrar esse alcance e decidir sua verificação, especialmente diante da promessa de “todas as telas”. (`proposal.md:95`)

4. **Minor — Firefox verifica autofill, mas não necessariamente o defeito principal.** 3.1 cobre Chromium/WebKit; 3.4 não exige A1 no Firefox. Acrescentar essa medição para alinhar a matriz mínima assumida. (`tasks.md:31,42`)

5. **Minor — Falta fechar o ciclo de correção do autofill.** Após mudar CSS por falha em 3.4, só está explícito repetir 3.1–3.3, que não comprovam autofill real. Exigir nova execução de 3.4 nos três navegadores. (`tasks.md:44`)

6. **Minor — O momento de resolver a hipótese é contraditório.** A origem do campo branco fica para V.2, pós-deploy, enquanto 3.4 já condiciona correções antes do PR. Definir qual investigação precisa estar concluída antes da entrega. (`proposal.md:90–92`)

7. **Minor — A exclusão de mobile precede a identificação do incidente.** O aparelho original continua desconhecido. Confirmar essa informação ou registrar que a validação desktop não comprova a resolução daquele relato. (`proposal.md:93–97`)

8. **Minor — Capturas não comprovam todo A4.** “Autofill funciona” e preservação do foco exigem interação, não apenas aparência. Registrar submissão bem-sucedida com credencial preenchida e comportamento do foco após erro. (`tasks.md:40–45`)

9. **Minor — A reprodução tem uma corrida de inicialização.** `docker compose up -d postgres` não garante prontidão antes de `createdb`. Aguardar o healthcheck evita falha espúria justamente no volume novo exigido. (`tasks.md:11–13`)

10. **Minor — A equivalência visual entre editável e somente leitura depende de uma premissa não verificada.** O botão de reiniciar é usado como justificativa, mas nenhuma tarefa verifica sua descoberta ou operação por teclado. Acrescentar essa checagem ao aceite do tradeoff. (`proposal.md:100–101`)

VEREDITO: NOT READY
