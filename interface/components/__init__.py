from nicegui import ui

def build_layout():
    with ui.header().classes('bg-grey'):
        ui.label("Industrial Simulation")
        ui.link("Home Page", '/')
        ui.link('Bank Page !','bank-sim')