# Missões e interação com NPC — Plano de implementação

> **Para agentes de implementação:** executar em linha, tarefa por tarefa, com revisão nos gates. Não usar subagentes. As etapas usam caixas de seleção para acompanhar o trabalho.

**Objetivo:** Associar missões principais a NPCs estáveis, automatizar percurso/combate/retorno ao NPC responsável, destacar estados da missão e exigir confirmação explícita para a recompensa.

**Arquitetura:** O catálogo será a fonte do vínculo missão↔NPC, separado do texto de `speaker`. Uma view derivada do estado existente produz o marcador e a elegibilidade; a autoquest usa estado transitório em runtime, sem novo estado persistido. Ao concluir objetivo, combate automático para e o jogador retorna ao NPC; a conversa só chama `GameSession.claim_quest()` após ação explícita e confirmação.

**Stack:** Godot 4.7.2, GDScript, `GameCatalog`, `CampaignView`, `NpcDialogue`, `DialogueBalloon`, `GameSession` e testes `SceneTree`.

**Especificação:** `docs/superpowers/specs/2026-12-07-navigation-missions-inventory-ux-design.md`

## Restrições globais

- A entrega só pode ocorrer no NPC responsável, mediante confirmação explícita.
- Abrir conversa, chegar ao NPC ou mostrar marcador nunca concede recompensa.
- Preservar objetivos, recompensas, proteção contra reivindicação duplicada, cadeia atual e formato dos saves.
- Usar estado persistido existente e views derivadas; não adicionar estado paralelo de HUD.
- Manter interação disponível em qualquer NPC e marcador de missão distinguível por forma/texto além de cor.
- O botão de seguir missão inicia autoquest; objetivo concluído interrompe ataques e leva ao NPC responsável.
- Cancelar/fechar a conversa de entrega encerra a autoquest sem recompensa e sem repetir a abertura do diálogo.
- Aumentar legibilidade dos nomes de NPCs/inimigos com tamanho/contraste/plaque, preservando a revelação seletiva de inimigos distantes.
- Não alterar conteúdo narrativo ou valores de economia.

---

## Mapa de arquivos

- `features/progression/game_catalog.tres`: incluir `npc_id` estável nas oito missões principais.
- `features/progression/campaign_view.gd`: derivar NPC responsável, progresso, status e recompensa.
- `features/dialogue/npc_dialogue.gd`: compor contexto por ID estável e dados da missão.
- `features/dialogue/npcs/*.dialogue`, `features/ui/dialogue_balloon.gd` e/ou controlador de conversa existente: exibir resumo e expor ação de confirmação sem duplicar reivindicação.
- `features/world/main.gd`: marcador de missão em NPCs, diálogo após chegada (usa etapa Navegação), abrir conversa em `E`, atualizar marcador após alteração de campanha.
- `features/ui/game_hud.gd`: trocar reivindicação direta por orientação/viagem ao NPC e preservar resumo de recompensa.
- `tests/test_campaign.gd`, `tests/test_dialogue.gd`, `tests/test_environment.gd`, `tests/test_gameplay.gd`; criar `tests/test_mission_npc.gd` se os contratos isolados não couberem nas suítes existentes.
- `tools/run_tests.ps1`, `progress.md`, `findings.md`, `task_plan.md`: adicionar suíte e registrar gates.

## Tarefas

### Tarefa 1 — Vínculo catalogado e teste de cobertura

**Arquivos:** modificar `features/progression/game_catalog.tres`; criar `tests/test_mission_npc.gd`.

- [ ] Para cada missão `main_01` a `main_08`, determinar o NPC a partir dos `speaker` existentes e do catálogo de NPCs; codificar `npc_id` estável, sem inferir nomes no runtime.
- [ ] Testar que cada missão tem `npc_id` não vazio existente em `catalog.npcs`, e que missões com responsáveis diferentes não se tornam ambiguamente vinculadas.
- [ ] Executar a suíte nova headless; confirmar falha antes da inclusão dos campos e sucesso após.
- [ ] Não alterar `speaker`, texto, objetivo, recompensa ou ordem da cadeia.

### Tarefa 2 — View derivada de estado e marcador

**Arquivos:** modificar `features/progression/campaign_view.gd`, `features/world/main.gd`; testar `tests/test_mission_npc.gd`, `tests/test_environment.gd`.

- [ ] Expor na view da campanha `quest_npc_id`, progresso/target, `claim_enabled` já derivado, e dados de recompensa já disponíveis no catálogo.
- [ ] Criar estado de marcador `none`, `active` ou `ready_to_turn_in` comparando apenas a missão ativa, NPC responsável, progresso e `claimed`.
- [ ] Desenhar sobre o NPC um marcador de texto/forma acessível: progresso com identificação de missão; estado pronto com texto “ENTREGA” e forma distinta; interação “E · falar” continua disponível. Tornar os rótulos próximos de NPC/inimigo legíveis sobre o cenário.
- [ ] Atualizar quando `session.changed`/view mudar: após claim, remover entrega antiga e marcar o próximo NPC da cadeia; ao concluir cadeia, remover estado.
- [ ] Testar todos os estados, inclusive missão de outro NPC, cadeia final e NPC inválido; verificar que só um NPC recebe marcador da missão ativa.
- [ ] Testar legibilidade por propriedades verificáveis (tamanho, outline/contraste, visibilidade de proximidade) e confirmar que inimigos distantes não inundam a tela com rótulos.

### Tarefa 3 — Fluxo conversacional com confirmação de entrega

**Arquivos:** modificar `features/dialogue/npc_dialogue.gd`, recursos `.dialogue` apropriados e controlador existente; testar `tests/test_dialogue.gd`, `tests/test_mission_npc.gd`.

- [ ] Fazer `NpcDialogue.context_for` receber/usar ID estável do NPC (não comparar nome de exibição), mantendo os campos de serviços e contratos laterais.
- [ ] Acrescentar no contexto apenas missão ativa e correspondente: título, objetivo, progresso/total, status e ouro/selos/XP.
- [ ] Quando elegível, oferecer escolha explícita “Entregar missão”; a escolha abre uma confirmação “Entregar [título] e receber [recompensa]?” com opções confirmar/cancelar.
- [ ] Confirmar chama exatamente uma vez `GameSession.claim_quest()`; cancelar/fechar não chama. Tratar retorno `false` como estado atualizado, sem exibir recompensa como concedida.
- [ ] Verificar que clicar/chegar/abrir diálogo não muta `state.data`, e que repetição de escolha não duplica prêmio.
- [ ] Preservar falas, escolhas e serviços que já existem para NPCs sem missão ativa associada.

### Tarefa 4 — Painel direciona ao NPC sem reivindicar

**Arquivos:** modificar `features/ui/game_hud.gd` e a view se necessário; testar `tests/test_campaign.gd`, `tests/test_gameplay.gd`.

- [ ] Manter descrição, progresso e cada componente da recompensa (ouro, selos e XP) visíveis no painel.
- [ ] Enquanto objetivo não estiver concluído, botão atual continua levando ao destino da missão.
- [ ] Quando objetivo estiver concluído e não reivindicado, botão muda para “Ir entregar a [NPC]” e emite pedido para aproximar/abrir conversa; não chamar `_claim` nem `claim_quest` diretamente do HUD.
- [ ] Remover/desabilitar o caminho antigo de resgate direto sem remover a API de campanha usada por testes/saves.
- [ ] Testar estado do botão, rótulo/destino do NPC, falha de navegação e atualização após reivindicação.
- [ ] Botão de missão inicia autoquest e combate automático; ao atingir o alvo, automação para e navega até NPC responsável.
- [ ] Ao chegar, abrir conversa sem reivindicar; confirmar concede uma vez, cancelar/Esc não concede nem reinicia o retorno automaticamente.

### Tarefa 5 — Regressão de campanha, diálogo e interação

**Arquivos:** atualizar `tools/run_tests.ps1`, `progress.md`, `findings.md`, `task_plan.md`.

- [ ] Adicionar `test_mission_npc.gd` a um único grupo do runner.
- [ ] Rodar `test_mission_npc.gd`, `test_campaign.gd`, `test_dialogue.gd`, `test_environment.gd` e `test_gameplay.gd` individualmente.
- [ ] Rodar `.\tools\run_tests.ps1 -MaxParallel 3` da raiz `veu_de_cinzas`; exigir exit 0 e zero erros Godot.
- [ ] Capturar: missão ativa em NPC; missão pronta no responsável; confirmação aberta; cancelamento; recompensa reivindicada e próximo marcador.
- [ ] Confirmar carregamento de saves preexistentes e duplicidade negada usando fixtures isoladas, sem ler/gravar save real do usuário.

**Gate:** Nenhuma recompensa ocorre antes da confirmação; a reivindicação segue única; estados de marcador e cadeia se atualizam; campanha, diálogo e regressão passam.
