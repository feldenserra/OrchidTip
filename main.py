import os
from nicegui import ui
from persistence.database import initialize_database
from app_router import app_router


if __name__ in {"__main__", "__mp_main__"}:
    initialize_database()
    app_router()
    ui.run(
        host=os.environ.get("ORCHID_HOST", "127.0.0.1"),
        port=int(os.environ.get("ORCHID_PORT", "8080")),
        reload=os.environ.get("ORCHID_RELOAD", "1") == "1",
        show=False,
        title="Industrial Simulation",
    )
