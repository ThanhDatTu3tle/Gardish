# Gardish - hướng dẫn cho người / AI phát triển

Game quản lý nhà hàng + nông trại, 3D tông gouache, mobile-first (iOS + Android), Godot 4. Tên: **Gardish** (phụ đề: Quán Nhà Vườn · Cozy Restaurant Manager).

- Bắt đầu bằng `docs/01-KE-HOACH-GODOT.md` (các giai đoạn, quyết định, rủi ro) và `docs/02-ART-BIBLE.md`.
- Bản gốc tham chiếu luật chơi: thư mục `../quan-nha-vuon` (TypeScript + Three.js; `src/data`, `src/sim`, `test`, `CLAUDE.md`).
- Repo riêng tư. Ghi chú cá nhân để ở `notes/` (đã gitignore). Không commit khoá, `.env`, chứng chỉ iOS / Android.
- Kiến trúc: lõi mô phỏng (luật chơi) tách khỏi đồ họa; dữ liệu nội dung ở file dữ liệu, không nhúng trong cảnh. Chi tiết chốt ở giai đoạn 0-2 của kế hoạch.
- Thiết bị thử chính: iPhone (xuất bản qua MacBook M1 + Xcode) và Android.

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
  staff.gd         thuê / nghỉ / người được tặng / lương tuần;  calendar.gd lịch 84 ngày + lễ;  modifiers.gd gộp hệ số
tests/           test_*.gd (mỗi hàm test_ là một test), run_tests.gd chạy hết
tools/so-do/     web xem sơ đồ cấp quán (Vite + TS), có .gdignore để Godot bỏ qua
```

Lệnh (Godot cài bằng winget; trên Mac thay bằng đường dẫn Godot.app):

```
godot --headless --path . --import --quit                    # import lần đầu / sau khi thêm file
godot --headless --path . --script res://tests/run_tests.gd  # chạy toàn bộ test, mã thoát 0 = qua
```

Quy ước: lệnh trả `{ ok, reason, missing }` (result.gd), `reason` là khoá chữ để dịch. Thêm luật mới: sửa data/*.json trước, code đọc dữ liệu; thêm test. Sau mỗi thay đổi chạy test.
