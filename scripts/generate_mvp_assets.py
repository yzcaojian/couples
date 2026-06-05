#!/usr/bin/env python3
"""生成 MVP 24 互动的 Lottie JSON + WAV 音效（治愈系占位资源，可后续替换）。"""

from __future__ import annotations

import json
import math
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOTTIE_DIR = ROOT / "mobile" / "assets" / "lottie"
SOUND_DIR = ROOT / "mobile" / "assets" / "sounds"
PREVIEW_DIR = ROOT / "mobile" / "assets" / "previews"

# code -> (主色 RGB 0-1, 辅色, 音效频率 Hz, 时长秒, 样式)
INTERACTIONS: dict[str, tuple[tuple[float, float, float], tuple[float, float, float], int, float, str]] = {
    "miss_you": ((1.0, 0.56, 0.64), (1.0, 0.84, 0.88), 523, 0.35, "heart"),
    "call": ((0.26, 0.65, 0.96), (0.73, 0.87, 1.0), 880, 0.5, "ring"),
    "nudge_me": ((1.0, 0.56, 0.64), (0.9, 0.9, 0.9), 660, 0.2, "tap"),
    "good_morning": ((1.0, 0.82, 0.4), (1.0, 0.95, 0.7), 587, 0.4, "sun"),
    "good_night": ((0.55, 0.65, 0.95), (0.75, 0.78, 0.98), 392, 0.5, "moon"),
    "kiss": ((1.0, 0.42, 0.62), (1.0, 0.75, 0.82), 698, 0.25, "heart"),
    "hug_tight": ((0.98, 0.65, 0.45), (1.0, 0.85, 0.75), 440, 0.45, "squeeze"),
    "poke": ((0.65, 0.85, 0.95), (1.0, 1.0, 1.0), 740, 0.12, "tap"),
    "spank": ((0.95, 0.55, 0.45), (1.0, 0.8, 0.7), 220, 0.15, "tap"),
    "sleepy": ((0.7, 0.75, 0.95), (0.9, 0.92, 1.0), 330, 0.6, "moon"),
    "hungry": ((1.0, 0.72, 0.45), (1.0, 0.9, 0.75), 494, 0.3, "bounce"),
    "tired": ((0.75, 0.78, 0.82), (0.92, 0.94, 0.96), 349, 0.55, "fade"),
    "working": ((0.55, 0.72, 0.85), (0.85, 0.92, 0.98), 523, 0.25, "pulse"),
    "happy": ((1.0, 0.78, 0.35), (1.0, 0.95, 0.65), 784, 0.35, "sparkle"),
    "wronged": ((0.72, 0.68, 0.95), (0.88, 0.85, 0.98), 370, 0.45, "fade"),
    "need_comfort": ((1.0, 0.56, 0.64), (0.95, 0.88, 0.92), 415, 0.5, "heart"),
    "drink_water": ((0.45, 0.78, 0.95), (0.75, 0.92, 1.0), 600, 0.28, "drop"),
    "eat_reminder": ((1.0, 0.68, 0.45), (1.0, 0.88, 0.75), 550, 0.3, "bounce"),
    "wait_me": ((0.62, 0.78, 0.68), (0.85, 0.95, 0.88), 480, 0.35, "pulse"),
    "safe_trip": ((0.45, 0.72, 0.88), (0.8, 0.92, 0.98), 512, 0.4, "ring"),
    "cheer_up": ((1.0, 0.55, 0.45), (1.0, 0.82, 0.72), 880, 0.3, "sparkle"),
    "sorry": ((0.78, 0.72, 0.88), (0.92, 0.9, 0.96), 392, 0.5, "fade"),
    "forgiven": ((0.55, 0.82, 0.68), (0.85, 0.96, 0.88), 659, 0.35, "heart"),
    "anniversary": ((1.0, 0.45, 0.55), (1.0, 0.75, 0.82), 988, 0.5, "sparkle"),
}


def _color(c: tuple[float, float, float]) -> list[float]:
    return [c[0], c[1], c[2], 1.0]


def make_lottie(code: str, primary: tuple[float, float, float], secondary: tuple[float, float, float], style: str) -> dict:
    """生成简易 Lottie：主形状 + 辅形状，scale/opacity 循环动画。"""
    frames = 72
    if style == "heart":
        main_shape = {"ty": "el", "p": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [180, 180]}}
    elif style in ("sun", "moon"):
        main_shape = {"ty": "el", "p": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [160, 160]}}
    elif style == "ring":
        main_shape = {"ty": "el", "p": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [140, 140]}}
    else:
        main_shape = {"ty": "el", "p": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [150, 150]}}

    scale_kf = [
        {"t": 0, "s": [80, 80, 100], "i": {"x": [0.4], "y": [1]}, "o": {"x": [0.6], "y": [0]}},
        {"t": 36, "s": [115, 115, 100], "i": {"x": [0.4], "y": [1]}, "o": {"x": [0.6], "y": [0]}},
        {"t": 72, "s": [80, 80, 100]},
    ]
    opacity_kf = [
        {"t": 0, "s": [70]},
        {"t": 36, "s": [100]},
        {"t": 72, "s": [70]},
    ]

    main_layer = {
        "ddd": 0,
        "ind": 1,
        "ty": 4,
        "nm": "main",
        "sr": 1,
        "ks": {
            "o": {"a": 1, "k": opacity_kf},
            "r": {"a": 0, "k": 0},
            "p": {"a": 0, "k": [256, 256, 0]},
            "a": {"a": 0, "k": [0, 0, 0]},
            "s": {"a": 1, "k": scale_kf},
        },
        "ao": 0,
        "shapes": [
            {
                "ty": "gr",
                "it": [
                    main_shape,
                    {"ty": "fl", "c": {"a": 0, "k": _color(primary)}, "o": {"a": 0, "k": 100}, "r": 1},
                    {"ty": "tr", "p": {"a": 0, "k": [0, 0]}, "a": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [100, 100]}, "r": {"a": 0, "k": 0}, "o": {"a": 0, "k": 100}},
                ],
                "nm": "shape",
            }
        ],
        "ip": 0,
        "op": frames,
        "st": 0,
        "bm": 0,
    }

    orbit_layer = {
        "ddd": 0,
        "ind": 2,
        "ty": 4,
        "nm": "accent",
        "sr": 1,
        "ks": {
            "o": {"a": 0, "k": 85},
            "r": {"a": 1, "k": [{"t": 0, "s": [0]}, {"t": 72, "s": [360]}]},
            "p": {"a": 0, "k": [256, 256, 0]},
            "a": {"a": 0, "k": [0, 0, 0]},
            "s": {"a": 0, "k": [100, 100, 100]},
        },
        "ao": 0,
        "shapes": [
            {
                "ty": "gr",
                "it": [
                    {"ty": "el", "p": {"a": 0, "k": [70, 0]}, "s": {"a": 0, "k": [48, 48]}},
                    {"ty": "fl", "c": {"a": 0, "k": _color(secondary)}, "o": {"a": 0, "k": 100}, "r": 1},
                    {"ty": "tr", "p": {"a": 0, "k": [0, 0]}, "a": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [100, 100]}, "r": {"a": 0, "k": 0}, "o": {"a": 0, "k": 100}},
                ],
                "nm": "dot",
            }
        ],
        "ip": 0,
        "op": frames,
        "st": 0,
        "bm": 0,
    }

    bg_layer = {
        "ddd": 0,
        "ind": 3,
        "ty": 4,
        "nm": "bg",
        "sr": 1,
        "ks": {
            "o": {"a": 0, "k": 100},
            "r": {"a": 0, "k": 0},
            "p": {"a": 0, "k": [256, 256, 0]},
            "a": {"a": 0, "k": [0, 0, 0]},
            "s": {"a": 0, "k": [100, 100, 100]},
        },
        "ao": 0,
        "shapes": [
            {
                "ty": "gr",
                "it": [
                    {"ty": "rc", "p": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [512, 512]}, "r": {"a": 0, "k": 0}},
                    {"ty": "fl", "c": {"a": 0, "k": [1.0, 0.96, 0.92, 1.0]}, "o": {"a": 0, "k": 100}, "r": 1},
                    {"ty": "tr", "p": {"a": 0, "k": [0, 0]}, "a": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [100, 100]}, "r": {"a": 0, "k": 0}, "o": {"a": 0, "k": 100}},
                ],
                "nm": "bg_rect",
            }
        ],
        "ip": 0,
        "op": frames,
        "st": 0,
        "bm": 0,
    }

    return {
        "v": "5.7.4",
        "fr": 24,
        "ip": 0,
        "op": frames,
        "w": 512,
        "h": 512,
        "nm": code,
        "ddd": 0,
        "assets": [],
        "layers": [main_layer, orbit_layer, bg_layer],
        "markers": [],
    }


def write_wav(path: Path, freq: int, duration: float, volume: float = 0.35) -> None:
    sample_rate = 22050
    n_samples = int(sample_rate * duration)
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        for i in range(n_samples):
            t = i / sample_rate
            # 柔和包络，避免爆音
            env = min(1.0, t * 20) * min(1.0, (duration - t) * 20)
            if duration > 0.25:
                # 部分互动加第二泛音
                val = (
                    math.sin(2 * math.pi * freq * t) * 0.7
                    + math.sin(2 * math.pi * freq * 1.5 * t) * 0.2
                ) * env * volume
            else:
                val = math.sin(2 * math.pi * freq * t) * env * volume
            wf.writeframes(struct.pack("<h", int(max(-1, min(1, val)) * 32767)))


def main() -> None:
    LOTTIE_DIR.mkdir(parents=True, exist_ok=True)
    SOUND_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

    manifest: list[dict] = []
    for code, (primary, secondary, freq, dur, style) in INTERACTIONS.items():
        lottie_path = LOTTIE_DIR / f"{code}.json"
        sound_path = SOUND_DIR / f"{code}.wav"
        lottie_path.write_text(json.dumps(make_lottie(code, primary, secondary, style), ensure_ascii=False), encoding="utf-8")
        write_wav(sound_path, freq, dur)
        manifest.append(
            {
                "code": code,
                "lottie": f"assets/lottie/{code}.json",
                "sound": f"assets/sounds/{code}.wav",
            }
        )
        print(f"  + {code}")

    (ROOT / "mobile" / "assets" / "asset_manifest.json").write_text(
        json.dumps({"version": 1, "interactions": manifest}, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(f"\nGenerated {len(manifest)} interactions -> mobile/assets/")


if __name__ == "__main__":
    main()
