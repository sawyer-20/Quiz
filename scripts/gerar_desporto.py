#!/usr/bin/env python3
"""Gerador de perguntas de futebol e desporto a partir do Wikidata (CC0) — reforço de 7/12/2026.

Mesmo método de scripts/gerar_wikidata.py: cada molde é uma consulta SPARQL + um enunciado fixo
nos dois idiomas; a resposta e as opções vêm só do Wikidata. Nenhum facto é escrito à mão.
O que se escreve à mão é só texto: o enunciado de cada molde, os nomes curtos dos clubes
portugueses campeões e os nomes das modalidades (MODALIDADES), para ficarem em pt-PT.

Para não envelhecer: só edições e épocas já terminadas (até 2025), nada de plantéis,
treinadores, classificações em curso ou «detentor atual». Exclusões explicadas junto a cada molde.

Grava importacao/wikidata/desporto.json. Uso: python3 scripts/gerar_desporto.py
"""
import json, random, re, sys, datetime
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gerar_wikidata as gw  # noqa: E402
from gerar_wikidata import sparql, qid, limpo, pergunta  # noqa: E402

gw.RNG = random.Random(1207)  # semente própria: não mexe nas perguntas já geradas
distratores = gw.distratores
RAIZ = Path(__file__).resolve().parent.parent
SAIDA = RAIZ / "importacao" / "wikidata" / "desporto.json"
ULTIMO_ANO = 2025


def sem_acentos(s):
    import unicodedata
    return "".join(c for c in unicodedata.normalize("NFD", s.lower()) if unicodedata.category(c) != "Mn")


def nome_ok(pt, en):
    """Nomes de pessoas: pt e en têm de coincidir (tirando acentos). Apanha vandalismo nas
    etiquetas (encontrado a 7/12/2026: «Niki pls», «Andy Murray Bartoli») e transliterações
    diferentes nos dois idiomas, que saem por prudência."""
    return sem_acentos(pt) == sem_acentos(en)


def ano_label(s):
    m = re.search(r"(\d{4})", s)
    return int(m.group(1)) if m else None


# ---------------------------------------------------------------- Jogos Olímpicos
# Encontrados na auditoria cega de 7/12/2026 (ronda 4): o Wikidata tem o vencedor errado
# (Copa América de 1993: venceu a Argentina) ou a edição não teve uma só cidade-sede
# (Melbourne 1956: o hipismo foi em Estocolmo).
ERROS_AUDITORIA = {("copaamerica", 1993), ("jo-verao", 1956), ("can", 1959)}  # 1959: venceu a RAU
# Forma corrente em pt-PT (texto): a etiqueta pt do Wikidata vem em alemão.
CIDADES_PT = {"Sankt-Moritz": "St. Moritz"}


def olimpicos(serie, chave, nome_pt, nome_en):
    # Só edições realizadas (com número de participantes, P1132: as canceladas de 1916, 1940 e
    # 1944 não o têm) e com uma única localidade (as edições repartidas por várias saem).
    rows = sparql(f"""
SELECT ?e ?el ?c ?cpt ?cen WHERE {{
 ?e wdt:P3450 wd:{serie}; wdt:P1132 ?n; wdt:P276 ?c. ?e rdfs:label ?el FILTER(lang(?el)="pt")
 ?c wdt:P31/wdt:P279* wd:Q486972.
 FILTER NOT EXISTS {{ ?c wdt:P31/wdt:P279* wd:Q483110 }}
 FILTER NOT EXISTS {{ ?c wdt:P31/wdt:P279* wd:Q1076486 }}
 ?c rdfs:label ?cpt FILTER(lang(?cpt)="pt") ?c rdfs:label ?cen FILTER(lang(?cen)="en")
}}""")
    por = {}
    for r in rows:
        y = ano_label(r["el"])
        if y and y <= ULTIMO_ANO and (chave, y) not in ERROS_AUDITORIA:
            por.setdefault((r["e"], y), set()).add((CIDADES_PT.get(r["cpt"], r["cpt"]), r["cen"]))
    # Distratores só de edições com uma única cidade (não «Clareira Vermelha», sede parcial).
    pool = sorted({c for s in por.values() if len(s) == 1 for c in s})
    out = []
    for (e, y), s in sorted(por.items(), key=lambda x: x[0][1]):
        if len(s) != 1:
            continue
        c = next(iter(s)); er = distratores(c[0], pool)
        if er:
            q = pergunta(f"{chave}-cidade", "Sports", "Jogos Olímpicos", 3 if y < 1980 else 2,
                         f"Que cidade organizou os {nome_pt} de {y}?", f"Which city hosted the {y} {nome_en}?",
                         c, er, e)
            q["id"] = f"wd-{chave}-{y}"; out.append(q)
    return out


# ---------------------------------------------------------------- Fórmula 1
def formula1():
    rows = sparql("""
SELECT ?e ?el ?w ?wpt ?wen WHERE {
 ?e wdt:P3450 wd:Q1968; wdt:P1346 ?w. ?w wdt:P31 wd:Q5.
 ?e rdfs:label ?el FILTER(lang(?el)="pt")
 ?w rdfs:label ?wpt FILTER(lang(?wpt)="pt") ?w rdfs:label ?wen FILTER(lang(?wen)="en")
}""")
    por = {}
    for r in rows:
        y = ano_label(r["el"])
        if y and y <= ULTIMO_ANO:
            if not nome_ok(r["wpt"], r["wen"]):
                por.setdefault(y, set()).add(("?", "?"))  # ano sai (e o nome não serve de distrator)
                continue
            por.setdefault(y, set()).add((r["wpt"], r["wen"]))
    pool = sorted({c for s in por.values() for c in s if c[0] != "?"})
    out = []
    for y, s in sorted(por.items()):
        if len(s) != 1 or ("?", "?") in s:
            continue
        c = next(iter(s)); er = distratores(c[0], pool)
        if er:
            q = pergunta("f1-campeao", "Sports", "Fórmula 1", 3,
                         f"Quem foi campeão do mundo de pilotos de Fórmula 1 em {y}?",
                         f"Who won the {y} Formula One World Drivers' Championship?", c, er, f"wd:{y}")
            q["id"] = f"wd-f1-{y}"
            q["fonte"] = None
            out.append(q)
    return out


def formula1_fontes(out):
    # A fonte é a página da época (não do piloto): procura-a de novo para cada ano.
    rows = sparql("""SELECT ?e ?el WHERE { ?e wdt:P3450 wd:Q1968; wdt:P1346 ?w. ?w wdt:P31 wd:Q5.
 ?e rdfs:label ?el FILTER(lang(?el)="pt") }""")
    por = {ano_label(r["el"]): qid(r["e"]) for r in rows}
    for q in out:
        y = int(q["id"].rsplit("-", 1)[1])
        q["fonte"] = f"https://www.wikidata.org/wiki/{por[y]}"
    return out


# ---------------------------------------------------------------- Volta a França
TOUR_GERAL = "Q20882763"  # «overall winner general classification» (qualificador P2501)


def tour():
    rows = sparql(f"""
SELECT ?e ?el ?w ?wpt ?wen ?papel WHERE {{
 ?e wdt:P3450 wd:Q33881; p:P1346 ?st. ?st ps:P1346 ?w; pq:P2501 ?papel. ?w wdt:P31 wd:Q5.
 ?papel rdfs:label ?pl FILTER(lang(?pl)="en" && ?pl = "overall winner general classification"@en)
 ?e rdfs:label ?el FILTER(lang(?el)="pt")
 ?w rdfs:label ?wpt FILTER(lang(?wpt)="pt") ?w rdfs:label ?wen FILTER(lang(?wen)="en")
}}""")
    por = {}
    for r in rows:
        y = ano_label(r["el"])
        # 1996–2006: anos de casos de doping (títulos retirados ou contestados). Saem todos.
        if y and y <= ULTIMO_ANO and not 1996 <= y <= 2006:
            por.setdefault(y, {})[(r["wpt"], r["wen"])] = r["e"]
    pool = sorted({c for d in por.values() for c in d})
    out = []
    for y, d in sorted(por.items()):
        if len(d) != 1:
            continue
        c, e = next(iter(d.items())); er = distratores(c[0], pool)
        if er:
            q = pergunta("tour-vencedor", "Sports", "Ciclismo", 4,
                         f"Quem venceu a Volta a França em bicicleta (Tour de France) de {y}?",
                         f"Who won the {y} Tour de France?", c, er, e)
            q["id"] = f"wd-tour-{y}"; out.append(q)
    return out


# ---------------------------------------------------------------- Campeões nacionais (Portugal)
# Nomes curtos dos clubes (texto, não facto). Benfica tem dois itens no Wikidata.
CLUBES_PT = {"Q131499": ("Benfica", "Benfica"), "Q2895813": ("Benfica", "Benfica"),
             "Q128446": ("FC Porto", "FC Porto"), "Q75729": ("Sporting", "Sporting CP"),
             "Q219703": ("Boavista", "Boavista"), "Q216510": ("Belenenses", "Belenenses")}


def campeao_pt():
    # Desde 1938/39: até aí o título de campeão de Portugal era o do «Campeonato de Portugal»
    # (prova a eliminar), e a pergunta seria ambígua.
    rows = sparql("""SELECT ?e ?el ?w WHERE { ?e wdt:P3450 wd:Q182994; wdt:P1346 ?w.
 ?e rdfs:label ?el FILTER(lang(?el)="pt") }""")
    por = {}
    for r in rows:
        m = re.search(r"(\d{4})\s*[/–-]\s*(\d{2,4})", r["el"])
        if not m or "Brasil" in r["el"] or "Sul-Minas" in r["el"]:
            continue
        a = int(m.group(1)); b = a + 1
        if a < 1938 or b > ULTIMO_ANO or qid(r["w"]) not in CLUBES_PT:
            if qid(r["w"]) not in CLUBES_PT and a >= 1938 and b <= ULTIMO_ANO:
                por.setdefault(a, {})["?"] = r["e"]  # vencedor fora da lista: época sai
            continue
        por.setdefault(a, {})[CLUBES_PT[qid(r["w"])]] = r["e"]
    pool = sorted(set(CLUBES_PT.values()))
    out = []
    for a, d in sorted(por.items()):
        if len(d) != 1 or "?" in d:
            continue
        c, e = next(iter(d.items())); er = distratores(c[0], pool)
        if er:
            ep = f"{a}/{str(a + 1)[2:]}"
            q = pergunta("pt-campeao", "Football", "Futebol português", 3 if a >= 1990 else 4,
                         f"Que clube foi campeão nacional de futebol em Portugal na época de {ep}?",
                         f"Which club won the Portuguese football league in the {a}–{str(a + 1)[2:]} season?",
                         c, er, e)
            q["id"] = f"wd-ptcampeao-{a}"; out.append(q)
    return out


# ---------------------------------------------------------------- Liga Europa / Taça UEFA
def liga_europa():
    rows = sparql("""
SELECT ?e ?een ?w ?wen WHERE {
 ?e wdt:P3450 wd:Q18760; wdt:P1346 ?w. ?w wdt:P31/wdt:P279* wd:Q476028.
 ?e rdfs:label ?een FILTER(lang(?een)="en")
 ?w rdfs:label ?wen FILTER(lang(?wen)="en")
}""")
    por = {}
    for r in rows:
        m = re.search(r"(\d{4})\D(\d{2,4})", r["een"])
        if not m:
            continue
        a = int(m.group(1))
        if a + 1 > ULTIMO_ANO:
            continue
        # «Chelsea F.C.» -> «Chelsea»: só tira a sigla final, não a inicial («FC Porto»).
        por.setdefault(a, {})[re.sub(r"\s+(F\.C\.|FC|CF|BC)$", "", r["wen"])] = r["e"]
    # Forma corrente em Portugal (texto, como no molde da Liga dos Campeões).
    pt = {"Sevilla": "Sevilha", "Atlético Madrid": "Atlético de Madrid"}
    pool = sorted({(pt.get(w, w), w) for d in por.values() for w in d if limpo(w)})
    out = []
    for a, d in sorted(por.items()):
        if len(d) != 1:
            continue
        w, e = next(iter(d.items()))
        if not limpo(w):
            continue
        er = distratores(pt.get(w, w), pool)
        if er:
            ep_pt, ep_en = f"{a}/{str(a + 1)[2:]}", f"{a}–{str(a + 1)[2:]}"
            prova_pt = "Liga Europa" if a >= 2009 else "Taça UEFA"
            prova_en = "UEFA Europa League" if a >= 2009 else "UEFA Cup"
            q = pergunta("ligaeuropa", "Football", "Liga Europa", 3,
                         f"Que clube venceu a {prova_pt} de {ep_pt}?", f"Which club won the {ep_en} {prova_en}?",
                         (pt.get(w, w), w), er, e)
            q["id"] = f"wd-ligaeuropa-{a}"; out.append(q)
    return out


# ---------------------------------------------------------------- Seleções: Copa América e CAN
def selecoes(serie, chave, nome_pt, nome_en, excluir_paises=(), desde=0):
    rows = sparql(f"""
SELECT ?e ?el ?wc ?wpt ?wen WHERE {{
 ?e wdt:P3450 wd:{serie}; wdt:P1346 ?w. ?w wdt:P17 ?wc.
 ?e rdfs:label ?el FILTER(lang(?el)="en")
 ?wc rdfs:label ?wpt FILTER(lang(?wpt)="pt") ?wc rdfs:label ?wen FILTER(lang(?wen)="en")
}}""")
    por = {}
    for r in rows:
        y = ano_label(r["el"])
        if y and desde <= y <= ULTIMO_ANO:
            por.setdefault((y, r["e"]), {})[(r["wpt"], r["wen"])] = qid(r["wc"])
    validos = {k: d for k, d in por.items() if len(d) == 1 and not set(d.values()) & set(excluir_paises)
              and (chave, k[0]) not in ERROS_AUDITORIA}
    anos = [k[0] for k in validos]
    pool = sorted({c for d in validos.values() for c in d})
    out = []
    for (y, e), d in sorted(validos.items()):
        if anos.count(y) != 1:  # duas edições no mesmo ano (ex.: Copa América de 1959)
            continue
        c = next(iter(d)); er = distratores(c[0], pool)
        if er:
            q = pergunta(f"{chave}-vencedor", "Football", nome_pt, 3,
                         f"Que seleção venceu a {nome_pt} de {y}?", f"Which national team won the {y} {nome_en}?",
                         c, er, e)
            q["id"] = f"wd-{chave}-{y}"; out.append(q)
    return out


# ---------------------------------------------------------------- Atletas e modalidades
MODALIDADES = {  # QID -> (pt-PT, en-US); agrupa variantes da mesma modalidade
    "Q542": ("Atletismo", "Athletics"), "Q718": ("Xadrez", "Chess"), "Q1734": ("Voleibol", "Volleyball"),
    "Q3609": ("Ciclismo", "Cycling"), "Q2215841": ("Ciclismo", "Cycling"),
    "Q1968": ("Automobilismo", "Motor racing"), "Q5386": ("Automobilismo", "Motor racing"),
    "Q3930": ("Ténis de mesa", "Table tennis"), "Q5372": ("Basquetebol", "Basketball"),
    "Q847": ("Ténis", "Tennis"), "Q5377": ("Golfe", "Golf"), "Q5849": ("Râguebi", "Rugby"),
    "Q8418": ("Andebol", "Handball"), "Q31920": ("Natação", "Swimming"), "Q11420": ("Judo", "Judo"),
    "Q32112": ("Boxe", "Boxing"), "Q38108": ("Patinagem artística", "Figure skating"),
    "Q326827": ("Ginástica", "Gymnastics"), "Q43450": ("Ginástica", "Gymnastics"),
    "Q159992": ("Surf", "Surfing"),
}


def atletas(portugueses=False):
    # 1.º passo: quem tem cada modalidade (consulta leve, uma por modalidade);
    # 2.º passo: nomes e todas as modalidades dessas pessoas, em blocos.
    filtro = "?p wdt:P27 wd:Q45. FILTER(?k >= 16)" if portugueses else "FILTER(?k >= 60)"
    ids = set()
    for s in sorted(set(MODALIDADES)):
        ids |= {qid(r["p"]) for r in sparql(
            f"SELECT ?p ?k WHERE {{ ?p wdt:P641 wd:{s}; wikibase:sitelinks ?k. {filtro} }}")}
    ids = sorted(ids)
    rows = []
    for i in range(0, len(ids), 150):
        v = " ".join("wd:" + x for x in ids[i:i + 150])
        rows += sparql(f"""
SELECT ?p ?ppt ?pen ?k (GROUP_CONCAT(DISTINCT STR(?s2); separator=" ") AS ?todas)
       (COUNT(DISTINCT ?outra) AS ?n_outras) WHERE {{
 VALUES ?p {{{v}}} ?p wdt:P31 wd:Q5; wikibase:sitelinks ?k; wdt:P641 ?s2.
 ?p wdt:P106 ?prof. ?prof wdt:P279* wd:Q2066131.
 OPTIONAL {{ ?p wdt:P106 ?outra. FILTER NOT EXISTS {{ ?outra wdt:P279* wd:Q2066131 }} }}
 ?p rdfs:label ?ppt FILTER(lang(?ppt)="pt") ?p rdfs:label ?pen FILTER(lang(?pen)="en")
}} GROUP BY ?p ?ppt ?pen ?k""")
    # P641 também regista passatempos (Kubrick e o xadrez): só ficam pessoas cuja profissão
    # (P106) é toda de desportista (subclasse de «atleta», Q2066131), sem outra profissão.
    rows = [r for r in rows if r["n_outras"] == "0"]
    pessoas = {}
    for r in rows:
        todas = {qid(x) for x in r["todas"].split()}
        if not todas <= set(MODALIDADES):
            continue  # alguma modalidade fora da lista: pode ser ambígua
        grupos = {MODALIDADES[x] for x in todas}
        if len(grupos) != 1 or not limpo(r["ppt"]) or not nome_ok(r["ppt"], r["pen"]):
            continue
        pessoas[r["p"]] = (r["ppt"], r["pen"], next(iter(grupos)), int(r["k"]))
    # Homónimos: sai quem partilha o nome com outra pessoa da mesma nacionalidade com página
    # em várias línguas (ex.: Rui Costa, ciclista, e Rui Costa, futebolista).
    nomes = sorted({v[0] for v in pessoas.values()})
    homonimos = set()
    for i in range(0, len(nomes), 60):
        v = " ".join(json.dumps(n, ensure_ascii=False) + "@pt" for n in nomes[i:i + 60])
        pais = "?o wdt:P27 wd:Q45." if portugueses else ""
        for r in sparql(f"""SELECT ?n (COUNT(DISTINCT ?o) AS ?c) WHERE {{ VALUES ?n {{{v}}}
 ?o rdfs:label ?n; wdt:P31 wd:Q5; wikibase:sitelinks ?sl. FILTER(?sl >= 5) {pais} }} GROUP BY ?n"""):
            if int(r["c"]) > 1:
                homonimos.add(r["n"])
    # O filtro acima não apanha homónimos com etiqueta diferente (nome completo do outro).
    # Estes três partilham o nome com futebolistas portugueses conhecidos: saem.
    homonimos |= {"Rui Silva", "João Vieira", "Nelson Oliveira"} if portugueses else set()
    pessoas = {p: x for p, x in pessoas.items() if x[0] not in homonimos}
    pool = sorted(set(MODALIDADES.values()))
    out = []
    for p, (ppt, pen, g, k) in sorted(pessoas.items()):
        er = distratores(g[0], pool)
        if er:
            q = pergunta("atleta-pt" if portugueses else "atleta", "Sports", "Atletas",
                         2 if (k >= 100 or portugueses and k >= 30) else 3,
                         f"Em que modalidade se destacou {ppt}?" if not portugueses else
                         f"Em que modalidade se destacou {ppt}, que representou Portugal?",
                         f"Which sport is {pen} known for?" if not portugueses else
                         f"Which sport is {pen}, who represented Portugal, known for?",
                         g, er, p)
            q["sitelinks"] = k
            out.append(q)
    return out


# ---------------------------------------------------------------- Futebolistas e seleções
def futebolistas():
    # Seleção = equipa em P54 (clubes representados) que é seleção principal masculina
    # (Q6979593, sem subclasses: as seleções sub-21 e afins são outras classes). Quem jogou por
    # duas seleções principais (ex.: Di Stéfano) sai.
    ids = sorted({qid(r["p"]) for r in sparql(
        "SELECT ?p WHERE { ?p wdt:P106 wd:Q937857; wikibase:sitelinks ?k. FILTER(?k >= 90) }")})
    rows = []
    for i in range(0, len(ids), 120):
        v = " ".join("wd:" + x for x in ids[i:i + 120])
        rows += sparql(f"""
SELECT ?p ?ppt ?pen ?k ?c ?cpt ?cen ?cont WHERE {{
 VALUES ?p {{{v}}} ?p wikibase:sitelinks ?k; wdt:P54 ?t. ?t wdt:P31 wd:Q6979593; wdt:P17 ?c.
 ?c wdt:P30 ?cont.
 ?p rdfs:label ?ppt FILTER(lang(?ppt)="pt") ?p rdfs:label ?pen FILTER(lang(?pen)="en")
 ?c rdfs:label ?cpt FILTER(lang(?cpt)="pt") ?c rdfs:label ?cen FILTER(lang(?cen)="en")
}}""")
    por, paises = {}, {}
    for r in rows:
        por.setdefault(r["p"], {})[(r["cpt"], r["cen"])] = (r["ppt"], r["pen"], r["cont"], int(r["k"]))
        paises.setdefault(r["cont"], set()).add((r["cpt"], r["cen"]))
    out = []
    for p, d in sorted(por.items()):
        if len(d) != 1:
            continue
        (cpt, cen), (ppt, pen, cont, k) = next(iter(d.items()))
        if not limpo(ppt) or len(paises[cont]) < 4:
            continue
        er = distratores(cpt, sorted(paises[cont]))
        if er:
            q = pergunta("futebolista-pais", "Football", "Jogadores", 2 if k >= 130 else 3,
                         f"Que seleção representou o futebolista {ppt}?",
                         f"Which national team did footballer {pen} play for?",
                         (cpt, cen), er, p)
            q["sitelinks"] = k
            out.append(q)
    return out


MODELOS = [
    ("olimpicos-verao", lambda: olimpicos("Q159821", "jo-verao", "Jogos Olímpicos de Verão", "Summer Olympics")),
    ("olimpicos-inverno", lambda: olimpicos("Q82414", "jo-inverno", "Jogos Olímpicos de Inverno", "Winter Olympics")),
    ("formula1", lambda: formula1_fontes(formula1())),
    # Volta a França: sem molde. Só 1 edição no Wikidata distingue o vencedor da geral dos
    # vencedores das outras classificações (qualificador P2501), por isso não há resposta única.
    ("campeao-pt", campeao_pt),
    ("liga-europa", liga_europa),
    # Copa América só desde 1975: antes era o Campeonato Sul-Americano (nome anacrónico).
    ("copa-america", lambda: selecoes("Q178750", "copaamerica", "Copa América", "Copa América", desde=1975)),
    # RD Congo (Q974) sai: venceu como Congo-Kinshasa e como Zaire (nome anacrónico).
    ("can", lambda: selecoes("Q83145", "can", "Taça das Nações Africanas", "Africa Cup of Nations", ("Q974",))),
    ("atletas", atletas),
    ("atletas-pt", lambda: atletas(True)),
    # Futebolistas e seleções: sem molde. O Wikidata liga a seleção de Inglaterra ou do País de
    # Gales ao «Reino Unido» (P17), e só 18 jogadores passavam os filtros.
]


def main():
    SAIDA.parent.mkdir(parents=True, exist_ok=True)
    so = set(sys.argv[1:])
    anterior = {}
    if SAIDA.exists() and so:
        for q in json.loads(SAIDA.read_text(encoding="utf-8")):
            anterior.setdefault(q["bloco"], []).append(q)
    todas = []
    for nome, m in MODELOS:
        if so and nome not in so:
            todas += anterior.get(nome, []); continue
        r = m()
        for q in r:
            q["bloco"] = nome
        print(f"{nome}: {len(r)}", flush=True)
        todas += r
    hoje = datetime.date.today().isoformat()
    for q in todas:
        q.update({"licenca": "CC0 1.0", "origem": "Wikidata (https://www.wikidata.org)"})
        q.setdefault("gerada_em", hoje)
    vistos, uni = set(), []
    for q in todas:
        if q["id"] not in vistos:
            vistos.add(q["id"]); uni.append(q)
    SAIDA.write_text(json.dumps(uni, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Total: {len(uni)}")


if __name__ == "__main__":
    main()
