# 原型開發踩過的坑（統一清單）

所有 `prototypes/` 原型踩過的坑都列在這裡。開工前、或遇到「不合理的失敗」時，先在這份清單裡搜尋關鍵字（例如 `headless`、`匯出`、`亂數`、`Herdr`）。

- 一條一行：**症狀** → 做法。細節在括號裡的來源，來源段落會繼續更新，以來源為準。
- **新的坑寫在這裡**，放進對應主題的最後一行：`- **症狀**（YYYY-MM-DD，原型名）→ 做法`。只屬於某個原型、別處用不到的調校，放進該原型自己的文件，再到最下方「各原型專屬」表登記連結。
- 同一個坑再遇到，在原條目後面加 `(×2)`，不要新增一條。
- 根目錄 `CLAUDE.md` 的「教訓紀錄」是 2026-10-27 以前的舊位置，條目已收進下面。

## 環境與工具鏈（macOS／WSL／Windows）

- **macOS 照抄 WSL 的指令失敗**：`godot` 不在 PATH、沒有 `xvfb-run`、`run_tests.sh` 沒有執行權限 → `GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot bash <腳本>`；換機器先確認 Godot 路徑與腳本權限。（[CLAUDE.md](../CLAUDE.md) 2026-10-14、[erwin-run](erwin-run/PROGRESS.md#已知的坑)）
- **macOS 上 `XDG_DATA_HOME` 隔離不了 `user://`**：存檔一律在 `~/Library/Application Support/Godot/app_userdata/<專案>`，曾把作者的真實存檔從 v1 轉成 v2 覆蓋 → 試跑前先 `cp` 存檔到 `~/.claude/backups`，或用遊戲的 `--save=<名稱>` 參數。（[CLAUDE.md](../CLAUDE.md) 2026-10-27）(×2：2026-11-09 debt-commission 跑完整測試，`test_save_transfer` 在真實資料夾把桂短篇存檔的 `.bak` 改名成 `.before_import`，存檔內容沒變；有設 `custom_user_dir_name` 的專案在 `~/Library/Application Support/<名稱>`，跑測試前一樣先備份)
- **`--headless` 加 `--write-movie` 在 macOS 會 crash**（MoltenVK）→ 擷取畫面要開視窗。（[pachinko](pachinko/TODO.md#環境與工具鏈)）
- **CRLF**：WSL＋Windows 的工作樹裡 `.sh` 可能是 CRLF（`bash\r: No such file`）；`.tres` 多行字串帶 `\r`，`Label` 多出空行 → 用 LF 腳本或 kit 的 `tools/run_tests.sh`；顯示前 `.replace("\r", "")`；`.gitattributes` 放 `* text=auto eol=lf`。（[testing-and-balance](godot-kit/skills/godot-prototype-to-itch/references/testing-and-balance.md#crlfwslwindows-的工作樹)、[GODOT_BEST_PRACTICES](godot-kit/GODOT_BEST_PRACTICES.md) #12）
- **同一個 repo 在 WSL（`/mnt/d/...`）與 Mac（`~/repo/...`）路徑不同** → 舊報告裡的路徑要換算。（[character-sprite-forge](godot-kit/skills/character-sprite-forge/SKILL.md#坑)）
- **Windows 上的 Godot 編輯器用自己的匯出範本資料夾**（`%APPDATA%\Godot\export_templates\4.7.stable`）→ 在 WSL 裝範本對它沒用。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **搬資料夾 `Permission denied`，`lsof` 查不到** → 是 Windows 檔案總管開著子資料夾；用 `powershell.exe -Command "(New-Object -ComObject Shell.Application).Windows() | % LocationURL"` 列出開著的視窗，請使用者關，不要替使用者關。（[CLAUDE.md](../CLAUDE.md) 2026-10-04）
- **`rm -rf $VAR` 被 auto mode 擋；`pkill -f '字串'` 殺到自己的 shell（exit 144）** → 用字面路徑或新的資料夾名稱；記下 PID 再 `kill <pid>`。（[CLAUDE.md](../CLAUDE.md) 2026-10-02）
- **GitHub 下載很慢** → 匯出範本用 HTTP Range 只抓 `web_nothreads_release.zip`（kit 的 `tools/web/fetch_web_templates.py`）。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **Blender 在 WSL 要用 Windows 版**，路徑先 `wslpath -w` 轉換。（[seal-meadow](seal-meadow/PROGRESS.md#注意事項)）
- **`pnpm install` 失敗、叫你跑 `pnpm approve-builds`**（2026-11-06，mortal-city）：pnpm 11 沒核准相依套件的安裝腳本（例如 esbuild）就讓安裝失敗，並寫一個「set this to true or false」的 `pnpm-workspace.yaml` → 在該檔寫 `allowBuilds:` 下 `esbuild: true` 再裝；先確認專案原本用 npm 還是 pnpm，別讓兩份 lockfile 並存。（[mortal-city](mortal-city/PROGRESS.md)）

- **改了程式，瀏覽器卻一直跑舊版（修好的錯誤照樣出現）**（2026-11-05，mortal-city）→ 兩個原因都遇到：WSL 上專案在 `/mnt/d`（Windows 磁碟），vite 的檔案監看收不到變更、不會重新編譯；另外前一次背景啟動的 vite 沒關、新的加 `--strictPort` 啟動失敗卻沒注意。改完先 `curl http://127.0.0.1:<port>/src/<檔案>` 確認送出的是新碼，不是就重啟（或在 vite 設 `server.watch.usePolling`）；`ss -ltnp | grep <port>` 看是誰在聽，停服務用查到的 PID。
- **macOS 上新建 `Reveal.tsx` 蓋掉了既有的 `reveal.tsx`**（2026-11-12，mortal-city）：檔案系統不分大小寫，`cat >`／Write 新檔名只差大小寫時會直接覆寫舊檔，型別檢查才報「only in casing」→ 新增檔案前先 `ls` 同目錄確認沒有只差大小寫的檔名；蓋掉了就 `git checkout -- <舊檔>` 還原。
- **WSL 在 `/mnt/d` 上的 Godot 專案跑腳本，一堆 `Unable to open file: res://.godot/imported/...ctex`**（2026-11-12，debt-commission）→ 匯入快取不全（Windows 編輯器與 WSL 共用 `.godot`）。在這種狀態下用腳本 `ResourceSaver.save` 存 `.tscn` 可能掉貼圖參照；`rsync` 一份到 Linux 暫存區，`--headless --editor --quit` 匯入後在複本跑，存好的 `.tscn` 先 `diff` 再拷回。
- **沙盒內 Godot 測試啟動時 `user://logs` 無法寫入而崩潰**（2026-11-15，walker-tps）→ 在 Linux 為每個測試進程指定可寫且獨立的 `XDG_DATA_HOME`／`XDG_CONFIG_HOME`；編輯器匯入仍需依沙盒規則處理網路與權限。（[walker-tps PROGRESS](walker-tps/PROGRESS.md)）

## Git

- **`.gitignore` 早就寫了 `.godot/`、`build/`，檔案卻一直顯示已修改** → 規則加在提交之後；`git ls-files -ci --exclude-standard` 找出來，`git rm -r --cached` 移出版控。（[CLAUDE.md](../CLAUDE.md) 2026-10-14）
- **推大量圖檔與音檔回 HTTP 400、遠端掛斷**（×2）→ HTTPS 推送的緩衝區預設只有 1 MB，超過就改成分段傳送，被 GitHub 拒絕。2026-11-02 起，這個 repo 已設 `git config http.postBuffer 157286400`（150 MB，只寫在 `.git/config`），直接 `git push` 即可；單次推超過 150 MB 時，再臨時加 `-c http.postBuffer=524288000`。不改全域設定。換一台機器 clone 要重設。（[CLAUDE.md](../CLAUDE.md) 2026-10-14）
- **沙箱內 `.git` 唯讀、Xvfb／Chromium 圖形測試要沙箱外執行** → 是環境限制，不要寫成遊戲壞了，也不要跳過授權。（[dreamling-idle/PROGRESS.md](dreamling-idle/PROGRESS.md)）
- **`git mv -k` 搬一個還沒被追蹤的檔案，什麼都沒做卻回傳成功**（2026-11-12，asset-gen）→ `-k` 會略過錯誤，未追蹤的檔案不會被搬，`|| mv` 的備援也不會執行；未追蹤的檔案直接用 `mv`，搬完 `ls` 確認。

## 測試與量測

- **用牆上時鐘（`Time.get_ticks_msec()`）做玩法邏輯，`--fixed-fps 60` 下十幾個測試連環失敗** → 用 `create_timer(秒, true, false, true)`（遊戲時間）或可注入的時鐘；`Tween` 要 `set_ignore_time_scale(true)`。（[testing-and-balance](godot-kit/skills/godot-prototype-to-itch/references/testing-and-balance.md#時間域陷阱最容易讓測試連環失敗的一個)、[CLAUDE.md](../CLAUDE.md) 2026-10-02） (×2：2026-11-04 debt-commission，kit 的 `haptics.gd` 用牆上時鐘算震動間隔，測試用 `create_timer` 等的遊戲時間比牆上快，第二下被當成太近吞掉 → 測試設 `haptics.clock`)
- **Godot 遇到 SCRIPT ERROR 仍可能 exit 0** → 測試一定要 grep log。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **headless 探針遇到 parse error 會卡到 timeout**；`var x := node.prop`（`node` 沒型別）會讓整支腳本 parse error → 臨時探針一律加 `timeout 120`，改寫成 `var x: bool = ...`。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **兩個 Godot 測試程序同時跑會互刪存檔，假失敗** → debt-commission 的測試共用 `.cache/test-data`；完整測試、瀏覽器檢查、網頁重建一律依序跑；有測試在跑時 `verifier` 只做靜態檢查。（記憶檔 `godot-tests-run-sequentially`，2026-10-02）
- **在別人正在改的工作樹上測試** → `rsync` 一份複本測；複本過、工作樹失敗＝別人改到一半。（[testing-and-balance](godot-kit/skills/godot-prototype-to-itch/references/testing-and-balance.md#在別人正在改的工作樹上測試)）
- **假測試（條件永遠成立）** → 每個新測試做一次變異檢查：弄壞一個行為，必須看到 FAIL，再還原。（[testing-and-balance](godot-kit/skills/godot-prototype-to-itch/references/testing-and-balance.md#變異檢查每個新測試都做一次)）
- **建立 `CPUParticles2D`（連 `.new()` 都算）就會改變全域 `randf()` 序列**，固定種子的平衡基準線整個平移 → 先用幾行 headless 腳本量「建這個節點會不會動到 `randf`」；基準線在加完粒子節點之後才拍；特效用自己的 `rng`。（[CLAUDE.md](../CLAUDE.md) 2026-10-03、[pixel-vfx](godot-kit/skills/pixel-vfx/SKILL.md#坑)）
- **逐位元組比對平衡輸出失敗**：`balance_run.sh` 的 `RUN` 行有牆上時間 → 先 `sed -E 's/ wall=[0-9.]+//'`。（[CLAUDE.md](../CLAUDE.md) 2026-10-03）
- **`Performance.TIME_PROCESS`／`TIME_PHYSICS_PROCESS` 亂跳** → 量幀時間用牆上時間。（[CLAUDE.md](../CLAUDE.md) 2026-10-15）
- **第一輪效能數字是冷啟動不是穩態**（shader 快取、Safari WASM tier-up、手機時脈爬升）→ 分 COLD／STEADY 兩個窗，兩個都要看。（[pachinko](pachinko/TODO.md#量測方法)）
- **`--write-movie` 擷取的 FPS 讀數沒意義，headless 與軟體 WebGL 也量不到真實 FPS** → 比 draw call、物件數、節點數；真實幀率要上手機量。（[pachinko](pachinko/TODO.md#量測方法)、[web-release](godot-kit/skills/godot-prototype-to-itch/references/web-release.md#4-匯出版才會出問題的地方)）
- **`--write-movie` 無視 `--resolution`** → 要看別的比例用 SubViewport 或改視窗 override。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **測試送滾輪事件只送 press**，GUI 焦點卡住、之後所有按鈕點不到 → press／release 成對送。（[seichi-pov](seichi-pov/README.md#已知地雷)）
- **在主場景 `_ready()` 換場景的錯誤 headless 測試看不到**（測試用 `root.add_child()`）→ 真的跑一次看 log 的 ERROR。（[testing-and-balance](godot-kit/skills/godot-prototype-to-itch/references/testing-and-balance.md#切場景與載入畫面title--loading--main踩過的坑)）
- **用 python `str.replace` 批次改檔，比對不到也照印 ok** → 改檔腳本一律 `assert old in s`。（[pachinko](pachinko/TODO.md#盤面重設計)）

- **等待動畫自動 `queue_free()` 時，Lambda 直接 capture node 會報「Lambda capture … was freed」，即使 `is_instance_valid` 檢查也來不及** → capture `WeakRef`，用 `get_ref() == null` 等待；同時檢查 log 的引擎 ERROR，不能只看測試 exit code。（[godot-kit VFX 驗證](godot-kit/docs/vfx/VALIDATION.md)，2026-11-01）
- **測試裡按鈕、點擊「沒反應」**（2026-11-02，kagura-dango）→ kit 的 `_press`／`_tap` 是協程，要 `await _press(...)`；沒 await 就檢查，會在點擊送出前斷言。（[kagura-dango tests](kagura-dango/tests/test_flow.gd)）
- **用 Claude in Chrome 量手機寬度：`resize_window` 縮了視窗，頁面 `innerWidth` 卻沒變**（2026-11-04，mortal-city）→ 在同網域頁面內嵌指定寬度的 iframe（360／390／430px），對 iframe 的 `contentDocument` 量 `scrollWidth <= clientWidth`。（[mortal-city](mortal-city/README.md)）
- **React 網頁原型：子元件的 `setTimeout` 一直不觸發**（2026-11-04，mortal-city）→ 遊戲時鐘每秒 tick 讓父元件重新渲染，inline callback 每次都是新函式，放在 effect 依賴裡會一直重設計時器；callback 改放 `useRef`。（[mortal-city](mortal-city/README.md#發現)）
- **用瀏覽器自動化測網頁時動畫、捲動「沒反應」**（2026-11-06，mortal-city）：測試分頁是隱藏的，`requestAnimationFrame` 整個暫停、`scrollIntoView({behavior:'smooth'})` 完全不捲、`setTimeout`／`setInterval` 被降成每秒一次（連測試腳本裡的等待也是）→ 遊戲計時用計時器加實際經過時間，不靠 rAF；平滑捲動只在 `document.visibilityState === 'visible'` 時用；長按之類的時間判定要在前景分頁手動確認。（[mortal-city](mortal-city/PROGRESS.md)）
- **刪掉遊戲裡的舊故事，幾十支測試連環失敗**（2026-11-08，debt-commission）：測試直接讀 `res://data/*_story.json` 與 `data/stories.json` 當夾具，故事一搬走就壞；`story_src` 搬家後建置出的 `generated_from` 也跟著變 → 舊故事連同建置來源搬進 `tests/fixtures/`，用建置工具重建夾具，測試以 `stories_path`／`packs_root` 指向夾具登記，不依賴正式清單；範例作品另放一個 packs 根目錄，別混進別的作品夾具。
- **headless 測試推觸控事件，左右半邊判斷全錯、手指被分到錯的區域**（2026-11-10，walker-tps）→ `root.push_input(e)` 預設把座標當視窗座標，再依 stretch 換算；測試要用 `root.push_input(e, true)`（viewport 座標，和 test_kit 的滑鼠輔助一致）。（[walker-tps](walker-tps/README.md#已知的坑)）
- **測試把障礙物（scout）擺在機體正下方，量到的是「機體站到障礙物上」而不是要測的落腳點**（2026-11-12，walker-tps）→ 機體的碰撞體會站上去、整台被墊高；要測「這一點的地面在哪」，把障礙物放在機體旁邊，直接呼叫查詢函式（`gait._ground()`），並用改動前的程式跑一次確認測試會失敗。
- **測試寫死「按住前進 N 幀」，調快移動速度後走過頭、掉下平台，量到的滑動是掉落造成的**（2026-11-12，walker-tps）→ 按住的時間用距離除以 `max_speed` 換算；調速度前先在暫存複本跑一次相關測試。
- **網頁冒煙測試偶爾在 `page.screenshot` 逾時 30 秒、卡在「waiting for fonts to load」**（2026-11-12，mortal-city）→ 頁面用 Google Fonts 時是網路偶發，重跑就過；判定失敗前先看是不是這個錯誤，要穩定可以把字型放進 repo 或截圖時傳 `timeout` 加長。（[mortal-city PROGRESS](mortal-city/PROGRESS.md)）
- **測試裡 Boss 莫名跑到玩家位置、站在玩家頭上**（2026-11-17，walker-tps）→ `add_child` 後才設 `global_position`，物理會先在原點跑一格，兩個 CharacterBody3D 重疊，之後一方把另一方當移動地板載走；進樹前先設 `position`／`rotation`，並斷言位置沒漂。（[test_boss_scene.gd](walker-tps/tests/test_boss_scene.gd)）
- **加了擊殺 hit stop 後，headless 測試「擊殺後等 N 幀」開始失敗**（2026-11-17，walker-tps）→ hit stop 用牆鐘，headless 一秒跑上千幀，幾百幀都落在 `Engine.time_scale = 0.05` 的停頓裡；擊殺後先 `OS.delay_msec(300)` 再數幀。（[gun-juice](godot-kit/skills/gun-juice/SKILL.md#坑)）
- **命中擊退讓近戰自動刀片殺不死目標**（2026-11-17，walker-tps）→ 擊退寫在 `apply_damage` 裡，刀片每刀都把目標推出攻擊範圍；擊退做成獨立的 `knockback()`，只讓槍彈呼叫。
- **headless 測試裡 `assert()` 失敗不結束，卡到 timeout 也沒輸出**（2026-11-22，godot-ui）→ 斷言失敗進 debugger 等 stdin；SceneTree 測試改用 `if not _ok(cond): return`（`push_error`＋`quit(1)`），指令加 `</dev/null` 與 `timeout`。
- **test_kit 的 `_press()` 之後馬上檢查，按鈕效果都「沒發生」**（2026-11-30，parallax-camp）→ `_press` 會等好幾幀才送出點擊，是協程，呼叫要寫 `await _press(...)`。

- **test_kit `_press` 點到清單裡別的列，或什麼都沒點到**（2026-12-01，parallax-camp）：程式剛重填 ScrollContainer 裡的列表，新列還沒排版就呼叫 `_press`，`ensure_control_visible` 用的是舊的尺寸，捲動位置錯 → 重填清單後先 `await _frames(3)` 再按；要按的列在第一頁以外時特別容易遇到。
- **測試直接呼叫場景的方法推進狀態，結果每幀被重設**（2026-12-01，parallax-camp）：場景自己的 `_physics_process` 也在跑同一段邏輯（例如手動模式每幀把 `_engaged` 清空），兩邊互相覆蓋 → 由測試驅動的那幾幀先 `set_physics_process(false)`，測完再打開。
- **測試裡按鈕、點擊都「沒反應」，單獨跑卻正常**（2026-12-08，levi-strongest）→ 前一個案例手動 `root.add_child()` 的全螢幕 UI scene 還在：`change_scene_to_file()` 只釋放 `current_scene`，手動加的節點要自己 `queue_free()`。查法：印 `root.get_children()`。
- **「出場前是透明的」斷言時好時壞**（2026-12-09，godot-ui）：ContainerTween 第一個元素的淡入只有 0.01 秒，`await process_frame` 後常常已經是 1 → 在 `add_child` 之後、跑任何一幀之前斷言（`_ready` 是同步的）；要等動畫就斷言有延遲的後面元素。
- **`-s` 跑的 SceneTree 腳本在 `_init()` 裡讀 `global_transform` 報 `!is_inside_tree()`、算出錯的位置**（2026-12-10，levi-strongest）：`_init()` 時 root 還沒進樹，加進去的節點也一樣 → 量模型、截圖這類一次性腳本改寫 `_initialize()`（root 已就緒），或 `_run.call_deferred()`。

## Scene、UI 與 Godot API

- **外部改 `.tscn` 時使用者的 Godot 編輯器開著同一個專案**，編輯器存檔會蓋回去 → 改前 `ps aux | grep -i godot`；開著就先講，請使用者重新載入。（[CLAUDE.md](../CLAUDE.md) 2026-10-14）
- **scene 產生器重跑蓋掉手動編輯**（erwin-run 的 `build_scenes.gd --overwrite`）→ scene 存好後它才是來源，重跑前先看 `git diff`。（[erwin-run](erwin-run/PROGRESS.md#已知的坑)）
- **headless 產生 scene 時子 scene 的屬性全被當成覆寫、捲軸多出一組** → 子 scene 用 `instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)`；設 `owner` 用 `get_children()` 逐層走，不用 `find_children()`。（[GODOT_BEST_PRACTICES](godot-kit/GODOT_BEST_PRACTICES.md) #3）
- **headless 工具存 `ShaderMaterial`，沒設的 uniform 被存成 `null`** → 全部明確設值，或存完刪掉 `= null` 那幾行。（[testing-and-balance](godot-kit/skills/godot-prototype-to-itch/references/testing-and-balance.md#切場景與載入畫面title--loading--main踩過的坑)、[horde-25d](horde-25d/README.md)）
- **MultiMesh 不能在 headless 下產生**：dummy renderer 丟掉 instance 資料，存出全零矩陣，不報錯 → 產生器偵測 headless 就拒絕執行，存檔後回讀比對。（[seichi-pov](seichi-pov/README.md#已知地雷)）
- **剛加進 Container 的 node 讀到舊位置**（Container 在幀尾才排版）→ 等 `RenderingServer.frame_pre_draw` 或下一幀再讀 `get_global_rect()`。（[GODOT_BEST_PRACTICES](godot-kit/GODOT_BEST_PRACTICES.md) #3）
- **Container 重新排版會重設子節點的 `scale`／`rotation`** → 動畫放在純 `Control` 外層底下的子節點。（[testing-and-balance](godot-kit/skills/godot-prototype-to-itch/references/testing-and-balance.md#切場景與載入畫面title--loading--main踩過的坑)） (×2：2026-11-04 debt-commission，HUD 數字一改字就重排，跳動的 tween 讀到被重設的 1、從 1 補到 1 等於沒跳 → `tween_property(...).from(放大值)`；測試要在同一幀讀)
- **`MOUSE_FILTER_PASS` 的 Control 蓋在按鈕上仍會吃掉點擊**；`ScrollContainer` 裡的 `RichTextLabel` 預設 STOP 會吃掉滾輪與拖曳 → 後者設 `PASS`。（同上）
- **在主場景 `_ready()` 裡 `change_scene_to_*` 會留下舊場景** → `call_deferred`；`load_threaded_*` 只在狀態是 LOADED 時才換場景。（同上）
- **`CanvasLayer` 裡的 `Control` 與 `_draw()` 量到不同座標空間**，桌機正常、手機選單被切掉 → 不要混用兩套座標。（[pachinko](pachinko/TODO.md#環境與工具鏈)）
- **debt-commission：名字顏色被蓋掉** → `_apply_ui_style_recursive` 會依 `ui_style_role` 重設 Label 字色，個別顏色要在它之後設。（[PLAN-LOG-AVATAR-TUTORIAL](debt-commission/docs/PLAN-LOG-AVATAR-TUTORIAL.md)）
- **演出在 `_ready` 就自己開演，蓋掉整個盤面** → 狀態機才是時間的權威，演出等狀態機叫它。（[pachinko](pachinko/TODO.md#演出)）
- **連續升級面板出現在手指剛點過的位置，誤選** → 加 0.35 秒選卡鎖（遊戲時間 timer）。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **滑鼠移到卡片或按鈕上，內容整個看不見**（2026-10-28，hero-horde-idle）→ 從 taskbar-hero 複製來的介面有兩種：蓋在卡片上的透明按鈕（`InspectButton`／`SelectButton`）hover、pressed 樣式是不透明色塊，把圖示整個蓋掉；有覆寫深色 `font_color` 的按鈕沒覆寫 hover／pressed／focus 字色，hover 時退回主題的白字。蓋在內容上的按鈕狀態樣式用半透明（alpha ≤ 0.2）或只畫框；覆寫 `font_color` 時連同 `font_hover_color`、`font_pressed_color`、`font_hover_pressed_color`、`font_focus_color` 一起設。用 `push_input` 送滑鼠移動與點擊再截圖驗證（座標要乘 `root.get_final_transform()`）。其他從 taskbar-hero 複製介面的原型大概也有。（[hero-horde-idle](hero-horde-idle/docs/PROGRESS.md)）
- **推王裡所有英雄都變成一攤橫條（看起來像史萊姆）**（2026-10-28，hero-horde-idle）→ 圖集從 6 列擴成 18 列（加形態），材質 `materials/heroes.tres` 的 `frames` 還是 `(9, 6)`，每格塞進 3 列圖而被壓扁。改圖集後由 `Sprite3DSheet.apply(material)` 依 json 設定格數（`army.gd setup`），並加測試比對材質與 json；只看資料（形態、cell 編號）都對，要放大截圖才看得出。（[hero-horde-idle](hero-horde-idle/docs/PROGRESS.md)）

- **傳送淡出 await 中死亡，復活後仍被舊傳送搬走；只換角色座標也會留下舊區域 bounds**（2026-10-30，seal-meadow）→ 死亡使生命週期編號失效，等待結束先核對再傳送；復活事件同步地圖、相機、跟隨與 checkpoint，測村莊存檔重開及淡出中死亡。（[修正規格](seal-meadow/design/quick-specs/world-lifecycle-2026-10-30.md)）
- **Sprite2D 與 Sprite3D 的 offset.y 方向相反**（2026-11-01，godot-kit VFX）→ 從 recipe pivot 匯入時，2D 用 `(0.5-pivot.y)*h`，3D 用 `(pivot.y-0.5)*h`；用 `generate_triangle_mesh()` 驗證實際底邊位置。（[VFX 來源接入](godot-kit/docs/vfx/SOURCES.md)）
- **Three.js GLSL 的逗號多 uniform 宣告與區域變數遮蔽 uniform 直接移到 Godot 會編譯失敗**（2026-11-01，godot-kit VFX）→ uniform 逐一宣告，shader uniform 名與區域變數分開；headless 匯入後檢查 SHADER ERROR，不能只看 exit code。（[VFX 驗證](godot-kit/docs/vfx/VALIDATION.md)）
- **AnimationPlayer 連續插值 PackedVector4Array shader uniform 時會產生通用 Array**（2026-11-01，godot-kit VFX）→ vec4 array 保存為離散軌；對照數值之外，斷言實際 shader 參數的 Variant 型別。只攤平陣列比數值會漏掉 GPU 接口錯誤。（[Three.js 移植](godot-kit/docs/vfx/THREE-PORTS.md)）
- **Three.js 原幾何直接交給 Godot，單面材質的正反面相反**（2026-11-01，godot-kit VFX）→ 每個三角形連同所有頂點屬性換序 CCW→CW，保留來源 FrontSide／DoubleSide 策略；製作工具標記已換序，重跑不可二次反轉。shader 檢查須呼叫 `get_shader_uniform_list()` 觸發延遲解析，僅設定 code 不足。（[Three.js 移植](godot-kit/docs/vfx/THREE-PORTS.md)）
- **已 free 的 Godot Object 與 null 比較會讓解除綁定分支漏判**（2026-11-01，godot-kit VFX）→ 以獨立 `_was_bound` 記錄綁定狀態，再用 `is_instance_valid()` 判斷宿主；測試真實 free 後的收尾，避免武器拖尾永久活動。（[VFX 驗證](godot-kit/docs/vfx/VALIDATION.md)）
- **立繪動作接台詞／漫畫時看不到，可能是根本還沒登場，或同幀已被下一層蓋住** → 從真實劇本順序測角色可見性、Art 位移與 alpha；先入場再排反應，非對話後續指令等動作完成。準備站位要保存到開口時的動畫；畫外音旗標需在編輯器明示。（debt-commission `tests/test_portrait_reaction.gd`、`tests/test_portrait_controls.gd`，2026-11-02）
- **用 headless 腳本 `instantiate()`＋`pack()` 重存既有 scene，只為加一顆按鈕，結果子 scene instance 上的覆寫屬性全掉了**（2026-11-04，debt-commission `chapter_select.tscn` 的預覽卡片丟了 `size_flags`、邊距與文字）→ 既有 scene 只加一個節點時，存檔前先 `diff` 新舊 `.tscn`；有非預期的刪除就只把新節點那段插進原檔，或在編輯器裡加。
- **把大 GDScript 拆成幾個控制器檔，parse 全過、執行時才 `Method not found`**（2026-11-04，debt-commission G6）→ 字串呼叫（`call_deferred("_name")`、`call("_x")`、`has_method`）不經過 parser；拆分後 grep 被搬走的函式名稱出現在字串裡的地方，改成 `obj.method.call_deferred()`。拆分前後跑完整測試逐組比對。

- **SceneBuilder 保存場景後又 free root，Godot 直接 exit 134**（2026-11-06，godot-kit）→ `SceneBuilder.save_scene(root, ...)` 無論保存或 skip 都接手並釋放 root，呼叫端不得再 free 或讀取它；外部所有權語義列入能力契約與範例。（[能力庫驗證](godot-kit/docs/capabilities/VALIDATION.md)）
- **後面的節點在 `_ready` 裡 `add_to_group`，前面節點的 `_ready` 用 `get_first_node_in_group` 拿到 null**（2026-11-10，walker-tps）→ group 存進 `.tscn`（`add_to_group(名稱, true)` 再存檔）：整棵樹先 enter_tree 才輪到 `_ready`，persistent group 在任何 `_ready` 之前就註冊。（[walker-tps](walker-tps/README.md#已知的坑)）
- **`TouchScreenButton` 設 `VISIBILITY_TOUCHSCREEN_ONLY`，桌面上還是看到按鈕上的字**（2026-11-10，walker-tps）→ 它只是不畫自己的貼圖，節點仍然 visible，子節點 Label 照畫；沒有觸控螢幕時，把按鈕的父節點設成 `visible = DisplayServer.is_touchscreen_available()`。（[walker-tps](walker-tps/README.md#已知的坑)）

- **headless 製作 MultiMesh 後草叢消失**（2026-11-10，walker-tps）→ 本次 dummy renderer 的 `set_instance_transform()` 資料沒有保留到保存場景，只有 instance_count；改用 SurfaceTool 合併為分區靜態 ArrayMesh，保存後檢查 vertex 數並用真正 renderer 截圖確認。（[walker-tps](walker-tps/README.md#首張地圖編輯與驗證)）

- **圖集 shader 用 `fract` 後直接隱式 mip 取樣，地面出現彩色格線**（2026-11-10，walker-tps）→ 以未包裹座標計算 `dFdx`／`dFdy`，依圖集格尺寸縮放後傳給 `textureGrad`，再為每格保留內縮邊界；須用真正 renderer 看遠近與斜角。（[walker-tps 材質](walker-tps/README.md#地圖材質2026-11-10)）

- **旋轉後的細圓索用 Basis.scaled 拉長，渲染變成扁片**（2026-11-11，walker-tps）→ 全域非均勻縮放會扭曲已旋轉的軸；先求索線旋轉 Basis，再只乘局部 y column 長度，並用側面截圖＋橫向 basis 長度斷言確認粗細。（[雙勾索戰鬥](walker-tps/README.md#雙勾索與戰鬥2026-11-11)）

- **同腳本 @onready 欄位引用另一個較後宣告的 @onready 欄位，拿到 null**（2026-11-11，walker-tps）→ 初始化仍依宣告順序，先宣告 parent/body 再宣告依賴它的 model／rest transform，或在 _ready 明確依序賦值；重跑 instantiate 真場景的測試。（[auto_blades.gd](walker-tps/scripts/auto_blades.gd)）
- **同一個專案要同時支援直式與橫式，不想複製整份 scene**（2026-11-12，debt-commission）→ 執行時改 `get_window().content_scale_size`（1920×1080 ↔ 1080×1920，`project.godot` 不動）；用 Container 與比例 anchor 排的面板兩邊共用，放不下的 node 在 `metadata/portrait_layout` 寫直式屬性，切換時套用並記住原值；`get_tree().node_added` 讓執行時才實例化的 scene 也套到。另注意窄螢幕放大觸控目標的係數（例如 ×1.15）在直式會把最小寬度撐出畫面，要用面板的 `get_combined_minimum_size()` 封頂。（[debt-commission README「直式與橫式」](debt-commission/README.md#直式與橫式)）
- **轉場 shader 的最後一格整片黑**（2026-11-12，debt-commission）→ `pow(sin(PI * progress), n)` 在 progress=1 時 `sin` 是 -8.7e-8，負數取 `pow` 得 NaN，整格變黑；`pow` 的底數先 `max(…, 0.0)`。要讓轉場同時動到新畫面，殘影的 shader 用 `hint_screen_texture` 讀它底下已畫好的新背景（Compatibility 渲染器也支援）。
- **面板開在另一個面板「之上」卻被蓋住，或畫在上面卻點不到**（2026-11-13，debt-commission）→ 繪製看 `z_index`，點擊判定看節點順序（後面的兄弟先拿到）；兩者不一致就會「看得到點不到」或「點得到看不到」。新面板放在點擊順序正確的位置，再用 `z_index` 補繪製順序，測試同時檢查兩者（`test_settings`）。
- **headless 產生器存出的 MultiMesh 實例全是原點、AABB 為 0**（2026-11-17，walker-tps）→ dummy 渲染器不保存 MultiMesh buffer，存檔時就遺失；建 MultiMesh 的產生器改用 `xvfb-run -a godot --path . --script …`（不加 `--headless`），存完 grep `buffer =` 確認。（[build_vfx.gd](walker-tps/tools/build_vfx.gd)）
- **3D 特效放大了卻沒變大**（2026-11-16，walker-tps）→ world-space（`local_coords=false`）GPU 粒子不吃父節點 scale；`Curve` 預設 max 1 會把放大曲線截斷，要設 `max_value`；`BILLBOARD_ENABLED` 的材質要開 `billboard_keep_scale` 才吃節點縮放。（[開火與爆炸特效](walker-tps/README.md#開火與爆炸特效)）
- **世界座標投影套在會掉落的結構上會閃爍**（2026-11-20，walker-tps）→ 位置雜湊與主軸投影會隨平移、旋轉跳動。脫離支撐時複製掉落構件的材質，固定投影使用脫離當下的原點與基底，再讓紋理跟著網格移動。（[breakable_cover.gd](walker-tps/scripts/breakable_cover.gd)）
- **additive 特效在白色機體或淡色天空前看不見**（2026-11-16，walker-tps）→ 沒開 glow 時 additive 疊在亮底上只會變白；要在亮底前讀得到的蓄力光、光纖改用 alpha 混合＋飽和色。
- **UI 出場動畫把子 node 設 `visible=false` 會讓 Container 重排、畫面跳**（2026-11-22，godot-ui）→ 只把 `modulate.a` 設 0 再 tween，不碰 `visible`；讀 `position` 前等一幀讓 Container 排好版。做法見 [godot-ui](godot-ui/README.md)。
- **VBox 裡的按鈕寬度全被撐成一樣，依寬度調整的動畫幅度失效**（2026-11-22，godot-ui）→ 按鈕設 `size_flags_horizontal = SHRINK_CENTER`。
- **UI 動畫改 `scale`／`position` 被 Container 蓋掉，或縮小時點擊範圍跟著縮**（2026-11-22，godot-ui）→ Godot 4.7 用 `offset_transform_enabled`＋`offset_transform_visual_only = true` 再 tween `offset_transform_position／scale／rotation`；手牌類用 dummy slot 包卡，tween slot 的 `custom_minimum_size` 展開收起。
- **想在原生屬性被賦值時觸發效果**（2026-11-22，godot-ui）→ 節點腳本覆寫 `_set(property, value)` 並 `return false`，`label.text = x`（有型別或無型別）與 `set()` 都會經過；實測 Godot 4.7。
- **stencil 挖洞時洞不出現**（2026-11-22，hole-eater）→ 寫 stencil 與讀 stencil 的材質都在透明佇列時，依 `render_priority` 由小到大畫；寫入方要比讀取方小（洞口 -128、地板 -127）。
- **kinematic 移動的地面把上面的物體拖走或鏟飛**（2026-11-22，hole-eater）→ 物體停在多個碰撞形狀拼成、且每幀移動的地面上：本體摩擦設 0、限制移動速度（8 m/s），該地面比相鄰的靜態地面低幾公分。見 [hole-eater](hole-eater/README.md)。
- **SceneTree 測試裡 `node.set_process(false)` 沒效**（2026-11-22，hole-eater）→ 腳本有 `_process` 時，`_ready` 會重新打開 process；用 export 旗標（例如 `follow_mouse = false`）在 `add_child` 前設定。
- **幾百個 MultiMeshInstance3D 用 `instance uniform` → `Too many instances using shader instance variables`**（2026-11-22，godot-kit polish3d）→ 全域緩衝只有 4096；每 chunk 的參數改放 MultiMesh `use_custom_data`，shader 讀 `INSTANCE_CUSTOM`。
- **headless 腳本存出的 `.tscn` 沒有 `uid=`，`ResourceUID.path_to_uid` 拿回原路徑**（2026-11-22，godot-kit loading）→ 存完再呼叫 `ResourceSaver.set_uid(path, ResourceUID.create_id())`，然後 `--editor --import` 一次讓 UID 快取登記。（×2：2026-12-09 godot-ui 用 `scene_builder.open_scene`＋`save_scene` 改既有 scene，原本的 `uid=` 被拿掉；存完對照 `git show HEAD:` 把原 uid 補回檔頭，或 `ResourceSaver.set_uid(path, ResourceUID.text_to_id(原 uid))`）
- **改 RigidBody3D 的 `scale` 沒效果，下一幀又變回 1**（2026-11-22，hole-eater）→ 物理每幀用 body 狀態覆寫 transform，scale 被丟掉；要縮放整個 body 時，記下每個子 node 的原始 transform，等比縮放它們的 basis 與 origin（Jolt 接受等比縮放的形狀）。
- **洞變大後，移動中的洞把剛好吞得下的物體往前推**（2026-11-22，hole-eater）→ 偵測區跟著放大後，物體還在洞緣上就換成碰帶洞地面，洞緣的碰撞形狀以 kinematic 速度撞上它。尚未修；測試改成洞停住時放物體。
- **物體掉到一半洞滑開，就永遠在地底掉、不計分**（2026-11-22，hole-eater）→ 刪除區只掛在洞底會跟著洞走；場景最底下再放一個固定的全域刪除區（`Abyss`），接到同一個計分函式。
- **測試物體「比洞大」用邊長判斷，結果卡住吞不下**（2026-11-22，hole-eater）→ 方形物體能不能掉進圓洞看對角線（3.6m 箱子對角線 5.1m），洞直徑要大於對角線。
- **角色太貼畫面底部，調鏡頭偏移卻看不出效果**（2026-11-24，parallax-camp）→ 先核對鏡頭下限有沒有把中心夾住；調整取景偏移與下限，並在高台和邊界補足可見美術。 [Godot 2D Camera 移植與調校指南](godot-2d-camera/README.md)
- **半透明 CPUParticles3D 粉塵（`vertex_color_use_as_albedo`＋`color_ramp`）整局第一次發射時黑一格，之後正常**（2026-11-26，one-more-rock；Compatibility，xvfb 下觀察，真 GPU 未驗證）→ `_ready` 在視野外先 `restart()` 一次暖身；擷取命中畫面用 `--fixed-fps 60` 按畫格數抓，不要按毫秒。
- **按住連續動作時偶爾少一下、節奏斷掉**：重複計時器到期時動畫還沒收回，呼叫被擋掉卻照樣重設計時器（2026-11-26，one-more-rock）→ 計時器到期且動作已結束才觸發與重設。
- **godot-kit `camera_shake.gd` 只吃 Camera2D**（2026-11-26，one-more-rock）→ 3D 第一人稱的命中後座用 Camera3D 的 `h_offset`／`v_offset` tween 回 0；只移投影，不影響瞄準與視角。
- **同一個 ButtonGroup 設在幾個子場景實例上，讀回來卻各自一組、不互斥**：ButtonGroup 預設 `resource_local_to_scene = true`，每個實例各複製一份（2026-11-27，godot-ui）→ 用產生器建時設 `resource_local_to_scene = false`；改實例內子節點屬性前先 `root.set_editable_instance(實例, true)`，否則 `pack()` 不會存。
- **在 `project.godot` 開 `window/stretch/aspect="expand"` 讓寬手機多看一點，其他場景的鏡頭取景測試全倒**（2026-11-30，parallax-camp）→ headless 視窗比例不同，viewport 不再是 480×270。只有需要的場景在 `_ready` 設 `get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND`。
- **headless 產生器存出的 scene 根節點沒有腳本，`SceneBuilder.save_scene` 仍回報 ok**（2026-12-07，levi-strongest）→ 根節點腳本（或它 preload 的檔）parse 失敗時，`node.script = load(...)` 會靜靜變成 null。本次原因是 kit 的 `camera_shake.gd` 有 setter 的屬性宣告少了結尾冒號（已在 godot-kit 修正）。產生 scene 後 `grep -c "<腳本名>.gd" <scene>.tscn` 確認腳本有存進去，並先跑一次 `--editor --quit` 看有沒有 SCRIPT ERROR。(×2：同一天，子 scene 實例的腳本 parse 失敗時，父 scene 存出 `script = null` 覆寫，執行才報 `Nonexistent function`；產生後 `grep -c "script = null" scenes/*.tscn` 應為 0) (×3：2026-12-08，`var x := callable.call(...) if ... else ...` 推斷成 Variant，「警告當錯誤」讓 `player_controller.gd` parse 失敗，`main.tscn` 的兵長存成 `script = null`；要寫明型別 `var x: bool = ...`)
- **產生器把全螢幕的 UI 子 scene（`inventory.tscn` 這種 anchors 撐滿的根節點）實例化到一般 Control 底下，執行時尺寸是 0×0、點不到**（2026-12-08，levi-strongest）→ `PackedScene.pack()` 在實例上存了 `layout_mode = 0` 覆寫，讀回時把實例自己的 anchors 清掉。存檔前在實例上 `set("layout_mode", 1)` 再 `set_anchors_and_offsets_preset(PRESET_FULL_RECT)`，`.tscn` 裡應看到 `layout_mode = 1`、`anchors_preset = 15`；CanvasLayer 底下不受影響。（[levi-strongest](levi-strongest/tools/build_scenes.gd) `_hub()`）
- **2D 圖立在 60° 俯角的 3D 鏡頭前，看起來被壓扁**（2026-12-08，levi-strongest）→ 直立看板（`lean` 0）被俯角 cos 縮短一半。AI 生的角色本身已是「略俯視」畫法，看板 `lean` 用 0.7～0.8（往鏡頭仰），skill `sprite-actors-3d` §3 的表。
- **GL Compatibility 下 3D 草地、Kenney 模型亮到發白、樹變青色**（2026-12-08，levi-strongest）→ 生圖的草地本身很飽和；把方向光降到 0.5、環境光 0.3、filmic tonemap，草地 shader 再乘色調 (0.55, 0.65, 0.45)。調亮度看「沒有半透明遮罩」的截圖，遮罩下的截圖會騙人。
- **`for t: Node2D in list` 在清單裡有已釋放的節點時，報「Trying to assign invalid previously freed instance」**（2026-12-08，levi-strongest）→ 帶型別的迴圈變數會在賦值當下檢查，迴圈裡的 `is_instance_valid(t)` 來不及擋。可能有已釋放節點的清單，迴圈變數不要寫型別（lambda 的參數也一樣）。回歸測試的做法：先 `free()` 一隻、留在清單裡，再跑一幀；`run_tests.sh` 遇到 SCRIPT ERROR 就會判失敗（[`test_run.gd`](levi-strongest/tests/test_run.gd) 的 `_test_view_3d`）。同一天又遇到一次（×2）：節點在自己的 `_process` 裡 `queue_free()`，可是管清單的人只在 `_physics_process` 的某些狀態下才清（暫停、選卡時不跑），恢復後 `titans[i].dead` 讀到已釋放的節點。清單一律先用 `is_instance_valid` 篩掉；如果別人也拿著同一個陣列，要在原陣列上 `remove_at`，不能換成新陣列。
- **用腳本 `pack()` 重存 scene，`_init` 設預設值的匯出屬性被改壞**（2026-12-09，godot-ui）：子類別在 `_init` 設 `hover_sound` 等預設值時，根節點上刻意的 `unhover_sound = null` 被當成預設值丟掉（變回有聲音），實例上卻多存一份 `_init` 的值（之後改預設值也不會跟著變）→ 重存後 `git diff` 搜尋這類屬性，用文字把 `= null` 補回、刪掉多存的行與沒人引用的 `ext_resource`。
- **改了子 scene 裡子節點的位置，父 scene 裡的實例還在舊位置**（2026-12-09，godot-ui）：實例是 editable children 時，舊值和舊基底相同不會存；基底一改，重存父 scene 就把舊值寫成覆寫 → 改基底後，在同一支修補腳本裡把各實例的那些屬性也設成新值（或清掉），再重存父 scene。
- **收樣式進 Theme 後，獨立打開元件 scene 變回 Godot 預設外觀**（2026-12-09，godot-ui）→ 元件根節點也設 `theme = 同一份 .tres`；它和畫面根節點指向同一個檔，仍然只有一個樣式來源。代價是這個元件放進別的 Theme 時不會換裝，要換裝就另做一個不設 theme 的元件 scene（例如 `fantasy_button.tscn`）。

## 匯出與網頁版

- **匯出版 `FileAccess.file_exists("res://x.ogg")` 是 false** → 一律 `ResourceLoader.exists` 再 `load`。（[CLAUDE.md](../CLAUDE.md) 2026-10-02、[web-release](godot-kit/skills/godot-prototype-to-itch/references/web-release.md#4-匯出版才會出問題的地方)）
- **手機用區網 `http://192.168.x.x` 開，遊戲不啟動**（缺 Secure Context，跟 COOP/COEP 無關）→ 上傳 itch.io Draft 頁、`adb reverse` 後開 localhost，或區網 HTTPS。（[web-release](godot-kit/skills/godot-prototype-to-itch/references/web-release.md#6-用真的瀏覽器驗證匯出版)、[pachinko](pachinko/TODO.md#環境與工具鏈)）
- **匯出只說 "configuration errors"** → preset 開了 `vram_texture_compression/for_mobile=true` 卻沒啟用 ETC2/ASTC；用不到就關掉。（[pachinko](pachinko/TODO.md#環境與工具鏈)）
- **手機 WebGL 上角色全不見**：圖集被壓成桌面專用的 VRAM 格式 → 圖集用 `compress/mode = Lossless`。（[sprite-actors-3d](godot-kit/skills/sprite-actors-3d/SKILL.md#網頁版compatibility的陷阱)）
- **改成只匯出 scene 與相依資源後，用名字在執行時找的檔案默默消失** → 匯出模式維持「Export all resources」。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **以為網頁版大的是引擎** → 先把 pck 按副檔名拆開量：字型與大背景才是大頭（21.6 → 6.8 MB），`.wasm` 改不了。先量再縮。（[CLAUDE.md](../CLAUDE.md) 2026-10-03、[web-release](godot-kit/skills/godot-prototype-to-itch/references/web-release.md#3-大小哪裡佔空間怎麼縮)）
- **Godot Web 拿不到系統字型，整套 CJK 好幾 MB** → 用子集化字型；遊戲新增中文字就重跑 `subset_font.py`，並跑「每個字都有字形」的測試。（[erwin-run](erwin-run/PROGRESS.md#已知的坑)、[pachinko](pachinko/TODO.md#環境與工具鏈)）
- **網頁存檔 console 出現 `Failed to save IDB file system`**（原子寫入的 `.tmp` 改名競態）→ 套 kit 的 `tools/web/patch_idbfs.py`。（[web-release](godot-kit/skills/godot-prototype-to-itch/references/web-release.md#4-匯出版才會出問題的地方)）
- **Compatibility renderer 用 Filmic 加高環境光整片過曝** → seichi-pov 改用 AgX、環境光 0.45。（[seichi-pov](seichi-pov/README.md#已知地雷)）
- **@icons 外掛 import 3,854 個 SVG**、Godot Animated Image v1.2.0 在 Linux／Web 載入失敗 → 各套件的安裝與匯出注意事項見 kit README。（[godot-kit README](godot-kit/README.md#各套件注意事項)）
- **同步 kit 後網頁版 pck 多出約 14 MB**（2026-11-02，kagura-dango）→ 沒用到特效庫的專案在 Web preset 的 `exclude_filter` 加 `addons/proto_kit/vfx/*`（16.1 → 5.1 MB）。（[kagura-dango PROGRESS](kagura-dango/PROGRESS.md)）
- **`build/web` 裡多出 `index.png.import` 之類的檔案，跟著上傳**（2026-11-03，kagura-dango）→ 匯出資料夾在專案裡，Godot 會把它當素材匯入；放一個空的 `build/.gdignore`。
- **本機才有的參考檔（截圖、歌曲副本）被打包進 pck**（2026-11-03，kagura-dango）→ `all_resources` 會包所有匯入過的檔案，gitignore 不影響匯出；上傳前看一次 `exclude_filter`，再在 pck 裡 `grep -ac` 資料夾名確認。
- **在 itch 上用網址參數（`?qa=1`）開除錯模式沒反應**（2026-11-03，kagura-dango）→ 遊戲在 iframe 裡，頁面網址的參數傳不進去；手機測試版的開關做成畫面上可點的按鈕或設定項。
- **網頁版 90 MB、gzip 只省 4%**（2026-11-14，debt-commission）：pck 裡的圖、ogg、壓過的字型本來就是壓縮格式，傳輸壓縮只對 `index.wasm` 有效（38→10 MB）→ 匯出前瘦身內容：kit 的 `tools/web/slim_web.py` 在 `.cache/web-slim` 副本上做字型子集、Lossy WebP、縮開機圖／icon、重壓音樂，原始檔不動；debt-commission 降到 37 MB。（[debt-commission web-slimming](debt-commission/production/release/web-slimming.md)）
- **用 `soundfile` 一次寫完整首 Vorbis，Python 直接 segfault（exit 139），連前面 print 的輸出都沒了**（2026-11-14，debt-commission）→ 開 `SoundFile(…, "w")` 每次寫 65536 個 frame；除錯時加 `python3 -u`，不然看不到死在哪一步。
- **從別的原型複製 `NotoSansTC.ttf` 來用，網頁版有些字變方塊**（2026-11-30，parallax-camp）→ 那是對方專案裁過的子集（2 MB 的 TC 字型多半是子集）。原檔放 `art_src/fonts/`（完整 Noto Sans CJK TC），用 `subset_font.py` 依本專案裁，並在測試裡跑 `font_check.gd`。
- **網頁版直拿時 kit 的「請把手機轉成橫向」是方塊字，在主場景 `_ready` 設 `ThemeDB.fallback_font` 也沒用**（2026-11-30，parallax-camp）→ 子節點比父節點先 ready，標籤已快取預設字型（網頁沒有系統字型）。在 `_enter_tree` 設後備字型，或直接對該標籤 `add_theme_font_override`；文字和 kit 預設相同時不會存進 `.tscn`，字形檢查（跳過 addons/）掃不到，要另外驗。

## 效能

- **draw call 很高，以為是貼圖散在多張** → 每個 Polygon2D／Line2D／`draw_circle` 都單獨一次 draw call；大量重複物件改成共用貼圖的 Sprite2D、同類放同一 z 層（670 → 280）。先一層層 `visible=false` 量。（[CLAUDE.md](../CLAUDE.md) 2026-10-15）
- **shader 特效一個節點一個材質**，大量用會變慢 → 每秒幾十次的命中特效用形狀，限制 `max_shader_effects`。（[pixel-vfx](godot-kit/skills/pixel-vfx/SKILL.md#坑)）
- **可挖地形每擊都卡一下**：每次挖掘重建整座格子岩體的網格＋trimesh 碰撞（7400 格約 30ms）（2026-11-26，one-more-rock）→ 切成 6×6×6 區塊，每擊只重建被改格子及其六鄰所在的區塊（降到 1–2ms）；一般挖掘用 `--headless` 連挖 12 秒量最差幀，不要只看平均。
- **岩塊坍落那一下卡 18–77ms**：`ArrayMesh.create_convex_shape(true, true)` 的簡化步驟很貴（2026-11-26，one-more-rock）→ 執行期產生的剛體直接 `ConvexPolygonShape3D.points = 頂點陣列`。
- **貼地挖時每擊多 8ms**：懸空判定每次從地面 BFS 整座岩體（2026-11-26，one-more-rock）→ 只從剛挖掉的格子的鄰居往外找，碰到地面就停；設搜尋上限（超過當作有根，代價是巨大懸空岩不掉）。
- **每座岩體第一次被敲仍卡 24–32ms**：原始外形第一擊才換成格子網格（2026-11-26，one-more-rock）→ 玩家走近時在背景每幀預建幾個隱藏區塊、碰撞先 `disabled`，第一擊只切換顯示。
- **挖口出現新斷面後，舊外皮仍擋準星或懸在空中**（2026-11-28，one-more-rock）→ 岩材格的中心採樣可能漏掉外殼；依命中區與鄰近失去支撐的外皮裁切，過濾極窄多邊形，讓顯示和碰撞一起更新。最後一格岩材消失時清掉整層外殼。用多條射線比對挖前與挖後的深度，渲染時可把原外殼上色診斷。 [岩體回歸](one-more-rock/tests/excavation_loop.gd)
- **從岩面法線往內找礦片落點，礦片露出後卻被原站位的岩緣遮住**（2026-11-28，one-more-rock）→ 等新碰撞形狀同步後，從玩家原本的視角往挖口中心與鄰近位置射線，確認命中新的裂面且背後仍有岩材，再放可採物。用實際準星回測。 [礦片回歸](one-more-rock/tests/mineral_loop.gd)
- **可挖體積與原始表面用兩種邊界時，反覆裁切仍會留下薄片**（2026-12-01，one-more-rock）→ 初始岩面和碰撞從同一組岩格烘焙，首次破岩切換同源分塊網格。連續挖掘用射線逐次比對已移除岩格的原碰撞位置。 [岩體回歸](one-more-rock/tests/excavation_loop.gd)

## 美術、素材與 AI 生圖

- **AI 生圖前要先問使用者**：直接生成，或只給 prompt；派工單要寫明使用者選了哪個。程序化 Blender 建模不用問。（[AGENTS.md](../AGENTS.md)、[seal-meadow](seal-meadow/PROGRESS.md#注意事項)）
- **素材更新後截圖或測試還是舊圖** → 先 `godot --headless --path . --editor --quit` 重新匯入。（[erwin-run](erwin-run/PROGRESS.md#已知的坑)）
- **生成的插畫被 UI 文字帶蓋住重點** → 生圖前量畫面安全區寫進 prompt，生完在遊戲裡截圖看。（[godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md)）
- **放在兩層 `Parallax2D` 之間的遠景物件整個被擋住，沒人發現** → 在遊戲裡截圖確認看得到。（同上）
- **重複的 `Parallax2D` 要捲走，不要淡出** → 做法見 erwin-run 的 `_ruins_leave()`。（同上）
- **小 sprite 用有損壓縮，alpha 邊緣出現色邊** → 只有大背景用 Lossy（0.9），小 sprite 維持無損。（[art-pipeline](godot-kit/skills/godot-prototype-to-itch/references/art-pipeline.md#匯入設定import-檔要-commit)）
- **3D 渲染轉 sprite，站著時角色比影子高**（腳底線取所有幀的最低像素）→ 動作不要甩到腳底以下。（[seal-meadow 3d-to-sprite](seal-meadow/design/pipeline/3d-to-sprite.md#已知問題)）
- **3D 世界裡的像素角色移動會抖** → 不要對世界座標做像素對齊；角色 sampler 用 nearest、不生 mipmap，地面貼圖反而要 mipmap。（[sprite-actors-3d](godot-kit/skills/sprite-actors-3d/SKILL.md#網頁版compatibility的陷阱)）
- **像素特效的 Bayer 抖動在像素角色旁像破圖** → 用離散輪廓；煙與氣體直接半透明填色。（[pixel-vfx](godot-kit/skills/pixel-vfx/SKILL.md#坑)）
- **Codex 生出來的原畫可能朝左下並被水平鏡像**、`route_media.py resolve` 不驗 key 和餘額、單筆生成可能卡 3 小時 → 細節與做法見 character-sprite-forge。（[character-sprite-forge](godot-kit/skills/character-sprite-forge/SKILL.md#坑)）
- **`codex exec -i 圖片 "prompt"` 回 `No prompt provided via stdin`**（2026-11-09，docs/86 walker）→ `-i` 接多個值，把後面的 prompt 也當成圖片吃掉；prompt 改從 stdin 傳：`echo "..." | codex exec -i ref.jpg -`。
- **Blender 腳本 `bmesh.ops.convex_hull` 後刪內部點，報 `found the same (BMVert/BMEdge/BMFace) used multiple times`**（2026-11-10，docs/86 scout）→ `geom_interior` 和 `geom_unused` 會重疊，合併時先去重：`list({*res["geom_interior"], *res["geom_unused"]})`（已修在 `docs/86/blender_kit.py`）。
- **多足機的烘焙步態對整個機身做正負擺動，站立腳也會沉進地面**（2026-11-12，docs/86 melee／tank 曾下陷 4.5 cm）→ 走路先移除整體上下擺動、待機只做向上的微幅起伏；逐幀量測剛性蒙皮後的腳掌頂點最低高度，確認不低於地面。（[模型驗證](../docs/86/enemy/validate_blends.py)）
- **WSL Codex 的 `uvx mcp-for-blender` 連 Windows Blender 能讀場景，截圖卻找不到檔案**（2026-11-12）→ 兩邊的 `/tmp` 不共用：Codex 插件改啟動 Windows 的 `uvx.exe`，讓伺服器與 Blender 共用 Windows 暫存目錄；`WSLENV` 也要轉交 `BLENDER_MCP_APPS`／`BLENDER_MCP_OPENAI_FORMS`，否則互動視窗工具不會註冊。Blender Lab MCP 和此社群插件都預設用 9876，不能同時佔用。已用真實 Blender 驗證場景、Python、截圖與互動視窗。
- **在 Blender 用 BVH 射線判斷面是否埋在別的零件裡，結果大量漏判或誤判**（2026-11-12，docs/86 模型檢查）→ 射線起點落在封閉形狀內部時不會回報命中，只取面中心又會把大三角形部分露出的情況算成埋住；起點從面往外推 1 cm，每個三角形取 7 個點，分「完全埋住」與「部分穿插」兩類（`asset-gen/tools/check_topology.py`）。
- **零件各自封閉，不代表組裝後都接上了**（2026-11-14，docs/86 Boss）→ 同時檢查世界座標下的接觸／包容組群並目視接縫；接觸或穿插不等於頂點焊接，動作與布林需求要另外檢查。（[Boss 檢查紀錄](../docs/86/enemy/boss/MODEL_AUDIT.md)）
- **拓撲檢查全通過，造型仍可能和參考圖差很多**（2026-11-14，docs/86 Boss）→ 先拆出辨識性部位，比對輪廓、部位連續關係與各視角，再做減面和貼圖；幾何檢查不等於美術相似度驗收。（[重建稿](../docs/86/enemy/boss/rebuild/README.md)）
- **`Parallax2D` 的子貼圖水平挪離平鋪原點時，跨接點會露出缺口**（2026-11-24，parallax-camp）→ 子貼圖從 x=0 填滿 `repeat_size.x`，用層的 `scroll_offset` 對齊構圖；在問題點前後單獨擷取圖層，比對不透明像素總數。（[驗證紀錄](parallax-camp/PROGRESS.md) · [Godot 視差教學](https://docs.godotengine.org/en/stable/tutorials/2d/2d_parallax.html)）
- **角色一跑就變小，跳起才播到蹲姿**（2026-11-25，parallax-camp）→ 分件共用頭身像素尺寸與腳底錨點，用跨步與擺臂畫出跑感；起跳、頂點、下落由實際垂直速度選姿勢，離地後直接進上升。 [旅人分件與驗證](parallax-camp/README.md#角色分件)
- **2D 角色走跑時，踩地的鞋底黏著地面往前滑**（2026-11-25，parallax-camp）→ 先比對碰撞後的實際位移與步態的腳底位移，兩者須在接地期互相抵銷。幀動畫可按移動距離取格，並在需要時補償格間餘量。量單次接地期間同一隻腳相對支撐面的位置，驗證各移動方向及加速、煞車、轉向。Ridge Run 左右方向各量 17 個接地樣本，60 與 144 FPS 下最大漂移均為 1 像素。 [旅人跑步驗證](parallax-camp/PROGRESS.md)

- **匯入 Polyfork GLB 後模型只有白色**（2026-11-27，one-more-rock）→ 檢查網格材質是否使用 `COLOR_0`。有頂點色的網格在匯入時啟用 `vertex_color_use_as_albedo`，保留線性色彩，並重新匯出 Web 驗證。（[匯入腳本](one-more-rock/assets/polyfork/vertex_color_import.gd)）
- **為了讓 UI 用高解析度，把像素世界的 Camera2D 放大 3 倍，結果 `Parallax2D` 各層往上錯位、地面上方露出背景色**（2026-11-30，parallax-camp）→ Parallax2D 用螢幕座標算視差，不跟鏡頭縮放。把世界放進 `SubViewport`（原生 480×270，`SubViewportContainer.stretch_shrink=3`），UI 與傷害數字放在外層高解析度畫布，數字每幀用 `SubViewport.get_canvas_transform()` 換算位置。
- **Kenney mini 角色的動作只播一次就停在最後一格**（2026-12-08，levi-strongest）→ GLB 匯入後的動畫預設不循環；在 `_ready` 把 idle、walk、sprint 等片段設成 `Animation.LOOP_LINEAR`（[`mini_actor.gd`](levi-strongest/scripts/mini_actor.gd)）。這些動畫資源由同一個模型的所有實例共用，設一次就全部生效。另外 mini-forest 的 `rocks-high` 原點在模型中心，不在底部，放置時要往上抬半個高度。

## 音效與手機震動

- **桌面 Chromium 也有 `navigator.vibrate`** → 偵測再加 `navigator.maxTouchPoints > 0` 或 `(pointer: coarse)`，用真瀏覽器驗證；iPhone Safari 沒有這個 API。（[CLAUDE.md](../CLAUDE.md) 2026-10-03、[web-release](godot-kit/skills/godot-prototype-to-itch/references/web-release.md#5-手機震動網頁)）
- **WAV 匯入成 QOA，原始檔仍在專案裡** → 要縮專案就轉 Ogg。（[art-pipeline](godot-kit/skills/godot-prototype-to-itch/references/art-pipeline.md#匯入設定import-檔要-commit)）
- **網頁版（Sample 播放）譜面與音樂差 1～2 拍，headless Chrome 量卻「同步」**（2026-11-03，kagura-dango，修正 11-02 的結論）→ 瀏覽器回報的 `get_playback_position()` 比實際聽到的晚約 1 秒，不能當節奏時鐘；每首歌第一次 `play()` 會卡住主執行緒 0.8～0.9 秒。網頁版改用「`play()` 返回之後」才起算的牆上時鐘減 `get_output_latency()`，手機實聽三關都對上。headless 瀏覽器沒有聲音輸出，只能檢查內部一致，同步一定要用真機耳朵驗；手機測試版用畫面上的時鐘讀數＋可點的時鐘來源切換做 A/B（itch 在 iframe 裡，網址參數傳不進遊戲）。做法已收進 `godot-kit/addons/proto_kit/song_clock.gd`。（[kagura-dango PROGRESS](kagura-dango/PROGRESS.md)）
- **修好時鐘後，玩家的延遲校準值還是錯的（1～2 秒）**（2026-11-03，kagura-dango）→ 校準存在 user://（瀏覽器 IndexedDB），會跨版本留著；讀取時把超出合理範圍（±400 ms）的值歸零，校準結果也夾在範圍內。改了時鐘就假設舊校準全部作廢。

- **爆炸尾音被短光效壽命或回合結算切掉**（2026-11-11，walker-tps）→ 光效結束後讓音效播完並設最長存活上限；結算只清實彈，不清仍在收尾的命中特效。headless 測試退出前 stop 播放器、釋放場景並等待 audio driver 消化移除，避免把未清理的測試資源當遊戲洩漏。（[音效說明](walker-tps/assets/sound/README.md)）
- **敲擊樣本的前置空白拖慢回饋，長尾讓連敲互相遮蓋**（2026-11-28，one-more-rock）→ 保留原檔，裁出接觸點起音的短版並淡掉長尾。連續馬達聲擷取穩定段，接點交疊淡化；一般命中和發現礦物各有自己的觸發。headless 可驗事件路由，音量與延遲要在真機試聽。 [採石場音效](one-more-rock/README.md#音效配方)
- **線性的離線結算（平均傷害 − 平均回血）在「回血剛好抵得過」時算出 0 瓶藥水，實際卻一直在喝**（2026-11-30，parallax-camp）→ HP 是在門檻與滿血之間的反射隨機遊走，變異會讓它跌破門檻。用 μ/(1−e^(−2μD/σ²)) 估每次的有效損耗，並用多個種子的逐刀模擬當參考。（[spec §3](../docs/parallex/spec.md)）
- **離線結算和逐刀模擬的比對忽大忽小（同設定差 0～17%），平均多個種子也壓不下來**（2026-12-01，parallax-camp）→ 稀有但影響大的掉落（中途撿到 +40% 傷害的武器）決定了結果。比對用的配置先拿該地圖能掉的最好武器，再比；另外即時戰鬥若讓攻擊技能吃光 MP，增益會斷掉，跟「增益優先」的結算假設不一致，要替快到期的增益預留 MP。

## 存檔與劇本

- **Dialogic 存的是 timeline 的 `event_index`**，劇本重新轉檔後舊存檔從錯的事件繼續、不報錯 → debt-commission 保留 StoryRunner。存檔位置要用穩定的 id，不要用序號。（[DIALOGIC-EVALUATION](debt-commission/docs/DIALOGIC-EVALUATION.md)）

- **只在啟動檢查存檔版本，開啟後的新檔仍會被自動保存覆寫**（2026-10-31，seal-meadow）→ 寫入前核對現有主檔／備份及待寫快照；恢復備份前比對啟動選定的 bytes，避免把外部新檔換回舊資料；版本不先 int 強轉。這是檢查，不是跨程序檔案鎖。（[存檔保護](seal-meadow/docs/save-protection.md)）
- **把常數從一個 `.gd` 搬到另一個檔後，網頁編輯器的下拉選單悄悄變回內建清單、`test_core.mjs` 報 `null`**（2026-11-12，debt-commission）→ 有工具用 `fetch`／正規式直接讀 `.gd` 原始碼取常數；搬常數前 `grep -rn "<檔名>.gd" tools/` 找出讀它的工具一起改。

## 多 agent 協作（Herdr、Codex、子 agent）

- **用 `herdr agent wait` 與 agent 狀態判斷子 agent 做完了**，狀態會閃成 idle、wait 提早回來 → 派工單指定報告檔，以報告檔出現為完成訊號。（[CLAUDE.md](../CLAUDE.md) 2026-10-02）
- **使用者已開好 Codex pane 時另開新的，新的卡在 CLI 自動更新** → 先 `herdr agent list` 找現成的 pane 並確認空閒；派工單路徑寫絕對路徑；用 pane ID 當目標。跨 agent 合作時 Codex 不用 Luna max。現成的 pane 在忙、只能新開時：Codex 啟動時可能先自動更新，更新完就結束，`herdr agent start` 和 `agent prompt` 照樣回成功、派工單根本沒被讀到 → 派工後幾秒用 `herdr pane read <pane> --source recent-unwrapped` 確認它真的在做，看到「Please restart Codex」就在同一個 pane 重新 `agent start` 再派一次。(×2)（記憶檔 `codex-collab-model`，2026-10-16／10-20）
- **Codex 在 Herdr 裡啟動，`-c` 參數跳警告框擋住它** → 按 Esc 關掉。（[erwin-run](erwin-run/PROGRESS.md#已知的坑)）
- **Codex 幾乎每個指令都要人工核准，使用者不在時整批停住** → 長批次前請使用者用 `/approvals` 放寬，或把產出寫在 Codex 的工作區最後一次搬。（[character-sprite-forge](godot-kit/skills/character-sprite-forge/SKILL.md#坑)）
- **不要假設上一個 agent 開的伺服器還活著** → 先確認再用。（[dreamling-idle/PROGRESS.md](dreamling-idle/PROGRESS.md)）
- **派工單的壞味道**：把使用者之後會改的東西寫死在 agent 記憶裡、「故意弄壞一次」講得不具體、審查規則到第二階段才講 → 見 agent-workflow。（[agent-workflow](godot-kit/skills/godot-prototype-to-itch/references/agent-workflow.md#教訓派工單的壞味道)）
- **`herdr agent start --kind claude` 逾時，pane 裡顯示 `zsh: command not found: claude`**（2026-11-13，mortal-city）：主 session 的 claude 在 `~/.claude/local/`，新開 pane 的 shell PATH 沒有它 → 啟動前先 `herdr pane run <pane> 'export PATH="$HOME/.claude/local:$PATH"'`，再 `agent start`。
- **Codex CLI 0.172 起 `--full-auto` 不能用、`-m gpt-6.1-sol` 自動換成 `gpt-6.2-sol low`、啟動先跳更新選單吃掉第一則派工**（2026-12-09，godot-ui）→ 自動核准改用 `--approve-for-me`；模型寫 `-m gpt-6.2-sol -c 'model_reasoning_effort="medium"'`；`agent start` 後先 `agent read --source visible`，看到更新選單按 Esc（跳過，之前更新下載會卡住）再送 `agent prompt`，送完確認狀態是 working。別的 repo 正在用的 Codex pane 不要拿來派這邊的工作，在自己的 tab 另開。

## 各原型專屬

只屬於單一遊戲的調校與設計教訓，留在原型自己的文件：

| 原型 | 位置 | 內容 |
|---|---|---|
| pachinko | [TODO.md「踩過的坑」](pachinko/TODO.md#踩過的坑) | 盤面物理（打出軌道位置、入賞率的旋鈕是誘導釘開口）、球數經濟的順序 bug、演出時序 |
| seichi-pov | [README「已知地雷」](seichi-pov/README.md#已知地雷) | MultiMesh、滾輪事件、曝光 |
| erwin-run | [PROGRESS「已知的坑」](erwin-run/PROGRESS.md#已知的坑) | Codex 啟動、重新匯入、scene 產生器、字型子集 |
| seal-meadow | [PROGRESS「注意事項」](seal-meadow/PROGRESS.md#注意事項)、[3d-to-sprite「已知問題」](seal-meadow/design/pipeline/3d-to-sprite.md#已知問題) | 改 scene 的方式、測試的固定前提、3D 轉 sprite 流程 |
| horde-25d | [README](horde-25d/README.md) | 低角度廣角鏡頭的遮擋對策、材質存檔 |
| debt-commission | [DIALOGIC-EVALUATION](debt-commission/docs/DIALOGIC-EVALUATION.md)、[PLAN-LOG-AVATAR-TUTORIAL](debt-commission/docs/PLAN-LOG-AVATAR-TUTORIAL.md) | 劇本系統選型、`ui_style_role` 覆寫 |
| sugarcane-tanks（已搬出 repo） | skill [godot-prototype-to-itch](godot-kit/skills/godot-prototype-to-itch/SKILL.md) | 測試與平衡量測、打擊感、網頁匯出整套做法 |
| walker-tps | [README「已知的坑」](walker-tps/README.md#已知的坑) | 四足 IK 步態：可及範圍、支撐期長度、整組緊急抬腳；跳躍越過外牆後無越界恢復（待修） |
| one-more-rock | [PROGRESS「專案調校心得」](one-more-rock/PROGRESS.md#專案調校心得) | 採掘破壞量與掉落顆數獨立調校、礦片與工坊聲音分工、已知礦物的加工和庫存 |
