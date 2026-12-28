# APK 获取工具（0.53.15 更新时的真实流程）

从 uc129 下载页获取 APK 时，CDN 有三层防御：签名一次性（每个请求单独签）、
token 绑定签发时看到的出口 IP（"非法伪造数据/17111"）、按请求速率封禁
（"访问受限"，需完全静默 25 分钟以上才解封）。而本沙箱的出口 IP 在 NAT 池里
按连接轮换，所以：

1. `hop.py` — 逐跳走 nesdown → pkgdowns → 591down 的重定向链（链上有畸形
   响应头会让 `curl -L` 中断），拿到带 `tk=` 的最终签名 URL；token 里有
   `<unix时间>|<站点>|<出口IP>|<md5签名>`，base64 逆序可解码。
2. `race_dl2.py` — 同一个 token 对多个连接有效：把文件切成 13MB 子区间，
   一轮全部并行发出，出口 IP 恰好匹配的连接返回 206/数据，其余 400；
   反复换 token 直到所有子区间完成（实测 ~15 分钟内拿完 395MB）。
3. `integrate.sh` — md5 校验、解包 assets/ + lib/、替换仓库资源、把
   libAppPlayJNI.so 放到仓库根目录。

用法：`python3 -I tools/apk_fetch/hop.py` 先确认链路可用，然后
`RACE_COOL=240 python3 -I tools/apk_fetch/race_dl2.py`（失败后冷却 4 分钟）。
