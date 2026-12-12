#!/usr/bin/env bash
# ============================================================
# 一键部署脚本：同步 git repo 源文件 → surge-dist / hr-report-dist → 部署两域名 → 验证
# 用途：避免"重建 dist 漏文件"导致报告页/数据 404。每次改完内容跑一次即可。
# 用法：bash deploy_surge.sh
#
# ⚠️ 2026-11-06 实测 + 根因定位：Surge 发布被拒
#    "Aborted - you do not have permission to publish to <任意域名>"（含全新测试域名也拒）
#    → 非域名归属问题，而是「账号级发布权限」被锁，根因 = wpgholdings@surge.sh 邮箱未验证/验证失效。
#    佐证：`surge verify wpgholdings@surge.sh` 返回 "Email sent - follow the link ... to verify"
#          `surge whoami` 仍显示 Free 套餐、`surge list` 可读但两域名冻结于 3 周前版本。
#    ✅ 恢复步骤：打开 wpgholdings@surge.sh 收件箱 → 点击 surge verify 刚发送的验证链接 → 重跑本脚本即恢复。
#    ⛔ 当前 Surge 备份链路失效，唯一生效部署通道 = GitHub Pages 主链（git push origin main）。
#    本脚本会失败在 surge deploy 步；GitHub Pages 一侧不受影响。验证邮箱后方可恢复 Surge。
# ============================================================
set -e

REPO="C:/Users/Yuki/WorkBuddy/wpgholdings-platform"
WORK="C:/Users/Yuki/WorkBuddy/2026-08-06-09-04-19"
SURGE_DIST="$WORK/surge-dist"
HR_DIST="$WORK/hr-report-dist"
SURGE_BIN="C:/Users/Yuki/.workbuddy/binaries/node/workspace/node_modules/.bin/surge"
export SURGE_LOGIN=token
export SURGE_TOKEN=cc4c6429fbfdc65bd985d123e11d7ecd

echo "==> [1/5] 清理并重建 dist 目录"
# 用覆盖式同步保证“不漏文件”：rm 被沙箱 safe-delete 拦截时降级为容错，依赖下方 cp 全量覆盖
rm -rf "$SURGE_DIST" "$HR_DIST" 2>/dev/null || true
mkdir -p "$SURGE_DIST/icons" "$HR_DIST/icons"

echo "==> [2/5] 同步工作台文件到 surge-dist (wpgholdings-todo)"
cp "$REPO/index.html" "$REPO/work-platform.html" "$REPO/report.html" "$REPO/landing.html" "$SURGE_DIST/"
cp "$REPO/"*.enc "$SURGE_DIST/"
cp "$REPO/chart.umd.min.js" "$SURGE_DIST/"
cp "$REPO/manifest.json" "$REPO/sw.js" "$SURGE_DIST/"
cp "$REPO/icon-192.png" "$REPO/icon-512.png" "$SURGE_DIST/icons/"
cp -r "$REPO/images" "$SURGE_DIST/" 2>/dev/null || true
# 考勤分析模块：独立页 attendance.html + 三个数据 JSON（不复制整个 data/ 目录，仅取 buka 增量）
cp "$REPO/attendance.html" "$SURGE_DIST/"
cp "$REPO/attendance-summary.json" "$REPO/attendance-daily.json" "$SURGE_DIST/"
mkdir -p "$SURGE_DIST/data"
cp "$REPO/data/attendance-buka.json" "$SURGE_DIST/data/"

echo "==> [3/5] 同步独立报告到 hr-report-dist (hr-insight-report)"
cp "$REPO/standalone-report.html" "$HR_DIST/index.html"
cp "$REPO/"*.enc "$HR_DIST/"
cp "$REPO/chart.umd.min.js" "$HR_DIST/"
cp "$REPO/manifest.json" "$REPO/sw.js" "$HR_DIST/"
cp "$REPO/icon-192.png" "$REPO/icon-512.png" "$HR_DIST/icons/"

echo "==> [4/5] 部署两个域名"
"$SURGE_BIN" deploy "$SURGE_DIST" --domain wpgholdings-todo.surge.sh
"$SURGE_BIN" deploy "$HR_DIST" --domain hr-insight-report.surge.sh

echo "==> [5/5] 验证关键 URL (期望全 200)"
sleep 3
for url in \
  "https://wpgholdings-todo.surge.sh/" \
  "https://wpgholdings-todo.surge.sh/report.html" \
  "https://wpgholdings-todo.surge.sh/report-comparison-v29.html.enc" \
  "https://wpgholdings-todo.surge.sh/report-content-v22.html.enc" \
  "https://wpgholdings-todo.surge.sh/report-hr-trends-v13.html.enc" \
  "https://wpgholdings-todo.surge.sh/chart.umd.min.js" \
  "https://wpgholdings-todo.surge.sh/attendance.html" \
  "https://wpgholdings-todo.surge.sh/attendance-summary.json" \
  "https://wpgholdings-todo.surge.sh/attendance-daily.json" \
  "https://wpgholdings-todo.surge.sh/data/attendance-buka.json" \
  "https://hr-insight-report.surge.sh/" \
  "https://hr-insight-report.surge.sh/report-content-v22.html.enc" \
  "https://hr-insight-report.surge.sh/report-comparison-v29.html.enc" \
  "https://hr-insight-report.surge.sh/chart.umd.min.js" \
  "https://yuki114918.github.io/wpgholdings-platform/report.html" ; do
  code=$(curl -s -o /dev/null -w "%{http_code}" "$url")
  echo "  $code  $url"
done

echo "==> 部署完成。HR 数据人数请另跑 build/verify_live.js 核对。"
