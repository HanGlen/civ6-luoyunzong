"""弹窗界面脚本 LYZ_News.lua 的逻辑测试（控件全是假的，只验逻辑）。用法：python3 tools/test_lua/news_test.py"""
import pathlib
from lupa import lua51
S = pathlib.Path(__file__).resolve().parents[2] / "LuoYunZong/Scripts/LYZ_News.lua"
lua = lua51.LuaRuntime(unpack_returned_tuples=True)
lua.execute('''
ctl, props, logs, H = {}, {}, {}, {}
print = function(s) logs[#logs + 1] = s end
Controls = setmetatable({}, { __index = function(t, k)
	local c = { hide = true }
	function c:SetHide(v) c.hide = v end function c:SetText(v) c.text = v end function c:SetTexture(v) c.tex = v end
	function c:SetToolTipString(v) c.tip = v end function c:SetWorldPositionVal(...) local x, y, z = ... if select('#', ...) ~= 3 then error('只收三个数') end c.pos = x .. "," .. y end
	function c:RegisterCallback(_, f) c.click = f end function c:ChangeParent(p) c.parent = p end
	rawset(t, k, c) return c end })
ContextPtr = { SetUpdate = function(_, f) tick = f end, ClearUpdate = function() tick = nil end, LookUpControl = function(_, n) return n end }
Mouse = { eLClick = 1 }
Locale = { Lookup = function(k, a) return a ~= nil and k .. "(" .. a .. ")" or k end }
UI = { GridToWorld = function(x, y) return x * 10, y * 10, 0, 1 end }
Game = { GetLocalPlayer = function() return 0 end }
civ = "CIVILIZATION_LUOYUN"
PlayerConfigurations = { [0] = { GetCivilizationTypeName = function() return civ end } }
GameInfo = { Buildings = { BUILDING_LUOYUN_LINGYAN = { Index = 7 } } }
has = false
city = { GetX = function() return 3 end, GetY = function() return 4 end, GetBuildings = function() return { HasBuilding = function(_, i) return has and i == 7 end } end }
Players = { [0] = { GetProperty = function(_, k) return props[k] end, GetCities = function() return { GetCapitalCity = function() return city end } end } }
LuaEvents = { OpenCivilopedia = function(k) opened = k end }
Events = setmetatable({}, { __index = function(t, k) local e = { Add = function(f) H[k] = f end } rawset(t, k, e) return e end })
''')
lua.execute(S.read_text(encoding="utf-8"))
lua.execute('''
local function eq(a, b) if a ~= b then error(tostring(a) .. " ~= " .. tostring(b), 2) end end
props.LYZ_NEWS_N = 1; props.LYZ_NEWS_1 = "JIYUAN|旧|旧||0"
H.LoadScreenClose(); eq(Controls.LYZ_NewsPanel.hide, true); eq(Controls.LYZ_Marks.parent, "/InGame/WorldViewControls")
has = true; props.LYZ_NEWS_2 = "LINGYAN|T|B||0"; props.LYZ_NEWS_3 = "JIYUAN|T2|B2|40|1"; props.LYZ_NEWS_N = 3
H.GameCoreEventPublishComplete()
eq(Controls.LYZ_NewsPanel.hide, false); eq(Controls.LYZ_NewsBody.text, "B"); eq(Controls.LYZ_NewsImage.tex, "NEWS_LUOYUN_LINGYAN.dds")
eq(Controls.LYZ_LingyanAnchor.hide, false); eq(Controls.LYZ_LingyanAnchor.pos, "30,40")
tick(5); eq(Controls.LYZ_NewsBody.text, "B"); tick(5)
eq(Controls.LYZ_NewsBody.text, "B2(40)[NEWLINE]LOC_LUOYUN_NEWS_ERA_SCORE(1)")
Controls.LYZ_NewsClose.click(); eq(Controls.LYZ_NewsPanel.hide, true); eq(tick, nil)
props.LYZ_NEWS_4 = "JIYUAN|T|E|冶炼|0"; props.LYZ_NEWS_N = 4; H.LocalPlayerTurnBegin(); eq(Controls.LYZ_NewsBody.text, "E(冶炼)")
has = false; H.CityAddedToMap(); eq(Controls.LYZ_LingyanAnchor.hide, true)
Controls.LYZ_LingyanButton.click(); eq(opened, "BUILDING_LUOYUN_LINGYAN")
for _, l in ipairs(logs) do if l:find("出错") then error(l) end end
''')
print("弹窗脚本：通过")
