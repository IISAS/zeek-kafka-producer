# zeek-kafka-producer

Reads [Zeek](https://zeek.org/) network monitoring log files and streams them as JSON messages to a Kafka topic over SSL/TLS.

## Prerequisites

- [pyenv](https://github.com/pyenv/pyenv) with Python 3.11
- Zeek running on the log server and producing log files
- Kafka cluster up and running
- SSL/TLS certificates for connecting to the Kafka broker

## Setup

**1. Create the Python environment and install dependencies:**

```bash
bash init-py-env.sh
```

**2. Create the log output directory:**

```bash
mkdir -p logs
```

**3. Configure the environment:**

```bash
cp .env.template .env
```

Edit `.env` to match your deployment:

| Variable | Example | Description |
|---|---|---|
| `BOOTSTRAP_SERVERS` | `127.0.0.1:9093` | Kafka broker address (`HOST:PORT`) |
| `CACERT` | `cacert.pem` | CA certificate file |
| `CERT` | `cert.pem` | Client certificate file |
| `KEY` | `key.pem` | Client private key file |
| `TOPIC` | `zeek` | Kafka topic to publish to |
| `LOGS_DIR` | `/mnt/data/zeek/logs/current` | Directory containing Zeek `.log` files |
| `PROTOCOLS` | `('conn' 'dns' 'http' 'ssl')` | Log types to produce |

Place the TLS certificate files (`cacert.pem`, `cert.pem`, `key.pem`) in the project directory or set the variables to their absolute paths.

A `.env-global` file can be used to override `.env` values (useful for machine-wide configuration).

## Running

```bash
nohup ./producer.sh &
```

`producer.sh` validates that all required variables are set and that certificate files and `LOGS_DIR` exist before starting. It then spawns one `producer.py` process per entry in `PROTOCOLS`, all running concurrently. Sending SIGINT or SIGTERM kills the entire process group.

Logs are written to `logs/producer.log`.

## How it works

### `producer.sh`

For each protocol, the script:

1. Waits until `$LOGS_DIR/<protocol>.log` is readable.
2. Extracts the column header from line 7 of the log file (`#fields` line).
3. Pipes `tail -F` output (starting at line 9) into `producer.py`.

### `producer.py`

Reads tab-delimited Zeek log lines from stdin and publishes each as a JSON object to Kafka.

- Lines starting with `#` and empty lines are skipped.
- Fields are mapped to column names from `--header`.
- `ts_end` is computed as `(ts + duration) * 1000` (milliseconds). If `duration` is absent or unparseable, it defaults to `0.0`.
- Messages are keyed by `--key` for Kafka partition routing.
