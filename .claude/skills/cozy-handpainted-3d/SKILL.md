---
name: cozy-handpainted-3d
description: Soạn prompt ảnh concept cho mọi vật 3D của Gardish (bàn ghế, xe, nguyên liệu, món ăn, nhân vật) theo một phong cách chung - tỉ lệ gần thật, gọn, cạnh rõ, vẽ tay, bán mờ - để đưa vào Image-to-3D của Tripo. Dùng mỗi khi cần "vẽ ảnh mẫu cho model", "dựng model X", "tạo prompt Tripo/Gemini", hoặc người dùng gõ @cozy_handpainted_3d kèm tên món.
---

# Cozy Handpainted 3D - phong cách chung cho model Gardish

Mục đích: mọi model (bàn, ghế, xe, tô phở, nhân vật...) ra **cùng một gu** dù tạo ở các lần / công cụ khác nhau.
Quy trình: **ảnh concept (Gemini hoặc tab Image của Tripo) -> Tripo Image-to-3D (Smart Mesh) -> GLB -> đo ngân sách -> gắn vào game**.
Ảnh mẫu `reference-ghe-nhua.jpg` (ghế nhựa đỏ) dùng cho **màu, chất liệu, nét cọ**; riêng dáng thì đã đổi (xem ngay dưới), đừng làm mập như ảnh.

**Hướng đã chốt 22/12/2026:** đồ vật và món ăn **bám sát hình dáng, tỉ lệ thật**, chỉ cách điệu nhẹ: gọn, chân và nan mảnh, cạnh vát rõ. Không lùn mập, không phồng. Chibi đầu to chỉ dành cho **nhân vật**. Lý do: bám đồ thật thì món ăn và các model sau dễ làm và đồng bộ hơn. Luôn ưu tiên có **ảnh chụp thật** để bám theo.

**Gộp 23/12/2026 với bản skill fen dùng trong Gemini.** Lấy thêm: tách món rời cho dễ dựng, dọn người và đồ thừa trong ảnh thật, câu cấm vẽ mã màu thành chữ. Chỗ khác nhau thì theo bản này: Gemini ghi "slightly chunky", ở đây giữ **gần thật, không mập** (chốt 22/12); phần Three.js bỏ vì game dùng Godot.

## Khi được gọi

1. Hỏi / suy ra: **món gì**, thuộc **loại nào** (đồ vật / món ăn / nhân vật), **quán nào** (vn, jp, kr, oc - lấy màu theo bảng dưới).
2. Nếu có **ảnh chụp thật** để bám sát (đồ văn hoá đặc trưng): dùng mẫu "Có ảnh tham chiếu". Không có: dùng mẫu "Từ chữ".
3. Điền mẫu, trả lại **một khối prompt tiếng Anh** để người dùng dán vào Gemini / Tripo. Không tự gọi API, không tốn phí.
4. Nhắc ngắn đúng cài đặt Tripo ở mục "Cài đặt Tripo".
5. Sau khi người dùng có GLB: đo theo ngân sách rồi mới gắn vào game (mục "Sau khi có GLB").

## Nhận diện hình ảnh

- **Phong cách:** stylized 3D cozy game-ready, tỉ lệ **gần thật**, gọn, hình bóng rõ, cạnh **vát gọn, hơi góc cạnh** (bo góc nhỏ), tô cọ vẽ tay, tối ở khe (ambient occlusion mềm).
- **Bề mặt:** bán mờ (đất sét / gỗ / nhựa mờ). Không bóng loá, không chrome, không neon.
- **Khung hình:** góc nhìn 3/4 như studio, vật đặt trên **một đế đá hoặc gỗ nhỏ**, nền **xám than đặc** `#2B2E33` để dễ tách hình. **Riêng nhân vật: không đế, nền xám nhạt trơn, nhìn thẳng từ trước** (đế dính vào chân là không gắn xương được).
- **Một chi tiết "kể chuyện"** mỗi vật (vết sứt, nắp lệch, đôi đũa xoè) - chi tiết to, đọc được từ xa.

### Màu (mặc định, ghế nhựa đỏ)

| Vai trò | Mã |
| --- | --- |
| Màu chính của vật | `#D94632` |
| Tối ở khe (AO) | `#8A2419` |
| Đế đá / gỗ | `#9C8F7E` |
| Nền | `#2B2E33` |

Màu chính thay theo món / quán: Việt = vàng vôi, xanh cửa chớp, đỏ gạch; Nhật = chàm, son, gỗ sồi; Hàn = đỏ pojangmacha, xanh lá soju, inox; Ốc = xanh nhựa, đỏ nhựa, vàng dây đèn (xem `docs/02-ART-BIBLE.md` §3.5). Giữ nguyên nền, đế và phong cách.

## Mẫu prompt

**Từ chữ** (thay `[ITEM]`):

> Stylized 3D cozy game-ready asset of [ITEM], true-to-life slim proportions with a clear recognizable silhouette, crisp beveled edges with small corner radius, slightly angular planes, not chubby, not inflated, not puffy, hand-painted brush shading and soft baked ambient occlusion in crevices, semi-matte tactile surface with no harsh plastic glare or neon, 3/4 studio view sitting on a tiny grounded stone or wood base, solid dark charcoal background (#2B2E33), no text, no logos, no watermarks. The hex codes are color values only. Do not render them as text in the image.

**Có ảnh tham chiếu** (đính kèm ảnh thật):

> Redesign the [ITEM] from the attached reference photo, completely removing people, background clutter and extra items, into a stylized 3D cozy game-ready asset, keeping its recognizable silhouette and key parts and its real-life proportions, only lightly stylized, slim parts, crisp beveled edges with small corner radius, slightly angular planes, not chubby, not inflated, hand-painted brush shading, soft baked ambient occlusion in crevices, semi-matte tactile surface, 3/4 studio view on a tiny grounded stone base, solid dark charcoal background (#2B2E33), no logos, no text, no license plate numbers, no stickers, no watermarks. The hex codes are color values only. Do not render them as text in the image.

**Thêm khi dùng cho Image-to-3D** (nối vào cuối):

> clean front 3/4 view, clear silhouette, simple readable parts for quad retopology

## Biến thể theo loại

- **Đồ vật (bàn, ghế, xe, bếp, tô):** tỉ lệ gần đời thật, chỉ dày hơn một chút (~1,1-1,2 lần) để đọc được từ camera trên cao; cạnh vát rõ. Chi tiết nhỏ hơn ~3 cm thì bỏ; thay nhiều nan mảnh bằng ít lỗ khoét to.
- **Đồ ghép (xe, tủ, giỏ):** dựng **trống, tách rời** từng món, ghép lại trong Godot (như xe bánh mì). Chất liệu bán mờ: nhựa mờ, kim loại sơn, mây tre đan, gỗ thô, vải.
- **Món ăn / nguyên liệu:** thêm `small food prop, appetizing, readable at a glance`; hình dáng và thành phần bám món thật, không phồng tròn; không hơi nước, không nước sốt chảy lan, không chữ trên bao bì. **Không đĩa, không đế** (đĩa, xửng, lá chuối dựng bằng code).
- **Nhân vật (khách, bồi bàn, đầu bếp):** KHÔNG dùng hai mẫu ở trên; dùng khung prompt riêng và dàn nhân vật trong `docs/04-NHAN-VAT.md`. Mỗi nhân vật có **một phụ kiện độc lạ** (nón lá, khăn rằn, búi tóc, kính...) dựng thành mảng to, không sợi mảnh.
  - **Tỉ lệ đã chốt (`scripts/view/npc.gd`, rồi phóng cả người 1,15 lần bằng `SIZE`):** cao ~1,0 m; đầu tròn đường kính ~0,46 (gần nửa chiều cao); thân ~0,34 rộng; chân ngắn (cao hông 0,28). Khi ngồi: mặt ghế 0,36, mặt bàn 0,6, nên đầu vượt hẳn lưng ghế 0,8.
  - **Dáng mẫu:** A-pose hoặc T-pose, hai chân chụm hơi mở, mặt nhìn +z. Cần ngồi, đi, ăn nên **phải có khung xương người** (Tripo: dùng tính năng Rig cho nhân vật hai chân, xuất GLB kèm xương). Báo tên xương để mình ánh xạ vào hàm pose() của `npc.gd`.
  - Ngân sách: ~2.000 tam giác, texture 1024 (nhân vật nhiều màu bắt buộc chạy bước Texture của Tripo; màu trơn tô trong Godot chỉ hợp vật một màu).
- **Quán khác Việt Nam:** giữ phong cách, chỉ đổi màu và đặc trưng văn hoá (ghi rõ trong ITEM, vd. "Korean pojangmacha plastic stool").

## Không làm

- Đồ vật, món ăn mập, phồng, bo tròn kiểu bong bóng (chubby, inflated, puffy).
- Chi tiết li ti làm hỏng lưới (vân nhỏ, hoa văn dày, sợi mảnh).
- Chữ, logo, watermark, khung thẻ UI, viền trang trí.
- Bóng loá nhựa, kim loại gương, neon, sáng quá gắt.
- Nhiều vật trong một ảnh (mỗi ảnh đúng **một** vật; cả bộ thì dựng riêng từng cái).
- Nền có cảnh vật (gạch lát, bóng cây) - chỉ đế nhỏ + nền đặc.

## Cài đặt Tripo (đã thử với ghế nhựa)

**Đường chính từ 23/12: Tripo MCP** (skill `tripo-studio-mcp`, luật credit ở `docs/06-MON-AN-TRIPO.md`). Ảnh: nặn bằng shader trong `tools/concept/` (đồ vật, món ăn: `mon_an.gdshaderinc`, mẫu `banh_mi.gdshader`) hoặc fen gửi ảnh Gemini. Fen duyệt ảnh -> tải lên -> `tripo_image_to_model` với `family=smart_mesh`, `model_version=Nexus-v1.0-20260214`, `texture=false`, `face_limit` theo món (thấp nhất 500) -> xuất GLB về `assets/models/`.

- **Smart Mesh**, Topology = **Triangle**, Polycount khoảng **2000** cho ghế, 1000-1500 cho đồ nhỏ hơn - tăng theo món: bàn ~2000, nhân vật ~2000, xe 4000-6000. Number of Generation = 1. Privacy: Public (gói miễn phí) / tuỳ gói.
- Ảnh đầu vào phải ưng rồi mới bấm Generate; mỗi lần dựng tốn credit.
- Tải **GLB**. Nếu model chỉ có màu xám thì tô màu trong Godot theo bảng màu trên.

## Sau khi có GLB

1. Chép vào `assets/models/` (tên không dấu: `ghe-nhua.glb`, `ban-nhua.glb`...). Mỗi món một file.
2. Đo số tam giác + cỡ texture theo ngân sách mobile (xem `docs/` và bộ nhớ "Model 3D Gardish dùng Tripo"): ghế, bàn tối đa ~2.000, xe 4-6k, nhân vật ~2k, món ăn 200-600; texture 512 (nhỏ) / 1024 (lớn), không 4K.
3. Gắn vào `scripts/view/greybox.gd` thay khối hộp; **giữ nguyên vùng chạm và vật cản** theo kích thước lõi sim (`scripts/sim/floor.gd`). Chụp ảnh kiểm tra bằng `--write-movie`.
4. Vượt ngân sách: giảm mặt (Decimate trong Blender hoặc dựng lại với Polycount thấp hơn).
5. Hơi mập hoặc quá mềm: chỉnh `slim` (ghế, đang 0,012), `table_slim` (bàn, đang 0) và `facet` (đang 1,0) ở đầu `scripts/view/furniture.gd` trước, khỏi dựng lại GLB. Xem thử: `model_view.tscn -- --view=close --slim=... --facet=...`. Muốn góc vuông thật thì phải dựng lại GLB. Model mỏng sẵn thì để độ ốm 0: ép quá bề dày thật là mặt lộn trong ra ngoài. Thay GLB mới thì đo lại `CHAIR_SRC` / `TABLE_SRC`.

## Ảnh lấy từ đâu (fen chốt 24/12)

Gemini còn hạn mức thì fen gửi ảnh; hết hạn mức thì tự nặn ảnh bằng `tools/concept/`. Ảnh Gemini thường có đế đá dưới vật: xoá đế trước khi tải lên Tripo (tô lại màu nền `#2B2E33`), kẻo đế dính vào model. Ảnh fen gửi tức là đã duyệt.
