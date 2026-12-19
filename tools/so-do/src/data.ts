// Dữ liệu sơ đồ cấp quán Gardish. Sửa ở đây, trang tự cập nhật.
// Nguồn số liệu: bản Three.js (lines.ts, restaurant.ts, market.ts, items.ts).

export type CountryId = 'vn' | 'jp' | 'kr';
export type Rank = 1 | 2 | 3;
export type Kind = 'shop' | 'market' | 'tier';

export interface Item {
  name: string;
  desc: string;
  focus?: boolean; // dòng xe bánh mì (hướng làm trước)
  isNew?: boolean; // mục mới thêm
  todo?: boolean; // chưa có / chưa quyết
}

export const countries: { id: CountryId; flag: string; name: string }[] = [
  { id: 'vn', flag: '🇻🇳', name: 'Việt Nam' },
  { id: 'jp', flag: '🇯🇵', name: 'Nhật Bản' },
  { id: 'kr', flag: '🇰🇷', name: 'Hàn Quốc' },
];

export const ranks: { id: Rank; name: string; sub: string }[] = [
  { id: 1, name: 'Hạng 1 · Lề đường', sub: 'xe đẩy, Quán Ốc' },
  { id: 2, name: 'Hạng 2 · Quán ăn', sub: 'có tường · 3 tier' },
  { id: 3, name: 'Hạng 3 · Nhà hàng', sub: 'chỉ 2 tier trong code' },
];

export const promote: Record<number, string> = {
  1: 'cấp người chơi 10 + 2.000 xu → lên hạng 2',
  2: 'cấp người chơi 20 + quán đạt tier 4 → lên hạng 3',
};

const coffee = (): Item => ({
  name: 'Xe cà phê sáng',
  desc: '3 món · 3 mặc định: Cà phê đen, Cà phê sữa, Bạc xỉu',
  isNew: true,
});
const coffeeUp = (): Item => ({ name: 'Xe cà phê lên quán?', desc: 'chưa quyết', todo: true });
const noMarket = (): Item => ({
  name: 'Chưa có chợ riêng',
  desc: 'đang dùng chung hàng với các nước khác',
  todo: true,
});

// cells[rank][country] = { shop, market }
export const cells: Record<Rank, Record<CountryId, { shop: Item[]; market: Item[] }>> = {
  1: {
    vn: {
      shop: [
        { name: 'Xe hủ tiếu gõ', desc: '7 món · 3 mặc định' },
        { name: 'Xe bánh mì', desc: '7 món · 3 mặc định', focus: true },
        { name: 'Xe ốc dạo', desc: '11 món · 4 mặc định' },
        coffee(),
      ],
      market: [
        { name: 'Chợ cóc', desc: '15 loại mặc định cho xe (mì, bún, bánh mì, pate, trứng cút...)' },
        { name: 'Đặc trưng Việt Nam', desc: '42 loại, rải qua các hạng' },
      ],
    },
    jp: {
      shop: [
        { name: 'Xe mì ramen', desc: '11 món · 4 mặc định' },
        { name: 'Xe xiên nướng', desc: '9 món · 3 mặc định' },
        { name: 'Xe takoyaki', desc: '9 món · 3 mặc định' },
        coffee(),
      ],
      market: [noMarket(), { name: 'Đặc trưng Nhật', desc: '2 loại: bạch tuộc, cá bào katsuobushi' }],
    },
    kr: {
      shop: [{ name: 'Xe tokbokki', desc: '10 món · 3 mặc định' }, coffee()],
      market: [
        noMarket(),
        {
          name: 'Đặc trưng Hàn',
          desc: '3 loại: chả cá eomuk, miến dangmyeon, củ cải danmuji (+ mì gói dùng chung với Việt Nam)',
        },
      ],
    },
  },
  2: {
    vn: {
      shop: [
        { name: 'Tiệm Hủ Tiếu Nam Vang', desc: '7 món riêng' },
        { name: 'Tiệm Bánh Mì & Xôi', desc: 'món của xe bán tiếp', focus: true },
        { name: 'Quán Việt', desc: 'lên từ xe ốc' },
        coffeeUp(),
      ],
      market: [
        { name: 'Chợ bình dân', desc: 'sạp bày đủ hàng, +26 loại dùng chung (rank 2)' },
        { name: 'Có anh shipper', desc: 'đơn nguyên liệu, giao tận nơi' },
      ],
    },
    jp: {
      shop: [{ name: 'Quán Nhật', desc: 'chung cho cả 3 xe' }, coffeeUp()],
      market: [{ name: 'Chợ bình dân', desc: 'chưa riêng cho Nhật', todo: true }],
    },
    kr: {
      shop: [{ name: 'Quán Hàn', desc: 'lên từ xe tokbokki' }, coffeeUp()],
      market: [{ name: 'Chợ bình dân', desc: 'chưa riêng cho Hàn', todo: true }],
    },
  },
  3: { vn: { shop: [], market: [] }, jp: { shop: [], market: [] }, kr: { shop: [], market: [] } },
};

// Cấp quán (tier) dùng chung mọi nước, theo hạng.
export const tiers: Record<Exclude<Rank, 1>, Item[]> = {
  2: [
    { name: 'Tier 1 · Quán nhỏ', desc: 'cấp 1 · mặc định' },
    { name: 'Tier 2 · Tiệm ăn', desc: 'cấp 3 · 1.000 xu · +10% khách · 1 nhân viên' },
    {
      name: 'Tier 3 · Quán đông khách',
      desc: 'cấp 4 · 3.000 xu · +20% khách · 2 nhân viên · quầy cashier, giao tận nơi',
    },
  ],
  3: [
    { name: 'Tier 4 · Nhà hàng', desc: 'cấp 20 · 5.000 xu · +30% khách · giá món +5% · 3 nhân viên' },
    {
      name: 'Tier 5 · Nhà hàng nổi tiếng',
      desc: 'cấp 22 · 8.000 xu · +40% khách · giá món +10% · 4 nhân viên · bếp 4 đầu bếp',
    },
  ],
};

// Chợ hạng 3 dùng chung.
export const market3: Item = {
  name: 'Chợ hạng 3',
  desc: '+26 loại dùng chung (rank 3): gà nguyên con, giò heo, sườn bò, bít tết, thăn nội bò...; chưa riêng theo nước',
};

export const mismatch =
  'Ý chốt 4/12: mỗi hạng có 3 cấp quán (cấp 2 mở bếp và mẫu trang trí, cấp 3 mở hết). Code hiện có 5 tier chia 3 cho hạng 2 và 2 cho hạng 3, nên mốc "cấp quán 3" của hạng 3 chưa tồn tại.';

export const questions: string[] = [
  'Số cấp quán: 3 cấp mỗi hạng như đã chốt, hay giữ 5 tier như code?',
  'Hạng 3 cho dòng bánh mì: có không? Nếu có thì khác gì (thêm tầng, món mới, bàn lớn)?',
  'Thăng hạng lên Quán ăn ở cấp 10: mô phỏng cho thấy bot lên cấp 9 sau khoảng 11 ngày, vậy mốc này có hợp nhịp không?',
  'Xe cà phê sáng: khi lên hạng 2 thành quán gì (quán cà phê riêng, hay gộp vào quán của nước đó)? Việt Nam đã có sẵn nguyên liệu cà phê, sữa đặc và món cà phê sữa đá trong code; Nhật và Hàn chưa có gì.',
  'Chợ riêng từng nước: hiện chỉ Việt Nam có chợ riêng (chợ cóc, 42 loại đặc trưng). Nhật chỉ có 2 loại đặc trưng, Hàn 3 loại. Mỗi nước cần bao nhiêu sạp và loại nguyên liệu?',
  'Tên chợ: hạng 2 đã đổi thành "Chợ bình dân". Hạng 1 giữ "Chợ cóc"? Hạng 3 đặt tên gì (chợ đầu mối, chợ cao cấp...)?',
];

// ---------- Món của từng xe (hạng 1) ----------
export interface Dish {
  name: string;
  price?: number; // giá bán (xu)
  unlock: string; // 'có sẵn' hoặc 'cấp 2 · 200 xu'
  ingredients: string[];
  proposed?: boolean; // đề xuất mới, chưa có trong code
  cost?: number; // giá vốn (xu), chỉ ghi cho món đề xuất
}

const own = 'có sẵn', l2 = 'cấp 2 · 200 xu', l3 = 'cấp 3 · 300 xu';
const hutieuBase = ['sợi hủ tiếu', 'thịt heo', 'giá đỗ', 'hành lá', 'tỏi phi', 'hành phi', 'bò viên', 'nước'];
const miBase = ['sợi mì tươi', 'thịt heo', 'giá đỗ', 'hành lá', 'tỏi phi', 'hành phi', 'bò viên', 'nước'];

const coffeeDishes: Dish[] = [
  { name: 'Cà phê đen', unlock: own, ingredients: ['cà phê'], proposed: true, cost: 6 },
  { name: 'Cà phê sữa', unlock: own, ingredients: ['cà phê', 'sữa đặc'], proposed: true, cost: 11 },
  { name: 'Bạc xỉu', unlock: own, ingredients: ['cà phê', 'sữa tươi', 'sữa đặc'], proposed: true, cost: 17 },
];

// Khóa = tên xe (Item.name) + nước nếu trùng tên.
export const cartDishes: Record<string, Dish[]> = {
  'Xe hủ tiếu gõ': [
    { name: 'Hủ tiếu gõ', price: 65, unlock: own, ingredients: hutieuBase },
    { name: 'Mì gõ', price: 65, unlock: own, ingredients: miBase },
    { name: 'Mì gói trứng', price: 40, unlock: own, ingredients: ['mì gói', 'trứng', 'giá đỗ', 'hành lá', 'bò viên', 'nước'] },
    { name: 'Hủ tiếu khô', price: 65, unlock: l2, ingredients: hutieuBase },
    { name: 'Mì gõ khô', price: 65, unlock: l2, ingredients: miBase },
    { name: 'Hoành thánh nước', price: 72, unlock: l3, ingredients: ['vỏ hoành thánh', 'thịt heo', 'tôm', 'hành lá', 'tỏi phi', 'nước'] },
    { name: 'Hoành thánh khô', price: 72, unlock: l3, ingredients: ['vỏ hoành thánh', 'thịt heo', 'tôm', 'hành lá', 'tỏi phi', 'hành phi', 'nước'] },
  ],
  'Xe bánh mì': [
    { name: 'Bánh mì thịt', price: 50, unlock: own, ingredients: ['bánh mì', 'thịt heo', 'dưa leo', 'chả lụa', 'pate'] },
    { name: 'Bánh bao thịt', price: 30, unlock: own, ingredients: ['bột mì', 'thịt heo', 'trứng cút'] },
    { name: 'Xôi mặn', price: 45, unlock: own, ingredients: ['gạo nếp', 'pate', 'lạp xưởng', 'trứng cút', 'chả lụa'] },
    { name: 'Há cảo', price: 40, unlock: l2, ingredients: ['bột mì', 'thịt heo', 'nấm mèo', 'cà rốt'] },
    { name: 'Bánh mì nướng đường phố', price: 58, unlock: l2, ingredients: ['bánh mì', 'thịt heo', 'rau thơm'] },
    { name: 'Bánh mì thịt nướng', price: 70, unlock: l3, ingredients: ['bánh mì', 'thịt heo ×2', 'dưa leo', 'cà rốt', 'rau thơm'] },
    { name: 'Bánh dày kẹp chả', price: 58, unlock: l3, ingredients: ['gạo nếp', 'chả lụa ×2', 'pate', 'rau thơm'] },
  ],
  'Xe ốc dạo': [
    { name: 'Nghêu hấp thái', price: 48, unlock: own, ingredients: ['nghêu ×4', 'ớt', 'nước'] },
    { name: 'Mì xào ốc móng tay', price: 46, unlock: own, ingredients: ['mì sợi', 'ốc móng tay ×2', 'rau cải', 'dầu'] },
    { name: 'Ốc len xào dừa', price: 56, unlock: own, ingredients: ['ốc len ×3', 'nước cốt dừa', 'ớt'] },
    { name: 'Ốc bươu nhồi thịt', price: 60, unlock: own, ingredients: ['ốc bươu ×3', 'thịt heo', 'hành tây'] },
    { name: 'Sò điệp nướng mỡ hành', price: 66, unlock: l2, ingredients: ['sò điệp ×3', 'hành lá', 'dầu'] },
    { name: 'Sò điệp nướng phô mai', price: 74, unlock: l2, ingredients: ['sò điệp ×3', 'phô mai'] },
    { name: 'Hàu nướng mỡ hành', price: 58, unlock: l2, ingredients: ['hàu ×3', 'hành lá', 'dầu'] },
    { name: 'Hàu nướng phô mai', price: 66, unlock: l2, ingredients: ['hàu ×3', 'phô mai'] },
    { name: 'Ốc hương sốt phô mai', price: 78, unlock: l3, ingredients: ['ốc hương ×3', 'phô mai', 'sữa'] },
    { name: 'Tôm nướng', price: 62, unlock: l3, ingredients: ['tôm ×4', 'ớt', 'muối'] },
    { name: 'Cá nướng mọi', price: 84, unlock: l3, ingredients: ['cá lóc ×2', 'hành lá', 'ớt', 'muối'] },
  ],
  'Xe cà phê sáng': coffeeDishes,
};

// Nguyên liệu theo sạp chợ (bản Việt Nam).
export const stalls: { name: string; items: string[] }[] = [
  { name: 'Sạp thịt cô Bủm', items: ['thịt heo', 'bò viên', 'chả lụa', 'lạp xưởng'] },
  { name: 'Sạp rau củ cậu Ba', items: ['giá đỗ', 'hành lá', 'rau thơm', 'dưa leo', 'cà rốt', 'nấm mèo', 'ớt', 'hành tây', 'rau cải'] },
  { name: 'Hải sản Tuyết Nhung', items: ['tôm', 'nghêu', 'hàu', 'sò điệp', 'ốc hương', 'ốc móng tay', 'ốc bươu', 'ốc len', 'cá lóc'] },
  { name: 'Sạp đồ khô', items: ['sợi hủ tiếu', 'sợi mì tươi', 'mì gói', 'mì sợi', 'vỏ hoành thánh', 'tỏi phi', 'hành phi', 'trứng', 'trứng cút', 'pate', 'bột mì', 'bánh mì', 'phô mai', 'sữa', 'nước cốt dừa'] },
  { name: 'Luôn có sẵn (không cần mua)', items: ['nước', 'dầu ăn', 'muối', 'gạo nếp'] },
  { name: 'Chưa rõ sạp (đề xuất cho xe cà phê)', items: ['cà phê', 'sữa đặc'] },
];
