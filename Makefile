PY ?= python3

.PHONY: install test test-local lint

install:
	$(PY) -m venv .venv
	.venv/bin/python -m pip install --upgrade pip
	.venv/bin/python -m pip install -r requirements.txt

test:
	tests/smoke.sh --confirm

test-local:
	tests/local.sh

lint:
	shellcheck bin/*.sh lib/*.sh tests/*.sh