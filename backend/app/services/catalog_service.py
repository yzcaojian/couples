import json
from functools import lru_cache
from pathlib import Path

from app.schemas.interaction import CatalogResponse, InteractionDefinition


@lru_cache
def load_catalog() -> CatalogResponse:
    path = Path(__file__).resolve().parent.parent / "data" / "mvp_catalog.json"
    raw = json.loads(path.read_text(encoding="utf-8"))
    return CatalogResponse.model_validate(raw)


def get_interaction(code: str) -> InteractionDefinition | None:
    catalog = load_catalog()
    for item in catalog.interactions:
        if item.code == code and item.enabled:
            return item
    return None


def get_interaction_map() -> dict[str, InteractionDefinition]:
    catalog = load_catalog()
    return {item.code: item for item in catalog.interactions if item.enabled}
