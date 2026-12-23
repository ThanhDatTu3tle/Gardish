# Gói Tripo cho món ăn hạng 1 (xe bánh mì)

✅ Fen chốt hướng làm 23/12/2026. Phong cách chung: skill `cozy-handpainted-3d` (gần thật, gọn, cạnh rõ, không mập).

## Chia việc

7 món (`data/recipes.json`, dòng `vn_banhmi`, hạng 1) dùng **3 model Tripo**. Topping, đĩa, xửng tre, lá chuối dựng bằng code: nét, rõ màu, dễ thêm bớt; để Tripo nặn cả món thì topping dính thành một khối, khó tô.

| Món | Tripo | Code | Fen chốt 24/12 |
|---|---|---|---|
| Bánh mì thịt, bánh mì thịt nướng | ổ bánh ruột trống | nhân | |
| Bánh bao thịt | cái bánh | nhân ở nửa cắt | 2 cái to + **nửa cái cắt đôi** thấy nhân thịt, trứng cút |
| Há cảo | một viên | xửng, chén tương | **6 viên** quanh **chén tương** |
| Bánh dày kẹp chả | | tất cả | **3 cái**, khoanh chả to **lòi ra ngoài** |
| Xôi mặn | | tất cả | xôi ít lại, **nhiều topping**: chả lụa, lạp xưởng, trứng cút, chà bông, hành |
| Bánh mì nướng đường phố | | tất cả | mỗi miếng đủ chả lụa, lạp xưởng, trứng cút, chà bông, hành, tương ớt |

Ổ bánh để ruột trống vì nhân dính liền vỏ thì khó tô màu tách ra, và một model dùng được cho hai món.

## Tên file (chép vào `assets/models/`)

| Thứ tự | Tên file | Polycount |
|---|---|---|
| 1 ✅ | `banh-mi.glb` | 600 |
| 2 ✅ | `banh-bao.glb` | 500 |
| 4 ✅ | `ha-cao.glb` | 500 |

Mức thấp nhất của Smart Mesh P1 là 500 tam giác.

Cài đặt: Smart Mesh, Triangle, Number of Generation = 1, xuất GLB. **Chưa cần bước Texture**, mình tô màu trong Godot như xe cộ. Model nào dính liền một khối, tô không ra thì mới chạy Texture cho riêng model đó.
Làm `banh-mi.glb` trước, gắn thử thấy hợp rồi mới làm tiếp.

**Khác mẫu chung của skill:** ảnh món ăn **không có đĩa, không có đế**, vì đế dính vào món là phải cắt ra.

## Luật dùng Tripo qua MCP ✅ (fen chốt 23/12)

1. Fen duyệt **ảnh** rồi mới dựng 3D.
2. Mỗi lần dựng **không quá 70 credit** thì làm luôn, không cần hỏi. Hơn 70 thì báo số và chờ fen gật.
3. Luôn dùng **Smart Mesh, P1.0 (Fast)**: 35 credit một model. **Không dùng P2.0** (100 credit). Topology tùy món, mặc định Triangle.
4. Texture và Rig: chỉ chạy khi fen đồng ý.

Qua MCP không có lượt thử hay lượt làm lại miễn phí. Bảng giá tham khảo: `.claude/skills/tripo-studio-mcp/references/credit-rules.md`.

## Chuỗi làm một món ✅

1. Nặn ảnh bằng shader trong `tools/concept/` (`banh_mi`, `banh_bao`, `ha_cao`; phần chung `mon_an.gdshaderinc`): `godot --path tools/concept -- --chars=banh_mi --out=<thư mục> --w=1200 --h=900 --tall=1.42 --cy=0.06 --pitch=27 --views=a:24`. MCP không tạo được ảnh từ chữ; món khó nặn thì fen làm ảnh ở Gemini hoặc tab Image của Tripo.
2. Fen duyệt, tải ảnh lên, dựng `smart_mesh` + `Nexus-v1.0-20260214` + `texture=false`, xuất GLB.
3. GLB tải về bị nén meshopt, Godot không đọc được: `npx @gltf-transform/cli dequantize vào.glb ra.glb`. Món đặt nhiều cái trên một đĩa thì giảm mặt thêm: `weld` rồi `simplify --ratio 0.27 --error 0.08` (há cảo còn khoảng 120, bánh bao khoảng 290 tam giác).
4. Model làm qua MCP **không hiện trong Assets trên web**, và MCP cũng không thấy model làm trên web. Credit vẫn trừ chung.

## Prompt

### 1. Ổ bánh mì - `banh-mi.glb`

> Stylized 3D cozy game-ready asset of a single short Vietnamese banh mi baguette, golden crispy crust with two shallow diagonal scores and slightly pointed ends, sliced open lengthwise along one side like an open mouth, completely empty inside with visible cream-colored crumb, no filling at all, small food prop, appetizing, readable at a glance, true-to-life proportions, crisp edges with small corner radius, slightly angular planes, not chubby, not inflated, not puffy, hand-painted brush shading, soft baked ambient occlusion in the opening, semi-matte surface, 3/4 studio view, isolated object, no plate, no base, no paper, solid dark charcoal background (#2B2E33), no text, no watermarks. clean front 3/4 view, clear silhouette, simple readable parts for quad retopology

### 2. Bánh bao - `banh-bao.glb`

> Stylized 3D cozy game-ready asset of a single Vietnamese steamed pork bun (banh bao), off-white smooth dough, slightly flattened dome with a flat bottom, about ten bold twisted pleats meeting in a small swirl at the top, small food prop, appetizing, readable at a glance, true-to-life proportions, clearly carved pleats, not a perfect ball, not inflated, hand-painted brush shading, soft baked ambient occlusion between pleats, semi-matte surface, 3/4 studio view, isolated object, no plate, no base, no paper, solid dark charcoal background (#2B2E33), no text, no watermarks. clean front 3/4 view, clear silhouette, simple readable parts for quad retopology

### 4. Há cảo - `ha-cao.glb`

> Stylized 3D cozy game-ready asset of a single steamed shrimp dumpling (har gow), half-moon shape with a flat bottom, seven bold pleats along the curved front edge, opaque milky white wrapper with a faint warm pink tint in the belly, small food prop, appetizing, readable at a glance, true-to-life proportions, crisp carved pleats, not chubby, not inflated, hand-painted brush shading, soft baked ambient occlusion between pleats, semi-matte surface, 3/4 studio view, exactly one dumpling, isolated object, no steamer, no plate, no base, solid dark charcoal background (#2B2E33), no text, no watermarks. clean front 3/4 view, clear silhouette, simple readable parts for quad retopology


## Món xuất hiện ở đâu trong game ✅ (23/12)

`scripts/view/dishes.gd` (hình món, đĩa) và `_sync_dishes()` trong `greybox.gd` (đặt vào cảnh):

1. Quầy ra món: đúng món đã nấu, trên đĩa.
2. Tay bồi bàn khi bưng (hai tay đưa ra trước, tối đa hai đĩa).
3. Trước mặt từng khách, vơi dần khi ăn; ăn xong còn đĩa dơ có vụn, dọn thì mất.
4. Để sau: hình trong thực đơn; khách mua mang về chưa cầm món.

Hạng 2, 3 chưa có hình riêng, dùng chung một phần cơm.

Cỡ món phóng khoảng 1,2–1,3 lần đời thật để đọc được từ góc nhìn mặc định. Đồ ăn mỗi món tối đa 1.000 tam giác (có test), vẽ gộp theo món, không viền, không bóng. Thử tải 20 món cùng lúc: 204.960 tam giác mỗi khung, 60 fps trên PC; đã nhỉnh hơn mức 200.000, thêm đồ mới thì phải gọt chỗ khác.

## Hạng 2, hạng 3 (để sau)

Hơn 40 món, nhưng gom theo nhóm thì ít model: món nước (phở, bún, hủ tiếu, miến) chung một tô và nước, chỉ đổi sợi và đồ bày; cơm chung một đĩa cơm; sinh tố, nước ép chung một ly đổi màu. Chia nhóm khi làm tới Quán ăn.
