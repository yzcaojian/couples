#!/usr/bin/env python3
"""开发调试：解除测试账号配对，便于重新用邀请码绑定。"""

from __future__ import annotations

import asyncio
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from sqlalchemy import delete, select

from app.db.session import _get_session_factory, init_db, reset_db_engine
from app.models import InteractionEvent, Pair, User

PHONES = ("13800000001", "13800000002")


async def main() -> None:
    reset_db_engine()
    await init_db()
    factory = _get_session_factory()
    async with factory() as db:
        users_result = await db.execute(select(User).where(User.phone.in_(PHONES)))
        users = users_result.scalars().all()
        if not users:
            print("未找到测试用户，请先登录创建账号")
            return

        user_ids = [u.id for u in users]
        for u in users:
            u.partner_id = None
            print(f"  解绑 {u.phone} ({u.nickname})")

        await db.execute(delete(Pair).where(Pair.user_a_id.in_(user_ids) | Pair.user_b_id.in_(user_ids)))
        await db.execute(
            delete(InteractionEvent).where(
                InteractionEvent.sender_id.in_(user_ids) | InteractionEvent.receiver_id.in_(user_ids)
            )
        )
        await db.commit()

    print("完成：可用两个账号重新走邀请码配对流程")


if __name__ == "__main__":
    asyncio.run(main())
