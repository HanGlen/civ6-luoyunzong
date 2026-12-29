"""用真的 Lua 5.1 跑玩法脚本的逻辑测试。

    pip install lupa
    python3 tools/test_lua/run.py

游戏对象全是假的（fake_civ6.lua）：通过只说明逻辑对，不说明《文明 6》里有这些接口。
"""
import pathlib
import sys

from lupa import lua51

HERE = pathlib.Path(__file__).resolve().parent
SCRIPT = HERE.parents[1] / "LuoYunZong" / "Scripts" / "LYZ_Gameplay.lua"


def load():
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    world = lua.execute((HERE / "fake_civ6.lua").read_text(encoding="utf-8"))
    tests = lua.eval("function(src, w, s) return assert(loadstring(src, 'tests'))(w, s) end")(
        (HERE / "tests.lua").read_text(encoding="utf-8"), world, str(SCRIPT))
    return lua, tests


def main():
    names = sorted(load()[1].keys())
    failed = 0
    for name in names:
        lua, tests = load()
        ok, err = lua.eval("function(f) local a, b = xpcall(f, debug.traceback); return a, tostring(b) end")(tests[name])
        print(("通过  " if ok else "失败  ") + name)
        if not ok:
            failed += 1
            print("      " + err)
    print(f"{lua51.LuaRuntime().eval('_VERSION')}：{len(names) - failed}/{len(names)} 通过")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
