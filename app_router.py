from nicegui import ui
from interface.pages.index import build_index_page
from interface.pages.bank_sim import build_bank_page

def app_router():
    @ui.page('/bank-sim')
    def bank_sim():
        build_bank_page()

    @ui.page('/')
    def page():
        build_index_page()