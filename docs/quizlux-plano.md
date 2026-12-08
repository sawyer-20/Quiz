# QUIZLUX — Plano de produto (versão 1, 2026-11-24)

Dono do plano: Claude, como product manager. Decisões do Andre marcadas com [ANDRE].
Pressuposto: o "Quiznox" não é uma app existente do Andre. Se for, este plano é revisto.

## 1. O que estamos a provar
Hipótese central: amigos em Portugal jogam duelos assíncronos de quiz entre si durante pelo menos uma semana.
Se isto for falso, não há jogo social e o resto não importa.
Métrica principal: duelos concluídos por jogador ativo por semana.

## 2. Critérios do teste fechado (definidos antes de começar)
- D1 ≥ 30%, D7 ≥ 12% (instalações do teste fechado).
- ≥ 20% dos jogadores enviam pelo menos um duelo; ≥ 30% dos duelos são aceites.
- Erro de facto denunciado ≤ 1% das perguntas servidas.
- Abandono do conceito: D7 < 12% E < 20% enviam duelo, depois de uma ronda de correções.
- Risco conhecido: o teste cai no Natal; o comportamento pode ser atípico.

## 3. Âmbito da v1 (teste fechado)
Entra:
- Jogo a solo por tema ou misto (já existe, APK v3).
- Daily 10: igual para todos, a partir das perguntas verificadas (46 elegíveis: sem repetições durante 4 dias, depois repetem; ver decisões pendentes).
- Duelo assíncrono com amigo por código de 6 letras (partilhado por WhatsApp, etc.): mesmas 10 perguntas para os dois.
  [7 dez] Plano gratuito do Firebase não tem Cloud Functions: as perguntas são escolhidas pela app de quem cria e a anti-batota fica nas regras do Firestore (respostas escritas uma vez, pontuação calculada a partir delas, tempo verificado pelo servidor, um Daily 10 por conta e dia). Métricas do teste (D1, D7, duelos) registadas no Firestore, sem Google Analytics.
- Botão de denúncia em cada pergunta.
- Nível/XP simples e alcunha. Sem fotografia, sem perfil público.
- 10 temas de arranque, cada um com ≥ 150 perguntas. Exceção (25 nov): Espaço (~91) e Natureza (~81) entram abaixo de 150.
- Interface em pt-PT e en-US.
- Feedback de resposta com três estados: certa verde, errada vermelho discreto com a certa assinalada, restantes neutras (decidido 25 nov).
Não entra (decidido): torneios, ranking global, emparelhamento por nível, temporadas,
criação de desafios pelos jogadores, chat, 32 temas, anúncios no teste fechado.
Volta a discutir-se só depois do teste fechado.

## 4. Conteúdo
- Fonte principal: Open Trivia DB (CC BY-SA 4.0), importado para pacote separado com licença e origem por pergunta; atribuição nos créditos.
- Filtrar perguntas demasiado centradas nos EUA, datadas ou ambíguas.
- Tradução automática para pt-PT; o conferente cego verifica por amostra, não pergunta a pergunta.
- Auditoria por lote: amostra de 50; erro > 5% devolve o lote inteiro.
- As 57 verificadas ficam como pacote premium do Daily 10.
- Se a importação der < 2.000 perguntas limpas: gerador Wikidata (CC0), começando por Geografia.
- O motor de 29 regras deixa de produzir perguntas novas; passa a auditar amostras e denúncias.
- Parecer jurídico sobre o ShareAlike antes de qualquer lançamento público com anúncios.

## 5. Calendário
- Semana 1 (25 nov – 1 dez): importação, tradução, auditoria, pacotes na app. Andre joga o APK.
- Semana 2 (2 – 15 dez, prolongada a 7 dez): Firebase, duelos por link, botão de denúncia, Daily 10. [7 dez: duelo ainda não feito; ajustes de UX 3, 4, 5 no PR #8; itens 1, 2, 6 dependem do duelo.]
- Teste fechado (16 – 22 dez, adiado a 7 dez por decisão do Andre): ≥ 12 testadores, 7 dias. Data fixa: o que não estiver pronto a 15 dez fica para depois do teste.
- 23 dez: decisão continuar / corrigir / abandonar, com os números.

## 6. Papéis e ritmo
- Andre: jogar, decidir, recrutar testadores. Objetivo ≤ 3 h por semana.
- Code: executa por ordem permanente, sem esperar ordens por lote. Relatório único à sexta.
- Claude (projeto QUIZLUX): plano, prioridades, revisão dos relatórios.
- Decisões reservadas ao Andre: dinheiro, contas, publicação, nome, merge para `main`.

## 7. Tarefas só do Andre esta semana [ANDRE]
1. Instalar o APK v3 e jogar 20 minutos; três notas (gostei, irritou, faltou).
2. [ADIADO 25 nov, ANDRE] Conta Google Play só depois da decisão de 23 dez. O teste fechado distribui o APK diretamente (link ou Firebase App Distribution, sem custo).
3. Criar projeto Firebase (plano gratuito) até 1 dez, necessário para os duelos da semana 2.
4. Lista de 12–15 amigos com Android para o teste.
5. Verificar o nome QUIZLUX (domínio, TMview, Play Store).

## Depois do teste fechado (lista de espera, não é v1)
- Visão do Andre (7 dez): comunidade de quiz (novas amizades, concursos e quizzes organizados a partir da app). Só se a decisão de 23 dez for continuar. Ordem: perfis e amizades, rankings e concursos, depois escala/idiomas e arquitetura (Supabase/ELO/offline: proposta externa recebida a 7 dez, adiada).
- Criação de desafios pelos jogadores, ranking, torneios, temporadas, mais temas, anúncios.
- Reforçar Espaço e Natureza até ≥ 150 perguntas.
- Polimento de ritmo (feedback do Andre, 25 nov): timer com tensão nos últimos 5 s, animação do progresso, transição entre perguntas e resposta ao toque no «Seguinte».
