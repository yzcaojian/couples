import pytest
from httpx import AsyncClient


@pytest.mark.asyncio
async def test_health(client: AsyncClient):
    response = await client.get("/v1/health")
    assert response.status_code == 200
    body = response.json()
    assert body["code"] == 0
    assert body["data"]["status"] == "up"


@pytest.mark.asyncio
async def test_catalog(client: AsyncClient):
    response = await client.get("/v1/interactions/catalog")
    assert response.status_code == 200
    body = response.json()
    assert body["code"] == 0
    assert len(body["data"]["interactions"]) == 24
