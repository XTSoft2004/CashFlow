# Rebrand: linh vật Ốc và danh sách asset

- **Status**: Đã chọn linh vật ốc mượn hồn, chờ tạo ảnh
- **Updated**: 2027-01-01

## Linh vật: Ốc, chú ốc mượn hồn cõng ví

Ốc là một chú cua nhỏ nhút nhát màu đỏ son, cõng chiếc vỏ xoắn ốc màu vàng hòe. Chiếc vỏ chính là ví tiền; tâm xoắn ốc là đồng tiền xưa lỗ vuông, cũng là dấu hiệu nhận ra Ốc.

| Tập tính | Trong CashFlow |
|---|---|
| Cõng vỏ trên lưng | Ví tiền luôn mang theo |
| Đổi vỏ | Nhiều ví, mỗi ví một vỏ khác màu |
| Rụt vào vỏ | Khóa app, ẩn số tiền |
| Vỏ chật dần | Sắp chạm hạn mức; vỏ nứt là vượt |
| Cất đồ vào vỏ | Lưu một giao dịch |

Để Ốc rõ ở cỡ nhỏ, luôn giữ **2 càng, 4 chân, không râu**. Ảnh nào sai số chân thì yêu cầu ChatGPT vẽ lại.

## Hướng hình ảnh: tranh khắc gỗ

Nét khắc dày, màu phẳng, lấy cảm hứng từ tranh Đông Hồ. Hướng này thay bảng màu kem và xanh rừng hiện tại.

| Màu | Mã | Vai trò |
|---|---|---|
| Chàm | `#1E2357` | Nét vẽ, chữ, màu chính |
| Vàng hòe | `#F2A71B` | Vỏ ốc, điểm nhấn |
| Đỏ son | `#E4472F` | Thân Ốc, khoản chi |
| Xanh lá | `#1F8A5B` | Khoản thu |
| Kem nhạt | `#FFF1D6` | Mặt Ốc, đồng xu |

## Cách tạo bằng ChatGPT

1. Tạo ảnh 01 và chỉnh đến khi ưng ý.
2. Với mỗi ảnh sau, đính kèm ảnh 01 rồi dán prompt. Ảnh 03 và 04 đính kèm ảnh 02.
3. Tạo từng ảnh một. Nếu Ốc bắt đầu lệch dáng, mở chat mới và đính kèm lại ảnh 01.
4. Nếu nền ra ô ca-rô giả, yêu cầu: `Replace the background with solid flat magenta #FF00FF`. Tôi sẽ tách nền sau.
5. Lưu đúng tên file trong tiêu đề, đặt vào `assets/_incoming/`, giữ nguyên các thư mục con. Không cần thu nhỏ.

Nếu muốn làm ít trước, hãy tạo 01–03, 05, 09, 10 và 27–31. Chừng đó đủ để dựng thử Tổng quan. Về chuyển động, làm `anim/save`, `anim/idle` và `anim/walk` trước.

Tổng cộng **60 ảnh**, trong đó 20 ảnh là bảng khung hình chuyển động.

## Bước 1. Ảnh chuẩn nhân vật

Tạo ảnh này trước và chỉnh đến khi ưng. Mọi prompt có câu "attached character sheet" đều cần đính kèm ảnh này.

### 01. `mascot/oc_sheet.png`

**Dùng ở:** Chỉ làm ảnh tham chiếu, không đưa vào app

```text
Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Create a character reference sheet on a plain white background with four full-body views in one row, same scale: front view, three-quarter view, side view, and hiding: fully tucked inside the shell with only the two eyes peeking out of the opening. Landscape 1536x1024. No text, labels, currency symbols or watermark.
```

## Bước 2. Thương hiệu

### 02. `branding/app_icon.png`

**Dùng ở:** Icon app Android, iOS, macOS, web; tôi sẽ tự cắt mọi kích thước

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. App icon: the golden spiral shell seen from the side, drawn as one bold, nearly perfect circle with a single thick spiral line that winds into an old Vietnamese coin with a clean SQUARE hole in the center. At the lower right, the small vermilion crab peeks out from under the shell: only his two eyes and one claw are visible. Solid flat indigo #1E2357 background filling the whole square, edge to edge; add a clean pale cream edge around the whole character so the silhouette stands out from the background. Subject fills about 70% of the width. Very few details, recognizable at 48 px. Square 1024x1024, opaque, no rounded corners, no frame, no text, no watermark.
```

### 03. `branding/logo_mark.png`

**Dùng ở:** Đầu trang Tổng quan, splash hệ thống, màn quyền, mục Giới thiệu, lớp trước của icon Android

Đính kèm ảnh `app_icon.png` thay cho ảnh chuẩn nhân vật.

```text
Use the attached app icon as the exact reference. Redraw the same spiral shell with the peeking crab, without the indigo background. The square hole must be transparent too. Square 1024x1024 PNG, real transparent background, subject centered with about 19% empty margin on every side, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 04. `branding/logo_mono.png`

**Dùng ở:** Icon thông báo Android và icon đơn sắc Android 13+

Đính kèm `app_icon.png`. Tôi sẽ chuyển ảnh này sang vector.

```text
Use the attached app icon as reference. Turn the spiral shell with the peeking crab into a single-color silhouette: pure black shapes only, the spiral shown as one thick transparent cut line, the square hole and the two eyes cut out as transparent, no gray, no outlines. It must stay readable at 24 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

## Bước 3. Cảnh minh họa theo màn hình

Mỗi ảnh tương ứng một màn hình hoặc trạng thái. Mục ghi **(mới)** là trạng thái app chưa có ảnh hay màn riêng, tôi sẽ thêm khi dựng giao diện.

### 05. `mascot/splash.png`

**Dùng ở:** Màn chào

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc walks forward cheerfully with his shell on his back, holding one old square-hole coin up high in his bigger claw. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 06. `mascot/lock.png`

**Dùng ở:** Màn khóa vân tay/khuôn mặt

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc is tucked completely inside his shell, the bigger claw closing the opening like a door, only two eyes peeking out. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 07. `mascot/permission_hero.png`

**Dùng ở:** Màn thiết lập quyền, lúc chưa cấp đủ

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc holds out a ring with four simple keys, looking up hopefully. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 08. `mascot/permission_done.png`

**Dùng ở:** Màn thiết lập quyền, khi đủ 4/4

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc proudly raises one key above his head with both claws. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 09. `mascot/first_entry.png`

**Dùng ở:** Tổng quan khi chưa có giao dịch nào (mới)

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc sits beside an open blank notebook, offering a pencil toward the viewer. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 10. `mascot/empty_transactions.png`

**Dùng ở:** Giao dịch: bộ lọc không có kết quả

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc looks through a large magnifying glass at an empty strip of receipt paper, puzzled, one eye looking bigger through the lens. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 11. `mascot/empty_day.png`

**Dùng ở:** Lịch: ngày không có giao dịch

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc naps on top of a blank tear-off calendar page, leaning on his shell, eyes closed. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 12. `mascot/empty_recurring.png`

**Dùng ở:** Định kỳ và Quản lý mẫu khi trống

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc winds up a round alarm clock with a big key; the clock face has no numbers. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 13. `mascot/empty_map.png`

**Dùng ở:** Bản đồ khi chưa có giao dịch gắn vị trí

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc stands on an unfolded blank map holding a green location pin taller than himself. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 14. `mascot/empty_analytics.png`

**Dùng ở:** Thống kê khi chưa có dữ liệu

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc stacks coins into three columns of different heights, like a small bar chart. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 15. `mascot/empty_budget.png`

**Dùng ở:** Hạn mức khi trống

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc wraps a blank measuring tape around his own shell to check its size. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 16. `mascot/empty_wallet.png`

**Dùng ở:** Quản lý ví khi trống

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc, still wearing his golden shell, admires one empty green shell on a small wooden stand, ready to choose it. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 17. `mascot/empty_category.png`

**Dùng ở:** Quản lý danh mục khi trống

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc sorts coins into three small woven bamboo baskets. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 18. `mascot/empty_tag.png`

**Dùng ở:** Quản lý tag khi trống

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc ties a blank paper tag with string onto his own shell. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 19. `mascot/empty_review.png`

**Dùng ở:** Duyệt giao dịch tự động khi không còn mục chờ

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc relaxes with a cup of tea beside a neat closed stack of papers with a green check mark on top. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 20. `mascot/auto_sync.png`

**Dùng ở:** Tự động & QR, đồng bộ email/thông báo

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc holds up a small fishing net and catches one envelope and two coins drifting down toward him. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 21. `mascot/qr_waiting.png`

**Dùng ở:** Chờ xác nhận sau khi chuyển khoản VietQR

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc holds a blank smartphone in one claw and waits, looking at a small hourglass. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 22. `mascot/camera_denied.png`

**Dùng ở:** Máy quét QR khi không có quyền camera

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc stands next to a simple camera whose lens is covered with a lid, raising both claws in a shrug. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 23. `mascot/restore_csv.png`

**Dùng ở:** Nhập/xuất dữ liệu CSV

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc carries an open box of paper sheets with one green upward arrow above it. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 24. `mascot/delete_all.png`

**Dùng ở:** Hộp thoại xóa toàn bộ giao dịch

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc, worried, stands in front of a notebook with both claws spread to protect it. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 25. `mascot/error_load.png`

**Dùng ở:** Lỗi tải dữ liệu

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc holds the two ends of an unplugged cord, looking confused. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 26. `mascot/save_success.png`

**Dùng ở:** Sau khi lưu giao dịch (mới)

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Scene: Oc drops a coin into the opening of his own shell like a money box, smiling proudly. Keep it to one character and at most three props, readable at 160 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

## Bước 4. Biểu cảm theo hạn mức

Năm ảnh này hiện cạnh số dư ở Tổng quan và trên widget màn hình chính. Nên tạo liên tiếp trong cùng một cuộc chat để đồng đều.

### 27. `mascot/mood_none.png`

**Dùng ở:** Chưa đặt hạn mức

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Close-up, body and shell filling the frame, facing three-quarters right. State: curious, eyes looking up, shell in normal size. Face size and position identical across the whole series. No other props. Readable at 72 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 28. `mascot/mood_safe.png`

**Dùng ở:** Tốt, dưới 75%

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Close-up, body and shell filling the frame, facing three-quarters right. State: relaxed and happy, eyes closed in a smile, shell roomy and smooth. Face size and position identical across the whole series. No other props. Readable at 72 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 29. `mascot/mood_warning.png`

**Dùng ở:** Chạm hạn mức, 75–99%

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Close-up, body and shell filling the frame, facing three-quarters right. State: nervous, squeezed tightly in a shell that now looks too small for him, one claw at his mouth. Face size and position identical across the whole series. No other props. Readable at 72 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 30. `mascot/mood_exceeded.png`

**Dùng ở:** Vượt hạn mức

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Close-up, body and shell filling the frame, facing three-quarters right. State: dizzy and overwhelmed, shell with three bold crack lines and two coins falling out, never crying or scary. Face size and position identical across the whole series. No other props. Readable at 72 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

### 31. `mascot/mood_hidden.png`

**Dùng ở:** Đang ẩn số tiền

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Close-up, body and shell filling the frame, facing three-quarters right. State: covering both eyes with his claws, half tucked into the shell. Face size and position identical across the whole series. No other props. Readable at 72 px. Square 1024x1024 PNG, real transparent background, subject centered with about 8% empty margin, no ground shadow, nothing cropped. No text, letters, numbers, currency symbols, logos or watermark.
```

## Bước 5. Vỏ ốc cho từng ví

Mỗi ví một vỏ màu riêng, dùng cho ví không có logo ngân hàng và hiệu ứng đổi vỏ khi chọn ví **(mới)**.

### 32. `mascot/shells.png`

**Dùng ở:** Ví tiền mặt, ví tự tạo, màn Ví của tôi

```text
Use the attached character sheet as the exact reference: same shell shape and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Six empty spiral shells without the crab, in a strict grid of 3 columns and 2 rows, all identical in shape, size and angle, each with an old square-hole coin at the spiral center. Shell colors in order, left to right, top to bottom: 1) golden yellow; 2) vermilion; 3) leaf green; 4) indigo with a cream spiral line; 5) pale cream; 6) white. Wide empty gaps, nothing touches. No grid lines. Landscape 1536x1024 PNG, real transparent background. No text, letters, numbers, currency symbols, logos or watermark.
```

## Bước 6. 50 icon danh mục và tag

Tạo theo bảng 3×3 để nét vẽ đồng đều. Giữ đúng thứ tự trong prompt, tôi sẽ cắt và đặt tên theo bảng này. Icon không có linh vật để vẫn rõ ở cỡ 24–38 px.

### 33. `icons/sheet_1.png`

**Dùng ở:** Danh mục, tag, ví: `utensils`, `coffee`, `pizza`, `cake`, `beer`, `house`, `zap`, `droplets`, `wifi`

```text
Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. A strict 3x3 grid of 9 separate icons, in this exact order, left to right, top to bottom: 1) fork and knife; 2) coffee cup; 3) pizza slice; 4) cake slice; 5) beer mug; 6) house; 7) lightning bolt; 8) water drop; 9) wifi signal arcs. Each icon is centered in its own equal cell, same visual size and same outline weight, with wide empty gaps so nothing touches or overlaps. Chunky simple shapes, at most three fill colors per icon, readable at 24 px. No grid lines, no tiles behind the icons. Square 1024x1024 PNG, real transparent background. No text, letters, numbers, currency symbols, logos or watermark.
```

### 34. `icons/sheet_2.png`

**Dùng ở:** Danh mục, tag, ví: `wrench`, `car`, `bus`, `trainFront`, `bike`, `fuel`, `plane`, `shoppingBag`, `shoppingCart`

```text
Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. A strict 3x3 grid of 9 separate icons, in this exact order, left to right, top to bottom: 1) wrench; 2) car, side view; 3) bus, side view; 4) train, front view; 5) bicycle; 6) fuel pump; 7) airplane; 8) shopping bag; 9) shopping cart. Each icon is centered in its own equal cell, same visual size and same outline weight, with wide empty gaps so nothing touches or overlaps. Chunky simple shapes, at most three fill colors per icon, readable at 24 px. No grid lines, no tiles behind the icons. Square 1024x1024 PNG, real transparent background. No text, letters, numbers, currency symbols, logos or watermark.
```

### 35. `icons/sheet_3.png`

**Dùng ở:** Danh mục, tag, ví: `shirt`, `gift`, `smartphone`, `tv`, `camera`, `film`, `music`, `gamepad2`, `banknote`

```text
Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. A strict 3x3 grid of 9 separate icons, in this exact order, left to right, top to bottom: 1) t-shirt; 2) gift box; 3) smartphone; 4) television; 5) photo camera; 6) film clapperboard; 7) music note; 8) game controller; 9) blank banknote. Each icon is centered in its own equal cell, same visual size and same outline weight, with wide empty gaps so nothing touches or overlaps. Chunky simple shapes, at most three fill colors per icon, readable at 24 px. No grid lines, no tiles behind the icons. Square 1024x1024 PNG, real transparent background. No text, letters, numbers, currency symbols, logos or watermark.
```

### 36. `icons/sheet_4.png`

**Dùng ở:** Danh mục, tag, ví: `coins`, `wallet`, `creditCard`, `piggyBank`, `trendingUp`, `receipt`, `briefcase`, `graduationCap`, `bookOpen`

```text
Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. A strict 3x3 grid of 9 separate icons, in this exact order, left to right, top to bottom: 1) stack of old square-hole coins; 2) wallet; 3) blank bank card; 4) clay piggy bank; 5) rising line arrow; 6) blank receipt; 7) briefcase; 8) graduation cap; 9) open book. Each icon is centered in its own equal cell, same visual size and same outline weight, with wide empty gaps so nothing touches or overlaps. Chunky simple shapes, at most three fill colors per icon, readable at 24 px. No grid lines, no tiles behind the icons. Square 1024x1024 PNG, real transparent background. No text, letters, numbers, currency symbols, logos or watermark.
```

### 37. `icons/sheet_5.png`

**Dùng ở:** Danh mục, tag, ví: `heart`, `stethoscope`, `pill`, `dumbbell`, `baby`, `dog`, `scissors`, `sparkles`, `umbrella`

```text
Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. A strict 3x3 grid of 9 separate icons, in this exact order, left to right, top to bottom: 1) heart; 2) stethoscope; 3) pill capsule; 4) dumbbell; 5) baby bottle; 6) dog face; 7) scissors; 8) three sparkles; 9) umbrella. Each icon is centered in its own equal cell, same visual size and same outline weight, with wide empty gaps so nothing touches or overlaps. Chunky simple shapes, at most three fill colors per icon, readable at 24 px. No grid lines, no tiles behind the icons. Square 1024x1024 PNG, real transparent background. No text, letters, numbers, currency symbols, logos or watermark.
```

### 38. `icons/sheet_6.png`

**Dùng ở:** Danh mục, tag, ví: `sun`, `flame`, `star`, `bookmark`, `tag`

```text
Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. A strict 3x3 grid of 5 separate icons, in this exact order, left to right, top to bottom: 1) sun; 2) flame; 3) star; 4) bookmark ribbon; 5) price tag with string. Leave the remaining cells completely empty. Each icon is centered in its own equal cell, same visual size and same outline weight, with wide empty gaps so nothing touches or overlaps. Chunky simple shapes, at most three fill colors per icon, readable at 24 px. No grid lines, no tiles behind the icons. Square 1024x1024 PNG, real transparent background. No text, letters, numbers, currency symbols, logos or watermark.
```

## Bước 7. Nền và cửa hàng

### 39. `patterns/spirals.png`

**Dùng ở:** Nền thẻ số dư, màn chào, đầu các bảng trượt

```text
Flat woodblock-print style, no gradients, no shadows. Seamless repeating pattern of large simple spiral shells and short carved wave lines, loosely spaced. Only two flat tones: indigo #1E2357 and a slightly lighter indigo #2B3170, low contrast so white text stays readable on top. Must tile perfectly on all four sides. Square 1024x1024, opaque. No character, text or watermark.
```

### 40. `store/feature_graphic.png`

**Dùng ở:** Google Play (tùy chọn, chưa cần để dựng app)

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Wide store banner. Oc walks on the right third with his big shell on his back, holding an old square-hole coin. Flat indigo #1E2357 background, with a clean pale cream edge around the character; the left two thirds stay empty for a title to be added later. Landscape 1536x1024, keep everything important inside the middle horizontal band because the top and bottom will be cropped to 1024x500. Opaque. No text or watermark.
```

## Bước 8. Chuyển động

Mỗi ảnh là một bảng 2×2 gồm 4 khung hình liên tiếp, đọc từ trái sang phải, trên xuống dưới. Đính kèm ảnh 01 như các ảnh khác. Tôi sẽ cắt khung, căn lại vị trí và cho chạy trong Flutter; không cần làm GIF.

Nếu Ốc đổi kích thước giữa các khung, yêu cầu: `Keep the character exactly the same size and position in all four cells`.

| Khi nào | Cách chạy | File |
|---|---|---|
| Lưu giao dịch xong | Một lần, 0,6 giây | `anim/save` |
| Ghi khoản thu | Một lần, 0,8 giây | `anim/income` |
| Ghi khoản chi lớn | Một lần, 0,8 giây | `anim/expense_big` |
| Xác nhận xong chuyển khoản VietQR | Một lần, 0,7 giây | `anim/qr_success` |
| Lưu hạn mức | Một lần, 0,7 giây | `anim/budget_set` |
| Xóa giao dịch | Một lần, 0,6 giây | `anim/delete` |
| Đính kèm ảnh hóa đơn | Một lần, 0,6 giây | `anim/photo` |
| Gắn vị trí | Một lần, 0,6 giây | `anim/pin` |
| Đọc câu nói và điền sẵn vào form | Lặp đến khi xong | `anim/write` |
| Giao dịch định kỳ tự ghi | Một lần, 0,8 giây | `anim/recurring` |
| Đang đồng bộ email/thông báo | Lặp đến khi xong | `anim/sync` |
| Nhập/xuất dữ liệu CSV | Lặp đến khi xong | `anim/import` |
| Màn chào, đang tải dữ liệu | Lặp đến khi xong | `anim/walk` |
| Mở khóa app | Một lần, 0,6 giây | `anim/unlock` |
| Ẩn hoặc hiện số tiền (chạy ngược khi hiện) | Một lần, 0,3 giây | `anim/hide` |
| Đổi ví | Một lần, 0,7 giây | `anim/swap_shell` |
| Đứng cạnh số dư ở Tổng quan | Mỗi 8–15 giây một lần | `anim/idle` |
| Chạm rồi vượt hạn mức | Một lần, 0,8 giây | `anim/crack` |
| Hết tháng vẫn trong hạn mức (mới) | Một lần, 1 giây | `anim/celebrate` |
| Bấm Thử lại khi lỗi tải dữ liệu | Một lần, 0,6 giây | `anim/reconnect` |

**Chuyển động làm bằng code, không cần ảnh:**

| Chỗ | Hiệu ứng |
|---|---|
| Số dư, tổng thu/chi | Số chạy từ giá trị cũ sang giá trị mới |
| Giao dịch mới trong danh sách | Dòng trượt vào, nền sáng lên rồi tắt |
| Nút thêm ở giữa | Vỏ xoắn xoay khi mở bảng thêm |
| Thanh tab | Icon nảy, vệt khắc trượt theo tab |
| Kéo để làm mới | Vỏ xoắn quay theo tay kéo |
| Biểu đồ danh mục | Các phần mở ra theo đường xoắn ốc |
| Thanh hạn mức | Chạy tới mức mới, rung nhẹ khi vượt |
| Bàn phím tính tiền | Phím lún xuống như con dấu gỗ |
| Ghim bản đồ | Rơi xuống và nảy; cụm ghim tách ra khi phóng to |
| Khung quét QR | Bốn góc khép lại khi bắt được mã |
| Chuyển sang màn chi tiết | Icon danh mục phóng to từ dòng đã chạm |

**Nguyên tắc:** hiệu ứng không chặn thao tác, chạm là bỏ qua được. Ốc không tự cử động liên tục. Khi máy bật giảm chuyển động thì hiện ảnh tĩnh. Rung tay chỉ dùng khi lưu, quét được QR và vượt hạn mức.

### 41. `anim/save.png`

**Dùng ở:** Lưu giao dịch xong. Một lần, 0,6 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he holds a coin above the shell opening. Top right, frame 2: the coin is halfway into the opening. Bottom left, frame 3: the coin is inside, he squashes down a little, eyes shut. Bottom right, frame 4: he springs up happily with both claws raised. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 42. `anim/income.png`

**Dùng ở:** Ghi khoản thu. Một lần, 0,8 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he looks up, surprised. Top right, frame 2: three coins fall toward him. Bottom left, frame 3: he catches the coins in both claws. Bottom right, frame 4: he hugs the coins, eyes closed in joy. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 43. `anim/expense_big.png`

**Dùng ở:** Ghi khoản chi lớn. Một lần, 0,8 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he holds one big coin. Top right, frame 2: he lets the coin roll away to the right. Bottom left, frame 3: he waves goodbye to the coin with one claw. Bottom right, frame 4: he shrugs with a small brave smile, the coin is gone. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 44. `anim/qr_success.png`

**Dùng ở:** Xác nhận xong chuyển khoản VietQR. Một lần, 0,7 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he holds up a blank smartphone. Top right, frame 2: he taps the screen with his bigger claw. Bottom left, frame 3: a large green check mark pops up above the phone. Bottom right, frame 4: he presents the phone proudly, the green check mark stays. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 45. `anim/budget_set.png`

**Dùng ở:** Lưu hạn mức. Một lần, 0,7 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he wraps a blank measuring tape around his shell. Top right, frame 2: he pulls the tape tight. Bottom left, frame 3: he ties the tape into a bow. Bottom right, frame 4: he pats the shell, satisfied. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 46. `anim/delete.png`

**Dùng ở:** Xóa giao dịch. Một lần, 0,6 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he holds a blank sheet of paper. Top right, frame 2: he crumples the sheet into a ball. Bottom left, frame 3: he tosses the ball up. Bottom right, frame 4: the paper ball drops into a small woven basket. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 47. `anim/photo.png`

**Dùng ở:** Đính kèm ảnh hóa đơn. Một lần, 0,6 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he lifts a simple camera to his eyes. Top right, frame 2: a simple white star-shaped flash appears in front of the camera. Bottom left, frame 3: a blank photo slides out of the camera. Bottom right, frame 4: he shows the blank photo to the viewer. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 48. `anim/pin.png`

**Dùng ở:** Gắn vị trí. Một lần, 0,6 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he lifts a green location pin above his head. Top right, frame 2: he swings the pin down. Bottom left, frame 3: the pin is planted in the ground, two short impact lines beside it. Bottom right, frame 4: he leans on the pin, smiling. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 49. `anim/write.png`

**Dùng ở:** Đọc câu nói và điền sẵn vào form. Lặp đến khi xong.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he listens with one claw beside his head. Top right, frame 2: he starts writing in a small notebook with a pencil. Bottom left, frame 3: the pencil is at the other side of the page, he looks focused. Bottom right, frame 4: he looks up with an idea, pencil raised. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 50. `anim/recurring.png`

**Dùng ở:** Giao dịch định kỳ tự ghi. Một lần, 0,8 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he sleeps beside a round alarm clock without numbers. Top right, frame 2: the clock shakes with short motion lines, one eye opens. Bottom left, frame 3: he jumps up, wide awake. Bottom right, frame 4: he presses the clock with one claw and holds a coin in the other. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 51. `anim/sync.png`

**Dùng ở:** Đang đồng bộ email/thông báo. Lặp đến khi xong.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he holds a small fishing net low on the left. Top right, frame 2: he swings the net upward as an envelope drifts down. Bottom left, frame 3: the envelope lands in the net. Bottom right, frame 4: he peeks happily into the net. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 52. `anim/import.png`

**Dùng ở:** Nhập/xuất dữ liệu CSV. Lặp đến khi xong.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he stands beside a closed box. Top right, frame 2: the box opens. Bottom left, frame 3: blank sheets of paper fly out of the box in an arc. Bottom right, frame 4: he catches the sheets into a neat stack. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 53. `anim/walk.png`

**Dùng ở:** Màn chào, đang tải dữ liệu. Lặp đến khi xong.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: walking side view, first pair of legs forward, body low. Top right, frame 2: passing position, body high. Bottom left, frame 3: second pair of legs forward, body low. Bottom right, frame 4: passing position, body high, shell tilted slightly back. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 54. `anim/unlock.png`

**Dùng ở:** Mở khóa app. Một lần, 0,6 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: fully hidden in the shell, claw closing the opening. Top right, frame 2: the claw moves aside, two eyes peek out. Bottom left, frame 3: he climbs halfway out. Bottom right, frame 4: he is fully out and waves hello. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 55. `anim/hide.png`

**Dùng ở:** Ẩn hoặc hiện số tiền (chạy ngược khi hiện). Một lần, 0,3 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he looks at the viewer. Top right, frame 2: he raises both claws toward his face. Bottom left, frame 3: both claws cover his eyes. Bottom right, frame 4: claws still covering his eyes, half tucked into the shell. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 56. `anim/swap_shell.png`

**Dùng ở:** Đổi ví. Một lần, 0,7 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he wears the golden shell, an empty green shell stands next to him. Top right, frame 2: he steps out of the golden shell, shy, his small soft cream body visible. Bottom left, frame 3: he backs into the green shell. Bottom right, frame 4: he wears the green shell proudly, the golden shell stands next to him. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 57. `anim/idle.png`

**Dùng ở:** Đứng cạnh số dư ở Tổng quan. Mỗi 8–15 giây một lần.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: neutral, looking at the viewer. Top right, frame 2: eyes closed in a blink. Bottom left, frame 3: eyes looking to the left. Bottom right, frame 4: he scratches his shell with one claw. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 58. `anim/crack.png`

**Dùng ở:** Chạm rồi vượt hạn mức. Một lần, 0,8 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he is squeezed in a shell that is too tight, nervous. Top right, frame 2: he puffs up, shell bulging. Bottom left, frame 3: one crack line appears on the shell, he freezes. Bottom right, frame 4: three crack lines, two coins fall out, he looks dizzy. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 59. `anim/celebrate.png`

**Dùng ở:** Hết tháng vẫn trong hạn mức (mới). Một lần, 1 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he crouches, ready to jump. Top right, frame 2: he jumps up with both claws raised. Bottom left, frame 3: at the top of the jump, simple paper confetti in palette colors around him. Bottom right, frame 4: he lands and poses, a few confetti pieces on the ground. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

### 60. `anim/reconnect.png`

**Dùng ở:** Bấm Thử lại khi lỗi tải dữ liệu. Một lần, 0,6 giây.

```text
Use the attached character sheet as the exact reference: same proportions, colors, shell shape, number of legs and line weight. Flat illustration inspired by Vietnamese Dong Ho folk woodblock prints, modern and simplified: thick hand-carved outlines in deep indigo #1E2357 with slightly uneven width, flat solid color fills, no gradients, no soft shadows, no 3D, no gloss. Use only these colors: indigo #1E2357, golden yellow #F2A71B, pale cream #FFF1D6, vermilion #E4472F, leaf green #1F8A5B, white. Character: Oc, a small chubby hermit crab. Body: soft rounded vermilion body with a cream face, two big round white eyes with indigo pupils on short thick stalks, a tiny shy smile. Exactly two rounded mitten-like claws used as hands, the right one slightly bigger, and exactly four short stubby legs, two on each side. No antennae, no hair, no spikes. On his back he carries one big round spiral snail shell, golden yellow, about twice as large as his body, with one bold indigo spiral line. The center of the spiral is an old Vietnamese coin, cream with a square hole. The shell is his wallet. Animation frame sheet: one image divided into an exact 2x2 grid of equal square cells, showing the same character in four consecutive frames. Top left, frame 1: he holds two ends of an unplugged cord apart. Top right, frame 2: he pushes the two ends together. Bottom left, frame 3: the plug connects with a small yellow star spark. Bottom right, frame 4: he gives a cheerful claws-up pose, the cord is connected. Locked camera: same character size, same viewing angle and same ground level in every cell, only the described parts move. Everything stays inside its own cell with wide empty margins. No grid lines, no borders, no frame numbers. Square 1024x1024 PNG, real transparent background, no ground shadow. No text, letters, numbers, currency symbols, logos or watermark.
```

## Không cần tạo

- **78 logo ngân hàng** trong `assets/banks/`: giữ logo chính thức, không vẽ lại. `momo.png` chỉ 93×34 px nên cần thay bằng bản chính thức nét hơn.
- **Icon thao tác** (quay lại, xóa, lọc, mắt, đèn pin...), 4 tab và nút thêm: dựng bằng vector trong code để đổi màu được và nét ở cỡ nhỏ.
- **Ghim bản đồ, biểu đồ, thanh tiến độ, khung quét QR**: app vẽ bằng code.
- **6 ảnh xem trước widget Android**: chụp lại từ widget thật sau khi đổi giao diện.
- **Các cỡ icon** Android, iOS, macOS, web: cắt từ ảnh 02–04.
- `assets/categories/` (6 ảnh) và `assets/illustrations/empty_ledger.png`: code không dùng, có thể bỏ khi đổi giao diện.
