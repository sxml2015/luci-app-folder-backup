# luci-app-folder-backup

OpenWrt / Lede 25.12 的 LuCI 插件：定时把指定文件夹打包成 `tar.gz`，存到指定目录，可在 LuCI 界面里下载导出。

默认备份 Obsidian vault，但「要备份的文件夹、存放目录、备份时间、保留天数」都能在界面里改，实际是个通用文件夹备份插件。

## 界面里能设置什么

在 OpenWrt 后台：**服务 → Folder Backup**

| 设置 | 说明 | 默认值 |
|---|---|---|
| 启用定时备份 | 开 / 关 | 关（装好后先手动点一次，确认没问题再开定时） |
| 备份时间（时 / 分） | 每天几点跑 | 凌晨 3:00 |
| 要备份的文件夹 | 任意文件夹 | `/mnt/sda1/同步文件/Obsidian` |
| 备份文件存放目录 | 任意目录 | `/mnt/sda1/PC/backup/Obsidian` |
| 保留天数 | 超过自动删旧包 | 30 天 |

界面下面还有：

- **立即备份**：点一下就马上打一个包，不用等到凌晨。
- **上次备份**：显示上次跑的时间和结果（成功 / 失败原因）。
- **备份文件列表**：列出最近 30 个包，点文件名就能下载导出到电脑。

## 备份是怎么做的

- 每次跑：`tar -czf 备份目录/folder-YYYY-MM-DD_HHMM.tar.gz`，排除 Syncthing 的本地版本回收站 `.stversions`。
- 清理：只删 `folder-*.tar.gz` 里超过保留天数的旧包，不动别的。
- 定时：保存设置后自动写 `/etc/crontabs/root`，每天指定时间跑一次。
- 存放目录必须在要备份的文件夹外面，且不要把存放目录再加进 Syncthing 共享，否则备份本身会被同步。

## 手动装到已刷好的软路由上（不重新编译固件）

```sh
# 把整个仓库拷到软路由 /tmp, 或直接用 ipk（见下）
# 源码安装（开发调试用）：
cp -r luci-app-folder-backup /tmp/
# 按 OpenWrt 的 luci.mk 方式编译出 ipk 后再 opkg install, 详见 CONTRIBUTING（略）
```

更推荐走固件编译（见下），一次编进固件，刷机就有。

## 编进固件（配合 sxml2015/Actions-OpenWrt）

这个插件是按 Actions-OpenWrt 的 `thirdparty.cfg` 接线方式设计的，整个仓库就是一个包目录。

**1. 在 Actions-OpenWrt 里加一行（`aarch64/Lede2512/thirdparty.cfg`，B-1 已启用的第三方插件仓库那节）：**

```
on repo https://github.com/sxml2015/luci-app-folder-backup.git main package/luci-app-folder-backup
```

语法说明（thirdparty.cfg 里写明的）：只写 3 个字段，整个仓库就是一个包目录，直接放在 `package/luci-app-folder-backup`。编译时 `2512diy-part2.sh` 会调 `clone_thirdparty.sh` 自动克隆。

**2. 在 `aarch64/Lede2512/plugins.cfg` 最末尾「自定义追加区」加一行：**

```
on luci-app-folder-backup
```

这行会自动变成 `CONFIG_PACKAGE_luci-app-folder-backup=y`，编进固件。

**3. 提交后跑 Actions →「编译Lede2512_FOL」，刷新固件，后台 服务 里就会出现 Folder Backup。**

> 注意：当前 Actions-OpenWrt 构建在 2026-12-01 连续 3 次失败（第 17 步编译固件，tuic-client 1.7.2 上游已删，404）。建议先修好那个失败再合这个插件，否则分不清是插件的问题还是原有失败。插件本身只依赖 `luci-base + tar + gzip`，没有第三方下载，不会引入新的下载失败点。

## 文件结构

```
luci-app-folder-backup/
├── Makefile                          # OpenWrt 包定义 (luci.mk)
├── README.md
├── LICENSE                           # MIT
├── luasrc/
│   ├── controller/folder-backup.lua  # 菜单 + 下载导出 + 立即备份接口
│   └── model/cbi/folder-backup.lua   # 设置界面 (CBI)
└── root/
    ├── etc/config/folder-backup      # UCI 默认配置
    ├── etc/init.d/folder-backup      # 开机同步一次定时任务
    ├── etc/uci-defaults/luci-folder-backup  # 首次安装执行
    └── usr/bin/
        ├── folder-backup.sh        # 打包 + 清理 (核心)
        └── folder-backup-cron.sh   # 按 UCI 同步 /etc/crontabs/root
```

## 安全说明

- 下载接口只允许下载存放目录下、名字符合 `folder-*.tar.gz` 的文件，用 `../` 穿目录下别的文件会被拒绝（400）。
- 备份脚本只删 `folder-*.tar.gz` 的旧包，不删别的。
- 插件不联网、不上传，备份只存在你指定的本地目录。
- 这是同步之外的第二份备份，不能替代 Syncthing 的版本控制（30 天）和硬盘本身的健康，重要数据建议再有一份离线备份。

## License

MIT
