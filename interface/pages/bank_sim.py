from nicegui import ui
from interface.components.ui_layout import build_layout

def build_bank_page():
    build_layout()
    with ui.column().classes("w-full p-4"):
        ui.label("This is where we will create the Bank Teller Sim")
        ui.label("No simulation is currently running.")

    ui.link("Home Page", '/')