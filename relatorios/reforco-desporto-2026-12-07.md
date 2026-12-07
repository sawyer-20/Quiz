# Reforço de futebol e desporto — relatório (7/12/2026)

## Números

| | Antes | Depois |
|---|---:|---:|
| Futebol | 187 | 274 |
| Desporto (tema novo) | 0 (31 escondidas em Cultura geral) | 197 |
| **Total de desporto** | **218** | **471** |
| Pacote inteiro | 1.999 | 2.252 |

**253 perguntas novas**, todas geradas a partir do Wikidata (CC0) por `scripts/gerar_desporto.py`,
com o texto pt-PT e en-US escrito por molde (nenhum facto escrito à mão). As 31 do Open Trivia DB
de outros desportos passaram de Cultura geral (308 → 277) para Desporto, com os mesmos ids.

| Molde | No pacote |
|---|---:|
| Campeão nacional português, por época (1938/39–2024/25; teto 35) | 35 |
| Liga Europa, vencedor (2009/10–2024/25) | 16 |
| Copa América, vencedor (desde 1975) | 16 |
| Taça das Nações Africanas, vencedor (teto 20) | 20 |
| Campeão do mundo de F1, por ano (teto 35) | 35 |
| Jogos Olímpicos de Verão e de Inverno, cidade-sede | 44 |
| Modalidade de atletas internacionais | 47 |
| Modalidade de atletas portugueses | 40 |

Só factos fechados (épocas e edições até 2025): nada de plantéis, treinadores ou «detentor atual».

## Auditoria cega (50 por lote; erro > 5% devolve o lote)

| Lote | Ronda | Erro | Decisão |
|---|---|---:|---|
| Desporto | 4 | 4% (2/50) | aceite |
| Futebol (reforço) | 4 | 38% (19/50) | devolvido |
| Futebol (reforço), corrigido | 5 | 0% (0/50) | aceite |

- Causa do lote devolvido: o enunciado dos campeões dizia «campeão nacional» sem dizer de que país
  (18 casos, corrigido para «campeão nacional de futebol em Portugal») e 1 vencedor errado no
  Wikidata (Copa América de 1993). A amostra da ronda 5 incluiu as 4 Copas Américas por auditar.
- Tiradas ou corrigidas por auditoria: Copa América 1993 (Wikidata errado), JO 1956 (hipismo em
  Estocolmo), CAN 1959 (venceu a RAU), «Sankt-Moritz» → «St. Moritz».
- Antes da auditoria saíram por filtros: etiquetas vandalizadas no Wikidata («Niki pls», «Andy
  Murray Bartoli»), passatempos registados como modalidade (Kubrick e o xadrez), homónimos (Rui
  Costa, Rui Silva), Volta a França (o Wikidata não distingue o vencedor da geral) e futebolistas
  por seleção (o Wikidata dá «Reino Unido» para Inglaterra e Gales).

## Limites (dizer ao Andre)

1. **Os auditores não conseguiram abrir páginas**: o proxy da sessão só deixa passar opentdb.com e
   Wikidata. As confirmações vêm dos excertos do WebSearch (A Bola, Britannica, ESPN, RSSSF…), não
   de páginas lidas. Na ronda 4 do Desporto, metade das respostas foi dada sem pesquisa.
2. Moldes por ano são repetitivos e, nos campeões portugueses, só há 5 clubes possíveis.
3. As importadas continuam sem explicação; a app mostra só a fonte.
4. Não compilei a app nesta sessão: o CI do PR corre `flutter test` e o APK.
