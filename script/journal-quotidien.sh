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
TITRE="$TODAY - Le Drummond quotidien"
LOG="$GEN/journal-$TODAY.log"
UA='Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/145 Safari/537.36'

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
	echo "== agent $nom" >>"$LOG"
	timeout "$limite" hermes -z "$prompt" >>"$LOG" 2>&1 || fail "l'agent « $nom » a échoué ou dépassé son temps"
}

cd "$GEN" || exit 1
: >"$LOG"

# ---------- 1. secrétaire : lit la tablette, met à jour directives.md et agreg.json ----------
agent agregateur "$(cat "${JOURNAL_PROMPT_AGREG:?}")" 600

# ---------- 2. données dures, scripts purs ----------
echo "== données" >>"$LOG"
METEO="https://api.open-meteo.com/v1/forecast?latitude=$(jq -r .latitude agreg.json)&longitude=$(jq -r .longitude agreg.json)"
METEO="$METEO&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m,wind_direction_10m&hourly=temperature_2m,precipitation_probability,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,sunrise,sunset&timezone=America%2FToronto&forecast_days=5"
# une source absente laisse son fichier absent : prep.js le consigne et le journal sort dégradé
rm -f meteo.json
curl -sS --retry 2 --retry-delay 5 --max-time 45 "$METEO" -o meteo.json >>"$LOG" 2>&1 || { rm -f meteo.json; echo "météo injoignable, section indisponible" >>"$LOG"; }

DEBUT=$(date -d '-400 days' +%F)
for sym in $(jq -r '.tickers[].sym' agreg.json); do
	rm -f "$sym.json"
	curl -sS --retry 2 --retry-delay 5 --http1.1 --max-time 45 -A "$UA" -H 'Accept: application/json' \
		"https://api.nasdaq.com/api/quote/$sym/chart?assetclass=stocks&fromdate=$DEBUT&todate=$TODAY" \
		-o "$sym.json" >>"$LOG" 2>&1 || { rm -f "$sym.json"; echo "cotations $sym injoignables" >>"$LOG"; }
	sleep 2
done

node sujetaleatoire.js >>"$LOG" 2>&1 || fail "aucun sujet Wikipédia retenu"
node prep.js >>"$LOG" 2>&1 || fail "prep.js a échoué (données incomplètes ?)"

# ---------- 3. les trois journalistes ----------
agent nouvelles "$(cat "${JOURNAL_PROMPT_NOUVELLES:?}")" 900
agent finance "$(cat "${JOURNAL_PROMPT_FINANCE:?}")" 600
agent sujet "$(cat "${JOURNAL_PROMPT_SUJET:?}")" 600

# ---------- 4. directeur : vérifie, cale la page, écrit le carnet ----------
agent directeur "$(cat "${JOURNAL_PROMPT_DIRECTEUR:?}")" 900

# ---------- 5. rendu et envoi ----------
echo "== rendu final" >>"$LOG"
node verif.js >>"$LOG" 2>&1 || fail "les fragments ne sont pas conformes après le directeur"
node fit.js >>"$LOG" 2>&1 || fail "le journal ne tient pas sur sept pages A5"

cp journal.pdf "$OUT/$TITRE.pdf" || fail "copie du PDF impossible"

echo "== envoi vers « $REMOTE »" >>"$LOG"
rmapi mkdir "/$REMOTE" >>"$LOG" 2>&1
# --content-only remplace le contenu d'un document du même nom (les annotations survivent)
rmapi put --content-only "$OUT/$TITRE.pdf" "/$REMOTE" >>"$LOG" 2>&1 ||
	rmapi put "$OUT/$TITRE.pdf" "/$REMOTE" >>"$LOG" 2>&1 ||
	fail "envoi rmapi refusé (session expirée ?)"

notify normal x-office-document "Journal du $TODAY prêt" "Sept pages A5 dans la reMarkable, dossier « $REMOTE »."
echo "== terminé"
