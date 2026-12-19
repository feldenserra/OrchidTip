from nicegui import ui
from interface.components.ui_layout import build_layout

def build_index_page():
    build_layout()
    with ui.column().classes("w-full p-4"):
        ui.label("Simulation Workspace !")
        ui.label("No simulation is currently running.")

    ui.link('Bank Page !','bank-sim')
