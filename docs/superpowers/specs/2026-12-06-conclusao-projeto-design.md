# Design: concluir Véu de Cinzas

## Objetivo

Avançar o protótipo executável em três entregas independentes, nesta ordem: (1) jornada solo completa e build Windows verificável; (2) revisão e melhoria visual das classes, montarias e cenas-chave; (3) co-op por rede local.

## Estado de partida

O projeto usa Godot 4.7.2, a cena de entrada é `features/menu/main_menu.tscn`, e as 19 suítes atuais passam. Existe exportação Windows 0.6.0. A documentação lista como limitações visuais o Patrulheiro provisório, montarias sem visual próprio, equipamento sem troca visual e dobras limitadas em armadura/tecido. Co-op está desativado.

## Etapa 1 — jornada solo

Manter `AccountState`, `GameSession`, `CampaignState`, `WorldState` e `SaveRepository` como fontes de verdade existentes. Acrescentar uma prova integrada headless usando um save de teste isolado: criar personagem e classe, carregar a campanha a partir do mesmo snapshot, avançar progresso, salvar, carregar de novo e verificar que a conta/personagem continua íntegra. Os testes de menu e gameplay existentes permanecem responsáveis pelos detalhes de UI e mecânicas.

Se o teste integrado revelar defeito, corrigir no componente responsável com um teste de regressão reproduzível. Não mudar formato/versão de save sem necessidade comprovada. Exportar um artefato QA com nome novo (sem sobrescrever 0.6.0), abrir em modo headless e registrar logs/status. O save real não participa dos testes.

## Etapa 2 — apresentação visual

Fazer QA de screenshots e revisar fontes/licenças dos assets locais. Priorizar leitura e integração de silhueta, escala, pose/animação e encaixe em jogo; fazer uma alteração por vez e revalidar cenas/testes. Favorecer assets já presentes/licenciados e produção local. Não baixar/comprar material nem enviar conteúdo a serviços externos. Manter créditos/licenças existentes.

## Etapa 3 — co-op LAN

Evoluir de single-player sem fingir que existe backend online. O alvo inicial é uma sessão LAN host/client entre duas instâncias no mesmo projeto: o host é autoridade para combate, drops, progressão e gravação; clientes enviam intenção/entrada, não resultados confiáveis. Isolar estado de rede do save solo e definir reconexão/desconexão antes de persistir estado compartilhado. Usar ENet/Godot e testes locais com processos independentes; nenhuma conta/servidor público é necessário.

## Segurança e aceitação

- Preservar a janela já aberta e todos os saves existentes.
- Nunca sobrescrever build nomeado previamente; gerar saída QA com nome exclusivo.
- Não alterar silenciosamente dados de save, licenças ou assets de terceiros.
- Aceitar cada etapa apenas depois de testes relevantes e verificação observável do artefato.
- Co-op LAN não implica matchmaking, servidor público, contas online ou suporte anti-cheat de MMO.
