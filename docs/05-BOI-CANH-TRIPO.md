# Gói Tripo cho bối cảnh thập niên 90

Vì sao bối cảnh nhìn khác bàn ghế, xe bánh mì: model Tripo có cạnh vát, mặt cong và chi tiết nhỏ; đồ dựng bằng code là khối hộp, khối cầu.
Cách chia việc (đề xuất 23/12):

| Món | Làm bằng | Lý do |
|---|---|---|
| Nhà, tường, vỉa hè, đường, rào, dây điện, đèn | code + chất liệu vẽ tay | mặt phẳng lớn, lặp lại, phải nhẹ; vẽ tay là đủ hợp |
| Xe đạp, xích lô | **Tripo** ✅ (23/12) | đã gắn; khung xe đạp bị Tripo bít kín nên dựng lại bằng ống trong code |
| **Xe hơi cổ** (taxi) | **Tripo** ✅ (24/12, ảnh Gemini của fen) | thân cong, code ra khối hộp |
| **Xe máy đời cũ** (Cub, Vespa) | **Tripo** ✅ | yếm, bình xăng, chắn bùn đều cong |
| **Cây ven đường** (cả thân lẫn tán) | **Tripo** ✅ | tán lá bằng khối cầu là chỗ lệch phong cách rõ nhất |
| Cột điện | code (chốt 23/12: giữ bản hiện tại) | bản code đã đủ đẹp |

## Tên file (chép vào `assets/models/`)

| Món | Tên file | Polycount | Cao thật trong game |
|---|---|---|---|
| Cây ven đường ✅ | `street-tree.glb` | 1500 | 9,5 m |
| Xe Cub ✅ | `old-cub.glb` | 2500 | 1,05 m |
| Vespa ✅ | `old-vespa.glb` | 2500 | 1,2 m |
| Xe đạp ✅ | `bicycle.glb` | 2000 | 0,95 m |
| Xích lô ✅ | `pedicab.glb` | 2500 | 1,8 m |
| Taxi cổ ✅ | `old-car.glb` | 2500, giảm còn khoảng 1900 | 1,7 m kể cả hộp đèn |
| Xe lam ✅ | `xe-lam.glb` | 2700 | 1,9 m |

Tên viết thường, không dấu, nối bằng gạch ngang. Làm bản khác thì thêm số: `street-tree-2.glb`. Cỡ và hướng không cần chỉnh, code tự co giãn và xoay.
Đủ hết đồ của phố hạng 1. Cách tô màu, cỡ từng xe: `scripts/view/vehicles.gd`.

Cài đặt chung: Smart Mesh, Triangle, Number of Generation = 1, xuất GLB. Màu tô trong Godot nên không cần bước Texture.

## 1. Cây ven đường - `street-tree.glb`, khoảng 1.500 tam giác

> Stylized 3D cozy game-ready asset of a single tall old Vietnamese street tree, slim slightly leaning trunk splitting into three main branches at mid height, high canopy starting at two thirds of the total height, canopy made of 6 to 8 large chunky overlapping leaf clusters with clearly angular faceted leafy edges, not smooth balls, trunk base painted with white lime up to waist height, true-to-life proportions, crisp readable silhouette, hand-painted brush shading, soft baked ambient occlusion, semi-matte surface, 3/4 view, no ground base, solid dark charcoal background (#2B2E33), no text, no watermarks. clean front 3/4 view, clear silhouette, simple readable parts for quad retopology

## 2. Xe máy số đời cũ - `old-cub.glb`, `old-vespa.glb` (đã xong), khoảng 2.500 tam giác

> Stylized 3D cozy game-ready asset of a generic 1980s step-through underbone motorbike as seen in 1990s Vietnam, slim body, cream leg shield, round headlight, blue rounded fenders and side covers, flat brown saddle, small rear metal rack, spoked wheels drawn as simple thick spokes, true-to-life slim proportions, crisp beveled edges with small corner radius, not chubby, not inflated, hand-painted brush shading, soft baked ambient occlusion, semi-matte surface, 3/4 studio view, no rider, no logos, no text, solid dark charcoal background (#2B2E33), no watermarks. clean front 3/4 view, clear silhouette, simple readable parts for quad retopology

## 3. Xe hơi cổ - `old-car.glb`, khoảng 3.000 tam giác

> Stylized 3D cozy game-ready asset of a generic small 1960s four-door sedan, rounded fenders, two round headlights, thin chrome-grey bumpers, dusty teal body with cream roof, small wheels with simple grey hubcaps, dark flat opaque windows, slightly worn, true-to-life proportions, crisp beveled edges with small corner radius, not chubby, not inflated, hand-painted brush shading, soft baked ambient occlusion, semi-matte surface, 3/4 studio view, no logos, no license plate text, solid dark charcoal background (#2B2E33), no watermarks. clean front 3/4 view, clear silhouette, simple readable parts for quad retopology

Người lái, người ngồi không cần: game dùng nhân vật có sẵn.
