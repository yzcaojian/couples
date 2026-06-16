#!/usr/bin/env python3
"""开发调试：将测试账号的未读互动全部标为已读。"""

from __future__ import annotations

import asyncio
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from sqlalchemy import select, update

from app.db.session import _get_session_factory, init_db, reset_db_engine
from app.models import InteractionEvent, User

PHONES = ("13800000001", "13800000002")


async def main() -> None:
    reset_db_engine()
    await init_db()
    factory = _get_session_factory()
    async with factory() as db:
        users_result = await db.execute(select(User).where(User.phone.in_(PHONES)))
        users = users_result.scalars().all()
        if not users:
            print("未找到测试用户")
            return

        user_ids = [u.id for u in users]
        now = datetime.now(timezone.utc)
        result = await db.execute(
            update(InteractionEvent)
            .where(
                InteractionEvent.receiver_id.in_(user_ids),
                InteractionEvent.read_at.is_(None),
            )
            .values(read_at=now)
        )
        await db.commit()
        print(f"已将 {result.rowcount} 条未读标为已读（用户 {', '.join(PHONES)}）")


if __name__ == "__main__":
    asyncio.run(main())
