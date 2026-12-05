@echo off
chcp 936 >nul
setlocal
set "MSGFILE=%~dp0_commit_msg.txt"

cd /d "%~dp0"
if errorlevel 1 (
    echo [错误] 进不去当前目录
    goto :end
)

echo ==================================================
echo   推送插件仓库   sxml2015/luci-app-folder-backup
echo ==================================================
echo.
echo [1/4] 本次改动：
git status --short
echo.

git add -A
git diff --cached --quiet
if not errorlevel 1 (
    echo [提示] 没有检测到任何改动，不需要提交和推送。
    echo        改完文件后再双击本文件即可。
    goto :end
)

set "MSG="
if exist "%MSGFILE%" set /p MSG=<"%MSGFILE%"
if not defined MSG set "MSG=plugin update"
echo [说明] 本次提交说明：%MSG%
echo.

echo [2/4] 正在提交 ...
git commit -m "%MSG%"
if errorlevel 1 (
    echo.
    echo [失败] 提交没有成功，请看上面的报错。
    goto :end
)

echo.
echo [3/4] 正在推送到 GitHub ...
git push
if errorlevel 1 goto :pushfail

if exist "%MSGFILE%" del "%MSGFILE%" >nul 2>nul

echo.
echo ==================================================
echo   [成功] 推送完成，GitHub 已更新
echo ==================================================
echo.
echo [4/4] 最近两次提交：
git log --oneline -2
goto :end

:pushfail
echo.
echo ==================================================
echo   [失败] 推送没有成功
echo ==================================================
echo.
echo 最常见原因：远程仓库有本地没有的提交，比如在网页上改过文件。
echo 处理办法：先 git pull --rebase，再双击本文件重试。
echo.
echo 如果报 403 或 denied to sxml，是凭据账号错，需要切回 sxml2015。
echo 其它报错把窗口内容截图发给助手。

:end
echo.
echo 窗口可以关闭了。
pause
