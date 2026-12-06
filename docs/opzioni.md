# Tutte le opzioni spiegate

| Opzione | Perché |
|---|---|
| `-m ...IQ4_XS.gguf` | quantizzazione a ~4 bit: buon compromesso tra qualità (~95-96% di concordanza col modello pieno) e dimensione |
| `--mmproj ...f16.gguf` | lettura delle immagini |
| `-ngl 99` | tutti gli strati sulla GPU... |
| `-ot "blk\.([0-4]\|19\|2[0-3])\.ffn_.*_exps\.=CPU"` | ...tranne gli esperti degli strati esterni (vedi [perche-funziona.md](perche-funziona.md)) |
| `-t 6` | un thread per core fisico per la parte che gira sulla CPU |
| `-c 65536` | contesto da 64K. Molti agenti (es. Hermes Agent) **rifiutano** modelli sotto 64K |
| `-fa on` | flash attention: meno memoria e più velocità |
| `--cache-type-k q8_0 --cache-type-v q8_0` | cache del contesto a 8 bit: circa metà della memoria, perdita trascurabile |
| `-np 1` | un solo slot: ogni slot in più riserva memoria e divide il contesto |
| `-n 16384` | tetto ai token generati: Inkling ragiona a lungo e può andare in loop |
| `--jinja` | usa il template di chat del modello (necessario per strumenti e ragionamento) |
| `--reasoning-format deepseek` | restituisce il ragionamento separato dalla risposta (`reasoning_content`) |
| `--temp 1.0 --top-p 1.0 --min-p 0.0` | campionamento consigliato per Inkling |
| `--api-key` | il server è in LAN: sempre con chiave |

## Cosa abbiamo provato e lasciato perdere
- **Contesto a 32K** per liberare VRAM: guadagno di velocità trascurabile, e l'agente che usava
  il modello ha smesso di funzionare. Tornati a 64K.
- **Più strati di esperti in GPU** fino a lasciare pochi MiB liberi: instabile.
