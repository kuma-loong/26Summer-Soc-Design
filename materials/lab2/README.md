# LAB2：流水线 CPU 及 SoC 设计

本目录记录 2026-07-22 从课程在线指导书站点归档的实验二资料。由于课程 Git
平台已不可访问，`docs/lab2-A/` 与 `docs/lab2-B/` 中的 Markdown 是从公开 MkDocs
页面正文语义化还原的版本，并非原始仓库文件的逐字节副本。

## 指导书与资源

- `docs/lab2-A/`：流水线 CPU 设计，共 8 页 Markdown 和 31 个页面资源。
- `docs/lab2-B/`：SoC 设计，共 8 页 Markdown 和 46 个页面资源。
- `scripts/scrape-lab2-guide.py`：重新抓取页面、还原 Markdown、下载资源并生成校验清单。
- `materials/lab2/SHA256SUMS`：16 页指导书及 78 个资源文件的 SHA-256；资源数包含
  实验二引用并重新下载的共享文件 `docs/lab1/assets/5-1.png`。

页面资源包括 68 张图片、`bin2coe.py`、两套 C 测试包、一个 Minisys DDR3 UCF，
以及课程提供的 5 个参考 bitstream。bitstream 仅供本地归档和下板测试，受根目录
`.gitignore` 的 `*.bit` 规则排除，不提交到版本库。

课程提供的 `bin2coe.py` 原文件采用 GB18030 编码且没有编码声明，本次为保证校验值与
线上文件一致而原样保留；若 Python 3 直接执行时报编码错误，应先另存为 UTF-8。

课程材料站 `http://10.249.14.10:2012/` 在归档时仍只公开 LAB1 目录，因此本次没有
可下载的 LAB2 starter kit；在线指导书直接引用的测试包和辅助文件均已下载。

## 重新抓取

在仓库根目录安装依赖并运行：

```powershell
python -m pip install -r requirements.txt
python .\scripts\scrape-lab2-guide.py
```

## 完整性校验

```powershell
Get-Content materials/lab2/SHA256SUMS | Where-Object { $_.Trim() } | ForEach-Object {
    $hash, $path = $_ -split '  ', 2
    if ((Get-FileHash $path -Algorithm SHA256).Hash.ToLowerInvariant() -ne $hash) {
        Write-Error "校验失败: $path"
    }
}
```
