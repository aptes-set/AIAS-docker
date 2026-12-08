"""容器内 helper 启动器（P2-07 模式 B）。

镜像里不复制一份 helper 源码，避免与仓库版本漂移：运行时从挂载的
``/opt/aias-tools/auth-browser-helper.py`` 加载**同一个**实现。

对应 compose 挂载：

    volumes:
      - ../AIAS/tools:/opt/aias-tools:ro

可用 ``AUTH_HELPER_PATH`` 覆盖路径（不同仓库布局时）。
"""
from __future__ import annotations

import importlib.util
import os
import sys

CANONICAL = os.getenv("AUTH_HELPER_PATH", "/opt/aias-tools/auth-browser-helper.py")


def main() -> None:
    if not os.path.isfile(CANONICAL):
        sys.exit(
            f"[browser-handoff] 找不到 helper 源码: {CANONICAL}\n"
            "请检查 docker-compose.browser.yml 的 volumes 挂载（../AIAS/tools:/opt/aias-tools:ro），"
            "或用 AUTH_HELPER_PATH 指定路径。"
        )
    spec = importlib.util.spec_from_file_location("auth_browser_helper", CANONICAL)
    if spec is None or spec.loader is None:
        sys.exit(f"[browser-handoff] 无法加载 {CANONICAL}")
    module = importlib.util.module_from_spec(spec)
    sys.modules["auth_browser_helper"] = module
    spec.loader.exec_module(module)
    module.main()


if __name__ == "__main__":
    main()
