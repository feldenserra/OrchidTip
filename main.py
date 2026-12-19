"""Application entry point for the industrial simulation environment."""

from nicegui import ui

from persistence.database import initialize_database


def build_interface() -> None:
    with ui.header():
        ui.label("Industrial Simulation")

    with ui.column().classes("w-full p-4"):
        ui.label("Simulation Workspace")
        ui.label("No simulation is currently running.")


if __name__ in {"__main__", "__mp_main__"}:
    initialize_database()
    build_interface()
    ui.run(host="127.0.0.1", port=8080, reload=True, title="Industrial Simulation")
