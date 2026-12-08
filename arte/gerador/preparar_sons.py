#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Separa os sons que o jogo vai usar e deixa com nome valido no GML.

Entrada: as pastas `detetive/Sons 1` e `detetive/Sons 2`, com os pacotes
originais de som. Elas foram RETIRADAS do Git (cerca de 3,9 GB de WAV que nao
eram recursos do jogo e nao tocavam). Para re-gerar os sons, baixe os pacotes
e recrie as pastas no disco; o script le o disco e, se um dia as pastas
voltarem ao git, tenta `git show origin/main:<caminho>`.

Saida: `detetive/detetive/sounds/snd_<nome>.wav`
  - mono, 44100 Hz, 16 bits (GameMaker importa sem problema)
  - silencio do comeco/fim aparado
  - pico normalizado em ~0.9
  - nome em ingles, sem espaco/acento, comecando com `snd_` (identificador valido)

Os MP3 das portas nao sao convertidos (nao ha decodificador de MP3 aqui);
eles sao copiados com o nome limpo, pois o GameMaker importa MP3.

Uso:  python3 arte/gerador/preparar_sons.py
"""
import array
import os
import re
import subprocess
import wave

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEST = os.path.join(RAIZ, "detetive", "detetive", "sounds")
SR = 44100

#origem -> (nome novo, grupo)
S1 = [
    # passos
    ("FEETMisc_STEP-Boots on Generic Ground 1", "passo_chao", "mundo"),
    ("FEETMisc_STEP-Boots on Concrete", "passo_concreto", "mundo"),
    ("FEETMisc_STEP-Hard Step", "passo_duro", "mundo"),
    ("FEETMisc_STEP-Boots on Sand", "passo_areia", "mundo"),
    ("FEETMisc_STEP-Boots on Grass", "passo_grama", "mundo"),
    ("FEETMisc_STEP-Sandals on Ground", "passo_sandalia", "mundo"),
    ("FEETMisc_STEP-Boots on Metal", "passo_metal", "mundo"),
    # interface
    ("UIClick_INTERFACE-Strong Click 1", "clique", "interface"),
    ("UIClick_INTERFACE-Positive Click", "clique_positivo", "interface"),
    ("UIClick_INTERFACE-Metallic Click", "clique_metalico", "interface"),
    ("UIClick_INTERFACE-Rattling Click", "clique_rattling", "interface"),
    ("UIMisc_INTERFACE-Denied", "negado", "interface"),
    ("UIMisc_INTERFACE-Lock", "trancado", "interface"),
    ("UIMisc_INTERFACE-Zap Select", "selecao", "interface"),
    ("DSGNTonl_INTERFACE-Tonal Click", "clique_tonal", "interface"),
    # itens
    ("DSGNTonl_USABLE-Generic Item", "item", "item"),
    ("DSGNTonl_USABLE-Coin Toss", "moeda", "item"),
    ("DSGNTonl_USABLE-Metallic Item", "item_metalico", "item"),
    ("DSGNMisc_USABLE-Weird Item", "item_estranho", "item"),
    # brigas
    ("DSGNMisc_MELEE-Sword Slash", "espada_corte", "luta"),
    ("FGHTImpt_MELEE-Swish Hit", "espada_swish", "luta"),
    ("FGHTImpt_HIT-Smack", "batida", "luta"),
    ("DSGNMisc_HIT-Hit Rattle", "batida_rattle", "luta"),
    ("DSGNMisc_HIT-Hit Noise", "batida_seca", "luta"),
    ("DSGNMisc_SKILL IMPACT-Critical Strike", "golpe_critico", "luta"),
    ("DSGNTonl_SKILL IMPACT-Sparkly Star", "estrela", "luta"),
    ("DSGNTonl_SKILL RELEASE-Ricochet 1", "ricochete", "luta"),
    ("DSGNTonl_SKILL IMPACT-Deflected Hit", "desviou", "luta"),
    ("DSGNMisc_SKILL IMPACT-Energy Dissipate", "energia", "luta"),
    ("DSGNMisc_SKILL IMPACT-Pebbles", "pedrinhas", "luta"),
    ("DSGNMisc_CAST-Mecha Vibration", "vibracao", "luta"),
    ("DSGNSynth_BUFF-Turn Locked", "travado", "luta"),
    # vento / movimento
    ("WHSH_MOVEMENT-Simple Whoosh", "whoosh", "movimento"),
    ("WHSH_MOVEMENT-Wind Sweep Swish", "whoosh_vento", "movimento"),
    ("WHSH_MOVEMENT-Sand Swipe", "whoosh_areia", "movimento"),
    ("WHSH_MOVEMENT-Phase Sweeps", "whoosh_fase", "movimento"),
    ("DSGNMisc_MOVEMENT-Whoosh Sweep", "whoosh_sweep", "movimento"),
    ("DSGNMisc_MOVEMENT-Toon Fall", "queda", "movimento"),
    ("DSGNTonl_MOVEMENT-Retro Jump", "pulo", "movimento"),
    ("DSGNMisc_MOVEMENT-Retro Jump", "pulo_retro", "movimento"),
    ("DSGNMisc_MOVEMENT-Slow Motion Jump", "pulo_lento", "movimento"),
    ("DSGNImpt_EXPLOSION-Thud", "thud", "movimento"),
    # outros
    ("DSGNMisc_SKILL IMPACT-Glassy Sprites", "vidro", "outros"),
    ("DSGNSynth_BUFF-Mecha Lock In", "mecha_lock", "outros"),
]

# Sons 2: (arquivo, nome novo, grupo)
S2 = [
    ("01_chest_open_1.wav", "bau_abre", "cena"),
    ("01_chest_open_2.wav", "bau_abre_2", "cena"),
    ("02_chest_close_1.wav", "bau_fecha", "cena"),
    ("02_chest_close_2.wav", "bau_fecha_2", "cena"),
    ("03_crate_open_1.wav", "caixa_abre", "cena"),
    ("03_crate_open_2.wav", "caixa_abre_2", "cena"),
    ("04_sack_open_1.wav", "saco_abre", "cena"),
    ("04_sack_open_2.wav", "saco_abre_2", "cena"),
    ("05_door_open_1.mp3", "porta_abre", "cena"),
    ("05_door_open_2.mp3", "porta_abre_2", "cena"),
    ("06_door_close_1.mp3", "porta_fecha", "cena"),
    ("06_door_close_2.mp3", "porta_fecha_2", "cena"),
    ("16_human_walk_stone_1.wav", "passo_pedra", "mundo"),
    ("16_human_walk_stone_2.wav", "passo_pedra_2", "mundo"),
    ("16_human_walk_stone_3.wav", "passo_pedra_3", "mundo"),
    ("12_human_jump_1.wav", "pulo_pedra", "movimento"),
    ("12_human_jump_2.wav", "pulo_pedra_2", "movimento"),
    ("13_human_jump_land_1.wav", "pousa_pedra", "movimento"),
    ("13_human_jump_land_2.wav", "pousa_pedra_2", "movimento"),
    ("15_human_dash_1.wav", "corrida", "movimento"),
    ("15_human_dash_2.wav", "corrida_2", "movimento"),
    ("11_human_damage_1.wav", "dano", "luta"),
    ("11_human_damage_2.wav", "dano_2", "luta"),
    ("14_human_death_spin.wav", "morte", "luta"),
    ("26_sword_hit_1.wav", "espada_acerta", "luta"),
    ("26_sword_hit_2.wav", "espada_acerta_2", "luta"),
    ("26_sword_hit_3.wav", "espada_acerta_3", "luta"),
    ("27_sword_miss_1.wav", "espada_errou", "luta"),
    ("27_sword_miss_2.wav", "espada_errou_2", "luta"),
    ("27_sword_miss_3.wav", "espada_errou_3", "luta"),
    ("07_human_atk_sword_1.wav", "espada_ataque", "luta"),
    ("07_human_atk_sword_2.wav", "espada_ataque_2", "luta"),
    ("08_human_charge_1.wav", "investida", "luta"),
    ("08_human_charge_2.wav", "investida_2", "luta"),
    ("10_human_special_atk_1.wav", "golpe_especial", "luta"),
    ("10_human_special_atk_2.wav", "golpe_especial_2", "luta"),
    ("21_orc_damage_1.wav", "dano_orc", "luta"),
    ("21_orc_damage_2.wav", "dano_orc_2", "luta"),
    ("22_orc_jump_1.wav", "pulo_orc", "movimento"),
    ("22_orc_jump_2.wav", "pulo_orc_2", "movimento"),
    ("23_orc_jump_land.wav", "pousa_orc", "movimento"),
    ("25_orc_walk_stone_1.wav", "passo_orc", "mundo"),
    ("25_orc_walk_stone_2.wav", "passo_orc_2", "mundo"),
    ("25_orc_walk_stone_3.wav", "passo_orc_3", "mundo"),
    ("17_orc_atk_sword_1.wav", "espada_orc", "luta"),
    ("17_orc_atk_sword_2.wav", "espada_orc_2", "luta"),
    ("18_orc_charge.wav", "investida_orc", "luta"),
    ("20_orc_special_atk.wav", "golpe_especial_orc", "luta"),
]


def le_wav(path):
    with wave.open(path, "rb") as w:
        n = w.getnframes()
        ch = w.getnchannels()
        sr = w.getframerate()
        sw = w.getsampwidth()
        raw = w.readframes(n)
    if sw == 3:
        a = array.array("i")
        for i in range(0, len(raw), 3):
            v = raw[i] | (raw[i + 1] << 8) | (raw[i + 2] << 16)
            if v & 0x800000:
                v -= 0x1000000
            a.append(v)
        escala = 1.0 / 8388608.0
    else:
        a = array.array("h")
        a.frombytes(raw[: len(raw) // 2 * 2])
        escala = 1.0 / 32768.0
    return a, ch, sr, escala


def para_mono(a, ch):
    if ch == 1:
        return a
    return [(a[i] + a[i + 1]) // 2 for i in range(0, len(a) - ch + 1, ch)]


def resampling(a, sr, alvo):
    n = len(a)
    m = int(n * alvo / sr)
    out = []
    for i in range(m):
        x = i * sr / alvo
        i0 = int(x)
        f = x - i0
        out.append(a[i0] * (1 - f) + a[min(i0 + 1, n - 1)] * f)
    return out


def limites_de_silencio(a, sr, passo=0.01, limiar=0.06):
    blk = max(1, int(sr * passo))
    env = []
    for i in range(0, len(a), blk):
        seg = a[i:i + blk]
        env.append((sum(x * x for x in seg) / max(1, len(seg))) ** 0.5)
    mx = max(env) or 1.0
    k = 4
    suave = []
    for i in range(len(env)):
        s = env[max(0, i - k): i + k + 1]
        suave.append(sum(s) / len(s))
    ini = next((i for i, v in enumerate(suave) if v > mx * limiar), 0)
    fim = next((len(suave) - 1 - i for i, v in enumerate(reversed(suave)) if v > mx * limiar),
               len(suave) - 1)
    return ini * blk, (fim + 1) * blk


def grava_wav(path, a, sr):
    b = array.array("h", [max(-32768, min(32767, int(x))) for x in a])
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(b.tobytes())


def pega_blob(rel):
    """Le do disco se existir; senao, do git (origin/main). `rel` e caminho do repo."""
    disco = os.path.join(RAIZ, rel)
    if os.path.exists(disco):
        with open(disco, "rb") as f:
            return f.read()
    r = subprocess.run(["git", "show", "origin/main:" + rel],
                       capture_output=True, cwd=RAIZ)
    if r.returncode != 0 or len(r.stdout) < 1000:
        return None
    return r.stdout


def converte(nome, blob, destino):
    tmp = os.path.join("/tmp", "_som_entrada.wav")
    with open(tmp, "wb") as f:
        f.write(blob)
    a, ch, sr, escala = le_wav(tmp)
    m = para_mono(a, ch)
    r = resampling(m, sr, SR)
    ini, fim = limites_de_silencio(r, SR)
    ini = max(0, ini - int(SR * 0.02))
    fim = min(len(r), fim + int(SR * 0.02))
    trecho = r[ini:fim]
    if not trecho:
        return 0.0
    pico = max(abs(x) for x in trecho) * escala
    ganho = (0.9 / pico) if pico > 0 else 1.0
    ganho = min(ganho, 8.0)          # nao explosao em arquivo ruidoso
    out = [int(x * escala * ganho * 32767) for x in trecho]
    grava_wav(destino, out, SR)
    return len(out) / SR


def main():
    print("Sons que tocam no jogo estao em detetive/detetive/sounds/ (gerados).")
    print("As pastas 'Sons 1'/'Sons 2' (pacotes originais, ~3,9 GB) sao ignoradas")
    print("no Git; se faltar arquivo, baixe os pacotes e recrie as pastas.\n")
    os.makedirs(DEST, exist_ok=True)
    mapa = []
    for origem, nome, grupo in S1:
        base = "detetive/Sons 1/" + origem + "_HY_PC-001.wav"
        blob = pega_blob(base)
        if blob is None:
            print("FALTA", base)
            continue
        dur = converte(nome, blob, os.path.join(DEST, "snd_%s.wav" % nome))
        mapa.append((origem + "_HY_PC-001.wav", nome, grupo, dur))
    for arquivo, nome, grupo in S2:
        base = "detetive/Sons 2/" + arquivo
        blob = pega_blob(base)
        if blob is None:
            print("FALTA", base)
            continue
        if arquivo.endswith(".mp3"):
            with open(os.path.join(DEST, "snd_%s.mp3" % nome), "wb") as f:
                f.write(blob)
            mapa.append((arquivo, nome, grupo, -1))
        else:
            dur = converte(nome, blob, os.path.join(DEST, "snd_%s.wav" % nome))
            mapa.append((arquivo, nome, grupo, dur))

    with open(os.path.join(DEST, "LEIA.txt"), "w", encoding="utf-8") as f:
        f.write("Sons separados para o jogo (nome do recurso no GameMaker = snd_<nome>)\n")
        f.write("=" * 72 + "\n\n")
        atual = None
        for origem, nome, grupo, dur in mapa:
            if grupo != atual:
                atual = grupo
                f.write("\n[%s]\n" % grupo)
            d = ("%.2fs" % dur) if dur >= 0 else "mp3"
            f.write("  %-34s -> snd_%-22s %s\n" % (origem, nome, d))
    total = sum(os.path.getsize(os.path.join(DEST, x)) for x in os.listdir(DEST))
    print("%d sons, %.0f KB em %s" % (len(mapa), total / 1024.0, DEST))


if __name__ == "__main__":
    main()
