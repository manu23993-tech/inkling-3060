# Perché funziona: gli esperti giusti in VRAM

## Il problema
Il file IQ4_XS di Inkling 2 Mini, con il proiettore per le immagini, non entra in 12 GB.
Qualcosa deve andare in RAM, e in un modello MoE **cosa** va in RAM decide tutta la velocità.

La divisione classica di llama.cpp (`-ngl N`, cioè "i primi N strati sulla GPU, il resto sulla
CPU") manda in RAM strati interi, attenzione compresa. Il risultato sulla 3060 è ~9 tok/s.

## Com'è fatto Inkling 2 Mini
- MoE da ~26B parametri, ~3,4B attivi per token.
- 24 strati di pesi, ma è un modello **a ciclo**: gli strati **6-17** vengono eseguiti
  **tre volte** per ogni token. In pratica ogni token attraversa 48 strati.

Conseguenza: gli esperti degli strati 6-17 vengono letti tre volte più spesso degli altri.
Se stanno in RAM, si paga la lentezza della RAM tre volte per token.

## La disposizione
```
-ngl 99                                         # tutto sulla GPU...
-ot "blk\.([0-4]|19|2[0-3])\.ffn_.*_exps\.=CPU"  # ...tranne gli esperti degli strati esterni
```
- `-ngl 99`: attenzione, router, embedding e tutto ciò che non è "esperto" stanno in VRAM.
- `-ot ...=CPU`: solo i tensori degli **esperti** (`ffn_*_exps`) degli strati 0-4 e 19-23 vanno
  in RAM. Il nucleo del ciclo (6-17) resta tutto in VRAM.

Gli strati 5, 18 e 19 sono la zona di regolazione: spostarne uno in più sulla GPU guadagna poco
(~4%) ma consuma VRAM. Lo script `script/prova-disposizioni.sh` prova le varianti e sceglie.

| Esperti su CPU | VRAM libera (contesto 32K) | Scrittura | Esito |
|---|---|---|---|
| strati 0-3, 20-23 (8) | ~38 MiB | — | parte, ma margine troppo basso: scartato |
| strati 0-3, 19-23 (9) | ~560 MiB | ~27,5 tok/s | ok |
| strati 0-4, 19-23 (10) | — | ~26,5 tok/s | ok, configurazione usata con contesto 64K |

## Attenzione al proiettore delle immagini
Il `mmproj` occupa VRAM. Se non ti servono le immagini puoi toglierlo e spostare sulla GPU
uno strato di esperti in più. Se ti servono, tienilo: con questa configurazione ci sta.
