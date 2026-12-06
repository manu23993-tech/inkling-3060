#!/bin/bash
# Prova diverse disposizioni degli esperti (-ot) e tiene la più veloce che lascia margine in VRAM.
# Ripristina da solo il compose originale se nessuna parte. Uso: ./prova-disposizioni.sh /percorso/llama-server
export LC_ALL=C
D=${1:-.}; CF=$D/docker-compose.yml; API=${URL:-http://127.0.0.1:8080}; KEY=${LLAMA_API_KEY:-}
ORIG='([0-4]|19|2[0-3])'
CAND=('([0-3]|2[0-3])' '([0-3]|19|2[0-3])' "$ORIG")   # 8, 9, 10 strati di esperti su CPU
MARGINE=250                                             # MiB di VRAM da lasciare liberi
T=$(date +%F_%H-%M-%S); cp "$CF" "$CF.bak-$T"; echo "Backup: $CF.bak-$T"
attendi(){ for i in $(seq 1 60); do curl -s -m 3 $API/health | grep -q '"ok"' && return 0; sleep 5; done; return 1; }
scrive(){ curl -s -m 120 -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' $API/completion \
  -d '{"prompt":"Scrivi un breve paragrafo sulla storia di Torino.","n_predict":200,"cache_prompt":false}' \
  | python3 -c "import json,sys;print(round(json.load(sys.stdin)['timings']['predicted_per_second'],1))" 2>/dev/null || echo 0; }
MIGLIORE=""; MV=0
for C in "${CAND[@]}"; do
  python3 - "$CF.bak-$T" "$CF" "$ORIG" "$C" <<'PY'
import sys; s,d,o,n=sys.argv[1:]; open(d,'w').write(open(s).read().replace(o,n))
PY
  (cd $D && docker compose up -d --force-recreate >/dev/null 2>&1)
  if attendi; then
    LIB=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits | head -1); scrive >/dev/null; V=$(scrive)
    echo "esperti su CPU $C → VRAM libera $LIB MiB, scrive $V tok/s"
    if [ "$LIB" -ge $MARGINE ] && awk "BEGIN{exit !($V > $MV)}"; then MIGLIORE=$C; MV=$V; fi
  else echo "esperti su CPU $C → non parte (VRAM insufficiente)"; fi
done
if [ -n "$MIGLIORE" ]; then
  python3 - "$CF.bak-$T" "$CF" "$ORIG" "$MIGLIORE" <<'PY'
import sys; s,d,o,n=sys.argv[1:]; open(d,'w').write(open(s).read().replace(o,n))
PY
  echo "Scelta: $MIGLIORE ($MV tok/s)"
else cp "$CF.bak-$T" "$CF"; echo "Nessuna configurazione valida: ripristinato l'originale"; fi
(cd $D && docker compose up -d --force-recreate >/dev/null 2>&1); attendi && echo "llama-server pronto"
