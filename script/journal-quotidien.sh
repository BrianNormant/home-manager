#!/usr/bin/env bash
# Journal du matin : cinq agents, puis un rendu et un envoi qui ne dépendent que de scripts.
# agrégateur -> données -> trois journalistes -> directeur -> PDF -> reMarkable.
set -uo pipefail

export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/bus}"
export CHROMIUM="$(command -v chromium)"

GEN="${JOURNAL_GEN:-$HOME/Documents/Journal/generateur}"
OUT="${JOURNAL_OUT:-$HOME/Documents/Journal}"
REMOTE="${JOURNAL_REMOTE_DIR:-5 Journal}"
TODAY=$(date +%F)
# le modèle par défaut de la machine change sans prévenir (Qwen4 dépassait les délais) :
# la rédaction est épinglée ici, pas héritée de ~/.hermes/config.yaml
JOURNAL_MODEL="${JOURNAL_MODEL:-deepseek/deepseek-v4.1-flash-1017}"
JOURNAL_PROVIDER="${JOURNAL_PROVIDER:-openrouter}"
TITRE="$TODAY - Le Drummond quotidien"
LOG="$GEN/journal-$TODAY.log"

notify() {
	notify-send -a "journal quotidien" -u "$1" -i "$2" "$3" "$4" || echo "notify-send a échoué"
}

fail() {
	echo "== ÉCHEC: $1"
	notify critical dialog-error "Journal du $TODAY — échec" "$1. Détail : journalctl --user -u journal-quotidien, et $LOG"
	exit 1
}

# un agent = une invitation à raisonner, plafonnée ; sa sortie reste dans le log
agent() {
	local nom="$1" prompt="$2" limite="$3"
	echo "== agent $nom $(date +%H:%M:%S) — limite ${limite}s"
	timeout "$limite" hermes -m "$JOURNAL_MODEL" --provider "$JOURNAL_PROVIDER" -z "$prompt" ||
		fail "l'agent « $nom » a échoué ou dépassé son temps ($JOURNAL_MODEL)"
}

cd "$GEN" || exit 1
: >"$LOG"
# le fichier reste la trace du matin ; stdout alimente journalctl --user -u journal-quotidien -f
exec > >(tee -a "$LOG") 2>&1
# laisse à tee le temps d'écrire les dernières lignes avant que systemd ne coupe
trap 'sleep 0.3' EXIT
echo "== journal du $(date '+%F %H:%M') — $JOURNAL_MODEL via $JOURNAL_PROVIDER"

# ---------- 1. secrétaire : lit la tablette, met à jour directives.md et agreg.json ----------
agent agregateur "$(cat "${JOURNAL_PROMPT_AGREG:?}")" 600

# ---------- 2. données dures, scripts purs ----------
echo "== données"
METEO="https://api.open-meteo.com/v1/forecast?latitude=$(jq -r .latitude agreg.json)&longitude=$(jq -r .longitude agreg.json)"
METEO="$METEO&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,wind_direction_10m&hourly=temperature_2m,precipitation_probability,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,sunrise,sunset&timezone=America%2FToronto&forecast_days=5"
# une source absente laisse son fichier absent : prep.js le consigne et le journal sort dégradé
rm -f meteo.json
node "$JOURNAL_FETCH_JSON" "$METEO" meteo.json || { rm -f meteo.json; echo "météo injoignable, section indisponible"; }

DEBUT=$(date -d '-400 days' +%F)
for sym in $(jq -r '.tickers[].sym' agreg.json); do
	rm -f "$sym.json"
	node "$JOURNAL_FETCH_JSON" "https://api.nasdaq.com/api/quote/$sym/chart?assetclass=stocks&fromdate=$DEBUT&todate=$TODAY" "$sym.json" || { rm -f "$sym.json"; echo "cotations $sym injoignables"; }
	sleep 2
done

node sujetaleatoire.js || fail "aucun sujet Wikipédia retenu"
node prep.js || fail "prep.js a échoué (données incomplètes ?)"

# ---------- 3. les trois journalistes ----------
# plafond relevé à 25 min : l'agent « nouvelles » a été tué à 898,8 s en pleine recherche
# (10 appels modèle, aucun fragment écrit) — le rendu complet tient dans la garde-fou systemd
agent nouvelles "$(cat "${JOURNAL_PROMPT_NOUVELLES:?}")" 1500
agent finance "$(cat "${JOURNAL_PROMPT_FINANCE:?}")" 600
agent sujet "$(cat "${JOURNAL_PROMPT_SUJET:?}")" 600

# ---------- 4. directeur : vérifie, cale la page, écrit le carnet ----------
agent directeur "$(cat "${JOURNAL_PROMPT_DIRECTEUR:?}")" 900

# ---------- 5. rendu et envoi ----------
echo "== rendu final"
node verif.js || fail "les fragments ne sont pas conformes après le directeur"
node fit.js || fail "le journal ne tient pas sur sept pages A5"

cp journal.pdf "$OUT/$TITRE.pdf" || fail "copie du PDF impossible"

echo "== envoi vers « $REMOTE »"
rmapi mkdir "/$REMOTE"
# --content-only remplace le contenu d'un document du même nom (les annotations survivent)
rmapi put --content-only "$OUT/$TITRE.pdf" "/$REMOTE" ||
	rmapi put "$OUT/$TITRE.pdf" "/$REMOTE" ||
	fail "envoi rmapi refusé (session expirée ?)"

notify normal x-office-document "Journal du $TODAY prêt" "Sept pages A5 dans la reMarkable, dossier « $REMOTE »."
echo "== terminé"
