# Industrial Simulation

A Python development environment for an industrial simulation platform. The project is set up to support future simulations of manufacturing facilities, warehouses, amusement parks, workplaces, and other operational environments.

The simulation engine itself is not included. This repository currently provides project structure, dependencies, a NiceGUI frontend shell, and SQLite initialization.

## Technology stack

- Python 3.13+
- NiceGUI — browser-based frontend
- NumPy — numerical and mathematical support
- Matplotlib — data visualization
- SQLite via Python's built-in `sqlite3` module — persistent storage

## Environment setup

Python 3.13 or newer is required.

```bash
python3.13 -m venv .venv
source .venv/bin/activate
```

## Dependency installation

```bash
pip install -r requirements.txt
```

## Application startup

```bash
python main.py
```

The application is available at [http://127.0.0.1:8080](http://127.0.0.1:8080).
