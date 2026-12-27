// Chỉ tự tải khi mở trang trên Android, tránh tải lặp khi quay lại hoặc làm mới.
const android = navigator.userAgentData?.platform === 'Android' || /Android/i.test(navigator.userAgent);
if (android) {
    document.getElementById('download-status').textContent =
        'Nếu trình duyệt chưa bắt đầu tải, hãy nhấn nút bên dưới.';
    const navigation = performance.getEntriesByType('navigation')[0];
    if (!navigation || navigation.type === 'navigate') {
        document.getElementById('download-apk').click();
    }
}
