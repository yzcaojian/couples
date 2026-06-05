from enum import IntEnum


class ErrorCode(IntEnum):
    OK = 0
    BAD_REQUEST = 40000
    INTIMATE_NOT_ENABLED = 40001
    NOT_PAIRED = 40002
    CALL_RATE_LIMIT = 40003
    INTERACTION_NOT_FOUND = 40004
    INTERACTION_BLOCKED = 40005
    ALREADY_PAIRED = 40006
    INVITE_INVALID = 40007
    PARTNER_ALREADY_PAIRED = 40008
    UNAUTHORIZED = 40100
    FORBIDDEN = 40300
    NOT_FOUND = 40400
    SERVER_ERROR = 50000


ERROR_MESSAGES: dict[ErrorCode, str] = {
    ErrorCode.BAD_REQUEST: "请求有误，请重试",
    ErrorCode.INTIMATE_NOT_ENABLED: "这个互动需要双方都开启亲密互动哦",
    ErrorCode.NOT_PAIRED: "还没有绑定 TA 呢，先去配对吧",
    ErrorCode.CALL_RATE_LIMIT: "呼叫太频繁啦，5 分钟后再试",
    ErrorCode.INTERACTION_NOT_FOUND: "互动类型不存在",
    ErrorCode.INTERACTION_BLOCKED: "该互动已被屏蔽",
    ErrorCode.ALREADY_PAIRED: "你已经绑定伴侣了",
    ErrorCode.INVITE_INVALID: "配对码不对或已过期",
    ErrorCode.PARTNER_ALREADY_PAIRED: "TA 已经绑定其他人了",
    ErrorCode.UNAUTHORIZED: "请重新登录",
    ErrorCode.FORBIDDEN: "无权限访问",
    ErrorCode.NOT_FOUND: "资源不存在",
    ErrorCode.SERVER_ERROR: "网络走丢了，再试一次？",
}


class AppException(Exception):
    def __init__(
        self,
        code: ErrorCode,
        message: str | None = None,
        http_status: int = 400,
    ) -> None:
        self.code = code
        self.message = message or ERROR_MESSAGES.get(code, "未知错误")
        self.http_status = http_status
        super().__init__(self.message)
