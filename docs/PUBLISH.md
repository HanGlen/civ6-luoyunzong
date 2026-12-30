# 发布到 Steam 创意工坊

先试玩、修好，再发。步骤来自公开教程，没有实际走过，按钮文字可能略有不同。

1. 用试玩包的「双击安装.bat」装好，确认在游戏里能正常玩。
2. Steam → 库 → 左上角筛选里勾上「工具」→ 安装 **Sid Meier's Civilization VI Development Tools**。旁边很大的 Development Assets 不用装。
3. 打开它，选 **Steam Workshop Uploader** → Upload。
4. 选试玩包里的 `发布用\LuoYunZong\LuoYunZong.modinfo`。这份是安装时生成的，带单位模型的设置；不要选 `files\` 里的那份。
5. 预览图选`发布用\工坊封面.jpg`。预览图只能在上传工具里换。
6. 点 Upload，传完去 Steam 个人主页 → 创意工坊物品查看。点「编辑标题和描述」，把 `发布用\` 里的中文、英文标题和介绍粘贴进去（正本是 `docs/WORKSHOP.txt`、`WORKSHOP_en.txt`）。
7. 可见性先设「隐藏」或「仅好友」，自己订阅试一遍，再改成「公开」。第一次发布要在网页上同意 Steam 创意工坊协议，不同意别人看不到。

更新：先装新版，再打开上传工具，选中这个 mod → Upload a new version。
自己订阅测试前，先删掉 Mods 里手动装的那份，免得同一个 mod 有两份。
