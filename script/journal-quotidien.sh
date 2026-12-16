#!/usr/bin/env bash
# Journal du matin : télécharge les données, laisse l'agent écrire contenu.js, rend l'A5,
# envoie le PDF sur la reMarkable. Un échec à n'importe quelle étape notifie et s'arrête.
set -uo pipefail

export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/bus}"
export CHROMIUM="$(command -v chromium)"

GEN="${JOURNAL_GEN:-$HOME/Documents/Journal/generateur}"
OUT="${JOURNAL_OUT:-$HOME/Documents/Journal}"
REMOTE="${JOURNAL_REMOTE_DIR:-5 Journal}"
PROMPT="${JOURNAL_PROMPT:?JOURNAL_PROMPT manquant}"
TODAY=$(date +%F)
TITRE="$TODAY - Le Drummond quotidien"
LOG="$GEN/journal-$TODAY.log"
UA='Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/145 Safari/537.36'
METEO='https://api.open-meteo.com/v1/forecast?latitude=45.8833&longitude=-72.4833&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,wind_direction_10m&hourly=temperature_2m,precipitation_probability,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,sunrise,sunset&timezone=America%2FToronto&forecast_days=5'

notify() {
	notify-send -a "journal quotidien" -u "$1" -i "$2" "$3" "$4" || echo "notify-send a échoué"
}

fail() {
	echo "== ÉCHEC: $1"
	notify critical dialog-error "Journal du $TODAY — échec" "$1. Détail : journalctl --user -u journal-quotidien, et $LOG"
	exit 1
}

cd "$GEN" || exit 1
: >"$LOG"

echo "== météo" >>"$LOG"
curl -sS --max-time 40 "$METEO" -o meteo.json >>"$LOG" 2>&1 || fail "météo injoignable (open-meteo)"

DEBUT=$(date -d '-400 days' +%F)
for t in TSLA SPCX ANT; do
	echo "== cotations $t" >>"$LOG"
	curl -sS --max-time 40 -A "$UA" -H 'Accept: application/json' \
		"https://api.nasdaq.com/api/quote/$t/chart?assetclass=stocks&fromdate=$DEBUT&todate=$TODAY" \
		-o "$t.json" >>"$LOG" 2>&1 || fail "cotations $t injoignables (nasdaq)"
	sleep 2
done

echo "== normalisation" >>"$LOG"
node prep.js >>"$LOG" 2>&1 || fail "prep.js a échoué (données incomplètes ?)"

echo "== rédaction" >>"$LOG"
timeout 1800 hermes -z "$(cat "$PROMPT")" >>"$LOG" 2>&1 || fail "la rédaction de contenu.js a échoué ou dépassé 30 min"

echo "== rendu A5" >>"$LOG"
node fit.js >>"$LOG" 2>&1 || fail "le journal ne tient pas sur cinq pages A5"

cp journal.pdf "$OUT/$TITRE.pdf" || fail "copie du PDF impossible"

echo "== envoi vers « $REMOTE »" >>"$LOG"
rmapi mkdir "/$REMOTE" >>"$LOG" 2>&1
# --content-only remplace le contenu d'un document du même nom (les annotations survivent) ;
# s'il n'existe pas encore, on retombe sur un envoi neuf.
rmapi put --content-only "$OUT/$TITRE.pdf" "/$REMOTE" >>"$LOG" 2>&1 ||
	rmapi put "$OUT/$TITRE.pdf" "/$REMOTE" >>"$LOG" 2>&1 ||
	fail "envoi rmapi refusé (session expirée ?)"

notify normal x-office-document "Journal du $TODAY prêt" "Cinq pages A5 dans la reMarkable, dossier « $REMOTE »."
echo "== terminé"
