PYTHON ?= python3.13
VENV := .venv
BIN := $(VENV)/bin
SERVICES := bash scripts/orchid-services.sh

.PHONY: install run service-install start stop restart deploy status uninstall

install:
	$(PYTHON) -m venv $(VENV)
	$(BIN)/pip install -U pip
	$(BIN)/pip install -r requirements.txt

run:
	$(BIN)/python main.py

service-install:
	$(SERVICES) install

start:
	$(SERVICES) start

stop:
	$(SERVICES) stop

restart:
	$(SERVICES) restart

deploy:
	$(SERVICES) deploy

status:
	$(SERVICES) status

uninstall:
	$(SERVICES) uninstall
