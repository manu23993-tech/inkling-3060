# Inkling 2 Mini su una RTX 3060 12 GB

> **TL;DR (EN):** How we run Thinking Machines' *Inkling 2 Mini* (26B looped MoE, IQ4_XS + vision)
> on a single **RTX 3060 12 GB** with stock llama.cpp at **~26-28 tok/s decode and ~470 tok/s prefill**,
> instead of the ~9 tok/s you get with a plain layer split — plus a tiny proxy that cuts reasoning
> latency for voice requests from ~36 s to ~9 s. Docs in Italian.

Guida pratica, con tutti i comandi, per far girare **Inkling 2 Mini** in locale su hardware
modesto: una sola RTX 3060 12 GB, una CPU di fascia media e poca RAM. Niente fork esotici:
**llama.cpp ufficiale**, una riga di configurazione giusta e qualche accorgimento.

## Risultato

| Configurazione | Lettura prompt | Scrittura |
|---|---|---|
| llama.cpp con divisione "a strati" (`-ngl` parziale), misurata da altri utenti sulla stessa scheda | ~320-380 tok/s | **~9 tok/s** |
| **Questa configurazione** | **~470 tok/s** | **~26-28 tok/s** |

Misure con prompt di ~2.000 token e 200 token generati, media di 3 prove a modello caldo.

## L'idea in una riga

```
-ngl 99 -ot "blk\.([0-4]|19|2[0-3])\.ffn_.*_exps\.=CPU"
```

Inkling 2 Mini ha 24 strati, ma i **12 centrali (6-17) vengono eseguiti tre volte per ogni
token**. I loro esperti sono quindi i più usati in assoluto e devono stare in **VRAM**.
Gli esperti degli strati esterni, usati una volta sola, vanno in **RAM**. Tutto il resto
(attenzione, router, embedding) resta sulla GPU. Spiegazione completa in
[docs/perche-funziona.md](docs/perche-funziona.md).

## Contenuto

| Percorso | Cosa c'è |
|---|---|
| `llama-server/docker-compose.yml` | la configurazione finale, commentata |
| `proxy-ragionamento/` | proxy che riduce il ragionamento per le richieste che devono essere rapide |
| `script/bench.sh` | misura lettura e scrittura (3 prove, modello caldo) |
| `script/prova-disposizioni.sh` | prova varie disposizioni degli esperti e tiene la migliore, con ripristino automatico |
| `docs/` | perché funziona, ogni opzione spiegata, il ragionamento, gli errori da evitare |

## Avvio

```bash
cp .env.example .env                       # IP, cartella dei modelli, chiave API
cd llama-server && docker compose --env-file ../.env up -d
cd ../script && LLAMA_API_KEY=... ./bench.sh http://<IP>:8080
```

File del modello: GGUF **IQ4_XS** di Inkling 2 Mini e il proiettore per le immagini (`mmproj`).
Scarica i file da fonti affidabili (ggml-org, Unsloth) e usa una build di llama.cpp recente.

## Documentazione

1. [Perché funziona: gli esperti giusti in VRAM](docs/perche-funziona.md)
2. [Tutte le opzioni spiegate](docs/opzioni.md)
3. [Il costo nascosto: il ragionamento](docs/ragionamento.md)
4. [Misurare bene ed errori da evitare](docs/misurare-ed-errori.md)

## Hardware di riferimento

| | |
|---|---|
| GPU | NVIDIA RTX 3060 12 GB (driver 620, CUDA 13) |
| CPU | AMD Ryzen 5 5500 (6 core, `-t 6`) |
| RAM | VM Docker su Proxmox con ~17 GB; llama-server ne usa ~6 per gli esperti in RAM |
| Disco | NVMe per il sistema, modello su SSD (viene caricato in RAM all'avvio) |

## Licenza

MIT per i file di questo repository. Il modello Inkling 2 Mini ha la sua licenza.
