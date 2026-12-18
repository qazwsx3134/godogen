# 用 Google Flow（Veo）生成戰鬥音效的 prompt

每支 8 秒影片裝 2～4 個音效，標題依出現順序列出事件檔名，聲音方向照 [TODO.md](../assets/sfx/TODO.md)。畫面不會進遊戲，只用來讓模型發出對的聲音。

## 流程

1. 整段 prompt 貼進 Flow 生成，mp4 以段號命名（例如 `12.mp4`）放到 `assets/video_vfx/`（有 `.gdignore`，不會匯入或打包）。
2. 在 `tools/cut_sfx.py` 的 `CUTS` 填起點、長度、淡出與目標音量，執行 `python3 tools/cut_sfx.py <事件名>`，輸出到 `assets/sfx/<事件名>.ogg`。
   - 要疊兩個聲音時填 `LAYERS`（例如 `catch_body` 是悶響疊上降低音高的金屬聲）。
   - 從接觸點起音，去掉前置空白，結尾淡出。
   - 目標音量取原本合成音最大的 100 毫秒；限幅超過約 7 dB 時改調低目標。
   - 聽起來有轟隆拖尾時，先量低頻，再決定要不要切（第 1 段切了 200 Hz 以下，第 2～11 段不用）。
3. `godot --headless --import`，重新啟動遊戲試聽，再更新 TODO.md。`jet` 的匯入設定要保持 `loop=true`。

## 寫法

- 要：明亮日光、手機紀錄片感、正常速度、真實小道具或工地、固定鏡頭。
- 不要：黑背景、極近特寫、煙霧火花、戰鬥場面、作品或角色名。這些會讓聲音變成電影預告片，帶一條很長的低頻尾巴。
- 揮空氣的動作（揮刀、甩棍、擺木樑）在「completely dry and dead」的寫法下幾乎沒有聲音。改用本來就很響的東西（跳繩、羽球拍、帆布），寫明風切聲是全片最大聲，並拿掉 dead、total silence。
- 要快的動作（揮砍、拔刀）要寫 real-time speed, not slow motion、一瞬間完成、motion blur，並排定每一次的秒數。只寫 fast 會拍成慢慢切、慢慢拔。
- 音軌混進音樂或人聲就重新生成。某一個聲音一直做不好，才拆成單獨一支：同一個動作重複 4 次，每 2 秒一次，再挑最好的。

## 狀態

| 段 | 狀態 |
|---|---|
| 1 | 已接入。來源 `Grappling_launcher_firing_and_re…_6f200b78.mp4`，起點＋長度（秒）：0.314＋0.18、2.446＋0.20、5.00＋0.35（+3 dB）、6.522＋0.11；全部 `highpass=f=200:p=2` 兩次。`reel` 已改用第 14 段，`hook_fire` 疊上第 14 段的繃繩聲（見 `tools/cut_sfx.py`） |
| 2～11 | 已接入，裁切點在 `tools/cut_sfx.py`。其中 `slash`、`spin`、`swipe`、`warn`、`boss_phase` 不用，改用第 12、13 段 |
| 12～13 | 已接入，裁切點同上。羽球拍的風聲仍很小（放大 28 dB 才夠），`slash` 若聽得出雜訊就單獨重做一支 |
| 14 | `reel` 與 `hook_fire` 的繃繩尾段已接入。拔刀太慢、沒有金屬鳴響，不用 |
| 15～16 | 待生成：`slash`、`pursuit`，目前用舊音檔。第 15 段第一版動作太慢，不用 |

## 14｜收線、繃繩、出鞘：`reel` → `hook_fire` 的繃繩尾段 → `pursuit`

```
Plain documentary phone video, bright daylight, a small cluttered workshop bench, real-time speed, static camera, the microphone is very close to the moving object.
[00:00-00:03] A metal spinning fishing reel is cranked as fast as possible and the thin line races back in, then suddenly pulls tight. SFX: very fast high-pitched zipping whirr that rises in pitch and stops dead with one tight snap of the line.
[00:03-00:05] A slack braided steel cable is yanked tight once between two steel hooks. SFX: one short hard cable snap with a tense creaking twang.
[00:06-00:08] A long steel sword is pulled out of a metal scabbard in one very fast motion. SFX: one clean bright metal scrape that ends in a short ringing shing.
Audio: every sound is loud and clear, close-microphone recording, natural and direct. Silence between sounds. No footsteps, no reverb, no echo, no cinematic boom, no music, no voices.
```

## 15｜一刀砍斷、噴濺：`slash`（重寫）

第一版拍廚房切肉，動作太慢。改拍武士試斬：濕草蓆捲是試刀用來代替人體的材料，一刀就斷。同一刀重複 4 次，挑最好的。

```
Plain documentary phone video, bright daylight, an outdoor Japanese sword dojo yard, real-time speed, not slow motion, static camera, the microphone is very close to the target.
A samurai sword master performs tameshigiri on thick rolled straw mats soaked with water. Four separate cuts, one every two seconds: at 00:01, 00:03, 00:05 and 00:07.
Each cut is one explosive full-power diagonal slash at maximum speed with motion blur. The blade passes through in a fraction of a second, the top half drops and water bursts out.
SFX for each cut: a very short sharp blade whoosh, instantly followed by one heavy wet meaty slice and a quick splash of liquid spray.
Audio: every cut is loud, sudden and clear, close-microphone recording, natural and direct. Silence between cuts. No shouting, no footsteps, no reverb, no echo, no cinematic boom, no music, no voices.
```

## 16｜快速拔刀、互砍：`pursuit`，備用給 `slash`

```
Plain documentary phone video, bright daylight, an outdoor Japanese sword dojo yard, real-time speed, not slow motion, static camera, the microphone is very close to the swords. Two separate shots.
[00:00-00:04] Shot one: a samurai performs iaijutsu quick draws, two separate draws at 00:01 and 00:03. Each time the steel sword snaps out of its scabbard in a fraction of a second with motion blur. SFX for each draw: one very fast metal scrape that ends at once in a loud, bright, ringing SHING.
[00:04-00:08] Shot two: two samurai in armor duel at full speed, four fast exchanges. SFX: sharp blade whooshes and hard bright steel-on-steel clashes, each one sudden and separate.
Audio: the steel sounds are loud, bright and clear, close-microphone recording, natural and direct. No shouting, no footsteps, no reverb, no echo, no cinematic boom, no music, no voices.
```

## 12｜重做風切：`slash` → `spin` → `swipe`

```
Plain documentary phone video, bright daylight, a quiet sports hall, real-time speed, static camera, the microphone is very close to the moving object.
[00:00-00:02] A badminton racket is swung once, as hard as possible, right next to the microphone. SFX: one loud, sharp, very fast air swish.
[00:02-00:05] A thin steel-cable jump rope spins at maximum speed. SFX: loud, fast, rhythmic whipping whirr, each rotation clearly audible, speeding up.
[00:06-00:08] A huge heavy canvas tarp on a long pole is swung once past the microphone. SFX: one loud, deep, wide whoosh of air with a heavy cloth flap.
Audio: the air whooshes are the loudest sounds in the video, loud and clear, close-microphone recording. Nothing is hit or touched. No footsteps, no impacts, no reverb, no echo, no cinematic boom, no music, no voices.
```

## 13｜重做預警與破防：`warn` → `boss_phase`

```
Plain documentary phone video, bright daylight, real-time speed, static camera. Two separate shots.
[00:00-00:03] A very large horse stands close to the microphone and sharply draws in air through its nostrils, twice. SFX: short, loud, deep, hoarse intake of breath, clearly audible.
[00:04-00:08] A thick stone slab under a hydraulic press suddenly splits in two and the pieces collapse. SFX: one very loud sharp crack, then a short heavy burst of breaking stone chunks.
Audio: loud and clear close-microphone recording, natural and direct. No machine noise, no reverb, no echo, no cinematic boom, no music, no speech.
```

## 2｜瓦斯：`launch` → `turn` → `jet` → `empty`

```
Plain documentary phone video, bright daylight, a small cluttered workshop bench, real-time speed, static camera. A hand-sized compressed-air blow gun connected to a small steel bottle.
[00:00-00:01] One hard full-power blast of air. SFX: short punchy air blast with an instant attack and an instant stop.
[00:02-00:03] One quick light tap of the trigger. SFX: very short sideways air spit.
[00:03-00:06] The trigger is held down. SFX: constant steady air hiss, perfectly even volume and tone.
[00:07-00:08] The bottle is empty and the trigger is pulled once. SFX: one dry hollow valve click with no air.
Audio: raw mono close-microphone recording in a small carpeted room packed with foam, completely dry and dead. Total silence between sounds. No reverb, no echo, no bass rumble, no cinematic boom, no music, no voices.
```

## 3｜命中：`hit` → `heavy` → `critical` → `kill`

```
Plain documentary phone video, bright daylight, a small kitchen table, real-time speed, static camera. A long thin steel knife and fresh watermelons wrapped in damp leather.
[00:00-00:02] One quick shallow cut. SFX: very short crisp slice with a wet snap.
[00:02-00:04] One strong deep chop. SFX: short dense thud with a thick wet crunch.
[00:04-00:06] One extremely fast clean cut. SFX: bright piercing steel ring on top of a clean slice.
[00:06-00:08] One final cut splits the melon in half, the knife stops hard on the board. SFX: fast ripping split ending in one firm accent knock.
Audio: raw mono close-microphone recording in a small carpeted room packed with foam, completely dry and dead. Every sound stops instantly. Total silence between sounds. No reverb, no echo, no bass rumble, no cinematic boom, no music, no voices.
```

## 4｜刀與扳機：`slash` → `blade` → `clang` → `aim`

```
Plain documentary phone video, bright daylight, a small cluttered workshop bench, real-time speed, static camera. A long thin flexible steel blade, a metal handle with a trigger, and a thick steel plate.
[00:00-00:02] The blade is whipped through the air once. SFX: very short sharp airy swish.
[00:02-00:04] The blade is pushed into the handle and locks. SFX: two crisp mechanical clicks in quick succession.
[00:04-00:06] The blade hits the steel plate and bounces off. SFX: one hard bright metal clang with a glassy edge, quickly damped by hand.
[00:06-00:08] A finger half-presses the trigger. SFX: one tiny soft spring click.
Audio: raw mono close-microphone recording in a small carpeted room packed with foam, completely dry and dead. Every sound stops instantly. Total silence between sounds. No reverb, no echo, no bass rumble, no cinematic boom, no music, no voices.
```

## 5｜釘入與撞擊：`catch_wood` → `catch_body` → `tree` → `bounce`

```
Plain documentary phone video, bright daylight, a small backyard workshop, real-time speed, static camera. A small steel hook, a dry log, a thick leather punching bag, a leafy tree branch and a stone slab.
[00:00-00:02] The hook is driven into the dry log. SFX: short low woody thunk with splitting fibers.
[00:02-00:04] The hook is driven into the thick leather bag. SFX: short dull dense thud.
[00:04-00:06] A sandbag hits the branch. SFX: bark crack with a brief rustle of leaves.
[00:06-00:08] A leather boot kicks the stone slab. SFX: one short solid slap on stone with a little grit.
Audio: raw mono close-microphone recording, completely dry and dead. Every sound stops instantly. Total silence between sounds. No reverb, no echo, no bass rumble, no cinematic boom, no wind, no music, no voices.
```

## 6｜身體碰撞：`masonry` → `body_bump` → `land` → `hurt`

```
Plain documentary phone video, bright daylight, a small backyard workshop, real-time speed, static camera. A stack of loose bricks and roof tiles, a heavy gym mat, a wooden floor and a heavy boxing bag.
[00:00-00:02] A sandbag hits the stack of bricks and tiles. SFX: short brick knock with rattling tiles.
[00:02-00:04] A sandbag bounces off the thick gym mat. SFX: short soft low thump with a rubbery bounce.
[00:04-00:06] Two leather boots land on the wooden floor, buckles and straps shaking. SFX: one short boot landing with a small jingle of metal buckles.
[00:06-00:08] A glove hits the boxing bag and the boxer breathes out sharply. SFX: one short muffled punch followed by one quick sharp breath.
Audio: raw mono close-microphone recording, completely dry and dead. Every sound stops instantly. Total silence between sounds. No reverb, no echo, no cinematic boom, no music, no speech.
```

## 7｜風切：`spin` → `pursuit` → `magnet` → `transition`

```
Plain documentary phone video, bright daylight, a small workshop, real-time speed, static camera. A thin bamboo stick, a rope and a handheld vacuum hose.
[00:00-00:02] The stick is spun very fast in a circle for one second, then stopped by hand. SFX: rapid repeated airy swishes speeding up, then an instant stop.
[00:02-00:04] The rope is whipped once past the microphone. SFX: one fast airy whip passing very close to the ear.
[00:04-00:06] The vacuum hose is switched on and speeds up. SFX: thin airy suction rising smoothly in pitch and volume, then an instant stop.
[00:06-00:08] A light cloth is waved away slowly. SFX: one soft airy swish fading out.
Audio: raw mono close-microphone recording in a small carpeted room packed with foam, completely dry and dead. Total silence between sounds. No reverb, no echo, no bass rumble, no cinematic boom, no music, no voices.
```

## 8｜巨人重量：`step` → `stomp` → `fall` → `boss_slam`

```
Plain documentary phone video, bright daylight, an open construction site with packed dirt, real-time speed, static camera. A crane drops heavy concrete blocks, each one bigger than the last.
[00:00-00:02] A one-ton block is set down firmly. SFX: one short deep ground thud.
[00:02-00:04] A bigger block drops onto gravel. SFX: one hard heavy impact with crunching stones.
[00:04-00:06] A long thick tree trunk topples flat onto the dirt. SFX: one wide heavy body-like thump that fades quickly.
[00:06-00:08] The biggest block crashes down and cracks the ground. SFX: one massive impact with breaking earth and falling debris.
Audio: raw close outdoor recording, natural and direct, each impact hits immediately and fades within one second. Silence between impacts. No engine noise, no wind, no reverb, no echo, no cinematic boom, no music, no voices.
```

## 9｜巨人攻擊：`swipe` → `dart` → `rush_hit`

```
Plain documentary phone video, bright daylight, an open construction site with packed dirt, real-time speed, static camera.
[00:00-00:02] A long heavy wooden beam hanging from a rope swings once past the microphone. SFX: one wide low heavy whoosh of air.
[00:03-00:05] A heavy wooden crate is yanked suddenly across the gravel. SFX: one short rough scrape with an explosive start.
[00:06-00:08] A heavy sack on a rope swings in fast and slams into a wooden wall. SFX: one quick rush of air ending in a blunt heavy hit.
Audio: raw close outdoor recording, natural and direct, every sound stops quickly. Silence between sounds. No engine noise, no wind, no reverb, no echo, no cinematic boom, no music, no voices.
```

## 10｜預警與破防：`warn` → `boss_warn` → `boss_phase`

```
Plain documentary phone video, bright daylight, real-time speed, static camera. Three separate shots.
[00:00-00:02] A very large leather bellows is pulled open once. SFX: one short deep hoarse intake of air.
[00:02-00:05] A large brown bear rests behind a thick fence and growls. SFX: one low throaty growl slowly rising in intensity.
[00:06-00:08] A hammer shatters a thick slab of clear ice on a stone table. SFX: one hard crack and a bright burst of breaking crystal pieces.
Audio: raw close recording, natural and direct, every sound stops quickly. Silence between sounds. No reverb, no echo, no cinematic boom, no music, no speech.
```

## 11｜補給：`drop` → `gear_drop` → `pickup`

```
Plain documentary phone video, bright daylight, a small cluttered workshop bench, real-time speed, static camera. A small metal canister, a small wooden chest with a metal latch and a canvas pouch.
[00:00-00:02] The metal canister is dropped a few centimeters onto the bench. SFX: one light short metal tap.
[00:03-00:05] The wooden chest is set down and its latch snaps. SFX: one short wooden knock followed by a small metal clasp.
[00:06-00:08] The canister is pushed into the canvas pouch. SFX: one quick cloth rustle with a soft click.
Audio: raw mono close-microphone recording in a small carpeted room packed with foam, completely dry and dead. Every sound stops instantly. Total silence between sounds. No reverb, no echo, no bass rumble, no cinematic boom, no music, no voices.
```

## 不用影片做

`combo`、`relay`、`gear`、`collected`、`clear`、`unlock`、`revive`、`defeat` 是有音高的提示音或短旋律，影片模型控制不了音準，留合成音或另外製作。
