| TÀI LIỆU ĐẶC TẢ QUY CHUẨN UI/UX & KẾ THỪA COMPONENT SAMF (FINAL FROZEN BASELINE) NOP-UXD-001: KIẾN TRÚC GIAO DIỆN PRE-NOP, FTBD & TÁI SỬ DỤNG SAMF (v3.1.0) Mobile-First 360px Base • Elder-First TTS • Tái sử dụng trực tiếp Form SAMF hiện có Single Active Case Guard (1 hồ sơ chưa duyệt) • Danh sách Hàng dọc Mở rộng tại chỗ • EGAL-CED |
| --- |

MỤC 0. KIỂM SOÁT TÀI LIỆU & QUYẾT ĐỊNH KIẾN TRÚC UI/UX v3.1.0

| Thuộc tính | Thông tin Đặc tả Chính thức |
| --- | --- |
| Mã & Tên Tài liệu | NOP-UXD-001 — UI/UX Standard & Component Reuse Architecture (NOP) |
| Phiên bản & Trạng thái | v3.1.0-FINAL-FROZEN (Đóng băng chuẩn UI/UX trước khi lập trình) |
| Ngày đóng băng | 14/12/2026 |
| Quyết định Kiến trúc UI | 1. Tái sử dụng trực tiếp Component SAMF hiện có trong codebase (xử lý Âm/Dương lịch ngày sinh, ngày mất và địa chỉ hành chính 3 cấp) thông qua SamfSpafWrapper. 2. Áp đặt Single Active Case Guard (Tối đa 1 hồ sơ chưa duyệt): Khi Guest hoặc EEU đã có 1 hồ sơ đang ở trạng thái chưa duyệt (DRAFT / SUBMITTED / UNDER_REVIEW / NEEDS_REVISION / DISPUTED), hệ thống tự động điều hướng 1-1 vào đúng hồ sơ duy nhất đó, không cho mở hồ sơ thứ hai song song. 3. Pre-NOP Triage (Câu 0 -> Câu 1 [EEU Guard] -> Câu 2 [Quan hệ Dòng họ] -> Câu 3 -> Câu n [Cam kết Quy chế hệ thống]) -> FTBD dạng Hàng dọc Mở rộng tại chỗ (Vertical Row Accordion), đánh số Mục phân cấp (Mục I -> Mục I.1 -> Mục I.1.1), bỏ từ 'Nhóm'. 4. Nút '✓ Lưu & Sang việc tiếp theo →' và cặp nút '← Quay lại' / '✕ Thoát' nhân đôi ở cả đầu trang lẫn cuối trang. |

| CHIẾN LƯỢC TÁI SỬ DỤNG FORM SAMF & ĐIỀU HƯỚNG 1-1 HỒ SƠ CHƯA DUYỆT 1. Tái sử dụng Component SAMF hiện có bằng lớp bọc mỏng SamfSpafWrapper (gắn thêm AudioHelpButton '🔊 Nghe hướng dẫn', ReadBackResultButton '🔊 Nghe lại chi tiết kết quả đã nhập', nút '✓ Lưu & Sang việc tiếp theo →' và cặp nút '← Quay lại' / '✕ Thoát'). 2. Vì mỗi định danh chỉ có tối đa 1 hồ sơ chưa duyệt, người dùng không bao giờ gặp màn hình chọn giữa nhiều bản nháp gây rối. |
| --- |

MỤC 1. DESIGN TOKENS SSOT, 3 KÊNH PHẢN HỒI & TỪ ĐIỂN EGAL-CED

Design Tokens SSOT (src/styles/nopDesignTokens.js): Base Viewport 360px (1 cột dọc mặc định, mở rộng >= 768px), cỡ chữ body 17px, label 15–16px Bold, nút bấm >= 52px, ô nhập >= 48px, màu chủ đạo #1D4ED8 / #1E3A8A, nền khóa #F1F5F9, viền mở sửa #D97706, Diff Highlight #DBEAFE.

3 Kênh Phản hồi Thống nhất (Cấm Toast tự tắt): (1) FieldInlineFeedback ngay dưới ô lỗi; (2) PageStatusBanner bền vững đầu trang; (3) BlockingDecisionModal dạng Bottom-Sheet trên Mobile (< 768px) với scroll-lock và auto-focus ô lỗi sau khi đóng.

| Loại / Phạm vi | Phần tử UI | Mã gốc | Hiển thị Chuẩn cho EU (Tiếng Việt phổ thông, xưng 'Bác') |
| --- | --- | --- | --- |
| SYSTEM (CED) | Banner 401 | INVALID_CREDENTIALS | Thông tin đăng nhập chưa chính xác. Số điện thoại/Email hoặc Mật khẩu chưa đúng. Bác còn [X] lần thử. |
| SYSTEM (CED) | Banner 423 | ACCOUNT_NEEDS_REVISION | Hồ sơ gia nhập của Bác đang cần bổ sung thêm thông tin theo góp ý của Ban Quản trị dòng họ. |
| SYSTEM (CED) | Modal 429 | ACTIVE_CASE_LIMIT_EXCEEDED | Bác hiện đang có một hồ sơ (#NOP-...) chưa hoàn tất xét duyệt. Mời Bác hoàn thành hoặc chờ Ban Quản trị xử lý xong hồ sơ này trước khi tạo hồ sơ mới. |
| SYSTEM (CED) | Modal 403 / 409 | PERMANENT_REJECT / CONFLICT | Diễn giải tiếng Việt rõ ràng, xưng 'Bác', tuyệt đối không hiển thị mã số HTTP kỹ thuật thô. |
| LOCAL (All) | Nav Pair & TTS | Exit / Back / AudioHelp / ReadBack | '← Quay lại' \| '✕ Thoát' \| '🔊 Nghe hướng dẫn' \| '🔊 Nghe lại chi tiết kết quả đã nhập' |
| LOCAL (Pre-NOP) | Checkbox Câu n | Platform Terms Consent | Bác xác nhận đã đọc Quy chế của hệ thống và xác nhận đã hiểu và cam kết tuân thủ vô điều kiện. |
