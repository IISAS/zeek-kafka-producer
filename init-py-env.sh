#!/usr/bin/env bash
pyenv virtualenv 3.11 zeek-kafka-producer
echo "zeek-kafka-producer" > .python-version
pip install --upgrade pip
pip install -r requirements.txt
