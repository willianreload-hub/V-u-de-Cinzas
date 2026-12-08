# Véu de Cinzas — próximos passos

## Objetivo
Concluir a estabilização solo com evidência de fricção real e, só depois, implementar uma fatia mínima de co-op LAN host-authoritative. Preservar gameplay, campanha, saves, builds existentes e créditos.

## Estado atual
- Nova solicitação (2026-12-07): especificação e kit PNG recebidos; planos de execução separados em `docs/superpowers/plans/2026-12-07-navigation.md`, `docs/superpowers/plans/2026-12-07-missions-npc-interaction.md` e `docs/superpowers/plans/2026-12-07-inventory-hud-ui.md`.
- Escopo proposto: navegação NavMesh para inimigos e clique até qualquer NPC; marcador e entrega confirmada de missão; cores/ícones/menu contextual na mochila e janelas compactas no padrão visual NightsCrow.
- Etapa A (navegação) implementada na worktree/branch `feature/navigation-stage-a`, ainda sem commit. NavMesh global, auto navegação do jogador/NPC e perseguição/retorno de inimigos; testes focados e regressão concluídos. Captura visual da rota/interação ainda pendente. Etapas de missões e UI continuam planejadas, não iniciadas. O ZIP permanece somente auditado em scratch.
- Migração visual dos personagens, ambiente, animações e integração Bone Cloth concluída.
- RichText3D, HUD, diálogo modal e revisão em 1280×800/960×600 concluídos.
- Regressão prévia: 24 suítes sem falhas; regressão atual da etapa A: 25 suítes, 0 falhas, via `GODOT_CONSOLE_PATH=...; .\tools\run_tests.ps1 -MaxParallel 1 -TimeoutSeconds 180`.
- A worktree usa Git; manter mudanças isoladas e não sobrescrever saves/builds. Não houve commit/push nesta etapa.
- Referência de escopo e arquitetura: `docs/superpowers/specs/2026-12-06-conclusao-projeto-design.md` e `docs/superpowers/plans/2026-12-06-conclusao-projeto.md`.

## Alterações aprovadas em 2026-12-08
- Etapa B iniciada: bug da autoquest (matar os mobs e não concluir/retornar ao NPC) corrigido — movimento manual cancela a autoquest e para o auto-combate (commit `bc5923b`).
- Nova HUD (molde aprovado para implementação): rastreador de quests clicável à direita, globos de vida/vigor com moldura medieval na barra de skills inferior, minimapa circular, informações compactas sem ocupar a tela; referência de organização Nights Crow, sem cópia, usando o kit de molduras próprio.
- Planador por pulo triplo no Espaço, substituindo a tecla G: Espaço pula, Espaço no ar dá pulo duplo, terceiro Espaço segurando abre o planador (voo baixo, descida suave, sem impulso para cima); soltar o Espaço recolhe, pousar recolhe e inicia cooldown; Shift continua mergulhando e o vigor continua drenando.

## Restrições
- Godot 4.7.2, renderer GL Compatibility.
- Não mudar balanceamento, regras ou schema de save sem defeito reproduzível e teste de regressão.
- Testes usam saves isolados; preservar `user://campaign.save`, backups e builds anteriores.
- LAN não inclui matchmaking, servidor público, contas online ou persistência compartilhada implícita.
- Não usar subagentes.

## Plano

### 1. Auditar fricção do gameplay solo — próximo
- [ ] Mapear cobertura existente de movimento, alvo, ataques/habilidades, auto-combate, troca de classe, voo/montaria, interação e respawn.
- [ ] Rodar testes focados e capturas/playthrough isolados; registrar apenas problemas reproduzíveis com passos/evidência.
- [ ] Priorizar por impacto e frequência; não alterar balanceamento por preferência subjetiva.
- [ ] Corrigir no componente dono do problema e acrescentar teste de regressão; se nada relevante se reproduzir, registrar auditoria sem mudanças de produção.
- **Gate:** testes de gameplay e ambiente passam; funcionamento solo permanece inalterado fora do refinamento aprovado.

### 2. Auditar a cadeia de missões
- [ ] Criar matriz das oito missões: objetivo, alvo/rota, bloqueios, briefing, recompensa, próxima missão.
- [ ] Verificar clareza, repetição, acompanhamento de objetivo, diário/HUD, progressão e reivindicação única.
- [ ] Corrigir somente a lacuna de maior impacto confirmada; manter conteúdo e recompensas atuais se não houver evidência de problema.
- [ ] Testar transições, bloqueios, salvar/carregar, reivindicação duplicada e conclusão final.
- **Gate:** cadeia completa coerente e regressões de campanha/save passam.

### 3. Estabilizar solo e produzir build QA
- [ ] Executar todas as suítes após os passos 1–2; exigir zero falhas e ausência de `SCRIPT ERROR`/`ERROR:`.
- [ ] Revisar capturas finais nas resoluções 1280×800 e 960×600; manter as capturas fora dos artefatos existentes.
- [ ] Exportar Windows para caminho novo e exclusivo, sem sobrescrever a build 0.6.0 nem outra QA.
- [ ] Fazer smoke test do executável e registrar caminho, código de saída e log; confirmar que iniciar solo não depende de rede.
- **Gate:** só iniciar LAN após regressão, QA visual e smoke test aprovados.

### 4. Co-op LAN — fase final
- [ ] Definir e testar validação de host/join, porta padrão 24567, limite de 2 peers, chamadas duplicadas e fechamento idempotente.
- [ ] Criar testes locais ENet em loopback; implementar ciclo de vida e estado de conexão na UI.
- [ ] Fazer host aplicar autoridade de combate, recompensas e progressão; cliente envia intenção, nunca dano/moeda/inventário como resultado confiável.
- [ ] Testar duas instâncias independentes: conectar, mover, validar evento de combate e recompensa, desconectar e reconectar.
- [ ] Rodar regressão completa e novo smoke test; confirmar modo solo e save solo sem alterações quando offline.
- **Gate:** nenhuma persistência compartilhada no save solo sem decisão e testes explícitos.

## Próxima ação
Revisar os três planos da solicitação nova e confirmar se devo iniciar a etapa A (navegação). Manter a iniciativa LAN histórica fora deste escopo imediato.

## Histórico de execução
- 2026-12-07: revisão visual final e revisão do diálogo modal concluídas; regressão completa de 24 suítes sem falhas. Capturas temporárias documentadas em `progress.md`.
