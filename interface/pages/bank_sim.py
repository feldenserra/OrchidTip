from nicegui import ui
from interface.components import build_layout

def build_bank_page():
    build_layout()
    with ui.column().classes('w-full p-4'):
        ui.label("No simulation is currently running.")

    with ui.column().classes("w-full p-4"):
        ui.label('Configuration :')

        with ui.row():
            with ui.column().classes('w-full p-4'):
                ui.label('Tellers')
                ui.number('1-50 Tellers',
                        step=1,
                        precision=0,
                        validation={
                            'Required': lambda v: v is not None,
                            'Whole number only': lambda v: v is not None and v == int(v),
                            'Must be 1–50': lambda v: v is not None and 1 <= v <= 50,
            },).props('rounded outlined dense')

            with ui.column().classes('w-full p-4'):
                ui.label('Customers')
                ui.number('1-50 Customers',
                        step=1,
                        precision=0,
                        validation={
                            'Required': lambda v: v is not None,
                            'Whole number only': lambda v: v is not None and v == int(v),
                            'Must be 1–50': lambda v: v is not None and 1 <= v <= 50,
            },).props('rounded outlined dense')
