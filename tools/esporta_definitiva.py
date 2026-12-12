"""Esporta relazione e slide esclusivamente dai risultati della configurazione corrente.

Due fasi (indicazione del docente): la fase semplice (sintesi con il solo
riferimento, Esame/Matlab/risultati/fase_semplice) e la fase completa (sintesi
con riferimento, disturbo e rumore, Esame/Matlab/risultati). Le tabelle della
fase semplice hanno il nome finale_<x>.tex e le macro Fin<x>; quelle della
fase completa finale_<x>_completa.tex e FinC<x>.
"""
from pathlib import Path
import csv
import json
import math
import re
import shutil
from collections import Counter

ROOT = Path(__file__).resolve().parents[1]
MATLAB = ROOT / "Esame" / "Matlab"
GEN = ROOT / "report/generated"
FIG = ROOT / "report/figures/definitiva"
CURRENT = ["LQG", "LQGI", "Hinf1", "Hinf2", "PID", "Mu_A", "Mu_B"]
# Traccia: la mu-analysis riguarda i controllori H-inf (punto 2) e D-K (punto 3).
ROBUST = ["Hinf1", "Hinf2", "PID", "Mu_A", "Mu_B"]
FASI = {"semplice": (MATLAB / "risultati" / "fase_semplice", "", "Fin"),
        "completa": (MATLAB / "risultati", "_completa", "FinC")}
DATA, SUFFIX, PREFIX = FASI["semplice"]


def read(name):
    with (DATA / (name + ".csv")).open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream))


def esc(value):
    return str(value).replace("_", r"\_").replace("%", r"\%")


def num(value, digits=3):
    value = float(value)
    if math.isnan(value):
        return "--"
    if math.isinf(value):
        return r"$\infty$"
    return r"\num{" + f"{value:.{digits}g}" + "}"


def percent(value):
    return "0" if abs(float(value))<1e-9 else num(100*float(value))


def table(name, headers, rows, caption, label=None, slide=False):
    lines = [r"\begin{tabular}{" + "l" + "r" * (len(headers) - 1) + r"}\toprule",
             " & ".join(headers) + r"\\\midrule"]
    lines += [" & ".join(map(str, row)) + r"\\" for row in rows]
    lines += [r"\bottomrule\end{tabular}"]
    if not slide:
        lines = [r"\begin{table}[htbp]\centering\small", r"\setlength{\tabcolsep}{4pt}"] + lines
        lines += [r"\caption{" + caption + "}"]
        if label:
            lines += [r"\label{" + label + SUFFIX + "}"]
        lines += [r"\end{table}"]
    dest = ROOT / "presentation/generated" if slide else GEN
    (dest / ("finale_" + name + SUFFIX + ".tex")).write_text("\n".join(lines) + "\n", encoding="utf-8")


def interval(row, prefix):
    return f'[{num(row[prefix+"_lower"],4)}, {num(row[prefix+"_upper"],4)}]'


def short_status(status):
    return "INC." if status == "INCONCLUDENTE" else status


def rp_margin(row):
    if row["MetodoRP"] == "NP_FAIL":
        return "0"
    if row["MetodoRP"] == "LIMITE_DA_RS":
        return r"$\leq$" + num(row["RP_r_upper"], 4)
    return interval(row, "RP_r")


def robust_rows(data):
    rows = []
    for x in data:
        norm = num(x["NormaNominaleR"], 4) if x["NS"] == "1" else "NS FAIL"
        rows.append([esc(x["Controllore"]), x["Analisi"][0], norm,
                     "PASS" if x["NP_r"] == "1" else "FAIL",
                     interval(x, "RS"), short_status(x["RS"]), rp_margin(x), short_status(x["RP_r"])])
    return rows


def polynomial(coeff):
    coeff=list(coeff)
    degree=len(coeff)-1
    terms=[]
    for i,c in enumerate(coeff):
        power=degree-i
        if c==0:continue
        value=f"{abs(c):.4g}"
        if "e" in value:
            mant,exp=value.split("e");value=mant+r"\cdot10^{"+str(int(exp))+"}"
        if power:value=("" if abs(c)==1 else value)+( "s" if power==1 else "s^{"+str(power)+"}" )
        terms.append(("-" if c<0 else ("+" if terms else ""))+value)
    return "".join(terms)


def main(fase="semplice"):
    global DATA, SUFFIX, PREFIX
    DATA, SUFFIX, PREFIX = FASI[fase]
    parameters = (MATLAB / "parametri_sea.m").read_text(encoding="utf-8")
    match = re.search(r"^p\.Ts\s*=\s*([0-9]+(?:\.[0-9]+)?)\s*;", parameters, re.MULTILINE)
    if match is None:
        raise ValueError("Soglia p.Ts non trovata in parametri_sea.m")
    ts_limit = float(match[1])
    GEN.mkdir(exist_ok=True); FIG.mkdir(parents=True,exist_ok=True)
    for name in ["famiglia_attuatori","peso_incertezza","robustezza","ras","dieci_impianti",
                 "sensibilita_singoli_parametri","sensibilita_hinf","nominale",
                 "lqg_lqgi_risposte","lqg_lqgi_comando","hinf_disturbi","lineare_nonlineare_lqg"]:
        shutil.copy2(DATA/(name+".png"),FIG/(name+SUFFIX+".png"))
    info=json.loads((DATA/"riassunto_numerico.json").read_text(encoding="utf-8"))
    assert info['fisica']['m2']==.8 and 'mEE' not in info['fisica']
    weights=read("ordini_peso"); selected=next(x for x in weights if int(x["Ordine"])==info['ordinePeso'])
    values={"TsLimit":f"{ts_limit:g}","ResiduoEquilibrio":num(info["residuoEquilibrio"]),"ErroreJacobiano":num(info["erroreJacobiano"]),
            "ErroreAB":num(info["erroreAB"]),"ErroreLFT":num(info["erroreLFT"]),
            "Copertura":num(selected["MaxNormaNormalizzata"],4),"Holdout":num(selected["MaxNormaIndipendente"],4),
            "PesoFormula":r"\frac{"+polynomial(info["pesoNum"])+"}{"+polynomial(info["pesoDen"])+"}",
            "CARELQG":num(info["CARE"][0]),"CARELQGI":num(info["CARE"][1]),
            "ScartoMixsyn":num(info["scartoMixsyn"]),"OrdinePeso":str(info['ordinePeso']),
            "GammaMix":num(info['gammaHinf'][0],6),"GammaPID":num(info['gammaHinf'][3],6),
            "Separazione":num(info['separazione']),"DkA":num(info['obiettivoDK'][0],4),"DkB":num(info['obiettivoDK'][1],4),
            "Occorrenze":str(sum(x['Occurrences'] for x in info['blocchiA'])),
            "AlphaLqr":num(info['alphaLqr'],4),"AlphaKalman":num(info['alphaKalman'],4),
            "RapportoKalman":num(info['alphaKalman']/info['alphaLqr'],4)}
    values.update({"QPosizione":num(info["Q"][0]),"QVelocita":num(info["Q"][2]),
                   "QIntegrale":num(info["Qi"])})
    table("carico",[r"$m_2$ [kg]",r"$m_2/\bar m_2$",r"$M_{11}$ [kg m$^2$]",r"$\|K_g\|_2$"],
          [[num(x["Massa2kg"]),num(x["RapportoNominale"]),num(x["M11"]),num(x["NormaKg"],4)] for x in read("candidati_massa")],
          "Massa nominale e due estremi dell'incertezza del secondo link nella configurazione verticale.","tab:carico")
    table('campioni_fisici',['Impianto',r'$\omega_{n1}$',r'$\omega_{n2}$',r'$\tau_{d1}$',r'$\tau_{d2}$',r'$m_2$'],
          [[str(j)]+[num(x[k],4) for k in ['wn1','wn2']]+[num(1000*float(x[k]),4) for k in ['td1','td2']]+[num(x['m2'],4)]
           for j,x in enumerate(read('parametri_dieci_impianti'),1)],
          'Dieci impianti fisici comuni, seed 20261101. Frequenze in rad/s, ritardi in ms e massa in kg; smorzamento 0.8 noto.')
    table("ritardo",["Tolleranza",r"$\|G_p-G_0\|_\infty$",r"Scarto di fase a 40 rad/s [$^\circ$]"],
          [[num(100*float(x["Tolleranza"]))+r"\%",num(x["ScartoAdditivo"],4),num(x["ScartoFase40deg"])] for x in read("candidati_ritardo")],
          "Variazione del solo ritardo verso l'estremo superiore; frequenza naturale e smorzamento nominali.")
    table("pesi",["Ordine",r"$\max\|E_j/W_A\|_\infty$","Eccesso mediano","30 casi indipendenti"],
          [[x["Ordine"],num(x["MaxNormaNormalizzata"],4),num(x["EccessoMediano"],4),num(x["MaxNormaIndipendente"],4)] for x in weights],
          f"Copertura continua dei {info['numeroFit']} casi di costruzione e verifica indipendente. Selezionato l'ordine {info['ordinePeso']}.")
    # Un solo elemento per ciascuna coppia di poli complessi coniugati.
    poles=[]
    for real,im in sorted(zip(info["poliRe"],info["poliIm"]),reverse=True):
        if im < -1e-8:continue
        label=num(real,4) if abs(im)<1e-8 else num(real,4)+r" $\pm j$ "+num(abs(im),4)
        poles.append([label,"instabile" if real>0 else "stabile"])
    table("poli",[r"Poli meccanici [s$^{-1}$]","Esito"],poles,"Poli degli otto stati meccanici al carico nominale; le righe complesse rappresentano coppie coniugate.","tab:poli")
    table("kalman",[r"Fattore $\sigma$",r"Polo lento [s$^{-1}$]","Errore RMS [rad]","Comando RMS [N m]"],
          [[num(x[k]) for k in ["FattoreSigmaAssunta","PoloOsservatore","ErroreStimaRMS","ComandoRMS"]] for x in read("kalman")],
          "Sensibilità del Kalman a sequenza di rumore identica, senza riferimento né disturbo. Intensità assunte, non stimate da misure.")
    hinf=read("hinf")
    methods={"Hinf1":r"\texttt{hinfsyn} 1-DoF", "Hinf2":r"\texttt{hinfsyn} 2-DoF",
             "PID_nuovo":r"\texttt{hinfstruct} 2-DoF"}
    table("hinf",["Controllore","Sintesi","Ordine","Norma comune",r"$\|T_{v\to u}\|_\infty$"],
          [[esc(x["Controllore"].replace("_nuovo","")),methods[x["Controllore"]],x["Ordine"],
            num(x["NormaComune"],4),num(x["GuadagnoRumoreComando"])] for x in hinf],
          "Risultati in frequenza sul nominale. Tutte le chiusure sono internamente stabili.",
          "tab:cap8-norme")
    robust=read("confronto_robusto_r")
    mappa = {"semplice": "Tzr_v1", "completa": "Tzrdn_v1"}[fase]
    assert len(robust) == 10 and {x["Controllore"] for x in robust} == set(ROBUST) and all(x["Mappa"] == mappa for x in robust)
    if fase == "semplice":
        caption=(r"$\mu$-analysis dei controllori dei punti 2 e 3 della traccia, fase semplice. "
                 r"Norma di $T_{zr}$ sul nominale (solo riferimento, come nella sintesi), intervalli ed esiti su A e B.")
    else:
        caption=(r"$\mu$-analysis dei controllori dei punti 2 e 3, fase completa. "
                 r"Norma della mappa di sintesi $[r;d;n]\to z$ sul nominale, intervalli ed esiti su A e B.")
    if any(x["RS"] == "INCONCLUDENTE" or x["RP_r"] == "INCONCLUDENTE" for x in robust):
        caption += " INC. indica un esito inconcludente."
    headers=["Controllore","A/B","Norma","NP","Intervallo RS","RS","Margine RP","RP"]
    table("robustezza",headers,robust_rows(robust),caption,"tab:cap9-robustezza")
    dk=[]
    for i,name in enumerate(["A","B"],1):
        history=read(f"dk_{i}")
        assert 1 <= len(history) <= 20
        best=min(history,key=lambda x:float(x["PeakMu"]))
        values["DkPasso"+name]=best["Iterazione"]
        values["DkIter"+name]=str(len(history))
        values["DkPrimo"+name]=num(history[0]["PeakMu"],4)
        dk.extend([name,x["Iterazione"],num(x["PeakMu"],4),num(x["GammaScalata"],4),x["Ordine"]] for x in history)
    table("dk",["Sintesi","Iterazione",r"Picco $\mu$",r"$\gamma$ scalata","Ordine K"],dk,
          r"Storia delle due D--K: partenza con scalature $D=I$ e al più 20 iterazioni, come nell'esercitazione del corso. "
          r"\texttt{musyn} si ferma quando il picco non migliora e restituisce il controllore con picco minimo.",
          "tab:cap9-dk")
    ras=read("ras"); plants=read("dieci_impianti"); noise=read("rumore")
    states=["CONVERGENZA","MANCATA_CONVERGENZA","DIVERGENZA_OSSERVATA","TIMEOUT","ERRORE_NUMERICO"]
    rasrows=[]; plantrows=[]; timerows=[]; disturbrows=[]; noiserows=[]; loadrows=[]
    load=read("massa_nonlineare")
    finalrows=[]; settling_results={}
    # RAS: partenze convergenti per raggio, raggio massimo con tutte le
    # direzioni convergenti e tempo di rientro massimo delle convergenti.
    radius=lambda x: round(math.hypot(float(x["DeltaQ1deg"]),float(x["DeltaQ2deg"])))
    radii=sorted({radius(x) for x in ras})
    for name in CURRENT:
        mine=[x for x in ras if x["Controllore"]==name]
        counts=Counter(x["Esito"] for x in mine)
        assert set(x["Esito"] for x in mine).issubset(states) and len(mine)%len(radii)==0
        directions=len(mine)//len(radii)
        converged=[sum(1 for x in mine if radius(x)==r and x["Esito"]=="CONVERGENZA") for r in radii]
        full=0
        for r,c in zip(radii,converged):
            if c<directions: break
            full=r
        reach=(r"$\geq %d^\circ$"%full if full==radii[-1] else
               r"$%d^\circ$"%full if full else r"$<%d^\circ$"%radii[0])
        times=[float(x["TempoRientro"]) for x in mine if x["Esito"]=="CONVERGENZA"]
        rasrows.append([esc(name)]+converged+[reach,f"{max(times):.1f}" if times else "--"])
        physical=[x for x in plants if x["Controllore"]==name and int(x["Impianto"])>0]
        stable=[x for x in physical if x["Stabile"]=="1"]
        def maximum(key,scale=1):
            value=scale*max((float(x[key]) for x in stable),default=float("nan"))
            return "0" if key=="ErroreDC" and abs(value)<1e-9 else num(value,4)
        plantrows.append([esc(name),f"{len(stable)}/10",maximum("ErroreDC",100),maximum("PiccoComando"),maximum("PiccoDisturboRad",180/math.pi)])
        n=next(x for x in plants if x["Controllore"]==name and x["Impianto"]=="0")
        settled = n["Stabile"] == "1" and float(n["Assestamento"]) <= ts_limit
        settling_results[name] = "PASS" if settled else "FAIL"
        ok = (settled and float(n["OvershootPercent"]) <= 15
              and float(n["ErroreDC"]) <= .05 and float(n["Cross"]) <= .25)
        timerows.append([esc(name),num(n["Assestamento"]),settling_results[name],
                         num(n["OvershootPercent"]),percent(n["ErroreDC"]),
                         num(100*float(n["Cross"])),"PASS" if ok else "FAIL"])
        rb=[x for x in robust if x['Controllore']==name]
        if rb:
            assert [row["Analisi"][0] for row in rb] == ["A", "B"] and rb[0]["NP_r"] == rb[1]["NP_r"]
            finalrows.append([
                esc(name), 'PASS' if ok else 'FAIL', 'PASS' if all(x["NS"] == "1" for x in rb) else 'FAIL',
                'PASS' if rb[0]['NP_r'] == '1' else 'FAIL',
                '/'.join(short_status(x['RS']) for x in rb), '/'.join(short_status(x['RP_r']) for x in rb),
            ])
        else:  # LQG e LQGI: punto 1 della traccia, nessuna mu-analysis
            finalrows.append([esc(name), 'PASS' if ok else 'FAIL', 'PASS', '--', '--', '--'])
        disturbrows.append([esc(name),num(180/math.pi*float(n["PiccoDisturboRad"])),num(n["RecuperoDisturbo"]),maximum("RecuperoDisturbo")])
        v=next(x for x in noise if x["Controllore"]==name)
        noiserows.append([esc(name),num(v["PiccoCampioni"],4),num(v["PiccoTraCampioni"],4),num(v["RMSIntegrato"],4)])
        loads=sorted([x for x in load if x["Controllore"]==name],key=lambda x:float(x["Massa2"]))
        loadrows.append([esc(name)]+[num(100*float(x["ErroreFinale"])) if x["Completato"]=="1" else "arresto" for x in loads])
        tag=name.replace("_", "").replace("1", "One").replace("2", "Two")
        values.update({tag+"Stable":str(len(stable)),tag+"Conv":str(counts["CONVERGENZA"]),tag+"Peak":num(v["PiccoTraCampioni"],3),tag+"Rms":num(v["RMSIntegrato"],3),tag+"Ts":num(n["Assestamento"]),tag+"Ess":percent(n["ErroreDC"])})
        values.update({tag+'Mp':num(n['OvershootPercent']),tag+'Cross':num(100*float(n['Cross'])),
                       tag+'TrackPeak':num(n['PiccoComando']),tag+'Target':'PASS' if ok else 'FAIL'})
        if name == "LQGI":
            values["LQGIRecuperoMax"] = maximum("RecuperoDisturbo")
        if name == "Hinf2":
            values["HinfTwoPiccoCampioni"] = num(v["PiccoCampioni"])
        values.update({tag+'NonConv':str(counts['MANCATA_CONVERGENZA']),
                       tag+'Div':str(counts['DIVERGENZA_OSSERVATA'])})
        for x in robust:
            if x["Controllore"]==name:
                a=x["Analisi"][0]
                values[tag+"RS"+a]=num(x["RS_lower"],4)
                values[tag+"RSesito"+a]=x["RS"]
                values[tag+"RPesito"+a]=x["RP_r"]
                values[tag+"Norma"]=num(x["NormaNominaleRD"],4)
                values[tag+"NormaR"]=num(x["NormaNominaleR"],4)
                values[tag+"IntervalloRPR"+a]=interval(x,"RP_r")
                values[tag+"Ordine"]=x["Ordine"]
                values[tag+'OrdineChiuso']=str(14+int(x['Ordine']))
                values[tag+'IntervalloRS'+a]=interval(x,'RS')
                values[tag+'Frequenza'+a]=num(x['FrequenzaCritica'],4)
    table('frequenze',['Controllore','A/B',r'$\omega_{RS}$ [rad/s]'],
          [[esc(x['Controllore']),x['Analisi'][0],num(x['FrequenzaCritica'],4)] for x in robust],
          'Frequenze critiche restituite dall\'analisi di stabilità robusta dello stesso controllore su A e B.')
    table("ras",["Controllore"]+[r"$%d^\circ$"%r for r in radii]+["Raggio","Rientro max [s]"],rasrows,
          "RAS empirica, fase semplice: partenze convergenti su 12 direzioni\n"
          "per ciascun raggio. Raggio: distanza massima provata entro cui convergono\n"
          "tutte le direzioni. Rientro: tempo dopo il quale le partenze convergenti\n"
          "restano entro le tolleranze. Le partenze non convergenti sono tutte\n"
          "allontanamenti osservati.","tab:ras")
    table("impianti",["Controllore","Stabili",r"Errore DC [\%]","Picco u [N m]",r"Picco $q_d$ [$^\circ$]"],plantrows,
          "Dieci impianti comuni. Massimi sui casi stabili: errore DC e comando nel tracking, "
          "picco di posizione sotto coppia lato link di 0.5 N m.", "tab:impianti-comuni")
    table("temporali",["Controllore",r"$T_s$ [s]",r"Esito $T_s$",r"$M_p$ [\%]",r"$e_{ss}$ [\%]",r"Cross [\%]","Esito congiunto"],timerows,
          r"Nominale corrente. Target simultanei \FinTsLimit\ s, 15\%, 5\%, 25\%. "
          "Il tempo di assestamento è misurato rispetto al valore finale, l'errore DC rispetto al riferimento.",
          "tab:quattro-target")
    table("disturbo",["Controllore",r"Picco $q_d$ [$^\circ$]","Recupero nom. [s]","Recupero max [s]"],disturbrows,
          "Coppie link separate: peggiore asse nominale e massimo fra campioni stabili. Infinito indica mancato rientro entro 0.5 gradi nell'orizzonte di 12 s.")
    table("rumore",["Controllore","Picco a 2 ms","Picco fra campioni","RMS integrato"],noiserows,
          "Comando in N m: rumore encoder comune, ZOH 2 ms, 4 s. Picchi osservati senza saturazione; RMS medio fra canali.")
    table("carico_nonlineare",["Controllore","0.72 kg","0.8 kg","0.88 kg"],loadrows,
          r"Errore finale non lineare relativo [\%] a 12 s. Riferimento di 5 gradi al primo giunto, drive nominali.",
          "tab:tracking-massa")
    # Tabelle compatte per le slide: un'unica fonte numerica.
    table("slide_hinf",["Soluzione","Ordine","Norma comune"],
          [[esc(x["Controllore"].replace("_nuovo","")),x["Ordine"],num(x["NormaComune"],4)] for x in hinf],"",slide=True)
    table("slide_rs",["Controllore","A","B"],
          [[esc(name)]+[num(next(x["RS_lower"] for x in robust if x["Controllore"]==name and x["Analisi"].startswith(a)),4) for a in ["A","B"]] for name in ROBUST],"",slide=True)
    table("slide_carico",["Controllore","0.72 kg","0.8 kg","0.88 kg"],loadrows[:2],"",slide=True)
    slide_rows = []
    for name in ROBUST:
        rows = [x for x in robust if x["Controllore"] == name]
        slide_rows.append([esc(name), settling_results[name], "PASS" if all(x["NS"] == "1" for x in rows) else "FAIL",
                           num(rows[0]["NormaNominaleR"], 4), "PASS" if rows[0]["NP_r"] == "1" else "FAIL",
                           "/".join(short_status(x["RS"]) for x in rows),
                           "/".join(short_status(x["RP_r"]) for x in rows)])
    table("slide_esiti", ["Controllore", r"$T_s$", "NS", "Norma", "NP", "RS A/B", "RP A/B"], slide_rows, "", slide=True)
    table("confronto_finale", ["Controllore", "Target", "NS", "NP", "RS A/B", "RP A/B"], finalrows,
          "Target indica il rispetto congiunto delle quattro specifiche nominali. "
          + ("NP e RP sulla mappa di sintesi $T_{zr}$ (fase semplice). " if fase == "semplice"
             else "NP e RP sulla mappa di sintesi $[r;d;n]\\to z$ (fase completa). ")
          + "LQG e LQGI (punto 1 della traccia) non sono sottoposti a $\\mu$-analysis.",
          "tab:confronto-per-ruolo")
    # Punto 4 della traccia: margini RS e RP dei controllori H-inf (punto 2)
    # contro quelli della D-K (punto 3), sulle due famiglie.
    p4=[]
    for name in ROBUST:
        rows=[x for x in robust if x["Controllore"]==name]
        p4.append([esc(name), "D--K" if name.startswith("Mu") else r"$H_\infty$",
                   num(rows[0]["NormaNominaleR"],3)]
                  + [num(x["RS_lower"],3) for x in rows]
                  + [("0" if x["MetodoRP"]=="NP_FAIL" else num(x["RP_r_lower"],3)) for x in rows])
    table("punto4",["Controllore","Sintesi","Norma NP",r"$m_{RS}$ A",r"$m_{RS}$ B",r"$m_{RP}$ A",r"$m_{RP}$ B"],p4,
          "Punto 4 della traccia: limiti inferiori garantiti dei margini di stabilità ($m_{RS}$) e di prestazione robusta "
          "($m_{RP}$), cioè la scala dell'insieme incerto fino alla quale la proprietà è certificata. Un valore maggiore "
          "di uno certifica la proprietà sulla famiglia dichiarata; 0 indica NP già fallita sul nominale.",
          "tab:punto4")
    for name in ROBUST:
        tag=name.replace("_", "").replace("1", "One").replace("2", "Two")
        for x in [x for x in robust if x["Controllore"]==name]:
            a=x["Analisi"][0]
            values[tag+"RPlow"+a]=("0" if x["MetodoRP"]=="NP_FAIL" else num(x["RP_r_lower"],3))
    simulink = read("simulink")
    values["ProveSimulink"] = str(sum(row["stato"] == "PASS" for row in simulink))
    values["ScopeMax"+"MuA"] = num(max(float(r["massimoScope"]) for r in simulink if r["controllore"]=="Mu_A"),3)
    values["ScopeMax"+"MuB"] = num(max(float(r["massimoScope"]) for r in simulink if r["controllore"]=="Mu_B"),3)
    values["ScopeMax"+"Hinf"] = num(max(float(r["massimoScope"]) for r in simulink if r["modello"].startswith("Hinf")),3)
    tex="\n".join("\\newcommand{\\"+PREFIX+name+"}{"+value+"}" for name,value in values.items())+"\n"
    (GEN/("finale_values"+SUFFIX+".tex")).write_text(tex,encoding="utf-8")
    (ROOT/"presentation/generated"/("finale_values"+SUFFIX+".tex")).write_text(tex,encoding="utf-8")
    print("Tabelle, macro e figure esportate dai dati correnti.")


if __name__=="__main__":
    main("semplice")
    main("completa")
