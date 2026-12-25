# Giao diện: "cuốn sổ của chủ quán"

> Dựng 25/12/2026, chờ fen duyệt. Luật màu và vật liệu: `02-ART-BIBLE.md` mục 2, 4. Nền tảng lấy từ bản web (font Mali, bảng 17 màu,
> bộ icon tự vẽ, kiểu bảng "sổ menu"), bố cục HUD làm lại cho Gardish.

## 1. Ý chính

Mỗi khối trên màn hình là **một món đồ thật của quán lề đường**, không phải thanh nút:

| Chỗ | Là món gì | Cho biết / làm gì |
|---|---|---|
| Trên trái | **Nhãn giá đeo dây** + huy hiệu tròn | cấp (vòng cam = kinh nghiệm), tiền, 5 sao (ngôi đang lên đầy dần) |
| Trên giữa | **Dây phơi phiếu**, kẹp gỗ | mỗi nhóm khách một phiếu: cần gì, món nào xong, thanh kiên nhẫn. Chạm phiếu = chạm khách |
| Trên phải | **Lịch bloc** + đồng hồ | mùa, ngày, thứ (Chủ nhật đỏ), ngày lễ; sang ngày thì tờ cũ bị xé rơi xuống |
| Dưới lịch | 3 nút tròn | dừng, tốc độ (bấm để đổi x1, x2, x3), cài đặt |
| Dưới phải | **Kệ gỗ** đựng 4 món | Thực đơn (số = món học được ngay), Đi chợ ("!" = sắp hết đồ), Mua sắm, Sắp xếp |
| Dưới trái | **Giấy nhắc việc** | việc nên làm; chạm vào thì camera lướt tới chỗ đó, bong bóng nhảy lên |

- Dải trong đồng hồ là cả ngày 05:00–23:00: khúc xanh = ca bán, khúc cam = giờ đông khách, mặt trời / mặt trăng = bây giờ.
- Con dấu cạnh giờ: Mở cửa, Đông khách, Sắp nghỉ, Mở lúc …, Đóng cửa.
- Khách đang chờ bàn gộp thành một phiếu ở cuối dây (chưa có việc gì để làm cho họ).
- Phiếu đang cần bồi bàn thì đung đưa, khách sắp bực thì rung.
- Bong bóng trên đầu khách: vòng quanh = kiên nhẫn. Đang xem menu / đang ăn thì bong bóng nhỏ lại, vì không cần làm gì.
- Đầu bếp đang nấu: vòng tiến độ có hình món. Món xong: chuông lắc ở bàn ra món.
- Khách trả tiền: xu bay từ bàn về ví.

## 2. Các bảng

Tờ giấy kem, biển gỗ cam đóng đinh, nút ✕ tròn ở góc, thẻ giấy dán băng keo tên, mác giá có xu. Mở bảng thì game dừng.
Bảng hiện có: Mở hàng (chọn chủ quán, đặt tên, bảng trên xe đổi theo ngay), Thực đơn (Món đang có / Món chưa học), Mua sắm (dù, ghế đá),
Cài đặt (cỡ HUD, tốc độ, tự phục vụ, chụp hình), Hướng dẫn, Hết ngày.

**Chụp hình** ✅ (fen chốt 26/12, thay nút FPS): cất hết giao diện, chụp đúng góc đang nhìn, thả tấm hình in viền trắng ở đáy màn hình. Máy tính lưu vào `Hình ảnh/Gardish`, chạm tấm hình là mở thư mục. iPhone tạm lưu trong ứng dụng; muốn vào thẳng Ảnh thì cần plugin, làm lúc xuất bản iOS.

**Đi chợ** (25/12) không phải bảng: camera lướt sang chợ cạnh quán, HUD cất hết, chỉ giữ nhãn tiền. Luật: `03-LUAT-CHOI.md` mục 8.4; code: `scripts/ui/market_ui.gd`.

| Chỗ | Là món gì | Làm gì |
|---|---|---|
| Trái | **Giấy đi chợ** | bán mấy phần (− / +), từng món có / cần, chữ "rộ". Chạm tên người bán = qua sạp đó. Cuối giấy: Nhờ mua giùm |
| Trên từng rổ | **Nhãn giá** | giá của đúng một lần chạm (5 phần). Xanh = rẻ hơn thường, đỏ = đắt, dấu RỘ. Đủ rồi thì nhãn mờ đi |
| Cạnh đầu người bán | **Bong bóng chat** (✅ fen chốt 26/12) | lời chào, cảm ơn, xin bớt... Chữ hiện dần, người bán gật gù theo, đọc xong tự tắt. Chạm sạp lần nữa thì nói câu khác. Code: `scripts/ui/speech.gd` |
| Dưới | **Thẻ người bán** | tim thân thiết, nút chính (Mua đủ theo giấy → Qua sạp kế → Đủ đồ rồi, về quán), Xin bớt |
| Trên phải | **Về quán** | lúc nào cũng về được; Esc / nút lùi cũng vậy |

- **Đi lại tự do** (fen góp ý 25/12): chạm đất = đi tới đó (có vòng tròn đánh dấu), **giữ** = đi hoài theo ngón tay, phím mũi tên / WASD trên máy tính, chạm sạp hoặc tên trong giấy = ghé sạp. Camera đi theo người; kéo = xoay, chụm / lăn = phóng to như trong quán.
- **Cần joystick trên điện thoại** (✅ fen chốt 26/12): góc dưới bên trái, chỉ có lúc đi chợ. Đẩy hờ đi chậm, đẩy mạnh chạy nhanh; tay kia vẫn xoay camera, bấm nút được; vẫn chạm / giữ xuống đất để đi như cũ. Giấy đi chợ chừa chỗ cho cần: dài quá thì chỉ mở phần của sạp đang ghé. Thử trên máy tính: thêm cờ `--taitho`, kéo cần bằng chuột. Code: `scripts/ui/stick.gd`.
- Thẻ người bán và nhãn giá chỉ hiện khi đứng gần sạp; đang đi giữa chừng thì chỗ đó là miếng giấy chỉ cách đi. **Không tự kéo người chơi qua sạp khác**: mua đủ xong nút chính mời "Qua sạp ...", bấm hay không tuỳ người chơi.
- Đường đi, vật cản, vùng của từng sạp: `scripts/view/market_walk.gd`.
- Lời người bán ở `scripts/ui/market_talk.gd`, mỗi người một giọng.
- Mới qua chợ thì nhìn bao quát (✅ fen chốt 26/12): chưa hiện nhãn giá, miếng giấy dưới chỉ cách đi + nút "Qua sạp ...". Lại gần dưới 8 m thì nhãn giá mới hiện. Tự thu nhỏ lại là thấy cả chợ.
- Từ 5 tới 6 giờ mà còn thiếu đồ thì giấy nhắc việc rủ đi chợ, chạm vào là đi luôn.

**Hướng dẫn** ✅ (fen yêu cầu 25/12): sổ 7 mục đọc lướt (Phục vụ khách, Kiên nhẫn và sao, Giờ bán, Món ăn, Đi chợ, Mưa nắng, Thao tác). Mở từ Cài đặt hoặc bảng Mở hàng,
đóng thì quay lại bảng đó. Chữ ở `scripts/ui/guide.gd`: chỉ viết luật đang chạy thật, con số đọc từ `data/*.json`. Thêm luật mới cho người chơi thấy thì thêm dòng ở đây.
**Tutorial** (cầm tay chỉ việc ngày đầu): chưa làm. Cảnh Chợ đã xong (25/12) nên tới lượt nó.

## 3. Luật khi làm thêm giao diện

- Đơn vị: màn cao 1080. iPhone ngang 1 pt ≈ 2,45 đơn vị. **Nút bấm ≥ 108**, chữ ≥ 21 (ở cỡ gốc 100%).
- **Cỡ HUD do người chơi chỉnh** (fen chốt 25/12): thanh kéo trong Cài đặt, 50–120% cỡ vẽ gốc, mỗi nấc 5%, HUD đổi ngay khi kéo. Mặc định máy tính 70%, điện thoại 80% (và không nhỏ hơn 65%, để ngón tay còn bấm trúng) 🟡. Nhớ theo máy ở `user://settings.cfg` (`scripts/ui/prefs.gd`), không nằm trong ván chơi. Bong bóng khách và các bảng giữa màn hình không đổi theo.
- Trong `hud.gd` mọi toạ độ tính ở cỡ gốc; đưa ra ngoài HUD thì nhân `zoom`.
- Một màu một nghĩa: cam ớt = hành động chính, vàng nghệ = đang chọn / tiền, xanh lá = tốt / đang bán, đỏ gạch = thiếu / mất.
- Không emoji, không màu ngoài bảng, không kính mờ.
- Icon có viền kem như nhãn dán nên đặt lên nền nào cũng đọc được.
- Tránh tai thỏ: `hud.gd` `_safe_area()`; thử trên máy tính bằng cờ `--taitho` (`godot --path . --resolution 1434x660 -- --taitho`).
- Lần vẽ: hình tròn, thanh, vòng dùng `Kit.disc / bar / draw` (lấy từ atlas, vẽ gộp), không dùng `draw_circle / draw_line`. HUD lúc đông khách ≈ 100 lần vẽ.

## 4. Thêm hình

1. Icon: thả SVG khung 64×64 vào `tools/ui/svg/<tên>.svg` (`it_<id>` = nguyên liệu). Mảnh giấy / gỗ: sửa `tools/ui/ve.mjs` rồi `node tools/ui/ve.mjs`.
2. Món ăn, đồ nấu, chủ quán: chụp thẳng từ model thật trong `scripts/dev/bake_ui.gd` (thêm món vào `Dishes.LIST` là tự có ảnh).
3. Nướng lại: `godot --path . --script res://scripts/dev/bake_ui.gd`, rồi import.
