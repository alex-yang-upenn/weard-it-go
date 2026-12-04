from urllib.parse import quote

import segno
from fastapi import APIRouter, Request
from fastapi.responses import HTMLResponse

connect_router = APIRouter()


def build_connect_page(backend_url: str) -> str:
    app_link = f"wearditgo://connect?backend={quote(backend_url, safe='')}"
    qr_svg = segno.make(app_link, error="m").svg_inline(scale=8, dark="#0b0c0e", light="#ffffff", border=3)
    return f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Connect Wear’d It Go</title>
<style>
  body {{ margin: 0; min-height: 100vh; display: grid; place-items: center; background: #0b0c0e; color: #f2f3f5;
         font: 17px/1.4 system-ui, sans-serif; text-align: center; }}
  .qr {{ background: #fff; border-radius: 20px; padding: 8px; display: inline-block; }}
  code {{ color: #9ba0a8; }}
</style></head>
<body><main>
  <h1>Connect your phone</h1>
  <p>Point the iPhone Camera app at this code, then tap the banner to open WIG.</p>
  <div class="qr">{qr_svg}</div>
  <p><code>{backend_url}</code></p>
</main></body></html>"""


@connect_router.get("/connect", response_class=HTMLResponse)
async def show_connect_qr_code(request: Request) -> str:
    return build_connect_page(request.app.state.backend_public_url)
