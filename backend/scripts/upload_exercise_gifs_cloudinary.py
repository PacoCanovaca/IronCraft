"""Upload exercise GIFs to Cloudinary and update scripts/data/exercises.json with secure_url."""

from __future__ import annotations

import hashlib
import json
import time
from pathlib import Path

import httpx

from app.core.config import settings

BACKEND_DIR = Path(__file__).resolve().parent.parent
GIF_DIR = BACKEND_DIR / "static" / "exercises"
DATA_FILE = Path(__file__).resolve().parent / "data" / "exercises.json"


def _sign_params(params: dict[str, str], api_secret: str) -> str:
    serialized = "&".join(f"{k}={params[k]}" for k in sorted(params))
    return hashlib.sha1(f"{serialized}{api_secret}".encode()).hexdigest()


def upload_all() -> None:
    if not (
        settings.cloudinary_cloud_name
        and settings.cloudinary_api_key
        and settings.cloudinary_api_secret
    ):
        raise RuntimeError("Missing CLOUDINARY_* credentials in backend/.env")

    endpoint = f"https://api.cloudinary.com/v1_1/{settings.cloudinary_cloud_name}/image/upload"
    items: list[dict[str, str]] = json.loads(DATA_FILE.read_text(encoding="utf-8"))

    with httpx.Client(timeout=30.0) as client:
        for item in items:
            slug = item["slug"]
            gif_path = GIF_DIR / f"{slug}.gif"
            if not gif_path.is_file():
                raise FileNotFoundError(f"Missing local GIF: {gif_path}")

            timestamp = str(int(time.time()))
            signable = {
                "folder": settings.cloudinary_folder,
                "invalidate": "true",
                "overwrite": "true",
                "public_id": slug,
                "timestamp": timestamp,
            }
            signature = _sign_params(signable, settings.cloudinary_api_secret)

            with gif_path.open("rb") as fh:
                response = client.post(
                    endpoint,
                    data={
                        **signable,
                        "api_key": settings.cloudinary_api_key,
                        "signature": signature,
                    },
                    files={"file": (f"{slug}.gif", fh, "image/gif")},
                )
            response.raise_for_status()
            secure_url = response.json()["secure_url"]
            item["animation_url"] = secure_url
            print(f"{slug} -> {secure_url}")

    DATA_FILE.write_text(json.dumps(items, indent=2) + "\n", encoding="utf-8")
    print(f"Updated {DATA_FILE.name} with {len(items)} Cloudinary URLs.")


if __name__ == "__main__":
    upload_all()
