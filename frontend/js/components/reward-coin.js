/** rewardCoin: Tạo biểu tượng xu dùng chung có nhãn hỗ trợ trình đọc màn hình. */
/** Thành phần dùng lại cho biểu tượng xu dùng chung. */
export function rewardCoin() {
    const coin = document.createElement('span');
    coin.className = 'reward-coin';
    coin.setAttribute('role', 'img');
    coin.setAttribute('aria-label', 'xu');
    return coin;
}
