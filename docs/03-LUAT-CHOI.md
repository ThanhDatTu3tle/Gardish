# 03 · Luật chơi Gardish (bản 3 · 19/12/2026)

Tài liệu gốc về luật chơi cho bản Godot. Mọi con số ở đây sau này chuyển thành file dữ liệu, không viết cứng trong cảnh.

Ký hiệu:
- ✅ **Chốt**: chủ dự án đã quyết.
- 🟡 **Đề xuất**: chờ duyệt.
- ❓ **Cần hỏi**: số câu hỏi trỏ tới mục 19.

Nguồn đối chiếu: code bản Three.js `../quan-nha-vuon` (nhánh `giai-doan-22`) và sơ đồ nguyên liệu trên claude.ai.

Lịch sử:
- **Bản 1 (18/12):** luật gốc fen chốt.
- **Bản 2 (19/12):** 22 câu trả lời đợt 1.
- **Bản 3 (19/12):** 37 câu trả lời đợt 2. Thêm lương theo tuần, bảo vệ, phá sản, lịch lễ 3 nước, chỉ số mặt bằng. Chốt GDScript.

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

- ✅ 1 năm = 4 mùa. 1 mùa = 3 tuần. 1 tuần = 7 ngày. **1 năm = 84 ngày ≈ 42 giờ chơi.** Code cũ để mùa dài 14 ngày, cần đổi thành 21.
- ✅ Mục tiêu nhịp: **tới Tier 5 trong khoảng 1 năm.** Sau đó người chơi tiếp tục với thành tựu; mục tiêu dài hơn tính sau.

### 2.1 Cách xếp lễ vào lịch game 🟡
- Mùa game đi theo 24 tiết khí: Xuân bắt đầu từ Lập xuân (khoảng 4/2), Hạ từ Lập hạ (6/5), Thu từ Lập thu (8/8), Đông từ Lập đông (7/11).
- Mỗi mùa thật dài khoảng 3 tháng, nén thành 21 ngày game, nên 1 ngày game ≈ 4,3 ngày thật.
- Lễ âm lịch lấy ngày dương trung bình. Nhờ cách xếp này, Tết, Seollal và Setsubun (ngày "hết đông" theo lịch cũ của Nhật) đều rơi đúng ngày 1 mùa Xuân.

### 2.2 Lịch lễ từng nước 🟡

| Ngày game | Việt Nam | Nhật Bản | Hàn Quốc |
|---|---|---|---|
| Xuân 1 | Tết Nguyên Đán | Setsubun (ném đậu) | Seollal (Tết, canh bánh gạo tteokguk) |
| Xuân 4 | Rằm tháng Giêng | | Daeboreum (rằm tháng Giêng) |
| Xuân 7 | | Hinamatsuri (lễ bé gái, 3/3) | |
| Xuân 13–14 | | Hanami (ngắm hoa anh đào) | Ngắm hoa anh đào |
| Xuân 17 | Giỗ Tổ Hùng Vương | | |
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

- Mỗi nước khoảng 11–12 ngày lễ trên 84 ngày, tức cứ khoảng 7 ngày có một ngày lễ.
- ❓ Câu 5 và 6: Tết trùng ngày hướng dẫn, và lễ tác động gì khi tip không còn là chỉ số.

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
| Ô đất hoang to hơn bản cũ (code cũ mỗi lô chỉ rộng thêm 15 đơn vị) | ✅ cỡ tính sau |

Gợi ý kho mặt bằng Việt Nam và chỉ số 🟡 (mỗi chỉ số trong khoảng ±5–15%):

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

## 5. Tier quán, buff và mở khoá

| Tier | Tên | Cách có | Cấp | Trả xu | Lô đất | NV phục vụ đã thuê | Bàn | Mở khoá / buff |
|---|---|---|---|---|---|---|---|---|
| 0 | Xe lề đường | khởi đầu | | | | | | |
| 1 | Quán nhỏ | lên Quán ăn | | | | | ✅ tặng 1 bàn 4 | |
| 2 | Tiệm ăn | nâng | ✅ 20 | ✅ 2.000 | ✅ 1 | ✅ 1 | | ✅ tặng 1 shipper; mở đơn hàng và Nông trại; được nâng bếp đôi · 🟡 +10% khách |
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
- ✅ Cột "bàn đơn" tính chung cả bàn rời 1 ghế và quầy ghế đơn, ở mọi nước. Quầy có tối thiểu 4 ghế.
- ❓ Câu 12: T2 chỉ có 2 chỗ bàn đơn, chưa đủ cho một quầy 4 ghế.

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
- Giá giữ như code cũ: giá gốc × hệ số mùa (đúng mùa ×0,85, trái mùa ×1,3) × dao động mỗi ngày (×0,8–1,25).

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

## 9. Chỉ số và nâng cấp ✅

| Chỉ số | Cách tăng |
|---|---|
| Tốc độ đi của phục vụ (cả người chơi) | trả tiền nâng, giới hạn theo sao |
| Tốc độ nấu của đầu bếp | trả tiền nâng, giới hạn theo sao |
| Tốc độ đi của nông dân | mua ủng |
| Tốc độ làm việc của nông dân | mua dụng cụ làm vườn |
| % khách tới | thời tiết, mùa, sao, mặt bằng, đồ trang trí, quà khách quen |
| % kiên nhẫn của khách | thời tiết, mùa, mặt bằng, đồ trang trí, quà khách quen |

- Thêm 1 sao thì mỗi chỉ số mở thêm 1 bậc. Tối đa 5 bậc.
- Tụt sao thì giữ nguyên các bậc đã mua, chỉ không mua thêm được.
- Giá mỗi bậc: 500, 1.000, 2.000, 4.000, 8.000 xu. 🟡 Mỗi bậc +8%.
- Tip và giá món không phải chỉ số.
- 8 trang thiết bị cũ chuyển thành đồ trang trí. Chúng và quà khách quen chỉ cộng **% khách tới hoặc % kiên nhẫn**.
- Đồ trang trí giữ luật code cũ: mỗi loại tính hiệu ứng một lần.
- ❓ Câu 7: ủng và dụng cụ có bị giới hạn theo sao không.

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

- Sao bắt đầu từ 0, không phụ thuộc hạng hay tier, càng lên càng khó, tụt được.
- Sao càng cao khách càng đông.
- Bỏ điều kiện kèm của code cũ (bóng đèn, bếp).
- 🟡 XP mỗi món = giá bán × 0,5, giống tỉ lệ cũ `xpPerCoin`.
- 🟡 Điểm cần để lên sao: 0→1 cần 50, mỗi sao sau gấp đôi (100, 200, 400, 800).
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
- ❓ Câu 25: mỗi nước có mấy người.

## 12. Sự kiện ngẫu nhiên ✅

- Mỗi ngày tối đa **1** sự kiện, xác suất **60%**.
- Hậu quả: tốn tiền khắc phục, khách giảm kiên nhẫn, giảm % khách tới. Chỉ trong ngày có sự kiện.

| Sự kiện | Hạng | Chuyện gì xảy ra |
|---|---|---|
| Giang hồ kiếm chuyện | mọi hạng | **Chắc chắn 1 lần trong tuần 2** (ngày 8–14), sau đó ngẫu nhiên. Trả tiền bảo kê, hoặc chịu mất 1 bàn bất kỳ. Lặp lại tới khi **thuê bảo vệ**. |
| Ăn xin, bán vé số | mọi hạng, nhất là lề đường | trả tiền giúp để họ đi chỗ khác |
| Cúp điện | từ Quán ăn | trả tiền gọi thợ điện; bếp chậm, khách nóng nực (giảm kiên nhẫn) |
| Nhân viên xin nghỉ | khi có nhân viên | thiếu người, người chơi phải chạy nhiều hơn |
| Đoàn khách du lịch | | giữ code cũ |
| Nhà phê bình, thanh tra vệ sinh, khách sộp | | giữ code cũ. Khách sộp đang tăng tip, cần đổi hiệu ứng |
| ~~Công an khu vực~~ | | **bỏ** |
| ~~Cháy quán~~ | | **bỏ** (tạm thời) |

- Tuần 2 người chơi còn ở xe lề đường (chỉ 3 bàn). ❓ Câu 19.

## 13. Nhân sự ✅

| Vị trí | Có từ | Cách có | Ghi chú |
|---|---|---|---|
| Người chơi (bồi bàn) | đầu ván | | |
| Bếp trưởng + 1 đầu bếp | đầu ván | có sẵn | |
| Đầu bếp thêm | bếp đôi trở lên | thuê | |
| Nhân viên phục vụ | T1 | thuê, giới hạn theo tier | |
| Shipper | T2 | **tặng** 1, T3 thuê thêm 1 | chở đơn nông phẩm và đơn món |
| Cashier | T3 | **tặng** | đứng ở cửa nhận đơn online; có năng lượng, nghỉ trưa |
| Bác nông dân | khi mở Nông trại (T2) | có sẵn | |
| Người làm vườn | theo cấp | thuê | ban đầu chỉ có bác nông dân |
| Bảo vệ | ❓ | thuê | thuê rồi thì hết giang hồ |

- ✅ **Lương trả theo tuần.** Thiếu tiền trả lương thì nhân viên nghỉ việc sau 1 tuần nữa.
- 🟡 Nhân viên phục vụ thuê đi chậm hơn người chơi một chút. Code cũ đang chỉ bằng 0,2 lần, quá chậm.
- 🟡 Bác nông dân nhanh hơn người làm vườn trẻ khoảng 10%.
- Giữ code cũ: năng lượng, nghỉ trưa, ra chợ ăn, xỉu, bồi dưỡng, quầy cashier, giao tận nơi.

## 14. Kinh tế ✅
- Giá món cố định theo dữ liệu.
- Không có tiền thuê mặt bằng.
- Được nợ tới **−1.000 xu**. Xuống thấp hơn là **phá sản, thua ván**, hoặc xem quảng cáo để có tiền cứu.
- Chi tiêu cố định: lương theo tuần.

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

## 17. Nền móng kỹ thuật cho Godot

1. ✅ **Ngôn ngữ: GDScript.**
2. 🟡 **Tách lõi mô phỏng khỏi cảnh.** `sim/` là GDScript thuần (`RefCounted`), không đụng Node hay cảnh. Cảnh chỉ đọc state và gửi lệnh.
3. 🟡 **Dữ liệu ở file JSON** trong `res://data/`:
   - `countries`, `business_lines`, `sites` (mặt bằng), `ranks`, `tiers`, `tables`, `kitchens`.
   - `markets`, `stalls`, `items`, `recipes`, `stats`, `events`, `regulars`, `festivals`, `staff`, `balance`.
   - Trang Sơ đồ cấp quán đọc chung các file này.
   - Bộ nạp ép kiểu số (Godot đọc JSON ra float) và kiểm tra tham chiếu chéo khi khởi động.
4. 🟡 **Một bộ kiểm tra điều kiện dùng chung**, dạng `{ level, pay, lots, helpers, tablesFull, tier, stars }`. Trả "đủ chưa, thiếu gì" cho giao diện.
5. 🟡 **Lệnh và sự kiện**: lệnh là cách duy nhất đổi state. Sự kiện phát qua signal.
6. 🟡 **Tất định**: RNG có seed, trạng thái RNG nằm trong save. Bước thời gian cố định.
7. ✅ **3 ô lưu.** 🟡 Mỗi ô là JSON có `version` và hàm chuyển đổi.
8. 🟡 **Song ngữ**: mọi chữ hiển thị đi qua bảng dịch của Godot (`tr()`, file CSV hoặc PO). Dữ liệu chỉ chứa khoá chữ, không chứa câu tiếng Việt cứng.
9. 🟡 **Test**: dùng GUT. Thêm bot mô phỏng cả năm (84 ngày) để đo XP, tiền, sao.
10. 🟡 **Chỗ chừa cho quảng cáo**: đổi thêm thẻ mặt bằng, cứu phá sản. Viết thành một lớp "phần thưởng" riêng, chưa nối với dịch vụ quảng cáo nào.

## 18. Câu trả lời đã nhận (tóm tắt)
- **Đợt 1 (22 câu):** trả tiền khi nâng; nhân viên = phục vụ; shipper tặng ở T2, cashier T3; mặt bằng chọn 1 trong 3; Early Access Việt Nam; 1 mô hình mỗi ván; bếp theo tier; XP và sao theo chất lượng phục vụ; nông dân nâng bằng ủng và dụng cụ; giá bậc nâng cấp 500; thiết bị thành đồ trang trí; sao làm đông khách; chợ Nhật, Hàn tạm giống Việt; chợ cóc bày đúng hàng; bỏ nguyên liệu không nước nào dùng; quà theo tim; sự kiện mới; giữ shipper, cashier; GDScript.
- **Đợt 2 (37 câu):** đã ghi vào các mục 1–17 ở trên.

## 19. Câu hỏi đợt 3

**A. Sao, XP, lịch**
1. Điểm sao đề xuất ở mục 10.1 (xanh +2, đỏ −1, bỏ về −6; lên sao cần 50, 100, 200, 400, 800) có ổn không? Hay khách bỏ về phải nặng hơn nữa?
2. Tụt sao có tụt được về 0 không, hay đã lên 1 sao rồi thì sàn là 1?
3. 0 sao thì khách tới mức "chuẩn", mỗi sao đông thêm bao nhiêu? Code cũ ×1,4 mỗi sao, nên 5 sao đông gần gấp 4 lần. Mình đề xuất ×1,3 mỗi sao, tức 5 sao đông gần gấp 3,7 lần.
4. Sang năm 2 có gì khác không (giá cả, khách khó tính hơn, sự kiện mới), hay chỉ lặp lại lịch?
5. Tết rơi vào ngày 1 mùa Xuân, đúng ngày hướng dẫn đầu ván. Cho Tết kéo dài 3 ngày (Xuân 1–3), để năm đầu vẫn có Tết từ ngày 2?
6. Tip không còn là chỉ số, vậy ngày lễ tác động gì? Đề xuất: đông khách hơn, khách kiên nhẫn hơn, tiền mừng buổi sáng. Có muốn thêm **món đặc biệt chỉ bán ngày lễ** không (bánh chưng, bánh trung thu, tteokguk, songpyeon...)?
7. Ủng và dụng cụ của nông dân có bị giới hạn theo sao (5 bậc) như 2 chỉ số kia không, hay mua theo món, mỗi món một mức?

**B. Mặt bằng**

8. Có độ hiếm cho thẻ mặt bằng (thường, hiếm, sử thi) không? Ví dụ thẻ hiếm có chỉ số tốt hơn.
9. Mỗi nước, mỗi hạng có bao nhiêu mặt bằng trong kho? Danh sách gợi ý Việt Nam ở mục 4.1 (6 Quán ăn, 6 Nhà hàng) có ổn không, muốn thêm hay bớt?
10. Lên Nhà hàng sang mặt bằng mới: bàn ghế, đồ trang trí, nhân viên có đi theo không? Bàn đã mua giữ lại, hay bán lại lấy tiền?
11. Đã chọn rồi có được dọn sang mặt bằng khác (tốn tiền) không, hay chọn là chốt tới lần lên hạng sau?

**C. Bàn**

12. T2 chỉ có 2 chỗ bàn đơn, mà quầy tối thiểu 4 ghế. Chọn cách nào:
    - (a) Ở T2, bàn đơn chỉ là bàn rời. Quầy mở từ khi đủ 4 chỗ (T5).
    - (b) Nâng số bàn đơn của T2, T3, T4 lên 4. Tổng ghế đổi thành 18, 26, 32.
    - (c) Quầy ghế đơn có từ 2 ghế.

**D. Nhân sự, lương**

13. Lương tuần mỗi vị trí bao nhiêu? Đề xuất: phục vụ 300, đầu bếp 400, shipper 350, cashier 300, người làm vườn 300, bảo vệ 250 xu/tuần.
14. Người được tặng (bếp trưởng, đầu bếp mặc định, shipper T2, cashier T3, bác nông dân) có nhận lương không?
15. Trả lương vào ngày nào: Chủ nhật tối (hết tuần), hay đúng 7 ngày kể từ ngày thuê? Trả lương một lần cho cả đội, hay từng người?
16. Trong tuần chờ nghỉ vì thiếu lương: nhân viên làm bình thường, hay làm chậm, phụng phịu? Trả bù để giữ họ lại được không? Nếu họ nghỉ làm thiếu số nhân viên của tier đã đạt, tier có bị tụt không (đề xuất: không)?
17. Bảo vệ: thuê từ hạng nào (lề đường đã thuê được chưa)? Giá thuê bao nhiêu? Ngoài chặn giang hồ còn tác dụng gì (giảm ăn xin)? Code cũ đã có "bác bảo vệ" đứng chòi giữ xe, dùng luôn nhân vật đó?
18. Người làm vườn mở ở cấp nào? Đề xuất 3 người ở cấp 24, 30, 36 (Nông trại mở ở T2, khoảng cấp 20).

**E. Sự kiện**

19. Giang hồ tịch thu bàn: mất hẳn (phải mua lại) hay trả lại cuối ngày? Tuần 2 người chơi còn ở xe, chỉ 3 bàn. Mất 1 bàn là nặng, có muốn nhẹ tay hơn ở lần cốt truyện đầu không?
20. Sự kiện bắt đầu từ ngày nào (code cũ từ ngày 2)? Ngày lễ có sự kiện không (code cũ: không)?
21. Ăn xin, bán vé số: giúp bao nhiêu tiền? Không giúp thì sao (khách khó chịu cả ngày)? Có thể mua vé số để "trúng" một ít tiền không, hay tránh vì liên quan cờ bạc?
22. Cúp điện: gọi thợ tốn bao nhiêu? Không gọi thì mất điện tới hết ngày?
23. Nhân viên xin nghỉ gộp với "bị bệnh nghỉ" của code cũ (20% mỗi sáng) không? Hay chỉ còn một loại, đi qua hệ thống sự kiện?
24. Khách sộp (tip gấp đôi) giờ đổi thành gì?

**F. Nội dung, ngôn ngữ**

25. Mỗi nước mấy khách quen? Đề xuất 6–8.
26. Bản tiếng Anh: giữ tên riêng Việt (cô Bủm, cậu Ba, Tuyết Nhung, bà Hai, "bánh mì") hay dịch?
27. Tên game trên store ở bản tiếng Anh: "Gardish - Cozy Restaurant Manager", còn bản tiếng Việt "Gardish - Quán Nhà Vườn"?

**G. Phá sản**

28. Phá sản thì xoá luôn ô lưu, hay cho chơi lại từ đầu ngày hoặc đầu tuần?
29. Quảng cáo cứu phá sản: cho bao nhiêu xu, mỗi ván được mấy lần?

**H. Làm tiếp**

30. Trong lúc fen nghĩ về Nhà hàng của từng mô hình, mình bắt đầu dựng nền móng Godot luôn được không? Phần này không phụ thuộc câu đó:
    - Cấu trúc thư mục.
    - Bộ nạp dữ liệu JSON.
    - Lõi sim: đồng hồ, lịch 84 ngày, tiền, XP, sao, bộ kiểm tra điều kiện.
    - Test GUT.

## Nguồn tham khảo
- Lễ hội Nhật: [nippon.com: lễ hội trong năm](https://www.nippon.com/en/japan-glances/jg00139/), [Japan Zone: Annual Events](https://japan-zone.com/culture/holiday.shtml), [Culture Trip: 22 lễ hội Nhật](https://theculturetrip.com/asia/japan/articles/a-year-in-22-japanese-festivals).
- Lễ hội Hàn: [VisitKorea](https://english.visitkorea.or.kr/svc/contents/contentsView.do?vcontsId=1566965), [Festivals of Korea (Wikipedia)](https://www.wikipedia.org/wiki/Festivals_of_Korea), [korea.net](https://www.korea.net/NewsFocus/Culture/view?articleId=244035).
- Lễ Việt Nam: [Vinpearl: 12 ngày lễ quan trọng](https://vinpearl.com/vi/cac-ngay-le-trong-nam-12-ngay-le-quan-trong-o-viet-nam), [VOH: các ngày lễ trong năm](https://voh.com.vn/doi-song/cac-ngay-le-trong-nam-466369.html).
- Chợ: [Tsukiji Outer Market](https://www.tsukiji.or.jp/english/), [Shotengai (Wikipedia)](https://www.wikipedia.org/wiki/Shotengai), [Gwangjang Market](https://Www.Wikipedia.org/wiki/Gwangjang_Market), [List of markets in South Korea](https://Www.wikipedia.org/wiki/List_of_markets_in_South_Korea).
