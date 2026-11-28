"""Create a CardioTrazo pairing QR locally."""

import getpass
import json
from pathlib import Path
from urllib.parse import urlsplit

import qrcode


def main():
    endpoint = input("URL HTTPS de análisis: ").strip()
    url = urlsplit(endpoint)
    if (url.scheme.lower() != "https" or not url.hostname or url.username is not None
            or url.query or url.fragment or not url.path.endswith("/api/analizar")):
        raise SystemExit("Introduce una URL HTTPS que termine en /api/analizar.")
    token = getpass.getpass("Token del servidor: ").strip()
    if not token or len(token) > 512 or any(char.isspace() for char in token):
        raise SystemExit("Introduce el token privado del servidor, sin espacios.")
    payload = json.dumps({"app": "CardioTrazo", "endpoint": endpoint, "token": token},
                         separators=(",", ":"))
    if len(payload.encode()) >= 2500:
        raise SystemExit("La configuración es demasiado larga para el QR.")
    output = Path("cardiotrazo-vinculacion.png")
    with output.open("xb") as file:
        qrcode.make(payload, error_correction=qrcode.constants.ERROR_CORRECT_L).save(file, format="PNG")
    print("Código guardado en cardiotrazo-vinculacion.png. Contiene el token privado.")


if __name__ == "__main__":
    main()
