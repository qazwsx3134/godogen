# 共用花草

將 meadow.gd 和 meadow.gdshader 一起放入遊戲的 res://assets/flora，腳本掛在一個 MultiMeshInstance3D。兩份使用範例是 Cozy Isle 的 IslandPivot/Meadow 和 Levi 的 GiantForest/Meadow。更新時比對這兩個檔案，各專案保留自己的 uid。

每個花草批次共用一個 ArrayMesh 表面。每株有兩個交叉立面與一個水平面，合計 12 頂點、18 索引。每格的株數固定，索引與頂點依株數排好，UV2 存相對根部位置。渲染器管理頂點、索引及實例緩衝區。Mobile Vulkan 透過 RenderingServer.multimesh_allocate_data 的 use_indirect 提交索引間接繪製，Compatibility 用一般實例化。單次繪製指一台相機的可見花草 pass，關閉投影。樹、建築、地面各自繪製。

- 在節點 ready 後呼叫 reserve(格數上限, 局部包圍盒)。預先設定 plants_per_cell、plant_size、scatter。重新 reserve 會清空所有格子。
- set_cell(格座標, 局部中心, 品種, 生長比例) 只更新變動格，erase_cell 用尾格補空位。Cozy 的地形重建仍掃描島嶼，花草比對後跳過未變動的格子。生長比例屬於執行期資料。
- 每格對應一個 MultiMesh 實例，包含一組 3×4 變換與四個自訂浮點數。只改品種或生長時只呼叫一次自訂資料更新。每格 100 株時，100 萬株共 1 萬格，按每格 64 bytes 估算實例資料約 0.64 MB，另計共用網格、貼圖和引擎快取。每格用座標雜湊決定旋轉與種子，格內由 VERTEX_ID 除以 12 取得株序，移除其他格時姿態保持穩定。
- 四種植被的索引拓撲一致。若日後需要混合不同拓撲，手動查起點表與索引表仍須處理單次繪製的固定索引數，以及不同網格的頂點屬性。可先按拓撲分批量測。
- 四層 Texture2DArray 的格式均為 64×32 RGBA8，含 mipmap。每層左半莖葉、右半花冠。品種 0、1、2 為白、黃、粉，3 為草。RGBAF 參數表每種一列，第一欄是高度、受風係數、根部亮度、預留值，第二欄是調色。
- material.set_shader_parameter 可調 wind、tint、ao、palette、shade。shake、outline、wind_field 預設關閉，描邊多兩次片段取樣，風場需指定 gusts 紋理並增加頂點取樣。不同拓撲請另建批次。
- Godot 4.7.0 5b4e0cb0f 的間接指令緩衝區在重新分配時需額外釋放。_release_batch 僅對該版生效，參見 [mesh_storage.cpp](https://github.com/godotengine/godot/blob/4.7-stable/servers/rendering/renderer_rd/storage_rd/mesh_storage.cpp#L1410-L1452)。

在 prototypes/cozy-isle 下執行。圖形驗證需要視窗環境，桌面 Linux 可加 xvfb-run -a。

```sh
godot --headless -s tests/test_meadow.gd
godot --rendering-method gl_compatibility -s tests/test_meadow.gd
godot --rendering-method mobile -s tests/test_meadow.gd -- --million
```

壓力測試為 100×100 格，每格 100 株。Vulkan llvmpipe 實測指令 [1800, 10000, 0, 0, 0]，可見 pass 一次繪製、六百萬三角形。相機只看見局部，整批仍提交。這項測試驗證提交量，未量測實機 FPS，遊戲使用各自的場景密度。
