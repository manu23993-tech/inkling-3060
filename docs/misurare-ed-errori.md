# Misurare bene ed errori da evitare

## Come misurare
- Usa `script/bench.sh`: prompt di ~2.000 token, 200 token generati, 3 prove, `cache_prompt: false`.
- **Riscalda** il modello prima (la prima richiesta dopo l'avvio è sempre più lenta).
- **Ferma tutto ciò che usa il modello** durante le misure (agenti, lavori in background):
  con un solo slot, ogni richiesta altrui falsa i numeri.
- Misura più volte: le differenze sotto il 5% sono rumore.

## Errori che abbiamo fatto (così non li fai tu)
1. **Locale italiano negli script**: `awk` e `printf` usano la virgola nei decimali e i numeri
   escono storpiati o i confronti falliscono. Metti `export LC_ALL=C` in cima.
2. **Porte già occupate**: prima di avviare un servizio, `ss -ltnp | grep :PORTA`. Una porta
   occupata da un altro container fa fallire l'avvio in modi poco chiari (risposte 404, "couldn't bind").
3. **Contesto sotto 64K**: gli agenti che richiedono 64K smettono di rispondere, con l'errore
   solo nei loro log.
4. **VRAM al limite**: lascia almeno ~250 MiB liberi, controllando con
   `nvidia-smi --query-gpu=memory.free --format=csv`.
5. **Confronti falsati**: confronta configurazioni misurate **nello stesso modo** e nelle stesse
   condizioni; un numero preso con un metodo diverso non è confrontabile.
6. **Modifiche senza ripristino**: fai sempre un backup del compose e, negli script, un `trap`
   che rimetta la configurazione funzionante se qualcosa va storto.
