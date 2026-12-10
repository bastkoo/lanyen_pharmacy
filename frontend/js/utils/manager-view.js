/** Hàm hỗ trợ cho điều hướng khu vực quản lý. */
export const MANAGER_VIEWS = Object.freeze({
    overview: { title: 'Tổng quan', section: 'Hoạt động nhà thuốc', description: 'Doanh thu, đơn hàng và những điểm cần theo dõi.', icon: 'layout-dashboard' },
    categories: { title: 'Danh mục thuốc', section: 'Dữ liệu thuốc', description: 'Tổ chức các nhóm thuốc trong danh mục của nhà thuốc.', icon: 'list-tree' },
    products: { title: 'Quản lý thuốc', section: 'Dữ liệu thuốc', description: 'Thông tin thuốc và hồ sơ sản phẩm.', icon: 'pill' },
    units: { title: 'Đơn vị tính & giá bán', section: 'Dữ liệu thuốc', description: 'Đơn vị tính, giá bán và số lượng quy đổi theo từng thuốc.', icon: 'boxes' },
    promotions: { title: 'Chương trình khuyến mãi', section: 'Hoạt động kinh doanh', description: 'Lịch chương trình, thuốc áp dụng và mức giảm giá.', icon: 'boxes' },
    accounts: { title: 'Quản lý tài khoản', section: 'Đội ngũ nhà thuốc', description: 'Tài khoản nhân viên và quản lý, vai trò và quyền truy cập.', icon: 'shield-check' },
    batches: { title: 'Lô thuốc', section: 'Kho nhà thuốc', description: 'Thông tin lô, ngày sản xuất và hạn sử dụng.', icon: 'package-open' },
    inventory: { title: 'Tồn kho', section: 'Kho nhà thuốc', description: 'Theo dõi số lượng tồn, hạn dùng và ngưỡng cảnh báo.', icon: 'warehouse' }
});

/** resolveManagerView: Xác định màn hình quản lý theo thông tin điều hướng. */
export function resolveManagerView(hash) {
    const key = hash.replace(/^#/, '') || 'overview';
    return Object.hasOwn(MANAGER_VIEWS, key) ? key : null;
}

/** managerAccess: Xác định trạng thái hiển thị theo phiên; Backend vẫn kiểm tra quyền thực tế. */
export function managerAccess(user) {
    if (!user || typeof user.VaiTro !== 'number' || typeof user.TrangThai !== 'boolean') return 'invalid';
    if (user.TrangThai) return 'locked';
    return user.VaiTro === 2 ? 'allowed' : 'forbidden';
}

/** accountInitials: Lấy chữ viết tắt của tên làm ảnh đại diện thay thế. */
export function accountInitials(name) {
    return String(name || '').trim().split(/\s+/).filter(Boolean).slice(-2)
        .map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ word => [...word][0]).join('').toLocaleUpperCase('vi') || 'QL';
}
