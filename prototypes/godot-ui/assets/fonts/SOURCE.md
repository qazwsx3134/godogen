# 字型來源

兩套都是 SIL Open Font License 1.1，可嵌入桌面、Web 與手機匯出。用 `godot-kit/tools/subset_font.py` 依本專案文字裁成子集，保留 ASCII、本專案用到的字、常用符號與 Big5 常用字 5,401 字；name table 的版權與授權紀錄保留不動。

| 檔案 | 用途 | 原檔 | 原檔 SHA-256 | 授權 |
|---|---|---|---|---|
| `NotoSerifTC-Bold.ttf` | 標題、按鈕、數字（明體，字重 700） | `prototypes/debt-commission/assets/fonts/NotoSerifTC.ttf`（Google Fonts `NotoSerifTC[wght].ttf`，來源見該資料夾 `NotoSerifTC-SOURCE.md`），`--weight 700` 烘焙 | `0077e18f57c6908f4a000969880940bdb0dad057c0e8d98b49dc364c3d1b09c6` | `NotoSerifTC-OFL.txt` |
| `NotoSansTC-Medium.otf` | 內文（黑體 Medium） | `prototypes/parallax-camp/art_src/fonts/NotoSansCJKtc-Medium.otf`（notofonts/noto-cjk，來源見 `parallax-camp/assets/fonts/Noto-SOURCE.md`） | `2905dd3de65d7b7de764596e2294978407986f4cc0a66c9584c5b95c5aa9572e` | `NotoSansCJK-OFL.txt` |

新增中文字後重裁（`tests/test_fantasy.gd` 會用 `font_check.gd` 抓缺字）：

```bash
cd prototypes
python3 godot-kit/tools/subset_font.py --project godot-ui --source debt-commission/assets/fonts/NotoSerifTC.ttf --out godot-ui/assets/fonts/NotoSerifTC-Bold.ttf --weight 700
python3 godot-kit/tools/subset_font.py --project godot-ui --source parallax-camp/art_src/fonts/NotoSansCJKtc-Medium.otf --out godot-ui/assets/fonts/NotoSansTC-Medium.otf
```
