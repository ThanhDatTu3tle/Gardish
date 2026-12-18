# 11 · Kế hoạch chuyển Quán Nhà Vườn sang Godot (bản nháp 18/12/2026)

> Trạng thái: **bản nháp để chủ dự án duyệt**, chưa bắt đầu làm. Mục tiêu: game chạy mượt trên điện thoại tầm trung (hiện bản Three.js lag), phát hành chủ yếu trên mobile.

## 0. Cập nhật 18/12/2026 - chốt hướng, thứ tự mới

- Tên: **Gardish** (phụ đề: Quán Nhà Vườn · Cozy Restaurant Manager). Chỉ làm cho **mobile**, màn hình **ngang**, iPhone là thiết bị thử chính (MacBook M1 + Xcode để xuất), Android sau.
- Folder / repo mới tách khỏi bản Three.js (`quan-nha-vuon`, giữ làm tham chiếu).
- **Nền móng trước, dựng hình sau.** Chủ dự án muốn chốt luật game và nền tảng kỹ thuật trước, **chưa làm lát cắt đồ họa** (xe + bàn ghế + khách + shader). Thứ tự mới:
  1. **Rà soát và chốt luật chơi** (giai đoạn 1 cũ) - bản đặc tả luật là sản phẩm chính.
  2. **Nền móng kỹ thuật:** cấu trúc thư mục, tách lõi mô phỏng khỏi đồ họa, định dạng dữ liệu nội dung, lưu game, test tự động (GUT), chọn GDScript hay C# (thử trên một đoạn lõi sim), quy ước đặt tên / kiểu tĩnh.
  3. **Port lõi mô phỏng** (giai đoạn 2 cũ) chạy được không cần đồ họa, kiểm tra chéo với bản TypeScript.
  4. Sau đó mới tới **lát cắt đồ họa + đo FPS trên iPhone** (giai đoạn 0 cũ), rồi pipeline art, cảnh, UI.
- Cổng quyết định "đạt ≥ 50 FPS trên iPhone thì làm tiếp" dời xuống sau bước 3, nhưng **rủi ro hiệu suất vẫn còn**: nếu muốn biết sớm, có thể làm một bài đo FPS cực nhỏ (không thiết kế) bất cứ lúc nào.

## 1. Vì sao đổi, và cái giá phải trả

**Lý do:** bản web hiện ~1.800 draw call, điện thoại lag dù đã hạ độ nét. Godot chạy native trên Android / iOS, có sẵn gộp draw call, nén texture, profiler GPU.

**Giá phải trả (nói thẳng để khỏi bất ngờ):**
- Viết lại gần hết: khoảng 49.000 dòng TypeScript, trong đó **~27.000 dòng là dựng hình 3D bằng code** (`src/ui/three`, `areas`), ~7.700 dòng luật + dữ liệu (`sim`, `data`), 3.700 dòng test, ~6.000 dòng giao diện.
- Mất lợi thế "gửi một đường link là chơi ngay": xuất web của Godot nặng (hàng chục MB), chậm trên trình duyệt điện thoại, và **dự án C# của Godot 4 không xuất web được** (kiểm tra lại theo phiên bản Godot lúc bắt đầu).
- Mất 1 phiên bản đang chạy tốt cho tới khi bản mới bắt kịp.

## 2. Quyết định cần chốt trước khi làm

| # | Quyết định | Gợi ý |
|---|---|---|
| D1 | ~~Demo trên web còn quan trọng không?~~ **CHỐT 18/12: không, chỉ làm cho mobile.** Bản Three.js chỉ giữ tới khi bản Godot vượt qua nó, không phát triển thêm tính năng lớn | Không cần xuất web → C# dùng được |
| D2 | Ngôn ngữ: **GDScript** hay **C#** (chưa chốt; web không còn là ràng buộc) | C#: gần TypeScript nhất (kiểu tĩnh, class, interface), nhanh hơn, port lõi sim dễ hơn. GDScript: tích hợp sát editor, được Summer Engine hỗ trợ trực tiếp. Quyết định ở giai đoạn 0 sau khi thử cả hai trên cùng một đoạn mã (vòng lặp khách) |
| D3 | Godot gốc hay Summer Engine (công cụ trong phiên này, chạy GDScript, có MCP để AI điều khiển editor) | Thử cả hai ở giai đoạn 0 |
| D4 | Model 3D: dựng bằng code (như hiện tại) hay **file GLB** (Blender / Tripo) | GLB. Dựng bằng code trong Godot vẫn được nhưng mất ưu thế của engine, xem mục 4 |
| D5 | Online bạn bè (Supabase) | Giữ nguyên máy chủ, viết lại phần client bằng HTTP request của Godot, làm ở giai đoạn cuối |

## 3. Nguyên tắc

1. **Luật chơi là tài sản quý nhất.** Lõi mô phỏng (`src/sim`, `src/data`) thuần dữ liệu, không dính đồ họa nên port được nguyên cấu trúc.
2. **Rà soát luật chơi TRƯỚC, ở bản TypeScript.** Sửa cân bằng ở đây nhanh (có 194 test + mô phỏng), chốt xong mới port. Nếu vừa port vừa sửa luật thì không biết lỗi do đâu.
3. **Làm thử nhỏ trước khi cam kết** (giai đoạn 0): một lát cắt chạy thật trên điện thoại của chủ dự án.
4. Bản Three.js **giữ nguyên chạy được** cho tới khi bản Godot vượt qua nó.

## 4. Các giai đoạn

### Giai đoạn 0 · Thử nghiệm lát cắt (1–2 tuần)  ← cổng quyết định
Làm trong Godot, **chưa port gì lớn**:
- Dựng 1 xe bánh mì + 6 bàn ghế + 1 khách đi vào ngồi, ánh sáng / bóng, shader toon + gouache (port `gouacheK` từ `crayon.ts` sang shader Godot).
- Xuất Android, chạy trên điện thoại của chủ dự án, đọc FPS.
- Thử xuất web, đo dung lượng và tốc độ tải.
- Thử 1 model GLB (Tripo hoặc Blender) để biết quy trình art mới.

**Cổng:** chạy ≥ 50 FPS trên điện thoại, và hình hợp gu → làm tiếp. Không đạt → quay về tối ưu bản Three.js (gộp mảnh), kế hoạch này dừng ở đây.

### Giai đoạn 1 · Rà soát luật chơi (song song giai đoạn 0, ở bản TypeScript, 1–2 tuần)
- Chủ dự án liệt kê "những chỗ chưa ngon" (hiện chưa liệt kê). Mình đề xuất rà theo: vòng lặp tiền (lãi/ngày), nhịp mở khoá theo cấp, kiên nhẫn khách, năng lượng đội, nông trại, mùa vụ, sự kiện.
- Chạy mô phỏng cân bằng, sửa, thêm test.
- Kết quả: **bản đặc tả luật chốt** (cập nhật `docs/02`, `docs/04`) + bộ test làm chuẩn để port.

### Giai đoạn 2 · Port lõi mô phỏng (3–4 tuần)
- Giữ cấu trúc 4 tầng: `core` / `data` / `sim` / `ui`. `src/sim` không đụng node đồ họa.
- `data`: chuyển sang file `.tres` / JSON (nguyên liệu, món, cây trồng, sạp, quán, dòng quán...). Khuyến nghị **xuất JSON từ chính bản TypeScript** bằng script rồi nạp vào Godot, tránh gõ lại tay.
- `sim`: 24 system → script GDScript có kiểu tĩnh. `GameState` giữ dạng Dictionary / JSON thuần để lưu game như cũ.
- RNG tất định (`mulberry32` trong `core/rng.ts`): port y hệt để **cùng seed cho cùng kết quả**, so được với bản TypeScript.
- Test: dùng GUT (framework test của Godot) hoặc chạy headless. Port 194 test, và **so kết quả mô phỏng 2 bản** (cùng seed + chuỗi lệnh) làm kiểm tra chéo.

### Giai đoạn 3 · Pipeline art và nhân vật (4–8 tuần, phần tốn nhất)
- Quyết định D4: model dạng file. Đây là chỗ **Tripo / Blender khớp với kế hoạch này** (xuất GLB, texture 1k, thư viện model theo `docs/10-ART-BIBLE.md`).
- Thứ tự: nhân vật (khách, đội, chủ quán) → bàn ghế → 3 xe Việt → các xe Nhật / Hàn → nguyên liệu và món (hiện có hàng trăm model) → nông trại → chợ → quán trong nhà.
- Shader chung: toon + gouache + viền, nhỏ gọn, 1 vật liệu dùng chung nhiều model để Godot gộp draw call.
- Tái dùng được từ bản cũ: màu, kích thước, bố cục, art bible. Không tái dùng được: mã dựng hình.

### Giai đoạn 4 · Cảnh và giao diện (4–6 tuần)
- Các khu: quán, nông trại, nhà kính, chợ, bên trong quầy chợ. Camera orbit, bấm chọn vật thể (raycast), hiệu ứng thời tiết / mùa / ngày đêm.
- UI: HUD, ngăn kéo, Sổ menu, Siêu thị, Nông trại... dựng lại bằng Control node + theme (phong cách Sổ menu theo `docs/09`). Giao diện cảm ứng ưu tiên từ đầu.

### Giai đoạn 5 · Hoàn thiện, online, phát hành (3–4 tuần)
- Lưu game, bạn bè online (Supabase), âm thanh, tối ưu, thử trên nhiều máy.
- Xuất Android → thử kín; iOS cần máy Mac + tài khoản Apple Developer.

**Ước lượng thô tổng: khoảng 4–6 tháng làm bán thời gian cùng AI hỗ trợ**, sai số lớn vì giai đoạn 3 phụ thuộc số lượng model. Giai đoạn 0 sẽ cho số đo thật để ước lại.

## 5. Rủi ro chính

| Rủi ro | Giảm thiểu |
|---|---|
| Lát cắt giai đoạn 0 không nhanh hơn như kỳ vọng | Có cổng quyết định, mất tối đa ~2 tuần |
| Model AI (Tripo) không đúng gu / giấy phép thương mại | Thử 1 model trước khi mua gói; xem `docs` khi mua |
| Số lượng model quá lớn (món, nguyên liệu) | Dùng chung mesh + đổi texture, hoặc giữ emoji / sprite cho vật nhỏ ở bản đầu |
| Sửa luật trong lúc port gây lỗi khó truy | Nguyên tắc 2: chốt luật ở giai đoạn 1 |
| Không còn bản demo web để gửi người khác thử | Chấp nhận (D1); thử qua bản Android (APK / thử nghiệm kín) |
| iOS tốn công | Làm Android trước |

## 6. Việc cần chủ dự án làm / quyết định ngay

1. Chốt D2 (ngôn ngữ) sau giai đoạn 0. D1 đã chốt: chỉ mobile.
2. Liệt kê "những chỗ luật chưa ngon" để làm giai đoạn 1.
3. Cài Godot 4.x (hoặc Summer Engine) để làm giai đoạn 0.
4. Hoãn mua gói Tripo cho tới sau giai đoạn 0.
