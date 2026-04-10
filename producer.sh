#!/usr/bin/env bash

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
cd ${SCRIPT_DIR}

. ./envars.sh

required_vars=(BOOTSTRAP_SERVERS CACERT CERT KEY LOGS_DIR PROTOCOLS TOPIC)
missing=()
for var in "${required_vars[@]}"; do
    if [[ -z "${!var+x}" ]] || [[ -z "${!var}" ]]; then
        missing+=("$var")
    fi
done
if [[ ${#missing[@]} -gt 0 ]]; then
    echo "❌  Missing required environment variables: ${missing[*]}" >&2
    exit 1
fi

missing_paths=()
[[ ! -f "${CACERT}"   ]] && missing_paths+=("CACERT=${CACERT}")
[[ ! -f "${CERT}"     ]] && missing_paths+=("CERT=${CERT}")
[[ ! -f "${KEY}"      ]] && missing_paths+=("KEY=${KEY}")
[[ ! -d "${LOGS_DIR}" ]] && missing_paths+=("LOGS_DIR=${LOGS_DIR}")
if [[ ${#missing_paths[@]} -gt 0 ]]; then
    echo "❌  Paths not found: ${missing_paths[*]}" >&2
    exit 1
fi

echo "🛈  BOOTSTRAP_SERVERS: ${BOOTSTRAP_SERVERS}"
echo "🛈  CACERT:            ${CACERT}"
echo "🛈  CERT:              ${CERT}"
echo "🛈  KEY:               ${KEY}"
echo "🛈  LOGS_DIR:          ${LOGS_DIR}"
echo "🛈  PROTOCOLS:         ${PROTOCOLS[@]}"
echo "🛈  TOPIC:             ${TOPIC}"


function producer {
	local key=$1
  local channel=$2
	local file="${LOGS_DIR}/$key.log"

	# Wait until file exists and is readable
   	while [[ ! -r "$file" ]]; do
        	echo "Waiting for $file ..."
        	sleep 5
    	done

	local header
	header=$(sed '7q;d' "$file" | sed -E 's/#fields\t//g' | sed -E 's/\t/ /g')

	tail -n +9 -F "$file" | \
	 ./producer.py \
	 --bootstrap-servers $BOOTSTRAP_SERVERS \
	 --ssl-ca-location ${CACERT} \
	 --ssl-certificate-location ${CERT} \
	 --ssl-key-location ${KEY} \
	 --header $header \
	 --channel ${channel} \
	 --key $key
}

for protocol in "${PROTOCOLS[@]}"
do
	producer ${protocol} ${TOPIC} &
done

trap "trap - SIGTERM && kill -- -$$" SIGINT SIGTERM EXIT
wait
