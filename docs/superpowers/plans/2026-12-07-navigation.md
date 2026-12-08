# Navegação global e aproximação a NPCs — Plano de implementação

> **Para agentes de implementação:** executar em linha, tarefa por tarefa, com revisão nos gates. Não usar subagentes. As etapas usam caixas de seleção para acompanhar o trabalho.

**Objetivo:** Fazer inimigos contornarem obstáculos por NavMesh e permitir que o jogador clique em qualquer NPC para caminhar até uma posição de interação, mantendo combate e controles atuais.

**Arquitetura:** O `WorldBuilder` será a fonte única dos dados de navegação, preparados uma vez por mundo. Cada `CombatActor` recebe um `NavigationAgent3D`, mas continua usando `MovementComponent` e `move_and_slide()`; `main.gd` decide destinos e estados de perseguição/leash. Um destino de NPC do jogador é cancelável por entrada manual, novo clique, morte ou falta de rota.

**Stack:** Godot 4.7.2, GDScript, GL Compatibility, `NavigationRegion3D`, `NavigationAgent3D`, testes `SceneTree` existentes.

**Especificação:** `docs/superpowers/specs/2026-12-07-navigation-missions-inventory-ux-design.md`

## Restrições globais

- Usar o NavMesh para inimigos e aproximação do jogador; movimento físico permanece em `CharacterBody3D`.
- Não recalcular bake por frame; registrar tempo e confirmar que a preparação não bloqueia continuamente o jogo.
- Preservar aggro, velocidade, alcance de ataque, leash, ataques e animações.
- WASD cancela autoaproximação; clique manual substitui o destino; clique em inimigo continua com o comportamento existente.
- Interação acontece até 4 m; uma rota inválida encerra a tentativa com aviso.
- Não navegar NPCs ambientais fora do escopo; não alterar saves nem balanceamento.
- Preservar os testes/saves existentes; testar pelo projeto `veu_de_cinzas/`.

---

## Mapa de arquivos

- `features/world/world_builder.gd`: construir/cobrir a superfície caminhável e expor conclusão/estado da navegação.
- `features/character/combat_actor.gd`: receber/configurar agente e obter o próximo ponto de caminho sem substituir o movimento físico.
- `features/world/main.gd`: destinos de IA, leash/retorno, clique no NPC, cancelamento manual e conclusão da aproximação.
- `features/character/game_input.gd`: diferenciar entrada de navegação e garantir que movimento manual emita cancelamento.
- `tests/test_environment.gd`: validar mapa preparado, caminho em torno de barreira e ausência de bake repetido.
- `tests/test_gameplay.gd`: regressões de combate, leash e controle manual.
- `tests/test_navigation.gd` (novo): cobertura isolada de agente, aproximação, cancelamentos e destino inacessível.
- `tools/run_tests.ps1`: incluir a nova suíte em exatamente um grupo.
- `progress.md`, `findings.md`, `task_plan.md`: evidência observada, tempo de preparo, resultados e estado da etapa.

## Tarefas

### Tarefa 1 — Definir e testar o contrato de navegação

**Arquivos:** criar `tests/test_navigation.gd`; ler `features/world/world_builder.gd`, `features/world/main.gd`, `features/character/movement_component.gd` e `tests/test_environment.gd`.

- [x] Criar teste `SceneTree` que instancia `WorldBuilder`, aguarda o mapa de navegação estar sincronizado e verifica que a praça e uma área de missão têm caminho consultável.
- [x] Verificar rota ao redor da muralha/abertura existente e afirmar que caminho produzido não atravessa seu volume.
- [ ] Executar `& ..\tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_navigation.gd`; confirmar falha inicial por contrato ausente.
- [x] Registrar no teste os pontos de origem/destino, distância do caminho e uma tolerância geométrica explícita; não testar igualdade de floats.

### Tarefa 2 — Preparar NavMesh uma vez para o mapa

**Arquivos:** modificar `features/world/world_builder.gd`, `tests/test_environment.gd`, `tests/test_navigation.gd`.

- [x] Identificar as superfícies/colisores sólidos caminháveis e os obstáculos já criados pelo builder; excluir decoração sem colisão e atores dinâmicos da geometria do bake.
- [x] Substituir o polígono limitado à praça por bake único de `NavigationRegion3D` cobrindo regiões atualmente acessíveis; não habilitar bake dentro de `_process`/`_physics_process`.
- [x] Expor flag explícita de prontidão e adiar o processamento de IA até a malha estar sincronizada.
- [x] Usar margens compatíveis com os atores; testar caminho pela abertura da muralha e trechos além da praça.
- [x] Rodar ambiente/navegação e registrar a duração observada do bake em `progress.md`.

### Tarefa 3 — Integrar caminho à movimentação dos atores

**Arquivos:** modificar `features/character/combat_actor.gd`, `features/world/main.gd`; testar `tests/test_navigation.gd`, `tests/test_gameplay.gd`.

- [x] Adicionar agente de navegação configurável ao ator; atualizar destino apenas quando o destino lógico mudar, não a cada frame.
- [x] Calcular direção horizontal até `get_next_path_position()` e passá-la a `desired_direction`; manter `MovementComponent.move_body`, gravidade, rotação e locomoção existentes.
- [x] No `main.gd`, manter alvo de perseguição enquanto aggro/range continuarem válidos. Quando fora do leash, definir destino de volta como `spawn_position` e limpar aggro apenas ao retornar.
- [x] Quando caminho terminar, falhar ou destino estiver fora da malha, zerar direção e encerrar a tentativa; não alternar destino a cada frame.
- [ ] Completar validação de runtime de inimigo contornando obstáculos e ataques após navegação; testes de gameplay verificam perseguição/leash, mas ainda falta captura visual.

### Tarefa 4 — Clique para aproximar e interagir

**Arquivos:** modificar o input confirmado na Tarefa 1 e `features/world/main.gd`; testar `tests/test_navigation.gd`, `tests/test_gameplay.gd`.

- [x] Ao receber clique no mundo, testar NPCs antes de tratar clique como movimento e preservar seleção/ataque de inimigos.
- [x] Calcular posição navegável de aproximação ao NPC, sem usar o centro ocupado, e manter alvo cancelável do jogador.
- [x] Ao chegar ao raio de interação, parar, virar para o NPC e iniciar a conversa existente.
- [x] Ligar input manual e clique subsequente ao cancelamento/substituição do destino.
- [x] Em destino inválido, parar e exibir aviso sem repetir rota falha.
- [ ] Completar teste integrado de clique NPC, cancelamento WASD/novo clique, destino sem rota e clique em inimigo; teste de ambiente cobre aproximação pelo agente, ainda falta validação visual.

### Tarefa 5 — Regressão e gate de navegação

**Arquivos:** atualizar `tools/run_tests.ps1`, `task_plan.md`, `findings.md`, `progress.md`.

- [x] Colocar `test_navigation.gd` em apenas um grupo do runner e executar `test_navigation.gd`, `test_environment.gd` e `test_gameplay.gd` isoladamente.
- [x] Executar a regressão da raiz com `GODOT_CONSOLE_PATH` e `-MaxParallel 1`; 25 suítes, exit 0 e nenhum erro de script.
- [ ] Fazer captura de rota ao redor da barreira e do jogador chegando a NPC; conferir obstáculos listados na especificação.
- [x] Registrar custo observado do bake, regiões testadas, comando de regressão e total de suítes/checks; não houve gravação deliberada em saves/builds.

**Gate:** Aprovar a etapa só quando testes focados e regressão passarem, inimigos mantiverem comportamento de combate e a navegação do mapa for observável ao redor dos obstáculos.
