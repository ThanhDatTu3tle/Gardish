# Gardish - hướng dẫn cho người / AI phát triển

Game quản lý nhà hàng + nông trại, 3D tông gouache, mobile-first (iOS + Android), Godot 4. Tên: **Gardish** (phụ đề: Quán Nhà Vườn · Cozy Restaurant Manager).

- Bắt đầu bằng `docs/01-KE-HOACH-GODOT.md` (các giai đoạn, quyết định, rủi ro) và `docs/02-ART-BIBLE.md`.
- Bản gốc tham chiếu luật chơi: thư mục `../quan-nha-vuon` (TypeScript + Three.js; `src/data`, `src/sim`, `test`, `CLAUDE.md`).
- Repo riêng tư. Ghi chú cá nhân để ở `notes/` (đã gitignore). Không commit khoá, `.env`, chứng chỉ iOS / Android.
- Kiến trúc: lõi mô phỏng (luật chơi) tách khỏi đồ họa; dữ liệu nội dung ở file dữ liệu, không nhúng trong cảnh. Chi tiết chốt ở giai đoạn 0-2 của kế hoạch.
- Thiết bị thử chính: iPhone (xuất bản qua MacBook M1 + Xcode) và Android.
