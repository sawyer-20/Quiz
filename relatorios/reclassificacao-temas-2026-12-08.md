# Reclassificação de temas — 8/12/2026

Origem: testadores disseram que o tema Ciência tinha perguntas de negócio. Pedido do Andre: rever o tema de todas as perguntas.

## Números

| | Antes | Depois |
|---|---|---|
| Ciência | 281 | 182 |
| Cultura geral | 277 | 271 |
| **Tecnologia (novo)** | 0 | 105 |
| Restantes temas | sem mudança | sem mudança |
| Total do pacote | 2.252 | 2.252 |

105 perguntas mudaram de tema (99 de Ciência, 6 de Cultura geral), todas do Open Trivia DB. Nenhum id, texto,
opção ou resposta mudou (conferido por script: só o campo `topic` difere). Nenhuma pergunta nova.

## Causa

Não era um mapeamento fixo: o tema de cada pergunta do Open Trivia DB foi escolhido na triagem, e a triagem pôs
em Ciência as categorias de origem «Science: Computers» (76) e «Science: Gadgets», e ainda perguntas de
«General Knowledge» sobre empresas e produtos (WhatsApp, Apple, Compaq, Reddit, Google Drive…).

## Como se reviu

- Ciência, Cultura geral e as perguntas de cada tema cuja categoria de origem não é a do tema: lidas uma a uma.
- Restantes grupos homogéneos (Geografia, Cinema, Música, Videojogos, História, Natureza, Desporto, Futebol):
  lidos por amostra e procura de palavras de negócio/tecnologia (empresa, fundada, marca, fabricante…). Sem casos
  fora do tema (as perguntas sobre empresas de videojogos ficam em Videojogos).
- Perguntas do Wikidata: o tema vem do molde (capitais, luas, Bola de Ouro…), sem erros de tema.
- As 57 verificadas do banco: não mudaram (o esquema do banco tem enumeração fechada de temas).

## Mapeamento

Lista em `importacao/reclassificacao.json` (id, tema de origem, tema novo, enunciado); aplicada por
`scripts/montar_pacote.py`. Fica em Ciência a pergunta de teletransporte quântico (física) e as de física aplicada
de «Science: Gadgets» (alavanca, ohm, laser, centrifugadora, esfigmomanómetro, Franklin e a «bateria»).

## Nota

A auditoria cega da Ciência (ronda 3, 2%) foi feita sobre as 281; a amostra incluía as perguntas que agora estão
em Tecnologia. Tecnologia não tem auditoria própria.
