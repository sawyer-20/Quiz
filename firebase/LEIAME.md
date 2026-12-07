# Firebase do QUIZLUX (plano Spark, gratuito)

- `firestore.rules` — regras de segurança. Publicam-se colando o ficheiro na consola:
  Firestore › separador Regras › colar tudo › Publicar.
- `teste/regras.test.mjs` — testes das regras no emulador (`npm install && npm run testar`;
  precisa de Java). Correm também no GitHub Actions (`.github/workflows/regras.yml`).

## Coleções

| Coleção | Conteúdo | Quem escreve |
|---|---|---|
| `jogadores/{uid}` | alcunha, xp | o próprio (XP só sobe, até 2000 por soma) |
| `duelos/{código}` | criador, convidado, participantes, 10 ids de perguntas, tema, alcunhas, desforraDe | quem cria; o convidado só se junta |
| `duelos/{código}/turnos/{uid}` | respostas `[{r, ms}]`, vista, vistaEm, inicio | o próprio, uma resposta de cada vez |
| `daily/{aaaammdd}/jogadas/{uid}` | igual a um turno | o próprio, uma vez por dia (UTC) |
| `denuncias/{id}` | pergunta, motivo, lingua, uid, em | qualquer jogador (só cria) |
| `atividade/{uid}/dias/{aaaammdd}` | em | o próprio, uma vez por dia (D1/D7) |
| `config/admins` | `uids: [...]` | só pela consola; quem lá está lê denúncias e métricas |

Sem Cloud Functions (só existem no plano Blaze), o servidor não corrige: guarda as respostas e as
apps calculam a pontuação. Quem desmontar o APK consegue ver as respostas certas; as regras travam
o resto (pontuação escrita à mão, responder duas vezes, voltar atrás, tempo mais rápido do que o
servidor viu, Daily 10 repetido).
