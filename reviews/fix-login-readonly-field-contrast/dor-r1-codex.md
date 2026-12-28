---
seq: 1
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 1
reviewer: codex
verdict: NOT READY
spec_hash: e9c6696dc53ef9b61f1a1d0fe30b825d1b22af4a5bdab4a0335ce5c9564d814e
spec_files: proposal.md=fa3d286429a5
commit: 662813cd
date: 2026-12-28
---
- **Major — Modo escuro ausente da matriz.** O tema herda `darkMode=true`; o `template.ftl` consultado alterna `.pf-v5-theme-dark` conforme o sistema. Nesse modo, o PatternFly usa `disabled-color--200` para fundo readonly e `--300` para cor disabled. O remapeamento proposto assume outra distribuição. Exigir validação com preferência clara e escura, incluindo ícones desabilitados.

- **Major — Remapeamento global sem cobertura equivalente.** `--200` não significa apenas “borda”: no PatternFly consultado, também alimenta fundos de botões desabilitados e cor de botões plain desabilitados. A task 2.1 verifica somente o submit. Inventariar os consumidores presentes no tema e definir resultados esperados antes de escolher esses três tokens globais.

- **Major — Disabled nativo não equivale a `.pf-m-disabled`.** `user-profile-commons.ftl:90–93` coloca `disabled` no input, sem a classe de estado no wrapper. Além disso, [menthoros.css:396](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-infra/keycloak/themes/menthoros/login/resources/css/menthoros.css:396) fixa diretamente a cor do input. Falta demonstrar que o remapeamento alcança esse caso; incluir uma configuração reproduzível de atributo de perfil readonly.

- **Major — Autofill real só vira prova depois da publicação.** A task 3.1 simula autofill; V.2 é a primeira verificação real de A3. Assim, um critério obrigatório pode falhar somente após chegar aos usuários. Prever credenciais de teste salvas e execução real antes do deploy.

- **Major — Correção de autofill prescrita sem diagnóstico.** V.2 manda separar seletores em qualquer falha, embora a proposta reconheça apenas uma hipótese. O CSS atual também depende de sombra interna e `-webkit-text-fill-color` ([linha 419](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-infra/keycloak/themes/menthoros/login/resources/css/menthoros.css:419)). Exigir identificação da regra vencedora e da propriedade responsável antes de determinar a correção.

- **Major — A5 pode ser declarado concluído sem cobertura.** A task 3.2 aceita registrar motivo para tela não alcançada, mas A5 promete qualquer tela. Definir caminhos, dados e estados obrigatórios; caso inacessível deve bloquear o aceite correspondente ou receber exclusão explícita de escopo.

- **Major — Publicação sem procedimento definido.** A proposta deixa aberto como publicar, enquanto V.1 depende disso. O [Dockerfile:11](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-infra/docker/Dockerfile.keycloak:11) incorpora o tema na imagem: merge sozinho não demonstra atualização do serviço. Identificar responsável, procedimento e revisão implantada para comparar o hash.

- **Minor — Matriz de navegadores ambígua.** “WebKit/Safari” e “navegador ou gerenciador” não identificam produtos, versões, sistemas ou gerenciadores testados. Firefox só aparece no autofill pós-deploy. Fixar uma matriz mínima verificável.

- **Minor — Medição sem protocolo.** Inputs transparentes e autofill com sombra tornam insuficiente comparar apenas `color` e `background-color` do input. Definir fundo efetivamente renderizado, tratamento de transparência e registro das cores usadas no cálculo.

- **Minor — Métrica de produção excede a evidência prevista.** A promessa cobre qualquer estado; V.1 mede readonly e V.2 autofill. Falta validar normal, foco e erro em produção ou restringir a métrica ao conjunto efetivamente medido.

VEREDITO: NOT READY
