#!/bin/bash
# Misura lettura (prefill) e scrittura (decode) di llama-server. Uso: ./bench.sh [URL] [CHIAVE]
# LC_ALL=C evita che la virgola decimale (sistemi in italiano) rompa i numeri.
export LC_ALL=C
URL=${1:-http://127.0.0.1:8080}; KEY=${2:-$LLAMA_API_KEY}
P=$(python3 -c "print('Riassumi questo testo. ' + 'Torino è una città del nord Italia con una lunga storia industriale e culturale. '*120)")
echo "Riscaldamento..."; curl -s -m 300 -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' $URL/completion -d '{"prompt":"Ciao","n_predict":16}' >/dev/null
for i in 1 2 3; do
  curl -s -m 300 -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' $URL/completion \
    -d "$(python3 -c "import json,sys;print(json.dumps({'prompt':sys.argv[1],'n_predict':200,'cache_prompt':False}))" "$P")" \
  | python3 -c "import json,sys;t=json.load(sys.stdin)['timings'];print(f\"prova $i: legge {t['prompt_per_second']:.0f} tok/s ({t['prompt_n']} token) | scrive {t['predicted_per_second']:.1f} tok/s\")"
done
