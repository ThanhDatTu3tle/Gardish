# Gardish - hướng dẫn cho người / AI phát triển

Game quản lý nhà hàng + nông trại, 3D tông gouache, mobile-first (iOS + Android), Godot 4. Tên: **Gardish** (phụ đề: Quán Nhà Vườn · Cozy Restaurant Manager).

- Bắt đầu bằng `docs/01-KE-HOACH-GODOT.md` (các giai đoạn, quyết định, rủi ro) và `docs/02-ART-BIBLE.md`. Dàn nhân vật + prompt: `docs/04-NHAN-VAT.md`.
- Bản gốc tham chiếu luật chơi: thư mục `../quan-nha-vuon` (TypeScript + Three.js; `src/data`, `src/sim`, `test`, `CLAUDE.md`).
- Repo riêng tư. Ghi chú cá nhân để ở `notes/` (đã gitignore). Không commit khoá, `.env`, chứng chỉ iOS / Android.
- Kiến trúc: lõi mô phỏng (luật chơi) tách khỏi đồ họa; dữ liệu nội dung ở file dữ liệu, không nhúng trong cảnh. Chi tiết chốt ở giai đoạn 0-2 của kế hoạch.
- Thiết bị thử chính: iPhone (xuất bản qua MacBook M1 + Xcode) và Android.
- Model 3D: dựng bằng Tripo (Image-to-3D, Smart Mesh) từ ảnh concept theo skill `.claude/skills/cozy-handpainted-3d` (phong cách chung, mẫu prompt, cài đặt Tripo, ngân sách tam giác mobile). File GLB để ở `assets/models/`.

## Cấu trúc (nền móng, 19/12/2026)

```
data/            nội dung + cân bằng dạng JSON (nguồn sự thật cho luật trong docs/03-LUAT-CHOI.md); khoá "_doc" là ghi chú, bị bỏ khi nạp
i18n/strings.csv bảng dịch vi / en; dữ liệu chỉ chứa khoá chữ (vd "tier.2"), không chứa câu cứng
scripts/core/    content.gd (nạp JSON, ép số nguyên về int, kiểm tra tham chiếu chéo), rng.gd (RNG tất định)
scripts/sim/     lõi mô phỏng GDScript thuần, KHÔNG dùng Node / cảnh / Time / randf() toàn cục
  game.gd          Game: content + state (Dictionary JSON thuần) + rng; dispatch(lệnh) là cách duy nhất đổi state; signal `event`
  state.gd         trạng thái ván mới;  save.gd  lưu / tải (3 ô lưu, version + migration; rng_state lưu dạng chuỗi)
  requirements.gd  bộ kiểm tra điều kiện dùng chung { level, pay, lots, helpers, tables_full, tier, stars, rank }
  progression.gd   lên hạng, tier, bếp, mua bàn, đất hoang, nâng chỉ số;  sites.gd chọn mặt bằng 1 trong 3
  economy.gd       tiền (pay không nợ / charge được nợ, phá sản), XP 50·n^1,5, điểm sao (thanh riêng, tụt được)
  staff.gd         thuê / nghỉ / người được tặng / lương tuần cả đội, nợ lương, trả bù
  events.gd        sự kiện ngẫu nhiên (giang hồ cốt truyện tuần 2, ăn xin, cúp điện, nhân viên nghỉ...)
  calendar.gd      lịch 84 ngày + lễ (cố định / trôi như Tết);  modifiers.gd gộp hệ số (tier, mặt bằng, sao, lễ, sự kiện, giờ đông khách)
  customers.gd     khách: tới, xếp hàng, ngồi, kiên nhẫn, ghi món, ăn, trả tiền, bỏ về;  kitchen.gd bếp + quầy line
  service.gd       người phục vụ: người chơi (lệnh service/*) + nhân viên tự nhận việc;  floor.gd bàn, vị trí, ca làm
  arrange.gd       sắp xếp quán (lệnh layout/move, layout/reset): hít lưới, luật đặt, còn đường đi không; chỗ đã dời ở state.layout, hình học ở floor.gd (`PROPS`, `place_of`, `footprint`, `seat_pos`); góc xoay tính bằng độ
  inventory.gd     kho có hạn dùng (FIFO);  menu.gd học / bật món, món ngày lễ
  market.gd        đi chợ: giá theo mùa / hàng rộ / mưa, giờ chợ sớm (5-6h) hay Tạp hóa, mối quen (tim), xin bớt, Giấy đi chợ (plan / missing), nhờ mua giùm. Số liệu: data/market.json
  crew.gd          năng lượng đội, xỉu / bồi dưỡng, bữa trưa / tối;  weather.gd thời tiết (đổi kiên nhẫn của khách) + dù che mưa
  bot.gd           bot chơi thử (chỉ dùng lệnh) - scripts/dev/sim_year.gd cho bot chơi cả năm, in nhịp tiến trình
scripts/view/     greybox.gd: lát cắt greybox xe bánh mì 3D (scenes/greybox.tscn, CẢNH CHÍNH) - chạm khách / bàn / quầy để phục vụ; `-- --auto` = tự chạy x3 + bot phục vụ (để chụp ảnh kiểm tra)
                  npc.gd: NPC chibi có Skeleton3D + một lưới bám xương (Pelvis, Hip, Knee, Shoulder, Elbow, Head...) - dáng đứng / đi / ngồi / ăn, hàm step() + pose(). setup_person(id) = người có model thật; setup() = người khối cơ bản, chỉ dự phòng khi thiếu file
                  people.gd: bảng số đo 9 nhân vật; lưới + texture ở assets/characters/ do tools/concept/nuong.gd tạo từ assets/models/*.glb (cách làm: docs/04-NHAN-VAT.md). Soi: scenes/people_view.tscn
                  ghế đẩy sát gầm bàn khi trống, khách tới thì kéo ra rồi xích vào (greybox.gd `_sync_chairs`; hằng số ở furniture.gd); bàn 4, bàn 6 là 2, 3 bàn đôi kê sát (Floor.table_modules, Furniture.table_pegs), không kéo giãn model
                  furniture.gd: dựng bàn / ghế từ model GLB (assets/models/), co giãn về mét thật; độ ốm `slim` (ghế) / `table_slim` (bàn) và góc cạnh `facet` chỉnh ở đầu file (shader, không cần GLB mới); thiếu file thì greybox quay về khối hộp. Xem tỉ lệ: `godot --path . res://scenes/model_view.tscn ... -- --view=top|side|front|three`
                  stack.gd: góc bừa bộn (món `stack` trong Floor.PROPS): chồng 12 ghế + chồng 7 ghế, 1 chồng 6 bàn, bình gas, 3 thau (xanh lá, đỏ, xanh dương), thùng thức ăn thừa (từ bình gas trở đi nặn bằng code, `junk_mesh`). Lưới bàn ghế nướng sẵn stack.res + stack_shade.res từ chính model bàn ghế, bỏ mặt bị che: chạy lại scripts/dev/bake_stack.gd khi đổi model bàn ghế. Soi: model_view `--view=chong|chong_gan`
                  umbrella.gd: dù che bàn (gấp ở góc bừa bộn / đang kéo theo người / bung ở bàn), nặn bằng code, vẽ gộp. Luật: weather.gd + việc "umbrella" trong service.gd (worker.umbrella = đang kéo). Soi: model_view `--view=du`
                  weather_view.gd: hình thời tiết (bảng `LOOKS`: ánh sáng, trời, mưa, gió, lá, tuyết), mỗi thứ một lưới + shader rain / splash / leaves, không dùng hệ hạt; nền ướt = wet_ground.gdshader (next_pass của các tấm nền). Chỗ có mái che (tán dù + mái xe `Cart.awning_mesh`) khai ở cover.gdshaderinc. Thử: greybox `-- --troi=rain --du=3 --xu=2000`
                  market.gd: chợ sớm trên vỉa hè bên phải quán + Tạp hóa (bảng `PLACES`: chỗ sạp, người bán, dù, chỗ đứng mua); enter() / leave(), đi lại tự do (tap / input / _push; đường đi + vùng từng sạp ở market_walk.gd), camera theo người, mới qua chợ thì nhìn bao quát (`WIDE`, `overview()`), biển "Chợ cóc" (`_hang_sign`) + góc đường chạm để qua chợ (`CORNER`), lúc tan chợ, khách đi chợ. Thử: greybox `-- --cho` | `--cho=ba` | `--cho --gio=600` (Tạp hóa)
                  works.gd: công trường tạm chắn cuối phố (hố đào thật: street.gd khoét vỉa hè theo `Works.HOLE`); đường đi trong chợ dừng trước `Works.LEFT`. Soi: model_view `--view=cong_truong|cong_truong_gan`
                  stalls.gd: hàng hoá + sạp, nặn bằng code, nướng sẵn cho_*.res (sửa xong chạy scripts/dev/bake_market.gd); chỗ từng loại hàng = `SPOTS` (nhãn giá treo theo đó). Soi: model_view `--view=cho_bum|cho_ba|cho_hai|cho_tap_hoa|cho_gio`
                  bench.gd: ghế đá mài (món `bench` trong Floor.PROPS, mua mới có); khối đùn = mesh_kit `extrude()`. Soi: `--view=ghe_da`
                  street.gd: bối cảnh hạng 1 (luật: docs/03 mục 4.2): tường vôi, hoa giấy, vỉa hè, bó vỉa + cống, bãi xe, đất trống, cột điện có đèn (`set_lamp`), cây ven đường, vài căn nhà (bảng `HOUSES`), xe cộ chạy qua (người lái là Npc thật). Dựng bằng code, gộp lưới; cây ven đường là street-tree.glb; chi tiết nhỏ để outline = 0 thì vào lưới không viền không bóng. Chất liệu: assets/textures/pho, vẽ bằng scripts/dev/bake_street.gd
                  canal.gd: con kênh + cầu sắt vòm (mẫu cầu Trường Tiền) ở đầu phố trái (x < Street.LEFT): nước = canal_water.gdshader, xuồng, vịt; tự ẩn khi camera không nhìn tới (`_in_sight`). Soi: greybox `-- --auto --cam=62,22,22,-6,4`
                  vehicles.gd: xe đạp, xích lô, Cub, Vespa, taxi cổ, xe lam từ GLB, tô theo mảnh rời (bảng `parts`: tâm mảnh -> màu); `quiet` = lưới nhận chi tiết không viền. Soi: model_view `--view=xe|xe_dap|xich_lo|cub|vespa|xe_hoi|xe_lam`. Kính, nẹp, khe cửa của taxi dán theo vỏ model bằng `_decal` (dò tia)
                  Cỡ quán + chỗ bàn theo hạng: data/layouts.json (khoá `mô hình@hạng` hoặc `default@hạng`; `places`, `table_spots` = chỗ mặc định từng món), phải khớp SHOP_LEFT / SHOP_RIGHT trong street.gd (có test)
                  daylight.gd: ánh sáng theo giờ game (bảng `KEYS`), kể cả độ sáng viền (biến shader toàn cục `outline_light`). Soi: greybox `-- --auto --gio=1200 --cam=xoay,ngẩng,xa[,x,z]`
                  props.gd: đồ nhỏ dựng bằng code, không cần GLB (khay gia vị trên mỗi bàn: đũa, muỗng, nước mắm, nước tương, tương ớt; ~1.100 tam giác). Khối tròn xoay = mesh_kit `lathe()`, cạnh sắc thì `build(false, true)` để viền không hở. Soi: model_view `--view=tray`
                  cart_inox.gd: xe bánh mì MẶC ĐỊNH (inox + tủ kính), nặn hết bằng code, nướng sẵn ra cart_inox_*.res (sửa hình xong chạy scripts/dev/bake_cart.gd); chữ sơn tay = bảng nét `GLYPHS`; bảng tên quán = Label3D (tên: scripts/sim/shop.gd, state.shop_name). Kiểu xe ở state.cart_skin; kiểu mới cần `build(tên)`, `awning_mesh(t)`, `AWNING`. Soi: `--view=cart|cart_front|cart_rain`, thêm `--xe=go` để xem xe gỗ; trong quán: `-- --ten=Tu3tle --xe=go`
                  cart.gd: skin xe gỗ "go" + giỏ, bếp nướng, bàn ra món dùng chung (bread-cart.glb, bread-basket.glb, grill-1.glb là lưới trơn, tô màu theo từng mảnh rời bằng `Kit.add_model`), kính, chữ và đồ trong tủ dựng bằng code; món bày trong tủ là bảng `GOODS` (bớt dòng = bớt món); lửa than bếp nướng = embers.gdshader (một lưới, không hạt, không đèn; `power` 0 = tắt). Soi: model_view `--view=cart|cart_case|cart_top|cart_back|cart_basket|cart_grill`; trong quán: `-- --auto --gan`
                  steam.gd: bàn hấp (món `steam` trong Floor.PROPS): nồi hấp nhôm + 3 chồng xửng tre, nặn bằng code; hiện theo món đã học (`show_for`). Món nào mở đồ nấu nào: khoá `dishes` trong Floor.PROPS + bảng `GEAR` ở greybox.gd. Hơi nước dùng chung embers.gdshader. Soi: model_view `--view=hap|hap_gan`; trong quán: `-- --mon=banh_bao,ha_cao,banh_mi_thit_nuong`
                  dishes.gd: hình 7 món hạng 1 + đĩa + vụn trên đĩa dơ; món đi theo quầy -> tay bồi bàn -> trước mặt khách -> đĩa dơ (`_sync_dishes` trong greybox.gd). GLB có thì dùng (banh-mi, banh-bao, ha-cao); topping dựng bằng code. Cách làm: docs/06-MON-AN-TRIPO.md. Soi: model_view `--view=mon`
                  arrange_view.gd: chế độ sắp xếp (nút "Sắp xếp"): dừng giờ, kéo thả, thanh nút kiểu bản vẽ. Cảnh bản vẽ + lưới + nền chọn = một shader phủ màn hình (blueprint.gdshader, suy vị trí từ độ sâu), món dời được thì chừa ra. Món mới dời được: thêm vào `Floor.PROPS`, `LOOK`, `NAMES` và `item_nodes`
                  batch.gd: vẽ gộp vật giống nhau bằng MultiMesh (renderer Mobile KHÔNG tự gộp) - vật lặp nhiều (ghế, món, cây) phải đi qua đây; mesh_kit.gd: gộp khối cơ bản thành một lưới màu đỉnh
                  Viền là lưới riêng không đổ bóng (Furniture.dress); đèn dùng Furniture.mobile_shadow (1 lớp bóng). Mục tiêu mỗi khung hình: ~200.000 tam giác kể cả viền, dưới 150-200 lần vẽ
                  Thử tải: scenes/stress_test.tscn (chỉ mở bằng dòng lệnh); đo tự động: `godot --path . res://scenes/stress_test.tscn --disable-vsync -- --report [--near] [--no-outline] [--no-fire] [--no-street] [--night] [--npc=24]`
scripts/ui/       giao diện "cuốn sổ của chủ quán" (luật + bố cục: docs/07-GIAO-DIEN.md). kit.gd: màu, chữ Mali, atlas, khung, nút; hud.gd: ví, lịch, đồng hồ, kệ nút, giấy nhắc, báo tin (`say`);
                  ticket_rail.gd: dây phiếu khách; bubbles.gd: bong bóng + thẻ tên + xu bay vẽ đè lên cảnh 3D; panels.gd: các bảng (start, menu, shop, settings, guide, day); guide.gd: chữ mục Hướng dẫn (đổi luật thì xem lại); market_ui.gd: giao diện đi chợ, market_talk.gd: lời người bán, speech.gd: bong bóng lời nói (dùng được cho mọi người trong cảnh); stick.gd: cần joystick (điện thoại, lúc đi chợ; thử trên máy tính bằng cờ `--taitho`); photo.gd: chụp hình game (nút trong Cài đặt; `Photo.to_dir` ép chỗ lưu khi thử); slide.gd: thanh kéo; prefs.gd: cài đặt theo máy (cỡ HUD). greybox.gd giữ `hud`, `panels`, `bubbles`
                  Hình: assets/ui/atlas.png nướng từ tools/ui/svg + model thật bằng scripts/dev/bake_ui.gd (cần cửa sổ)
                  debug_screen.gd: màn hình thử chữ + nút (scenes/debug.tscn) - công cụ kiểm tra luật cho dev, không dùng để chơi
tests/           test_*.gd (mỗi hàm test_ là một test), run_tests.gd chạy hết
tools/so-do/     web xem sơ đồ cấp quán (Vite + TS), có .gdignore để Godot bỏ qua
```

Lệnh (Godot cài bằng winget; trên Mac thay bằng đường dẫn Godot.app):

```
godot --headless --path . --import --quit                    # import lần đầu / sau khi thêm file
godot --headless --path . --script res://tests/run_tests.gd  # chạy toàn bộ test, mã thoát 0 = qua
godot --headless --path . --script res://scripts/dev/sim_year.gd -- --seed=7  # bot chơi 1 năm, in nhịp
```

Quy ước: lệnh trả `{ ok, reason, missing }` (result.gd), `reason` là khoá chữ để dịch. Thêm luật mới: sửa data/*.json trước, code đọc dữ liệu; thêm test. Sau mỗi thay đổi chạy test.
