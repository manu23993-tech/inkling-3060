# Il costo nascosto: il ragionamento

I token al secondo non sono tutto. Inkling 2 Mini **ragiona prima di rispondere**, e a lungo:
per una richiesta banale come "accendi la luce della cucina, rispondi solo: Fatto" abbiamo
misurato **~3.900 caratteri di ragionamento e ~36 secondi** di attesa.

## La leva: `reasoning_effort`
Il template di chat di Inkling accetta un parametro `reasoning_effort` (un numero tra 0 e 0,99
oppure un nome come `low`), passato in `chat_template_kwargs`:

```json
{"messages": [...], "chat_template_kwargs": {"reasoning_effort": "low"}}
```

| | Ragionamento | Tempo |
|---|---|---|
| Predefinito | ~3.900 caratteri | ~36 s |
| `reasoning_effort: low` | ~940 caratteri | ~8,6 s |

Non si spegne del tutto, ma si taglia di circa tre quarti.

## Il proxy
Molti client (per esempio l'integrazione OpenAI di Home Assistant) non permettono di aggiungere
campi alla richiesta. Il proxy in `proxy-ragionamento/` si mette davanti a llama-server e
aggiunge `reasoning_effort` a ogni richiesta `chat/completions` che passa da lui.

Così hai **due ingressi allo stesso modello**, senza caricarlo due volte:
- `:8080` diretto, ragionamento pieno, per le domande difficili;
- `:8092` dal proxy, ragionamento ridotto, per le richieste che devono essere rapide
  (assistente vocale, comandi).

Il proxy è stdlib Python puro (nessuna dipendenza), passa lo streaming e l'autenticazione.
