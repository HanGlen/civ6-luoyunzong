# 音乐和旁白（车主 2026-12-29 提出，还没做）

车主要：主题曲必加，再加适合长时间听的纯音乐和抒情歌；加载界面要有旁白。先由车主听歌单挑，再动手。

## 歌单

- 歌：不凡（王铮亮，片头曲）、不凡·结婴变奏版（王铮亮，156 集）、旅人（王铮亮，157 集）、凡人（段奥娟，片尾曲）、天地行（戴荃）、少年不凡（刘美麟）、落英（银临）、归期（钱润玉，墨彩环）、归潮（不才，元瑶）、沧海飞尘（银临，紫灵）。
- 纯音乐：《凡人修仙传 动画配乐精选集》，沈必昂、后藤友理，2025-07-25，28 首，共约 64 分钟。
  临星海、梦归尘、世间行、人世间、道不孤、光阴转、岁月催、战端起、归故里、掌天机、杀机现、观世间、适风物、逍遥游、登天路、炼道心、风波恶、万古尘、登临渊、锋刃疾、快哉风、干戚舞、时之埃、曾记否、必有邻、青竹谣、御金虫、葬归墟。
- 来源：QQ 音乐第一、二季原声带页，巴哈姆特整理帖（artwork.php?sn=6319160），Apple Music 专辑 1828388819。

## 怎么进游戏

- 游戏用 Wwise 2015.1.9 的 .bnk，加一个 .ini，modinfo 里用 `UpdateAudio`。教程：pastebin 7SAfitPt、CivFanatics 621830。
- 新文明的事件名：`Start_Music_`、`Play_Music_`、`Stop_Music_`、`Pause_Music_`、`Resume_Music_`、`Play_Leader_Music_`、`Stop_Leader_Music_` 加文明名；`CivilizationAudioTags.MusicOverride` 是否要填待查。
- 旁白：`LoadScreen.lua` 播 `Play_DawnOfMan_Speech`，按文明切换；我们的 `LoadingInfo.PlayDawnOfManAudio` 现在是 0，游戏里也没有韩立的录音。
