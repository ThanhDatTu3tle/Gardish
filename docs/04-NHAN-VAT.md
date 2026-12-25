# Dàn nhân vật Gardish (nháp 22/12/2026)

Chibi đầu to, ngộ nghĩnh, mỗi người một dáng. Đồ vật thì gần thật, chỉ người là cách điệu.
Mỗi lần tạo **đúng một** nhân vật. Làm xong **số 1** từ đầu tới cuối (ảnh, model, xương, vào game) rồi mới làm người tiếp theo.

## Luật chung cho mọi nhân vật

- **Khác nhau từ xa:** camera nhìn từ trên cao, nên phân biệt bằng dáng người, kiểu tóc / nón và màu áo, không bằng chi tiết mặt.
- **Đứng dạng tay chữ A, hai chân tách rời, tay không cầm gì.** Tay dính thân hoặc chân dính nhau là gắn xương hỏng.
- **Không váy dài, áo dài, tóc xoã dài:** ngồi xuống là lưới bị xé. Đồ cầm tay (giỏ, điện thoại) làm model riêng.
- **Không đế, nền xám nhạt trơn.** (Khác đồ vật: đế sẽ dính vào chân; nền tối nuốt mất tóc đen.)
- Mặt đơn giản: mắt chấm nhỏ, miệng ngậm, hơi lệch cho có duyên. Mắt long lanh, da bóng là ra "chất AI".

- **Cỡ trong game (chốt 22/12):** người lớn cao ~1,15 m (`SIZE` trong `npc.gd`), ghế cạnh nhau cách 0,84 m, bằng bề ngang một bàn đôi (`SEAT_GAP` trong `floor.gd`). Đầu, nón, tóc rộng quá ~0,8 m là chạm người bên cạnh.

## Dàn đã nặn (22/12/2026)

Ảnh đủ năm góc đã có cho cả 9 người, nặn bằng shader trong `tools/concept/` (mỗi người một file `.gdshader`, phần chung ở `nan.gdshaderinc` và `chup.gdshaderinc`). Dùng ảnh này cho Tripo, khỏi cần tạo ảnh bằng AI. Các prompt ở mục sau chỉ để dự phòng.

| Người | File | Giới, tuổi | Dáng | Cao trong game |
|---|---|---|---|---|
| Chú Tư xe ôm | `chu_tu` | nam, 50+ | mập bụng | 1,2 m |
| Bà Sáu | `ba_sau` | nữ, 70+ | thấp nhỏ | 1,1 m |
| Tèo sinh viên | `teo` | nam, 20 | cao, ốm nhom | 1,35 m (tính tóc) |
| Chị Hạnh văn phòng | `chi_hanh` | nữ, 28 | cân đối | 1,2 m |
| Bé Na học sinh | `be_na` | nữ, 7 | nhỏ nhất, đầu to | 0,9 m |
| Anh Bảy phòng gym | `anh_bay` | nam, 30+ | vai rộng, chân nhỏ | 1,2 m |
| Thím Ba vé số | `thim_ba` | nữ, 45 | tròn trịa | 1,2 m (tính nón) |
| Chủ quán nam | `main_nam` | nam, 20+ | trung bình | 1,25 m |
| Chủ quán nữ | `main_nu` | nữ, 20+ | trung bình | 1,25 m (tính nơ) |

Xuất ảnh: `godot --path tools/concept -- --chars=ba_sau,teo --out=<thư mục đầy đủ> --views=1-truoc:0,2-trai:90,3-sau:180,4-phai:-90,5-cheo:35` (`--cut`: nền trong suốt, `--same`: cùng tỉ lệ để so cao thấp).

## Khung prompt

Thay `[NHÂN VẬT]` bằng một đoạn ở mục dưới rồi dán nguyên khối:

```
Full-body 3D character design, exactly one character: [NHÂN VẬT]
Chibi proportions about 2.3 heads tall: large rounded head, short compact body, short but clearly separated legs.
Pose: relaxed symmetrical A-pose, arms straight and about 40 degrees away from the body, empty simple mitten hands, feet shoulder-width apart, facing the camera, straight front view at eye level, whole body visible from head to shoes.
Face: small plain black dot eyes set wide apart, tiny nose, closed mouth, slightly asymmetrical and funny, no eyelashes, no sparkly eyes.
Style: handcrafted matte clay figure, flat clean color blocks, big simple shapes, clothes and hair as thick solid pieces, soft hand-painted shading, no tiny details, no loose strands.
Plain light grey background, no base, no pedestal, no props, no text, no logo, no watermark.
Avoid: anime look, glossy plastic, realistic skin, generic cute mascot, multiple views, multiple characters.
```

## Dàn nhân vật đợt 1 (xe bánh mì)

### 1. Chú Tư xe ôm (LÀM TRƯỚC)
Dáng mập bụng, hai chân ngắn. Màu nhận ra: áo xanh biển nhạt + nón bảo hiểm vàng.
```
Uncle Tu, a chubby Vietnamese motorbike-taxi driver in his fifties, round pot belly, short thick legs, tanned skin, thick grey moustache, one eyebrow higher than the other. He wears a faded light-blue short-sleeved shirt, dark grey trousers, brown sandals, and a slightly too small mustard-yellow half-shell helmet sitting crooked on his head.
```

### 2. Bà Sáu
Dáng thấp nhỏ, lưng hơi còng. Màu nhận ra: đồ bộ tím + búi tóc bạc.
```
Grandma Sau, a tiny old Vietnamese lady in her seventies, very short and slightly hunched, small narrow shoulders, wrinkled cheeks shown with two simple lines, big silver hair bun on top of her head. She wears a matching purple short-sleeved pajama-style top and loose trousers with a few large simple flowers, and green plastic slippers.
```

### 3. Tèo sinh viên
Dáng cao, ốm nhom. Màu nhận ra: áo cam + tóc chỉa.
```
Teo, a very tall and skinny Vietnamese university student, long thin neck, thin arms and legs, messy black hair standing up in three thick chunky spikes, big round thick-framed glasses, sleepy half-closed eyes. He wears an oversized orange T-shirt, beige knee-length shorts, and white sneakers.
```

### 4. Chị Hạnh văn phòng
Dáng cân đối, vai gọn. Màu nhận ra: áo trắng, quần đỏ đô + tóc bob.
```
Hanh, a busy Vietnamese office lady in her late twenties, medium height, neat pear-shaped body, sharp black bob haircut as one solid helmet-like shape, small serious frown. She wears a white shirt with rolled-up sleeves, burgundy straight trousers, and black flat shoes.
```

### 5. Bé Na học sinh
Dáng nhỏ nhất, đầu to nhất. Màu nhận ra: khăn quàng đỏ + hai chùm tóc.
```
Na, a seven-year-old Vietnamese schoolgirl, the smallest body with an extra large head, chubby cheeks, two round hair buns like balls on both sides of her head, one missing-tooth style cheeky smile drawn as a simple closed line. She wears a white short-sleeved school shirt, a small red scarf tied around her neck, navy blue knee-length shorts, and yellow sandals.
```

### 6. Anh Bảy phòng gym
Dáng vai rộng, chân nhỏ. Màu nhận ra: áo ba lỗ xanh lá + đầu trọc.
```
Bay, a Vietnamese gym guy in his thirties, comically huge shoulders and chest on tiny short legs, bald matte head, very thick black eyebrows, serious face. He wears a bright green tank top, black shorts, a white sweatband on his forehead, and red sneakers.
```

### 7. Bạn (chủ quán, người chơi)
Người chơi chọn nam hoặc nữ trước khi bắt đầu ván (chốt 22/12). Hai bản cùng bộ đồ, cùng chiều cao để dùng chung động tác. Model: `assets/models/main-Nam.glb`, `main-Nu.glb` (đúng chữ hoa thường, điện thoại phân biệt).
```
The young Vietnamese owner of a banh mi cart, early twenties, average friendly body, short tousled dark brown hair, warm confident look. Wears a cream T-shirt, a brown apron tied at the waist as one thick solid shape, dark blue trousers, brown shoes, and a small red bandana tied on the head.
```

## Dàn nhân vật đợt 2: ba người bán ở chợ sớm (chờ fen tạo ảnh)

Trong game đang mượn tạm thím Ba, anh Bảy, bà Sáu (bảng `KEEPERS` ở `scripts/view/market.gd`). Dán từng đoạn vào khung prompt ở trên, mỗi lần một người.

### 8. Cô Bủm bán thịt
Dáng mập tròn, tay to, đứng sau bàn thịt. Màu nhận ra: tạp dề đỏ gạch + khăn rằn quấn đầu. File: `npc-co-bum.glb`.
```
Auntie Bum, a big jolly Vietnamese butcher lady in her forties, round chubby body, thick strong arms, rosy cheeks, wide closed-mouth grin, a black-and-white checkered scarf wrapped tightly around her head as one solid shape. She wears a pale yellow short-sleeved blouse, a brick-red apron covering chest and belly as one thick solid shape, dark brown loose trousers rolled to the calf, and blue plastic slippers.
```

### 9. Cậu Ba bán rau
Dáng cao gầy, da rám nắng, ngồi ghế đẩu. Màu nhận ra: nón lá + áo bà ba nâu. File: `npc-cau-ba.glb`.
```
Uncle Ba, a gentle slim Vietnamese vegetable farmer in his late forties, tanned skin, long face, thin drooping moustache, kind half-smile, small eyes. He wears a wide conical straw hat sitting flat on his head, a plain earth-brown long-sleeved farmer shirt with the sleeves rolled to the elbow, a faded green cloth towel around his neck as one solid shape, black trousers rolled to the knee, and bare feet in black rubber sandals.
```

### 10. Bà Hai đồ khô
Dáng thấp, lưng còng, đeo kính. Khác bà Sáu: tóc hoa râm vấn khăn nhung, áo bà ba xanh ngọc. File: `npc-ba-hai.glb`.
```
Granny Hai, a small plump Vietnamese grocery lady in her late sixties, slightly hunched, round soft face, small round thin-framed glasses low on her nose, gentle closed smile, grey hair rolled into a dark velvet headband wrapped around her head as one solid ring. She wears a jade-green traditional southern Vietnamese button blouse with loose long sleeves, black satin trousers, a small brown cloth money pouch at the waist, and wooden clogs.
```

Có ảnh ưng thì gửi thẳng, mình dựng Tripo (mỗi người dưới 70 credit), phủ màu, gắn xương rồi thay vào chợ.

## Tạo model trên Tripo

1. Ảnh ưng rồi mới bấm tạo model (mỗi lần tốn credit).
2. Smart Mesh, Triangle, Polycount **2000** (chú Tư 1.994 tam giác, đã xem ở tầm camera quán: đủ nét), một bản.
3. Xoay xem: hai chân tách nhau, tay không dính thân, lưng và gáy không méo, đuôi tóc / kính không rời ra. Hỏng thì làm lại từ ảnh.
4. **Không cần chạy Texture và Rig** (đỡ credit). Xuất GLB lưới trơn, chép vào `assets/models/` (tên theo bảng `scripts/view/people.gd`).

## Phủ màu + gắn xương (tự làm, miễn phí)

Nhân vật có bản nặn trong `tools/concept/<id>.gdshader` thì lấy màu và số đo khớp từ chính bản nặn:

```
godot --path tools/concept res://nuong.tscn -- --chars=teo      # bỏ --chars = làm hết, ~20 giây
godot --headless --path . --import --quit
godot --path . res://scenes/people_view.tscn -- --pose=stand|walk|sit|eat --yaw=35 --only=teo   # soi
```

- Ra `assets/characters/<id>.res` (lưới + UV + trọng số xương) và `<id>.png` (texture 1024). Texture mới phải đặt trong Import: VRAM Compressed + Mipmaps.
- Người mới: viết bản nặn, thêm một dòng số đo vào `scripts/view/people.gd` (cổ, vai, tay, hông...).
- Đi, ngồi, ăn: dùng chung hàm `pose()` trong `scripts/view/npc.gd`. Phục vụ và đầu bếp đang mượn model chủ quán giới còn lại, chưa có model riêng.
