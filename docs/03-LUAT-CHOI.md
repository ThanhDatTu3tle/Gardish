# 03 · Luật chơi Gardish (bản 8 · 19/12/2026)

Tài liệu gốc về luật chơi cho bản Godot. Mọi con số ở đây sau này chuyển thành file dữ liệu, không viết cứng trong cảnh.

Ký hiệu:
- ✅ **Chốt**: chủ dự án đã quyết.
- 🟡 **Đề xuất**: chờ duyệt.
- ❓ **Cần hỏi**: không còn câu hỏi mở (đợt 7 đã trả lời hết).
- 🧱 **Đã có trong code**: luật đã được dựng trong lõi mô phỏng Godot (`data/*.json` + `scripts/sim`), có test.

Nguồn đối chiếu: code bản Three.js `../quan-nha-vuon` (nhánh `giai-doan-22`) và sơ đồ nguyên liệu trên claude.ai.

Lịch sử:
- **Bản 1 (18/12):** luật gốc fen chốt.
- **Bản 2 (19/12):** 22 câu trả lời đợt 1.
- **Bản 3 (19/12):** 37 câu trả lời đợt 2. Thêm lương theo tuần, bảo vệ, phá sản, lịch lễ 3 nước, chỉ số mặt bằng. Chốt GDScript.
- **Bản 4 (19/12):** 30 câu trả lời đợt 3. Tết trôi trong tuần 2, hiệu ứng ngày lễ, đổi mặt bằng 2.000 xu, quầy ghế đơn từ 2 ghế, lương cả đội tối Chủ nhật, sự kiện từ tuần 2, phá sản chơi lại từ đầu tuần. Thêm 22 câu hỏi đợt 4 về vòng chơi chính.
- **Bản 5 (19/12):** 22 câu trả lời đợt 4. Năm mới của 3 nước cùng trôi trong tuần 2; bỏ Rằm tháng Giêng, Giỗ Tổ; món đặc biệt ngày lễ; một ngày 18 phút thực; giờ đông khách riêng từng mô hình; lương: phục vụ trả lần lượt, đội chính trả một lần; giang hồ tăng giá, đánh bảo vệ; nguyên liệu tươi hư theo ngày; nông trại mở dần theo tier; vòng chơi chính giữ như code cũ.
- **Bản 6 (19/12):** 15 câu trả lời đợt 5 (món ngày lễ phải học, xe cũng bán; nguyên liệu mùa lễ hết lễ tự mất; giữ Daeboreum; bảo vệ bị đánh chờ 3 ngày mới thuê lại; hàng hư thì bỏ, mua về luôn tươi, nông sản cũng hư). Dựng xong bước 1: khách, bếp, phục vụ, kho, chợ tối giản, thực đơn xe bánh mì, bot chơi thử cả năm.
- **Bản 7 (19/12):** 6 câu trả lời đợt 6 (ngưỡng sao ×5; điện nước hằng tuần từ Quán ăn; thiếu nguyên liệu thì cả bàn về; khách chỉ biết hết món khi ghi món; cầm 2 món của 2 bàn được). Dựng xong bước 2: chợ theo hạng + giá theo mùa, thực đơn hạng 2–3, món ngày lễ, năng lượng đội + bữa ăn, thời tiết + dù.
- **Bản 8 (19/12):** 6 câu trả lời đợt 7 (điện nước 300 / 600 xu; học món lễ 200 xu; bữa ăn của đội giữ cách bản cũ: người chơi gọi món, quá giờ game tự chọn; dịch hết tiếng Anh; bỏ món xe hủ tiếu ở thực đơn tiệm bánh mì). Dựng xong bước 3: màn hình thử chữ + nút.
- **Bản 9 (23/12):** thêm mục 4.2 Bối cảnh; chốt vỉa hè phố cũ cho xe bánh mì (tường vàng Hội An, bãi cỏ giữ xe, đất trống, cột điện, đèn đường).

Còn để ngỏ từ đợt 1: **Nhà hàng của từng mô hình và thực đơn mở rộng** (nhất là xe cà phê). Fen sẽ trả lời riêng.

---

## 1. Phạm vi và phát hành

- ✅ Base game có 3 quốc gia: Việt Nam, Nhật Bản, Hàn Quốc. Châu Âu, châu Mỹ để dành cho DLC.
- ✅ **Early Access chỉ có Việt Nam, có tiếng Việt và tiếng Anh.** Bản 1.0 thêm Nhật và Hàn.
- ✅ Mỗi nước 4 mô hình kinh doanh. Mỗi mô hình có bối cảnh, xe và quán riêng.

| Nước | Đã có trong code | Còn thiếu |
|---|---|---|
| Việt Nam | Xe bánh mì (làm trước), xe hủ tiếu gõ, xe ốc dạo | Xe cà phê |
| Nhật Bản | Xe mì ramen, xe xiên nướng, xe takoyaki | Xe cà phê |
| Hàn Quốc | Xe tokbokki | Xe cà phê + 2 xe (để sau) |

- ✅ Mỗi ván chơi 1 mô hình của 1 nước. Có 3 ô lưu game.
- ✅ Đóng app thì quán dừng hẳn, không chạy tiếp khi offline.
- ✅ Giữ ngày hướng dẫn đầu ván.
- ✅ Bạn bè và thăm quán (code cũ dùng Supabase) để sau bản 1.0.
- ✅ Kiếm tiền (bán game hay quảng cáo) tính sau. Trước mắt tập trung làm game cho xịn. Những chỗ dùng quảng cáo ở mục 4.1 và 16 chỉ là chỗ chừa sẵn.
- 🟡 Thứ tự làm: xe bánh mì Việt Nam đủ 3 hạng, kèm chợ Việt đủ 3 hạng.

## 2. Thời gian và lịch lễ

- ✅ 1 năm = 4 mùa. 1 mùa = 3 tuần. 1 tuần = 7 ngày. **1 năm = 84 ngày.**
- ✅ 🧱 **Một ngày = 18 phút thực** ở tốc độ x1 (1 phút game = 1 giây thực, ngày chạy 05:00–23:00). Code cũ 30 phút là dài với điện thoại. Có tua nhanh x2, x3. Một năm ≈ 25 giờ chơi.
- ✅ Mục tiêu nhịp: **tới Tier 5 trong khoảng 1 năm.** Sau đó người chơi tiếp tục với thành tựu; mục tiêu dài hơn tính sau.

### 2.1 Cách xếp lễ vào lịch game 🟡
- Mùa game đi theo 24 tiết khí: Xuân bắt đầu từ Lập xuân (khoảng 4/2), Hạ từ Lập hạ (6/5), Thu từ Lập thu (8/8), Đông từ Lập đông (7/11).
- Mỗi mùa thật dài khoảng 3 tháng, nén thành 21 ngày game, nên 1 ngày game ≈ 4,3 ngày thật.
- Lễ âm lịch lấy ngày dương trung bình. Nhờ cách xếp này, Tết, Seollal và Setsubun (ngày "hết đông" theo lịch cũ của Nhật) đều rơi đúng ngày 1 mùa Xuân.

### 2.2 Lịch lễ từng nước 🟡

| Ngày game | Việt Nam | Nhật Bản | Hàn Quốc |
|---|---|---|---|
| Xuân 8–14 (trôi) | ✅ **Tết Nguyên Đán**: 3 ngày liền | ✅ **Setsubun**: 1 ngày | ✅ **Seollal**: 3 ngày liền |
| Xuân 16 | | Hinamatsuri (lễ bé gái) | |
| Xuân 16 | | | Daeboreum (rằm tháng Giêng, giữ lại) |
| Xuân 18 | | Hanami (ngắm hoa anh đào) | Ngắm hoa anh đào |
| Xuân 20–21 | 30/4 – 1/5 | Golden Week | Ngày Thiếu nhi (5/5) |
| Hạ 4 | | | Phật đản |
| Hạ 8 | Tết Đoan Ngọ | | Dano (mùng 5 tháng 5 âm) |
| Hạ 12 | Lễ hội pháo hoa (có sẵn trong code) | | |
| Hạ 14 | | Tanabata (7/7) | |
| Hạ 16 | | | Boknal (ngày nóng nhất, ăn gà hầm sâm) |
| Hạ 18 | | Hanabi, lễ hội mùa hè | |
| Thu 2 | | Obon (15/8) | |
| Thu 4 | Vu Lan | | |
| Thu 6 | Quốc khánh 2/9 | | |
| Thu 10 | Trung thu | Tsukimi (ngắm trăng) | Chuseok (bánh songpyeon) |
| Thu 15 | | | Ngày chữ Hangul (9/10) |
| Đông 2 | | Shichi-Go-San (15/11) | |
| Đông 4 | | | Kimjang (muối kim chi) |
| Đông 11 | | | Dongji (đông chí, cháo đậu đỏ) |
| Đông 12 | Giáng sinh | Giáng sinh | Giáng sinh |
| Đông 13–14 | | Ōmisoka (giao thừa) → Shōgatsu (năm mới) | |
| Đông 18 | Ông Công ông Táo | | |
| Đông 21 | Tất niên | | |

- Năm mới của cả 3 nước trôi trong tuần 2 mùa Xuân, tung lại mỗi năm. Đã bỏ Rằm tháng Giêng và Giỗ Tổ của Việt Nam; Daeboreum của Hàn giữ lại (Xuân 16, sau Seollal).
- Việt Nam 10, Nhật 12, Hàn 12 ngày lễ trên 84 ngày.
- ✅ Tết không còn trùng ngày hướng dẫn đầu ván. Tiền mừng Tết nhận 1 lần ở ngày đầu.
- ✅ Hiệu ứng ngày lễ: đông khách hơn (×1,3), khách kiên nhẫn hơn (×1,15), tiền mừng buổi sáng (100 xu). Tết mạnh hơn: ×1,5 khách, ×1,2 kiên nhẫn, mừng 300 xu. Có **món đặc biệt chỉ bán ngày lễ** (bánh chưng, bánh trung thu, tteokguk, songpyeon...), chi tiết ở câu hỏi đợt 4.
- 🧱 Code: `data/festivals.json`, lễ trôi có `week` + `length`.

### 2.3 Món đặc biệt ngày lễ 🟡 🧱 (fen giao mình tự triển khai)
- Mỗi lễ lớn một món. Bán trong **mùa lễ** = 2 ngày trước lễ + các ngày lễ. ✅
- ✅ Phải **học** mới bán được (🟡 200 xu, học một lần dùng mãi). Không học là lỡ dịp kiếm tiền.
- ✅ Mọi hạng đều bán, kể cả xe bánh mì bán bánh chưng dịp Tết; hết lễ thì thôi.
- ✅ Nguyên liệu mùa lễ chỉ bày trong mùa lễ; mua dư thì hết lễ tự mất.
- ✅ Giá bằng **1,5 lần** món đắt nhất đang bán ở hạng hiện tại.
- Phần lớn dùng nguyên liệu sẵn có. Một vài món cần **nguyên liệu mùa lễ** chỉ bày ở sạp đồ khô trong mùa lễ: lá dong, men rượu, lá sồi, đậu đỏ, lá surichwi, nhân sâm.

| Nước | Lễ → món |
|---|---|
| Việt Nam | Tết → bánh chưng · Đoan Ngọ → cơm rượu nếp · Vu Lan → đậu hũ kho nấm (chay) · Trung thu → bánh trung thu · Giáng sinh → bánh kem · Tất niên → thịt kho trứng |
| Nhật | Setsubun → ehōmaki · Hinamatsuri → chirashi-zushi · Hanami → hanami dango · Golden Week → kashiwa mochi · Tanabata → sōmen lạnh · Tsukimi → tsukimi dango · Giáng sinh → bánh kem · Ōmisoka → toshikoshi soba · Shōgatsu → ozōni |
| Hàn | Seollal → tteokguk · Dano → surichwi-tteok · Boknal → samgyetang · Chuseok → songpyeon · Kimjang → bossam · Dongji → patjuk · Giáng sinh → bánh kem |

- Lễ nhỏ (30/4, Quốc khánh, pháo hoa, Obon, Ngày Thiếu nhi, Phật đản, Hangul) chỉ có hiệu ứng, không có món.
- 🧱 Dữ liệu: `data/festival_dishes.json`. Nối vào thực đơn khi làm bước 2 (chợ, kho, thực đơn).

## 3. Khung tiến trình

```
Quốc gia ─► Mô hình kinh doanh (1 / ván) ─► Hạng quán (3) ─► Tier (0–5) ─► bàn ghế, bếp, nhân viên
                                               │  └─ lên hạng: chọn mặt bằng 1 trong 3
                                               └─► Hạng chợ (3): Chợ cóc → Chợ bình dân → Chợ đầu mối
Phục vụ tốt / giao đơn ─► XP (chỉ cộng, lên cấp)
                       └► điểm sao (cộng trừ, lên / tụt sao)
Sao quán (0–5) ─► số bậc nâng cấp mua được cho mỗi chỉ số; sao càng cao khách càng đông
```

## 4. Hạng quán

| Hạng | Tên | Tier | Điều kiện lên hạng | Khoá / mở |
|---|---|---|---|---|
| 1 | Xe hàng rong (lề đường) | 0 | khởi đầu | ✅ khoá Nông trại, Mở rộng đất hoang, đơn hàng |
| 2 | Quán ăn | 1–3 | ✅ cấp 12, **trả** 2.000 xu | ✅ mở rộng đất hoang được |
| 3 | Nhà hàng | 4–5 | ✅ cấp 30, **trả** 5.000 xu, đang ở tier 3 | |

- ✅ Mọi "N xu" trong điều kiện là **trả tiền**.
- ✅ Mỗi lần lên hạng, giao diện mô hình đổi sang bản sang hơn.
- ✅ Hạng chợ đi theo hạng quán.

### 4.1 Chọn mặt bằng khi lên hạng ✅

| Luật | Trạng thái |
|---|---|
| Lên Quán ăn và lên Nhà hàng: hiện 3 thẻ mặt bằng, chọn 1 | ✅ |
| Mỗi thẻ được **đổi 1 lần** (kiểu ARAM Hỗn loạn của LMHT); xem quảng cáo để có thêm lượt đổi | ✅ |
| Mỗi mặt bằng có **chỉ số riêng** | ✅ |
| Mặt bằng đổi **hình dạng quán**, chỗ đặt bàn, vị trí ô đất hoang (góc ngã tư khác hẳn mặt tiền thường) | ✅ |
| Kho mặt bằng **riêng từng nước** | ✅ |
| Lô đất đã mở ở Quán ăn **vẫn tính** khi lên Nhà hàng; mặt bằng Nhà hàng phải đủ rộng chứa phần đã mở | ✅ |
| Lên Nhà hàng: bàn ghế, đồ trang trí, nhân viên **đi theo** sang mặt bằng mới | ✅ |
| Đã chọn rồi vẫn **đổi được**: trả 2.000 xu, rút bộ 3 thẻ mới (không có mặt bằng đang dùng) | ✅ 🧱 |
| Độ hiếm của thẻ | để sau |
| Ô đất hoang to hơn bản cũ (code cũ mỗi lô chỉ rộng thêm 15 đơn vị) | ✅ cỡ tính sau |

✅ Kho mặt bằng Việt Nam (6 Quán ăn + 6 Nhà hàng) và chỉ số 🟡 (mỗi chỉ số ±5–15%). Nhật, Hàn làm sau:

| Hạng | Mặt bằng | Điểm mạnh | Điểm yếu |
|---|---|---|---|
| Quán ăn | Góc ngã tư | +khách vãng lai, hai mặt tiền | ồn, kiên nhẫn giảm nhẹ |
| Quán ăn | Mặt tiền đường lớn | +khách | đất hẹp và dài |
| Quán ăn | Trong hẻm yên tĩnh | +kiên nhẫn, khách quen ghé nhiều hơn | −khách vãng lai |
| Quán ăn | Gần chợ | nguyên liệu rẻ hơn | sàn dơ nhanh hơn |
| Quán ăn | Gần trường học | đông giờ sáng và chiều | vắng buổi tối |
| Quán ăn | Ven kênh | +kiên nhẫn, view đẹp | mùa mưa vắng hơn |
| Nhà hàng | View sông | +kiên nhẫn | |
| Nhà hàng | View biển | +khách du lịch, đông mùa Hạ | vắng mùa Đông |
| Nhà hàng | Phố cổ | +khách du lịch, đông ngày lễ | mặt bằng hẹp |
| Nhà hàng | Trung tâm | +khách | kiên nhẫn thấp (khách vội) |
| Nhà hàng | Ven hồ | +kiên nhẫn, đông buổi tối | |
| Nhà hàng | Khu đô thị mới | rộng, dễ xếp bàn | −khách vãng lai |

### 4.2 Bối cảnh ✅ (23/12, fen chốt bố cục)

Bối cảnh chỉ là hình, không đổi luật chơi. Mỗi mô hình kinh doanh có một bối cảnh ở hạng 1; lên Quán ăn hay Nhà hàng thì **chuyển hẳn sang cảnh của mặt bằng đã chọn** (mục 4.1).

**Hạng quán quyết định thời đại và không khí của cảnh** (nhà cửa, xe cộ, đồ đạc, đèn đều theo): càng lên hạng càng gần hiện tại.

| Hạng | Thời đại | Trạng thái |
|---|---|---|
| 1 Xe lề đường | thập niên 90: nhà cũ kĩ, vôi phai, mái tôn, ăng-ten xương cá, loa phường; xe đạp, xích lô, xe máy số đời cũ, xe hơi cổ; không ai đội nón bảo hiểm khi đi xe | ✅ fen chốt |
| 2 Quán ăn | khoảng 2005–2010: nhà sơn mới, bảng hiệu bạt in, xe tay ga | ✅ |
| 3 Nhà hàng | ngày nay: nhà kính, đèn LED, xe đời mới | ✅ |

**Xe bánh mì, hạng 1: vỉa hè phố cũ thập niên 90**

| Chỗ | Có gì |
|---|---|
| Sau lưng quán | **tường vôi cũ màu vàng Hội An** (vôi loang, rêu, vài chỗ tróc lòi gạch, nóc lợp ngói); cây xanh và hoa giấy trong vườn vươn qua tường |
| Cỡ quán | **ngắn, 10,8 m** (trước là 15,2 m), sâu 8,8 m. Đủ 3 bàn tối đa của hạng 1, xếp 2 cột. Chật để người chơi muốn mở rộng đất |
| Nền quán | **chỉ một loại vỉa hè**: bê tông / gạch khổ lớn, cũ và nứt nhẹ. Không chia hai màu |
| Bên trái | **bãi cỏ giữ xe** nhỏ (6,6 x 4,5 m): hai xe đạp, một xe Cub, một Vespa. Một chiếc taxi cổ leo lên vỉa hè đỗ |
| Bên phải | **khu đất trống bỏ hoang**, rào tôn cũ: chỗ để mở rộng quán sau này. Vỉa hè trước rào là chỗ họp **chợ sớm** (mục 8.4) |
| Phía trước | bó vỉa đá, **miệng cống** có tấm đan, **lòng đường thấp hơn vỉa hè**, lâu lâu có xe đạp, xích lô, xe Cub, Vespa, taxi cổ, xe lam chở khách chạy qua (tối đa 3 xe trên cả đoạn đường) |
| Đầu phố bên trái | ✅ (fen thêm 24/12) **con kênh nước trong xanh** cắt ngang, **cầu sắt vòm** sơn trắng bạc kiểu cầu Trường Tiền (fen chọn mẫu) cho xe chạy qua, có lối đi bộ và lan can ống tròn; bờ bên kia có dừa, nhà sàn, đồi xa; xuồng ba lá chở trái cây, lục bình, vịt mẹ dẫn vịt con. Chỉ vẽ khi camera nhìn tới |
| Sát lề đường | dãy **cột điện bê tông vuông có lỗ kiểu Việt Nam**: cuộn dây thừa, hộp công tơ, ống sắt khoanh đỏ trắng, dây văng ngang |
| Cây ven đường | 1–2 cây to đứng ngoài hai mép quán, **gốc quét vôi trắng**, có số cây; tán bắt đầu từ khoảng 6,5 m để không che quán |
| Cuối phố bên phải | ✅ (fen thêm 26/12) **công trường tạm** đào vỉa hè lắp cống, chắn hết lối đi sau Tạp hóa: rào sọc đỏ trắng, biển "Công trường", hố đào, máy trộn, giàn giáo tre. Sau này mở thêm phố thì dọn đi |
| Nhà xung quanh | 10 căn cũ: 2 căn bên trái (có tiệm Hớt tóc), 3 căn bên phải (có tiệm Tạp hóa), 5 căn ló tầng trên sau tường. Dựng bằng code + lớp vôi vẽ tay, không dùng Tripo |
| Ban đêm | **đèn cao áp gắn trên cột điện trước quán** (không có cột đèn riêng), chỉ sáng quanh xe bánh mì. Phần còn lại của quán vẫn tối, để người chơi có lý do nâng cấp đèn. Vài cửa sổ nhà sáng đèn |

Luật dựng:
- Mặt lớn theo art bible 3.1, 3.2: dịu màu để khách, món ăn và xe bánh mì nổi hơn phố. Tường vàng Hội An là ngoại lệ được fen chọn, đậm hơn mức chung.
- Trước quán chỉ có cột điện và cây ven đường, đứng ngoài hai mép quán. Dây treo cao để góc nhìn mặc định không bị dây cắt ngang.
- Ánh sáng đổi theo giờ trong game: sáng, trưa, chiều mật ong, chạng vạng, tối.
- Chữ trên bảng chỉ ghi tên chung, không dùng thương hiệu thật.
- Mức tải 🟡: phần đứng yên tối đa 48.000 tam giác kể viền và 30 lần vẽ; cảnh kênh tính riêng, tối đa 16.000; mỗi xe chạy qua (kể người) tối đa 12.500.

Để sau: 🟡 nâng cấp đèn cho quán (chưa có luật, giá), số xe trong bãi theo số khách, mưa, mùa, trang trí ngày lễ, người đi bộ. Cảnh 12 mặt bằng (mục 4.1) làm khi dựng hạng 2, hạng 3.

### 4.3 Trang trí lề đường đối diện quán 🟡 (fen nêu 24/12, **ghi trước, làm sau**)

Lề đường bên kia đường đang trống. Đây là chỗ để người chơi tự trang trí đường phố. Có ba kiểu nền:

| Kiểu | Giá | Có gì |
|---|---|---|
| **Lề đường** | mặc định, miễn phí | vỉa hè như hiện tại |
| **Bờ kè / bờ đê** | khoảng 5.000 xu 🟡 | đổi thành bờ nước có kè, vẫn chừa một dải lề đường để trang trí |
| **Công viên** | khoảng 5.000 xu 🟡 | đổi thành bãi cỏ, cây, vẫn chừa một dải lề đường để trang trí |

- Dải lề đường chừa lại dùng chung cách đặt đồ với mục 6.1 (lưới ô, xoay 30°, 45°, 90°).
- Chưa chốt: mua rồi có đổi qua lại miễn phí không; mở từ cấp hay hạng nào; món trang trí gồm những gì, giá bao nhiêu, có thêm khách hay chỉ để đẹp; lên hạng thì giữ hay mất.

## 5. Tier quán, buff và mở khoá

| Tier | Tên | Cách có | Cấp | Trả xu | Lô đất | NV phục vụ đã thuê | Bàn | Mở khoá / buff |
|---|---|---|---|---|---|---|---|---|
| 0 | Xe lề đường | khởi đầu | | | | | | |
| 1 | Quán nhỏ | lên Quán ăn | | | | | ✅ tặng 1 bàn 4 | |
| 2 | Tiệm ăn | nâng | ✅ 20 | ✅ 2.000 | ✅ 1 | ✅ 1 | | ✅ tặng 1 shipper + bác nông dân; mở đơn hàng và Nông trại; được nâng bếp đôi · 🟡 +10% khách |
| 3 | Quán đông khách | nâng | ✅ 30 | ✅ 4.000 | ✅ 2 | ✅ 2 | ✅ đủ bàn T2 | ✅ tặng cashier; đơn món online; thuê shipper thứ 2; được nâng bếp lớn · 🟡 +20% khách, giá món +3% |
| 4 | Nhà hàng | lên Nhà hàng | | | | | ✅ tặng 1 bàn 4 + 1 bàn đôi | ✅ được nâng bếp công nghiệp · 🟡 +30% khách, giá món +5% |
| 5 | Nhà hàng nổi tiếng | nâng | ✅ 40 | ✅ 7.000 | ✅ 3 | ✅ 3 | ✅ đủ bàn T4 | 🟡 +40% khách, giá món +10% |

- ✅ Giá món tăng nhẹ theo tier, bắt đầu từ T3. Mức +3% ở T3 là đề xuất.
- ✅ Điều kiện "NV phục vụ đã thuê" chỉ tính nhân viên phục vụ.
- 🟡 Giới hạn thuê nhân viên phục vụ: T0 0, T1 1, T2 2, T3 3, T4 3, T5 4.
- ✅ Đơn hàng (đơn nông phẩm) chỉ mở từ T2. Lúc mở Nông trại, các đơn đầu tiên dùng hàng mua ở chợ.

## 6. Luật bàn ghế ✅

| Tier | Bàn 6 | Bàn 4 | Bàn đôi | Bàn đơn | Tổng ghế |
|---|---|---|---|---|---|
| 0 · Xe lề đường | 0 | 1 | 2 | 0 | 8 |
| 1 · Quán nhỏ | 0 | 2 | 2 | 0 | 12 |
| 2 · Tiệm ăn | 0 | 2 | 3 | 2 | 16 |
| 3 · Quán đông khách | 1 | 2 | 4 | 2 | 24 |
| 4 · Nhà hàng | 1 | 3 | 5 | 2 | 30 |
| 5 · Nhà hàng nổi tiếng | 2 | 3 | 6 | 4 | 40 |

- Bảng là số tối đa. "Mua đủ bàn ghế" = đạt đúng dòng tier hiện tại. Bàn tặng ở T1 và T4 khớp đúng phần chênh giữa hai bậc.
- ✅ Lề đường **không có** bàn đơn.
- ✅ Cột "bàn đơn" tính chung cả bàn rời 1 ghế và quầy ghế đơn, ở mọi nước.
- ✅ Quầy ghế đơn có **từ 2 ghế**, nên T2 (2 chỗ) đã đặt được quầy.

### 6.1 Sắp xếp quán 🟡 (23/12, mình làm theo ý fen, chờ fen chơi thử)

- Nút **Sắp xếp** trên thanh trên cùng. Bật lên thì **giờ trong game dừng**, có lưới ô. **Món dời được giữ nguyên màu thật; thứ không dời được (cảnh, bàn đang có khách) thành bản vẽ xanh** ✅ (24/12).
- Dời được: xe bánh mì, bếp nướng, bàn hấp (hai món này phải học món mới có, xem mục 6.3), giỏ bánh mì, **ghế đá** (hai cái kê cạnh nhau, 4 chỗ, mua 300 xu mới có; hình theo mẫu fen gửi 25/12, khách chờ bàn ngồi hẳn lên ghế), bàn ra món, góc bừa bộn (hai chồng ghế cao thấp, chồng bàn, bình gas, ba cái thau, thùng thức ăn thừa: một món chung, chỗ cất dù; **chỉ có ở Quán lề đường** ✅ 24/12), từng bộ bàn ghế. Mỗi món **xoay 30°, 45° hoặc 90°** mỗi lần bấm, cộng dồn được ✅ (24/12); va chạm tính theo hình đã xoay.
- Một ô lưới = 0,5 m, món hít theo nửa ô. Nền xanh = đặt được, đỏ = vướng. Thả chỗ vướng thì món về chỗ cũ, có báo lý do.
- Không đặt được khi: đè lên món khác, ra ngoài lưới, hoặc làm bồi bàn hết đường tới một bàn hay bàn ra món.
- **Lưới chỉ vẽ phần đặt được**: thấy ô trống là đặt được. Dải sát lề đường (khoảng 1,4 m) nằm ngoài lưới vì khách đi và xếp hàng ở đó.
- **Bàn đang có khách thì chưa dời được**, món khác vẫn dời bình thường. (Code cũ khoá hết bàn ghế trong giờ bán; bản này nới ra vì giờ đã dừng.)
- Bàn ra món: bồi bàn đứng **phía nào còn trống** cũng lấy được món (ưu tiên mặt trước).
- Chỗ mặc định của xe bánh mì ✅ (fen xếp mẫu 24/12): xe sát góc trái phía đường, bếp nướng bên trái xe, rổ bánh rồi bàn ra món dài 1,3 m kê dọc sát rổ bên phải (25/12), góc bàn có khay đũa muỗng nước chấm, ba bàn khách ở nửa phải, góc bừa bộn ở góc trong bên trái. Số liệu: `data/layouts.json`, khoá `vn_banhmi@1`.
- Đầu bếp và chỗ khách mua mang về đi theo xe; bồi bàn đứng chờ và lấy món đi theo bàn ra món.
- **Về mặc định**: mọi món về chỗ ban đầu. Lên hạng hoặc đổi mặt bằng thì xếp lại từ đầu; mua thêm bàn mà chỗ mặc định bị vướng thì bàn tự tìm chỗ trống gần nhất.
- Dời đồ không tốn tiền.

### 6.2 Xe bánh mì: kiểu xe + tên quán ✅ (fen chốt 25/12)

- **Xe mặc định: xe inox tủ kính** đúng kiểu Sài Gòn. Thân xe sơn tay "BÁNH MÌ" đỏ, "PATÊ" xanh dương, "THỊT NƯỚNG" nâu đỏ.
- **Bảng tên trên nóc**: luôn có chữ "Bánh mì", người chơi đặt tên quán thì ghi tiếp vào sau, ví dụ đặt "Tu3tle" thì bảng ghi "Bánh mì Tu3tle". Tên tối đa 16 ký tự 🟡, chữ tự nhỏ lại cho vừa bảng.
- **Xe gỗ mái bạt** (bản cũ) giữ lại làm **skin**. Chưa chốt: mở skin bằng gì, giá bao nhiêu, còn skin nào nữa.

### 6.3 Đồ nấu mở theo món ✅ (fen chốt 25/12)

Đầu game quán **chưa có** bếp nướng, nồi hấp, xửng hấp. Đủ cấp và học món nào thì có đồ của món đó, không trả thêm tiền:

| Học món | Cấp | Giá học | Có thêm |
|---|---|---|---|
| Bánh bao thịt | 🟡 2 | 🟡 150 xu | nồi hấp nhôm |
| Há cảo | 2 | 200 xu | cụm 3 chồng xửng tre cao thấp |
| Bánh mì nướng đường phố | 2 | 200 xu | bếp nướng than |
| Bánh mì thịt nướng | 3 | 300 xu | bếp nướng than (nếu chưa có) |

- Nồi hấp và xửng hấp đặt chung một **bàn hấp** (bàn gỗ 1,55 × 0,8 m, cùng kiểu bàn ra món), hiện ra khi học món đầu tiên trong hai món. Bàn dời được, xoay được; chỗ mặc định ở phía sau rổ bánh.
- Chỗ mặc định đang bị món khác chiếm thì đồ mới tự đứng vào chỗ trống gần nhất.
- Tắt bán món đó thì đồ vẫn còn.
- Vì vậy bánh bao không còn là món có sẵn 🟡: đầu game bán bánh mì và xôi mặn; kho đầu game đổi 18 bột mì thành 12 nếp để nấu được xôi.
- Hai món nướng dùng chung một bếp: học món nào trước thì có bếp từ món đó ✅.
- Hiện học món bằng nút **Học món** trên thanh trên cùng (tạm, chờ cảnh thực đơn).

## 7. Luật bếp ✅

| Bậc bếp | Tên | Cần tier | Cấp | Trả xu | Tổng đầu bếp | Giao diện |
|---|---|---|---|---|---|---|
| 1 | Bếp mặc định | | | | 2 (1 bếp trưởng + 1 đầu bếp) | |
| 2 | Bếp đôi | T2 | 22 | 1.000 | 3 | +1 ống hút khói, quầy line dài ra |
| 3 | Bếp lớn | T3 | 33 | 2.000 | 4 | +1 ống hút khói, phòng bếp riêng, quầy line dài ra |
| 4 | Bếp công nghiệp | T4 | 44 | 4.000 | 6 | +2 ống hút khói, phòng bếp rộng, đổi giao diện, quầy line dài ra |

- 🟡 Bếp trưởng nhanh hơn đầu bếp khác khoảng 10%. Code cũ chênh 45%.
- 🟡 Sức chứa quầy line: 6, 8, 10, 12 đĩa theo bậc bếp. Bậc bếp không còn cộng chỗ nhân viên.

## 8. Chợ

### 8.1 Cấu trúc ✅
- Mỗi nước một văn hoá chợ, mỗi chợ 3 hạng (cóc, bình dân, đầu mối). Có giao diện tổng quát bên ngoài và giao diện bên trong từng sạp.
- 4 sạp:
  - Thịt bò/lợn cô Bủm.
  - Rau củ quả cậu Ba.
  - Hải sản Tuyết Nhung.
  - Đồ khô tạp hoá bà Hai. Code cũ tên "Chuyên đồ khô, mì, bún, phở", cần đổi.
- Tên chợ và tên người bán của Nhật, Hàn tạm thời giống Việt Nam.
- Chợ cóc chỉ bày đúng hàng mà mô hình đang chơi cần.
- Giá giữ như code cũ: giá gốc × hệ số mùa (đúng mùa ×0,85, trái mùa ×1,3) × dao động mỗi ngày (×0,8–1,25). Từ 25/12 nhân thêm các hệ số ở mục 8.4.

### 8.2 Gợi ý hình ảnh chợ Nhật, Hàn cho bản 1.0 🟡

| Nước | Hạng 1 | Hạng 2 | Hạng 3 |
|---|---|---|---|
| Nhật | dãy sạp ngõ nhỏ (yokochō) | phố chợ có mái (shōtengai) | chợ sỉ kiểu Toyosu / Tsukiji |
| Hàn | chợ hẻm (golmok), quán bạt pojangmacha | chợ truyền thống kiểu Gwangjang | chợ đầu mối kiểu Garak / Noryangjin |

### 8.3 Nguyên liệu ✅
- **Bỏ khỏi danh sách bán: 16 loại** không món nào dùng ở cả 3 nước.
  - 15 phần thịt: đùi gà, ba chỉ heo, sườn cốt lết, thịt nguội, thịt bắp bò, ba chỉ bò, gà nguyên con, giò heo, sườn bò, thịt bít tết, thăn nội bò, thăn bò chữ T, đùi heo, thăn nhỏ heo, thịt mông sau.
  - Chà bông.
- ✅ 15 phần thịt đó **giữ làm đồ trưng bày** trên giá sạp thịt, không bán.
- Giữ lúa mì và lúa thóc (hàng trung gian của nông trại).
- Xếp lại cấp mở món theo mốc mới (quán ăn từ cấp 12, nhà hàng từ cấp 30).
- Hạ cà phê và sữa đặc xuống hạng 1 cho xe cà phê.

### 8.4 Chợ sớm cạnh quán ✅ (fen chốt 25/12 theo bản phác, thay cảnh chợ riêng của bản web)

Chợ cóc **họp ngay trên vỉa hè trước rào đất trống, sát bên phải quán**. Không chuyển cảnh: camera lướt sang, chủ quán xách giỏ nhựa đỏ ra mua.

| Luật | Nội dung |
|---|---|
| Giờ họp | **5:00–6:00**, trước giờ bán. Quán mở cửa là dọn: thu dù, gánh hàng đi ngang trước quán về đầu phố bên trái |
| Đồng hồ | **dừng** suốt lúc đi chợ |
| Người bán ở hạng 1 | cô Bủm (thịt), cậu Ba (rau), bà Hai (đồ khô). **Tuyết Nhung chưa có**, lên Quán ăn mới ra |
| Hết đồ giữa ngày | ra **Tạp hóa bà Hai** ở đầu phố bên phải: đủ mọi thứ kể cả thịt, rau, **đắt hơn 20%**. Mở từ lúc chợ tan (6:00) tới hết ngày, lúc chợ họp thì đóng. **Không xin bớt**, quen bà Hai mấy tim cũng đúng giá đó (✅ fen xác nhận 26/12) |
| Giấy đi chợ | game tự tính cần gì theo các món đang bán, trừ phần còn trong kho. Số phần gợi ý = hôm qua bán × 1,2 (ngày đầu 30), làm tròn lên theo 5, ngày lễ thì thêm; tiền ít thì gợi ý ít lại. Người chơi bấm − / + để đổi |
| Lối qua chợ | ✅ (fen chốt 26/12) biển gỗ mũi tên **"Chợ cóc"** cột trên cột điện bên phải quán. Chạm biển, chạm khoảng vỉa hè / lòng đường ngay góc đó, hoặc nút Đi chợ. Chủ quán đi bộ từ chỗ đang đứng ra, **camera lùi ra thấy cả dãy chợ**; chạm sạp nào mới lại gần sạp đó. Hết giờ chợ thì chạm biển là ra Tạp hóa |
| Đi lại | ✅ (fen góp ý 25/12) **đi tự do** trên vỉa hè và mép lòng đường, từ quán tới hết Tạp hóa. Ghé sạp nào cũng được, kể cả sạp giấy không ghi cần gì; tới gần là mua được. Đi ngược về phía quán là về quán. Máy tính: WASD / mũi tên; điện thoại: cần joystick (✅ 26/12); chạm đất thì máy nào cũng được |
| Mua | "Mua đủ theo giấy" ở từng sạp, hoặc chạm một rổ = 5 phần (món không có trong giấy vẫn mua được) |
| Hàng rộ | mỗi ngày **một loại rẻ 35%**, chọn trong nguyên liệu của các món đã học. Biết trước một ngày (để người bán mách) |
| Mưa | chợ vẫn họp, rau củ đắt hơn 10% |
| Mối quen | mỗi người bán 5 tim, tính theo tổng số phần đã mua ở sạp đó, **không bao giờ tụt** (bảng dưới) |
| Xin bớt | mỗi sạp một lần mỗi ngày, được thì bớt 10% hết hôm đó. Càng thân càng dễ: 40% lúc chưa có tim, tới 90% lúc đủ 5 tim 🟡 |
| Nhờ mua giùm | mua hết giấy một lần, **thêm 10%**, không được bớt, không thêm thân. Chỉ trong giờ chợ |

| Tim | Tổng số phần đã mua 🟡 | Được gì 🟡 |
|---|---|---|
| 1 | 60 | mỗi sáng cho thêm 2 phần (khi mua từ 10 phần) |
| 2 | 250 | mách trước hàng rộ ngày mai (nếu là hàng của họ) |
| 3 | 700 | cho thêm 3 phần, bớt sẵn 3% |
| 4 | 1.500 | cho thêm 4 phần |
| 5 | 3.000 | cho thêm 5 phần, bớt sẵn 6% |

- 🧱 Số liệu: `data/market.json`; luật: `scripts/sim/market.gd`; test: `tests/test_market.gd`. Mặt bằng "Gần chợ" (nguyên liệu rẻ hơn 8%) giờ mới thật sự có tác dụng, trước đây khai mà chưa dùng.
- **Để sau:** đội ăn trưa, ăn tối bằng gánh hàng rong ghé trước quán; chợ bình dân (nhà lồng) và chợ đầu mối làm cùng lúc với cảnh Quán ăn, Nhà hàng. Trước lúc đó hạng 2, 3 vẫn dùng chung giờ và luật ở đây.
- Người bán đang **mượn tạm** thím Ba, anh Bảy, bà Sáu. Prompt ba người thật: `docs/04-NHAN-VAT.md`.

## 9. Chỉ số và nâng cấp ✅

| Chỉ số | Cách tăng |
|---|---|
| Tốc độ đi của phục vụ (cả người chơi) | trả tiền nâng, giới hạn theo sao |
| Tốc độ nấu của đầu bếp | trả tiền nâng, giới hạn theo sao |
| Tốc độ đi của nông dân | ✅ mua ủng (mua theo món, mỗi món một mức, không giới hạn theo sao) |
| Tốc độ làm việc của nông dân | ✅ mua dụng cụ làm vườn (như trên) |
| % khách tới | thời tiết, mùa, sao, mặt bằng, đồ trang trí, quà khách quen |
| % kiên nhẫn của khách | thời tiết, mùa, mặt bằng, đồ trang trí, quà khách quen |

- Thêm 1 sao thì mỗi chỉ số mở thêm 1 bậc. Tối đa 5 bậc.
- Tụt sao thì giữ nguyên các bậc đã mua, chỉ không mua thêm được.
- Giá mỗi bậc: 500, 1.000, 2.000, 4.000, 8.000 xu. 🟡 Mỗi bậc +8%.
- Tip và giá món không phải chỉ số.
- 8 trang thiết bị cũ chuyển thành đồ trang trí. Chúng và quà khách quen chỉ cộng **% khách tới hoặc % kiên nhẫn**.
- Đồ trang trí giữ luật code cũ: mỗi loại tính hiệu ứng một lần.

## 10. XP, cấp người chơi và sao ✅

### 10.1 Hai thanh riêng
- **XP**: chỉ cộng, không bao giờ tụt cấp.
- **Điểm sao**: cộng trừ, tụt được sao.
- Cả hai cùng lấy từ chất lượng phục vụ:

| Chuyện xảy ra | XP | Điểm sao 🟡 |
|---|---|---|
| Bưng món khi thanh kiên nhẫn còn xanh | + theo giá món (món đắt nhiều XP hơn) | +2 |
| Giao đơn hàng thành công | + theo giá trị đơn | +2 |
| Bưng món khi thanh vàng | 0 | 0 |
| Bưng món khi thanh đỏ | 0 | −1 |
| Khách bỏ về (không được phục vụ, hoặc hết nguyên liệu) | 0 | −6 |

- Sao bắt đầu từ 0, không phụ thuộc hạng hay tier, càng lên càng khó, **tụt được về 0**.
- ✅ 0 sao chỉ là mức khách "chuẩn" lúc mới mở quán. Đã từng có sao mà tụt về 0 thì khách **ít hơn** mức chuẩn (🟡 ×0,7).
- ✅ Mỗi sao khách đông thêm ×1,3 (fen cho phép 1,2–1,4). 5 sao đông gấp khoảng 3,7 lần.
- ✅ 🧱 Ngưỡng điểm sao **×5** sau lần bot thử đầu: 250, 500, 1.000, 2.000, 4.000. Bot đạt 5 sao khoảng ngày 60–63 (cuối Thu).
- Sao càng cao khách càng đông.
- Bỏ điều kiện kèm của code cũ (bóng đèn, bếp).
- 🟡 XP mỗi món = giá bán × 0,5, giống tỉ lệ cũ `xpPerCoin`.
- ✅ Điểm cần để lên sao: 250, 500, 1.000, 2.000, 4.000.
- Mọi con số điểm sao chờ đo bằng bot mô phỏng.

### 10.2 Đường cong XP 🟡

Đề xuất mới: **XP để lên cấp kế tiếp = 50 × n^1,5**, đặt sao cho Tier 5 rơi vào cuối năm đầu.

| Mốc | Cấp | Tổng XP | Ngày | Thời điểm |
|---|---|---|---|---|
| Lên Quán ăn | 12 | ~9.000 | 13 | Xuân, tuần 2 |
| Tier 2 | 20 | ~33.600 | 26 | Hạ, tuần 1 |
| Bếp đôi | 22 | ~42.900 | 30 | Hạ, tuần 2 |
| Tier 3, lên Nhà hàng | 30 | ~94.500 | 56 | Thu, tuần 2 |
| Bếp lớn | 33 | ~120.400 | 63 | Thu, tuần 3 |
| **Tier 5** | 40 | ~196.000 | **82** | **Đông, tuần 3** |
| Bếp công nghiệp | 44 | ~249.600 | 95 | năm 2, Xuân |

- Bảng giả định XP mỗi ngày là 700 ở xe, 2.000 ở quán ăn, 4.000 ở nhà hàng. Đo bằng bot rồi chỉnh hai số 50 và 1,5.

## 11. Khách quen ✅
- Khách quen **riêng từng nước**.
- Đủ **tim** thì tặng quà. Tim tăng theo số lần ghé (1, 3, 6, 10, 15 lần, như code cũ).
- Quà là đồ trang trí cộng % khách hoặc % kiên nhẫn.
- ✅ Mỗi nước 6–8 khách quen. Bản tiếng Anh giữ tên riêng tiếng Việt.

## 12. Sự kiện ngẫu nhiên ✅ 🧱

- Mỗi ngày tối đa **1** sự kiện, xác suất **60%**, **bắt đầu từ tuần 2**. Ngày lễ vẫn có thể có sự kiện nhưng tỉ lệ thấp hơn (🟡 còn một nửa).
- Hậu quả chỉ trong ngày có sự kiện: tốn tiền khắc phục, khách giảm kiên nhẫn, giảm % khách tới. Xử lý xong (trả tiền) thì hết hậu quả.

| Sự kiện | Hạng | Chuyện gì xảy ra |
|---|---|---|
| Giang hồ kiếm chuyện | mọi hạng | **Chắc chắn 1 lần trong tuần 2** (ngày 8–14), sau đó ngẫu nhiên. Ba cách xử lý: trả tiền bảo kê (300 xu, **mỗi lần sau +100**); chịu bị tịch thu 1 bàn bất kỳ (mua lại được); hoặc nếu có **bảo vệ** thì để bác ra mặt: bị đánh, nghỉ việc, nhưng không mất bàn, không mất tiền. Có bảo vệ thì giang hồ tới ít hơn hẳn (✅ ×0,3). Bảo vệ bị đánh nghỉ thì 🟡 3 ngày sau mới thuê lại được. |
| Ăn xin, bán vé số | mọi hạng, lề đường gặp nhiều gấp đôi | Giúp tuỳ lòng, **tối thiểu 50 xu**. Không giúp thì họ ngồi lì, khách mất kiên nhẫn nhanh hơn cả ngày. |
| Cúp điện | từ Quán ăn | Gọi thợ **100 xu** là có điện lại. Không gọi thì mất điện tới hết ngày: bếp chậm một nửa, khách nóng nực. |
| Nhân viên xin nghỉ | khi có người | Một người (trừ bếp trưởng) nghỉ cả ngày, người chơi phải chạy nhiều hơn. Thay cho "bị bệnh nghỉ 20% mỗi sáng" của code cũ. |
| Khách sộp | mọi hạng | Tip gấp đôi trong ngày. |
| Đoàn khách du lịch, nhà phê bình, thanh tra vệ sinh | | giữ như code cũ; chờ hệ thống khách mới bật |
| ~~Công an~~, ~~cháy quán~~ | | bỏ |

🧱 Code: `data/events.json`, `scripts/sim/events.gd`, lệnh `event/resolve` (`pay` / `refuse`).

## 13. Nhân sự ✅

| Vị trí | Có từ | Cách có | Lương / tuần |
|---|---|---|---|
| Người chơi (bồi bàn) | đầu ván | | |
| Bếp trưởng + 1 đầu bếp | đầu ván | có sẵn | 400 mỗi người |
| Đầu bếp thêm | bếp đôi trở lên | thuê 400 xu | 400 |
| Nhân viên phục vụ | T1 | thuê 300 xu, giới hạn theo tier | 300 |
| Shipper | T2 | **tặng** 1; T3 thuê thêm 1 (600 xu) | 350 |
| Bác nông dân | T2 (mở Nông trại) | **tặng** | 300 |
| Cashier | T3 | **tặng**; có năng lượng, nghỉ trưa | 300 |
| Người làm vườn | cấp 24, 30, 36 | thuê 350 xu | 300 |
| Bảo vệ | **từ Quán ăn** | thuê 500 xu; dùng luôn nhân vật bác bảo vệ giữ xe của code cũ | 250 |

- ✅ Người có sẵn và người được tặng **cũng nhận lương**.
- ✅ 🧱 **Tối Chủ nhật trả lương**, kèm bảng thống kê theo từng vị trí:
  - Đội chính (đầu bếp, shipper, cashier, bác nông dân, người làm vườn, bảo vệ) trả **một lần**, đủ tiền mới trả.
  - **Nhân viên phục vụ trả lần lượt** theo thứ tự vào làm, còn tiền người nào trả người đó.
  - 🟡 Trả đội chính trước, rồi tới phục vụ.
- ✅ Thiếu tiền lương: nhân viên **làm chậm, phụng phịu** (🟡 còn 70% sức); trả bù được để giữ lại; tuần sau vẫn nợ thì nghỉ việc. Nghỉ việc **không làm tụt tier**.
- ✅ Người có sẵn / được tặng nợ lương không bỏ việc, chỉ làm chậm, để bếp không bao giờ trống.
- 🟡 Nhân viên phục vụ thuê đi chậm hơn người chơi một chút (code cũ 0,2 lần là quá chậm). Bác nông dân nhanh hơn người làm vườn trẻ khoảng 10%.
- Giữ code cũ: năng lượng, nghỉ trưa, ra chợ ăn, xỉu, bồi dưỡng, quầy cashier, giao tận nơi.

🧱 Code: `data/staff.json`, `scripts/sim/staff.gd`, lệnh `staff/hire`, `staff/fire`, `staff/pay_back`.

## 14. Kinh tế ✅
- Giá món cố định theo dữ liệu. Không có tiền thuê mặt bằng.
- Được nợ tới **−1.000 xu**. Xuống thấp hơn là phá sản. Có hai cách:
  - **Chơi lại từ sáng thứ Hai đầu tuần** (game tự chụp lại trạng thái mỗi đầu tuần).
  - Xem quảng cáo: **mỗi lần +100 xu**, đủ để về lại trên −1.000 thì chơi tiếp.
- Chi tiêu cố định: lương theo tuần; ✅ 🧱 **điện nước hằng tuần từ hạng Quán ăn** (🟡 300 xu ở Quán ăn, 600 ở Nhà hàng), trả cùng lương tối Chủ nhật, được nợ. Sửa chữa đồ cũ tính sau.

🧱 Code: lệnh `game/restart_week`, `reward/grant { kind: "rescue" }`.

## 14b. Vòng chơi chính ✅ (giữ như code cũ, chờ dựng ở bước 1–2)

- **Phục vụ:** khách tới → ngồi → mang menu → ghi món → bếp nấu → món ra quầy line → bưng → ăn → trả tiền → dọn bàn. Mang tối đa **2 món** một lượt, ✅ được cầm món của 2 bàn khác nhau.
- ✅ Lúc ghi món mà kho không đủ cho cả bàn thì **cả bàn bỏ về** (trừ nặng điểm sao), như bản cũ. Khách chỉ biết hết món khi ghi món.
- **Điều khiển:** hai chế độ, người chơi chọn trong Cài đặt. Mặc định **chạm** vào khách / bàn / quầy là nhân vật tự đi tới; chế độ còn lại là cần điều khiển (joystick).
- **Giờ bán:** mọi mô hình bán từ sáng tới tối theo 3 ca của code cũ (6–12h, 14–18h, 19–21h). Giữa ca là giờ nghỉ, ra chợ ăn.
- **Giờ đông khách riêng từng mô hình** 🟡 🧱 (để khi có Nông trại người chơi có giờ rảnh trồng trọt):

| Mô hình | Đông nhất | Đông vừa |
|---|---|---|
| Xe bánh mì | 6:00–8:30 (×2) | 11–12h, 17–18h (×1,3) |
| Xe hủ tiếu gõ | 19–21h (×1,8) | 6–8h (×1,4) |
| Xe ốc dạo | 19–21h (×2) | 16–18h (×1,3) |
| Xe cà phê | 6–8h (×2) | 14–16h (×1,5) |

- **Giữ cho Early Access:** năng lượng của đội, ra chợ ăn trưa và tối, xỉu thì bồi dưỡng; khách mua mang về ở hạng lề đường (30%); dù che mưa ở hạng lề đường.
- **Thực đơn** 🧱: xe bánh mì 7 món; hạng 2 thêm 27 món, hạng 3 thêm 26 món, lấy từ thực đơn Quán Việt của bản cũ (bỏ 7 món của xe hủ tiếu cho đúng chất tiệm bánh mì). Cấp mở đổi theo mốc mới: quán ăn cấp 12–29, nhà hàng cấp 30–40; món nào chỉ học được khi đúng hạng. Lên hạng thì món 0 xu của hạng mới tự có. Món hợp mùa bán đắt hơn ×1,2. Giá vốn khoảng 45–55% giá bán, cân bằng sau.
- **Chợ** 🧱: người chơi tự đi chợ (chợ sớm cạnh quán, mục 8.4). **Kho không giới hạn.** Chợ cóc chỉ bày hàng mà xe đang chơi cần; chợ bình dân, đầu mối bày đủ hàng tới hạng đó. Giá = giá gốc × mùa (rau đúng mùa ×0,85, trái mùa ×1,3, Đông luôn đắt) × dao động mỗi ngày. 15 phần thịt chỉ treo trưng bày.
- **Năng lượng đội** 🧱: đầu bếp 30, còn lại 50. Nấu một món −2, ghi món −1, bưng −1. Hết sức thì xỉu, bồi dưỡng 50 xu (mỗi lần sau +25), hồi nửa sức. Hết ca sáng và ca tối cả đội ra chợ ăn (✅ như bản cũ: mở bảng gọi món 30 phút game, người chơi gọi cho từng người, quá giờ thì game tự chọn món rẻ mà no; tổng không vượt tiền đang có). Tối không có ăn thì sáng chỉ còn 60% sức.
- **Thời tiết** ✅ (fen chốt 24/12; con số do mình đề xuất 🟡). Đổi ngẫu nhiên theo mùa. **Tuần đầu không mưa**, từ tuần 2 mới có; mưa xong thì tạnh. Trời đẹp thì thanh kiên nhẫn tụt chậm, trời xấu thì tụt nhanh:

| Trời | Thanh kiên nhẫn tụt | Khách tới |
|---|---|---|
| Gió hiu hiu | chậm hơn 20% | +5% |
| Nắng ấm | chậm hơn 13% | +10% |
| Nhiều mây | bình thường | bình thường |
| Mưa phùn, tuyết | nhanh hơn 11% | −10%, −15% |
| Gió mạnh | nhanh hơn 18% | −5% |
| Mưa, nắng gắt | nhanh hơn 25% | −20%, −10% |
| Bão | nhanh hơn 54% | −45% |

- **Dù che mưa** ✅ (24/12), chỉ ở Quán lề đường: **300 xu một cây**, tối đa bằng số bàn. Dù mua về nằm gấp ở **góc bừa bộn**. Trời mưa: người chơi chạm vào góc bừa bộn (tự chọn bàn, ưu tiên bàn có khách) hoặc chạm bàn trống, nhân vật đi lấy dù, kéo ra bàn rồi bung. Đang mưa thì chỉ bàn có dù mới có khách ngồi; **không bàn nào có dù thì chỉ còn khách mua mang về**, mất hẳn doanh thu khách ngồi lại ✅ (24/12). Tạnh thì chạm lại để cất; sáng hôm sau dù tự về góc. Đang kéo mà tạnh thì nhân vật tự đem về.
- **Mưa nối ngày** ✅ (24/12): ngày có mưa mà hết ngày vẫn chưa đủ dù cho mọi bàn thì **hôm sau mưa tiếp** (từ sáng, 7 giờ trong game 🟡). Chỉ nối thêm một ngày, không nối mãi 🟡.
- **Dù của bàn ra món** ✅ (24/12): luôn có sẵn một cây màu be (cùng màu bạt xe), **cất chung ở góc bừa bộn**, không tính vào số dù phải mua. Mưa thì nhân vật người chơi **tự chạy vào lấy ra che bàn ra món trước**, rồi mới làm việc khác; tạnh thì tự đem về cất. Các cây dù còn lại người chơi tự bấm để lấy và cất.
- **Mái xe bánh mì** ✅ (25/12): lúc nắng, bạt sọc cuộn gọn ở mép nóc phía sau xe; mưa thì đầu bếp tự căng bạt ra sau che chỗ đứng nấu, có hai cọc chống. Nền gạch, mặt đường sẫm màu vì ướt; dưới dù và dưới mái xe thì khô.
- **Nguyên liệu hư theo ngày** 🟡 (fen giao mình đề xuất):

| Nhóm | Hạn dùng |
|---|---|
| Hải sản tươi | 2 ngày |
| Bánh mì, bánh bao | 2 ngày |
| Thịt, chả | 3 ngày |
| Rau củ | 4 ngày |
| Trái cây, trứng, sữa | 5 ngày |
| Đồ khô, gia vị, gạo, mì gói, đồ hộp | không hư |

  ✅ 🧱 Dùng hàng cũ trước. Còn 1 ngày thì kho cảnh báo "sắp hư"; hết hạn thì **bỏ** (chưa có cách cứu). Mua ở chợ luôn tươi nguyên. Nông sản tự trồng cũng hư như hàng chợ.
- **Nông trại mở dần theo tier** 🟡 🧱:

| Tier | Mở thêm |
|---|---|
| T2 | rau, chuồng gà |
| T3 | ruộng lúa + cối xay |
| T4 | heo, bò sữa, cây ăn quả |
| T5 | nhà kính, ao cá |

## 15. Nông trại và đất hoang ✅
- Lề đường khoá cả hai.
- Đất hoang mở từ Quán ăn. Tới T5 cần tổng 3 lô. Lô đã mở vẫn tính sau khi đổi mặt bằng.
- **Nông trại mở ở T2.**

## 16. Đối chiếu code cũ

| Hạng mục | Code cũ | Luật mới |
|---|---|---|
| Lịch | mùa 14 ngày, 5 lễ dùng chung | mùa 21 ngày, khoảng 12 lễ riêng mỗi nước |
| XP | 100 × 1,5^(n−1), theo tiền thu | 50 × n^1,5, theo món bưng đúng hạn |
| Sao | bắt đầu 1, không tụt dưới mốc, đòi bóng đèn và bếp | bắt đầu 0, tụt được, thanh riêng |
| Lên Quán ăn | cấp 10 + 2.000 | cấp 12 + 2.000 |
| Tier 2–5 | cấp 3/4/20/22, giá 1.000/3.000/5.000/8.000 | mục 5 |
| Mặt bằng | một mặt bằng, nới dần | chọn thẻ 1 trong 3, đổi được, có chỉ số |
| Bàn | 6/3/5/4, không có bàn đơn rời | 2/3/6/4, bàn rời + quầy ≥4 ghế |
| Nhân viên ở T1 | 0 | 1 |
| Shipper, đơn hàng | từ T1 | từ T2; T2 tặng 1, T3 thêm 1 |
| Cashier | từ T3, có sẵn | từ T3, tặng, có năng lượng |
| Nông trại | cấp 20 + T3 | T2 |
| Bếp | 3 bậc (cấp 1/3/5) | 4 bậc gắn tier |
| Nâng cấp | 8 thiết bị theo cấp | 2 chỉ số × 5 bậc theo sao; ủng và dụng cụ cho nông dân; thiết bị thành đồ trang trí |
| Lương | trả 1 lần khi thuê | trả theo tuần, thiếu thì nghỉ việc |
| Phá sản | nợ −500 | nợ −1.000 |
| Sự kiện | 6 loại, 55%/ngày | 60%/ngày; bỏ công an; thêm giang hồ, ăn xin, nhân viên nghỉ; sửa cúp điện |
| Khách quen | 8 người dùng chung | riêng từng nước |
| Mô hình lên quán | mọi xe Việt lên chung "Quán Việt" | mỗi mô hình 3 cấp riêng |
| Quán Ốc (`cuisine = 'oc'`) | phong cách riêng, kẹt ở hạng 1 | ốc là mô hình có 3 cấp |
| Xe cà phê | chưa có | mô hình thứ 4 mỗi nước |
| Nguyên liệu | 123 loại | bỏ 16 loại (15 phần thịt giữ làm đồ trưng bày) |
| Lưu game | 1 ván | 3 ô lưu |
| Ngôn ngữ | tiếng Việt | tiếng Việt + tiếng Anh |

**Giữ gần như nguyên:**
- Vòng phục vụ, thanh kiên nhẫn, ca làm việc, thời tiết.
- Giá chợ theo mùa, kho.
- Năng lượng đội, nhiệm vụ, thành tựu, ngày hướng dẫn.
- Nông trại tính theo ngày.
- Sim tất định có seed.

## 17. Nền móng kỹ thuật cho Godot 🧱

Đã dựng và đẩy lên `main` (sơ đồ thư mục trong `CLAUDE.md`):
- **GDScript**, lõi mô phỏng tách khỏi cảnh (`scripts/sim/`, không dùng Node / cảnh / thời gian thực).
- **Dữ liệu JSON** trong `data/`, bộ nạp ép kiểu số và kiểm tra lỗi khi khởi động.
- **Bộ kiểm tra điều kiện dùng chung** cho mọi mốc lên hạng, tier, bếp, chỉ số.
- **Lệnh và sự kiện**: `game.dispatch(lệnh)` là cách duy nhất đổi trạng thái; giao diện nghe tín hiệu `event`.
- **Tất định**: RNG có seed, lưu trong save.
- **3 ô lưu**, mỗi ô là JSON có `version`.
- **Song ngữ**: `i18n/strings.csv` (vi, en); test bắt khoá chưa dịch.
- **Test**: `tests/run_tests.gd`, chạy không cần mở trình sửa.
- Chừa sẵn lệnh phần thưởng cho quảng cáo (đổi thêm thẻ mặt bằng, cứu phá sản).

**Bước 1 đã dựng** (19/12): khách (tới, xếp hàng, ngồi, kiên nhẫn một thanh liền, bỏ về), mua mang về, bếp (quầy line theo bậc bếp, bếp trưởng nhanh hơn), người chơi phục vụ bằng lệnh, nhân viên phục vụ tự nhận việc, kho có hạn dùng, chợ tối giản (giá dao động theo ngày), thực đơn xe bánh mì 7 món + học món, giờ đông khách, 3 ca, bot chơi thử.

**Bước 2 đã dựng** (19/12): chợ theo hạng + giá theo mùa, thực đơn hạng 2–3, món ngày lễ, năng lượng đội + bữa ăn + xỉu, thời tiết + dù, điện nước.

Chưa có: bảng gọi món cho đội (game đang tự chọn), khách quen, nông trại, đơn hàng / shipper, cashier, đất hoang có kích thước thật, hình ảnh. Đường đi còn là đường thẳng (chưa né bàn). Tên tiếng Anh đã dịch đủ (trừ tên riêng như Hủ tiếu Nam Vang, Bún bò Huế, tên lễ Nhật / Hàn).

**Bước 3 đã dựng** (19/12): màn hình thử chữ + nút (`scenes/debug.tscn`, cảnh chính của dự án). Bấm ▶ trong Godot là chơi được: đồng hồ + dừng / x1 / x2 / x3, phục vụ khách bằng nút, lấy món ở quầy line, gọi món cho đội, bồi dưỡng, kho + chợ, thực đơn, nhân sự, bàn, tiến trình, sự kiện, mặt bằng, lưu / tải ô 1, đổi tiếng Việt / Anh.

### 17.1 Kết quả bot chơi thử 1 năm (xe bánh mì) — lần 1, trước bước 2

| Mốc | Mục tiêu (mục 10.2) | Bot đạt (ngày) |
|---|---|---|
| Lên Quán ăn (cấp 12) | 13 | 10–11 |
| Tier 2 | 26 | 21–24 |
| Lên Nhà hàng | 56 | 43–49 |
| Tier 5 | 82 | 68–74 |
| Bếp công nghiệp | năm 2 | 81–82 hoặc chưa tới |

Nhận xét:
- **Nhịp lên hạng nhanh hơn mục tiêu khoảng 15%.** Bot chơi hoàn hảo, đi thẳng, không nghỉ ăn, không có thời tiết; người thật sẽ chậm hơn, nên tạm giữ công thức XP.
- **Sao quá dễ:** bot lên 5 sao từ khoảng ngày 21 (ngưỡng 50 → 800 điểm quá thấp so với ~300–400 điểm mỗi tuần).
- **Tiền thừa rất nhiều:** cuối năm còn 220–250 nghìn xu, vì chưa có chỗ tiêu (tiền ăn của đội, đồ trang trí, dù, thời tiết, thực đơn đắt hơn ở hạng 2–3).
- Khách bỏ về rất ít (bot phục vụ ngay); số này chỉ có ý nghĩa khi người thật chơi.

### 17.2 Lần 2, sau bước 2 (có ăn uống, thời tiết, điện nước, thực đơn hạng 2–3, ngưỡng sao ×5)

| Mốc | Mục tiêu | Bot đạt (2 seed) |
|---|---|---|
| Lên Quán ăn | ngày 13 | 12 |
| Tier 2 | 26 | 29–30 |
| Lên Nhà hàng | 56 | 54–55 |
| Tier 5 | 82 | 76–80 |
| 5 sao | cuối Thu | 60–63 |
| Bếp công nghiệp | năm 2 | ngày 84 hoặc chưa tới |

- **Nhịp đã khớp mục tiêu.** Tiền cuối năm còn khoảng 40 nghìn xu (trước đây 250 nghìn), vì bot tiêu vào học món, ăn uống, lương, điện nước.
- Bot vẫn chơi hoàn hảo; người thật sẽ chậm hơn một chút.

Chạy lại: `godot --headless --path . --script res://scripts/dev/sim_year.gd -- --seed=7`.

## 18. Câu trả lời đã nhận (tóm tắt)
- **Đợt 1–5:** xem bản 2–6 trong lịch sử git.
- **Đợt 7 (6 câu):** điện nước 300 / 600; học món lễ 200; bữa ăn như bản cũ; dịch tiếng Anh luôn; bỏ món xe hủ tiếu; làm màn hình thử.
- **Đợt 6 (6 câu):** ngưỡng sao ×5; điện nước hằng tuần từ Quán ăn, sửa chữa để sau; thiếu nguyên liệu cả bàn về; khách chỉ biết hết món khi ghi món; cầm món 2 bàn được; đồng ý thứ tự bước 2 rồi bước 3.

## 19. Câu hỏi đợt 8

Chưa có câu hỏi mới. Sau khi fen chơi thử màn hình thử, những chỗ thấy chưa ổn sẽ thành đợt câu hỏi tiếp theo.

## Nguồn tham khảo
- Lễ hội Nhật: [nippon.com: lễ hội trong năm](https://www.nippon.com/en/japan-glances/jg00139/), [Japan Zone: Annual Events](https://japan-zone.com/culture/holiday.shtml), [Culture Trip: 22 lễ hội Nhật](https://theculturetrip.com/asia/japan/articles/a-year-in-22-japanese-festivals).
- Lễ hội Hàn: [VisitKorea](https://english.visitkorea.or.kr/svc/contents/contentsView.do?vcontsId=1566965), [Festivals of Korea (Wikipedia)](https://www.wikipedia.org/wiki/Festivals_of_Korea), [korea.net](https://www.korea.net/NewsFocus/Culture/view?articleId=244035).
- Lễ Việt Nam: [Vinpearl: 12 ngày lễ quan trọng](https://vinpearl.com/vi/cac-ngay-le-trong-nam-12-ngay-le-quan-trong-o-viet-nam), [VOH: các ngày lễ trong năm](https://voh.com.vn/doi-song/cac-ngay-le-trong-nam-466369.html).
- Chợ: [Tsukiji Outer Market](https://www.tsukiji.or.jp/english/), [Shotengai (Wikipedia)](https://www.wikipedia.org/wiki/Shotengai), [Gwangjang Market](https://Www.Wikipedia.org/wiki/Gwangjang_Market), [List of markets in South Korea](https://Www.wikipedia.org/wiki/List_of_markets_in_South_Korea).
- Món ngày lễ: [Web Japan: món ăn theo dịp lễ](https://web-japan.org/trends/11_tech-life/tec202102_event-food.html), [Kikkoman: The Japanese Table](https://www.kikkoman.com/en/culture/foodforum/the-japanese-table/31-1.html), [Tokyo Weekender: ehōmaki](https://www.tokyoweekender.com/art_and_culture/history/ehomaki-a-guide-to-setsubuns-lucky-sushi-roll/), [Creatrip: món ăn ngày lễ Hàn](https://creatrip.com/en/blog/11438), [The Soul of Seoul: món ăn theo tháng](https://thesoulofseoul.net/the-traditional-korean-food-youre-supposed-to-eat-each-month/), [VnExpress: mâm cỗ Tết ba miền](https://vnexpress.net/mam-co-tet-ba-mien-co-gi-4558827.html).
