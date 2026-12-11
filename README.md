# 蓝色星原 · 宝箱距离提示 | Azur Promilia Treasure Chest HUD

> [!WARNING]
> **重要免责声明 / Important Disclaimer**
>
> **本项目仅用于学习、研究与技术交流，为非官方项目。使用风险由使用者自行承担。**
>
> 使用模组可能导致**账号受限或封禁、游戏卡顿或崩溃、存档或配置损坏**。游戏更新和其他模组也可能影响兼容性。作者无法保证模组持续可用，在法律允许的范围内对使用造成的损失免责。
>
> **使用前请自行了解并遵守适用法律、游戏用户协议及平台规则，备份重要数据。**
>
> Unofficial community mod. Use at your own risk. [完整免责声明 / Full disclaimer](DISCLAIMER.md)

**[直接下载模组 ZIP · v0.1.2](https://github.com/AhKiu69/azurpromilia-treasure-chest-hud/releases/download/v0.1.2/chestmaster-0.1.2.zip)**

在大世界主界面显示尚未完成的宝箱，图标标出方向，数字显示距离。可显示的目标取决于客户端已加载的宝箱和当前地图中已有坐标的记录。

## 游戏内示例

![宝箱距离提示游戏内示例](images/chest-example.png)

## 已知问题

宝箱怪扮演的宝箱暂时无法识别。

## 安装

1. 安装 [horizon8964 开发的 AzurLua 加载器](https://github.com/horizon8964/AzurLua/releases)。
2. [下载 chestmaster-0.1.2.zip](https://github.com/AhKiu69/azurpromilia-treasure-chest-hud/releases/download/v0.1.2/chestmaster-0.1.2.zip)。
3. 在 AzurLua 管理器中点击「导入 Lua 模组」，选择 ZIP 后启用「宝箱距离提示」。

## 相关模组

- [特殊奇波距离提示](https://github.com/AhKiu69/azurpromilia-kibo-hud-range) — 扩大异色、闪光和星彩奇波的提示范围，显示客户端已知目标的方向与距离。
- [奇波图鉴捕获进度](https://github.com/AhKiu69/azurpromilia-kibo-capture-book) — 标出附近捕获未满 5 次的可捕捉奇波，显示各物种的捕获进度和距离。

## 设置

提示范围默认 5000 米，可在管理器中调整为 50 至 50000 米。调试日志默认关闭，开启后可查看宝箱类型、状态和坐标。

模组源码采用 [PolyForm Noncommercial 1.0.0](LICENSE)。

## 许可

自 v0.1.2 起，本模组采用 [PolyForm Noncommercial 1.0.0](LICENSE)。个人娱乐、学习及其他符合许可的非商业用途可使用、修改和分享。分发时请保留许可条款或其链接，并附上 [版权声明](NOTICE.txt)。商业销售需另行取得授权。此前已按 MIT 发布的副本继续适用其原许可。
