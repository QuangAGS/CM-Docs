HỆ THỐNG GIA PHẢ SỐ TRỰC TUYẾN — MYCLAN.COM.VN

MÃ TÀI LIỆU: NOP-AMEND-001  |  PHIÊN BẢN: v3.1.3-AMENDED

PHỤ LỤC ĐIỀU CHỈNH KIẾN TRÚC & QUY TRÌNH NEW ONBOARDING PROCESS (NOP)

Context & Architectural Decision Record (ADR): Mô hình 3 Nhánh Đầu vào (HeaderSwitcher EEU / Đăng ký mới / Nhận diện EEU dùng chung tài khoản), Xác thực Sau (PR3-Gate), Khóa Ghi DB Trước Xác thực và Single SPAF (INV-NOP-06)

| PHẠM VI HIỆU LỰC & QUY TẮC QUẢN TRỊ CẤU HÌNH (BASELINE GOVERNANCE) • Văn bản này là Phụ lục điều chỉnh chính thức (Amendment v3.1.3) bổ sung cho bộ 04 tài liệu đóng băng v3.1.0-FINAL-FROZEN: NOP-DA-001, NOP-UXD-001, NOP-BPA-001 và Interactive Wireframe Prototype v2.2. • Nguyên tắc bất biến: Toàn bộ mô hình dữ liệu SPAF v2.0-NOP, 06 ngữ cảnh nghiệp vụ (CTX-01..06), 05 cấp điểm neo (ANC-0..4 / ANC-ROOT), chuẩn giao diện Elder-First (>= 17px) và các nguyên lý INV-NOP-01..06 được bảo toàn nguyên vẹn. • Bổ sung chuẩn ngành v3.1.3: Khôi phục và chuẩn hóa Mục 1 (Context, Problem Statement & Architectural Trade-offs) theo ISO/IEC/IEEE 29148 & ADR, giải trình đầy đủ nguồn gốc lịch sử và lý do tồn tại của các quyết định điều chỉnh. |
| --- |

| Thuộc tính Quản trị Tài liệu | Giá trị Đặc tả Chi tiết |
| --- | --- |
| Mã định danh tài liệu | NOP-AMEND-001 (Amendment to NOP v3.1.0-FINAL-FROZEN) |
| Phiên bản & Trạng thái | v3.1.3-AMENDED — Phê duyệt Áp dụng (Approved for Implementation) |
| Ngày ban hành | 14/12/2026 (Múi giờ chuẩn Asia/Ho_Chi_Minh +07:00) |
| Lịch sử phiên bản | • v3.1.1 (14/12/2026): Đề xuất Deferred Verification (PR3-Gate) & Single SPAF. • v3.1.2 (14/12/2026): Bổ sung mô hình 3 nhánh đầu vào (a), (b), (c). • v3.1.3 (14/12/2026): Chuẩn hóa cấu trúc ngành (bổ sung Mục 1 Context, Problem Statement & Architectural Trade-offs theo ISO/IEC/IEEE 29148 & ADR). |
| Tài liệu gốc chịu tác động | 1. NOP-BPA-001 v3.1.0 (Mục 0, Mục 1, Mục 2) 2. NOP-DA-001 v3.1.0 (Mục 0, Mục 1, Mục 2) 3. NOP-UXD-001 v3.1.0 (Mục 0, Mục 1) & Prototype v2.2 -> v2.4 |
| Tiêu chuẩn tuân thủ | ISO/IEC/IEEE 29148:2018 (Requirements Engineering), ISO/IEC/IEEE 42010 & ADR, WCAG 2.1 AA Elder-First, QX Guard (Q1–Q4) |

1. Context, Problem Statement & Architectural Rationale (Bối cảnh & Lý do ra đời)

1.1. Bối cảnh Hệ thống Gốc (As-Is Baseline v3.1.0-FINAL-FROZEN)

Hệ thống Gia Phả Số trực tuyến (myclan.com.vn) phục vụ đặc thù người dùng đa thế hệ, trong đó nhóm người cao tuổi (từ 55–85 tuổi) giữ vai trò trung tâm trong việc cung cấp và đối chiếu thông tin huyết thống. Ở mốc thiết kế đóng băng v3.1.0-FINAL-FROZEN (NOP-BPA-001 Mục 2), luồng gia nhập và khởi tạo dòng họ mới (New Onboarding Process — NOP) được thiết kế theo mô hình xác thực đầu vào tuần tự (Upfront Authentication): Người dùng tại cổng LP (/auth) bấm 'Đăng ký ngay' -> Bắt buộc qua Pha PR1 (tạo tài khoản users, đặt mật khẩu, xác thực Turnstile + Anti-Bot LP, sinh draftToken) -> Mới được phép bước vào Pha PR2 (Pre-NOP Triage & FTBD) -> Pha PR3 (Rà soát) -> Pha PR4 (Kết quả).

1.2. Các Vấn đề Thực tế Phát sinh từ Kiểm thử & Vận hành (Why This Document Exists)

Trong quá trình triển khai thực tế và kiểm thử khói (Smoke-Bug2), ba mâu thuẫn nghiêm trọng giữa thiết kế xác thực đầu vào (v3.1.0) với hành vi thực tế của người dùng và các kịch bản tấn công tự động đã bộc lộ:

Vấn đề 1 — Lỗ hổng Bơm rác Cơ sở Dữ liệu & Cạn kiệt Hạn mức OTP (Bot Flooding at Entry): Nếu cho phép khởi tạo bản ghi tài khoản (users) và bản ghi hồ sơ nháp (onboarding_cases) ngay tại cửa ngõ đầu vào trước khi người dùng điền thông tin gia phả, các công cụ tự động (bot) có thể gửi yêu cầu đăng ký hàng loạt với chi phí thấp. Hậu quả là bảng users và onboarding_cases bị làm phình bởi dữ liệu rác, đồng thời gây cạn kiệt hạn mức gửi tin nhắn/email xác thực (OTP).

Vấn đề 2 — Rào cản Tâm lý & Tỷ lệ Bỏ cuộc của Người cao tuổi (Elder Onboarding Drop-off): Khi người cao tuổi lần đầu truy cập /auth và bấm 'Đăng ký ngay', việc chặn ngay lập tức bằng màn hình tạo mật khẩu phức tạp và kiểm tra kỹ thuật trước khi họ được hỏi đáp về dòng họ của mình tạo ra sự lúng túng lớn, làm tăng tỷ lệ rời bỏ hệ thống ngay ở bước đầu tiên. Ngược lại, nếu cho phép đi thẳng vào Pre-NOP mà không có rào cản cuối quy trình thì lại phát sinh lỗ hổng Smoke-Bug2 (thiếu kiểm soát chống bot khi ghi dữ liệu).

Vấn đề 3 — Mâu thuẫn Định danh của Thành viên Hiện hữu (EEU Identity Collision): Trên thực tế, một thành viên đã có tài khoản được duyệt tại một dòng họ (Existing End User — EEU) có thể tham gia NOP theo hai cách: (i) đăng nhập sẵn vào Default Tenant rồi mở NOP từ HeaderSwitcher, hoặc (ii) vô tình bấm 'Đăng ký ngay' ngay ngoài trang /auth dù muốn dùng chung tài khoản/mật khẩu cũ cho dòng họ mới. Nếu hệ thống không nhận diện sớm tình huống (ii) để điều hướng về trang Đăng nhập, người dùng sẽ mất công điền hết 4 mục FTBD rồi mới bị chặn ở bước cuối do trùng khóa duy nhất (users.phone / users.email).

1.3. Quyết định Kiến trúc & Phân tích Đánh đổi (Architectural Decision & Trade-offs)

Để giải quyết triệt để cả ba vấn đề trên mà không phá vỡ cấu trúc dữ liệu SPAF v2.0-NOP hay 06 ngữ cảnh nghiệp vụ (CTX-01..06) đã đóng băng, kiến trúc NOP được điều chỉnh theo mô hình 'Xác thực Sau (Deferred Verification / PR3-Gate) kết hợp Phân luồng 3 Nhánh Đầu vào & Single SPAF':

Lý do chọn Xác thực Sau (Deferred Verification) cho tài khoản mới: Việc yêu cầu người dùng hoàn thành chuỗi hỏi đáp Pre-NOP và khai báo nhân thân/tiền nhân trên FTBD trước khi chạm vào cơ sở dữ liệu đóng vai trò như một 'bộ lọc chi phí tự nhiên' (Human Proof-of-Work), loại bỏ phần lớn bot tự động giá rẻ. Dữ liệu trung gian chỉ nằm trên sessionStorage trình duyệt và chỉ được ghi xuống DB sau khi vượt qua chốt chống bot PR3-Gate.

Đánh đổi chấp nhận được (Trade-off) & Biện pháp bù đắp: Đánh đổi duy nhất của mô hình Xác thực Sau là người dùng tạo tài khoản mới không thể lưu bản nháp lên máy chủ để đổi sang thiết bị khác giữa chừng khi chưa xác thực. Hệ thống bù đắp bằng cách tự động lưu tạm vào sessionStorage (chống mất dữ liệu khi tải lại trang) và hiển thị giải thích tiếng Việt đời thường (>= 17px) ngay dưới nút 'Lưu tạm lên máy chủ' đang khóa.

2. Mô hình Phân luồng 3 Nhánh Đầu vào (3-Branch Entry Architecture)

Từ bối cảnh trên, toàn bộ người dùng tham gia luồng New Onboarding Process (NOP) được phân định rành mạch theo 03 nhánh đầu vào:

| Nhánh Đầu vào | Bối cảnh & Nhận diện Người dùng | Quy tắc Xác thực, Lưu nháp & Ghi Cơ sở Dữ liệu |
| --- | --- | --- |
| Nhánh (a): EEU đã Login qua /auth -> Default Tenant -> Mở NOP từ HeaderSwitcher | Người dùng đã đăng nhập thành công tại /auth, đang ở trong Default Tenant và chủ động chọn tham gia NOP (Khai hộ CTX-03, Xin vào họ khác CTX-04, hoặc Lập dòng họ mới CTX-05 dùng chung tài khoản). | • Đã xác thực danh tính: Có sẵn JWT, user_id và danh sách availableClans. • Mở khóa ngay nút 'Lưu tạm lên máy chủ' trên FTBD (kèm Optimistic Lock 409). • Miễn xác thực lại ở PR3-Gate: Bỏ qua hoàn toàn bước nhập mật khẩu, OTP và Turnstile tạo tài khoản ở bước cuối. |
| Nhánh (b): Bấm 'Đăng ký ngay' tại /auth -> Nhận diện là EEU muốn dùng chung Account/Pwd | Người dùng chưa đăng nhập, bấm 'Đăng ký ngay' trên trang Login, nhưng trong bước hỏi đáp Pre-NOP Triage xác nhận đã có tài khoản thành viên và muốn dùng chung tài khoản/mật khẩu đó cho dòng họ mới. | • Ngăn xung đột khóa duy nhất (users.phone / users.email) ở bước cuối. • Lưu tạm lựa chọn Pre-NOP vào sessionStorage và hiển thị thông báo mời quay về trang Đăng nhập (/auth). • Sau khi đăng nhập thành công, hệ thống tự động đưa người dùng quay lại NOP theo đúng Nhánh (a) và miễn xác thực sau. |
| Nhánh (c): Bấm 'Đăng ký ngay' tại /auth -> Tạo Account/Pwd mới (hoặc chưa có tài khoản) | Người dùng chưa có tài khoản (hoặc muốn lập một tài khoản/mật khẩu độc lập mới hoàn toàn) — vận hành đồng nhất 100% với luồng Guest (Xác thực sau). | • Phiên cục bộ (Local-Only): Đi thẳng vào Pre-NOP & FTBD, chỉ lưu dữ liệu trên sessionStorage, chưa ghi DB. • Khóa nút 'Lưu tạm lên máy chủ' trên FTBD. • Chốt PR3-Gate cuối cùng: Bắt buộc vượt qua Anti-Bot LP (Turnstile + hp_field) + đặt mật khẩu mới + Single SPAF Guard (INV-NOP-06) trước khi ghi DB. |

3. Bảng Ánh xạ Điều chỉnh So với Tài liệu Gốc v3.1.0

| Mã Điều chỉnh | Tài liệu & Chỉ mục Gốc | Quy định Gốc (v3.1.0-FROZEN) | Quy định Điều chỉnh (NOP-AMEND-001 v3.1.3) |
| --- | --- | --- | --- |
| DELTA-01 (Phân luồng 3 nhánh LP -> PR2) | NOP-BPA-001 v3.1.0 Mục 2 (Pha LP & Pha PR1) | Bấm 'Đăng ký ngay' ở LP chuyển sang PR1 để tạo tài khoản + Turnstile + Anti-Bot LP rồi mới mở PR2. | • Nhánh (a): EEU vào từ HeaderSwitcher -> mở thẳng Pre-NOP với trạng thái đã xác thực. • Nhánh (b)/(c): Bấm 'Đăng ký ngay' ở LP -> mở Pre-NOP ở chế độ Phiên cục bộ. Nếu Pre-NOP nhận diện là EEU muốn dùng chung account/pwd (Nhánh b) -> điều hướng quay về /auth Login; nếu dùng account/pwd mới (Nhánh c) -> đi tiếp sang FTBD cục bộ. |
| DELTA-02 (Cơ chế Lưu nháp & Khóa ghi DB) | NOP-DA-001 v3.1.0 Mục 2 (Form Lifecycle & Draft API) | Cho phép gọi POST /api/auth/register-draft để ghi bản ghi DRAFT vào onboarding_cases ngay trong quá trình điền FTBD. | • Nhánh (a) & CTX-06 (NEEDS_REVISION): Mở khóa nút 'Lưu tạm tiến độ khai báo' lên DB ngay trên FTBD. • Nhánh (c) chưa xác thực: Chỉ lưu trên sessionStorage trình duyệt; khóa (disabled + giải thích >= 17px) nút 'Lưu tạm lên máy chủ' cho tới khi vượt qua PR3-Gate. |
| DELTA-03 (Chốt PR3-Gate vs Miễn xác thực EEU) | NOP-BPA-001 Mục 2 & NOP-UXD-001 Mục 1 | Không phân tách trạng thái xác thực cuối giữa khách mới và thành viên đã đăng nhập tại PR3. | Tại màn hình Rà soát PR3 (NopReviewSubmitStep.jsx): • Nhánh (c) Guest/Tài khoản mới: Hiển thị khối PR3-Gate (Tạo mật khẩu + Cloudflare Turnstile + Honeypot hp_field). • Nhánh (a) EEU đã Login: Ẩn hoàn toàn khối mật khẩu/OTP/Turnstile tạo tài khoản, hiển thị thẻ xanh xác nhận 'Miễn xác thực lại danh tính & bỏ qua tạo mật khẩu/OTP'. |
| DELTA-04 (Phòng thủ Kép Single SPAF) | NOP-BPA-001 Mục 1 (INV-NOP-06) & NOP-DA-001 Mục 0 | Single Active Case Guard kiểm tra tối đa 1 hồ sơ chưa duyệt khi tạo draft hoặc submit. | Áp dụng đồng nhất cho cả Nhánh (a) và Nhánh (c) ngay tại tầng ghi DB: mỗi định danh (user_id / phone / email) chỉ được phép có tối đa 01 hồ sơ thuộc 5 trạng thái chưa duyệt (HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED). |

4. Kiến trúc Phòng thủ Đa tầng (Defense-in-Depth Architecture)

| Tầng Kiểm soát | Cơ chế Kỹ thuật & Ràng buộc Nghiệp vụ |
| --- | --- |
| Tầng 1: Nhận diện Sớm Định danh (Pre-NOP Triage Gate) | • Ngay đầu Pre-NOP Triage, bổ sung câu hỏi nhận diện tài khoản hiện có (khi người dùng chưa đăng nhập). • Nếu người dùng xác nhận đã là thành viên (EEU) và muốn dùng chung tài khoản/mật khẩu hiện tại (Nhánh b): hệ thống lưu tiến độ Pre-NOP vào sessionStorage và điều hướng về /auth?redirect=/onboarding/nop để đăng nhập chính chủ. • Triệt tiêu hoàn toàn tình trạng người dùng nhập liệu xong 4 mục FTBD mới phát hiện SĐT/Email đã thuộc về một tài khoản EEU. |
| Tầng 2: Cách ly Cục bộ & Chốt PR3-Gate (Dành cho Nhánh c — Tài khoản mới) | • Trong suốt quá trình điền Pre-NOP & FTBD, dữ liệu của Nhánh (c) chỉ nằm trên sessionStorage, không phát sinh bản ghi rác trong users hay onboarding_cases. • Tại màn hình PR3 (NopReviewSubmitStep.jsx), kích hoạt trọn bộ 05 lớp bảo vệ kế thừa từ cổng LP: (1) Cloudflare Turnstile Fail-Closed, (2) Honeypot hp_field, (3) Minimum Dwell Time Check, (4) Chuẩn hóa định danh +84/Email, (5) Tạo mật khẩu tài khoản mới. |
| Tầng 3: Khóa Cứng Single SPAF (INV-NOP-06 Backend Guard) | • Ngay tại thời điểm chuẩn bị ghi bản ghi vào bảng onboarding_cases (dù từ Nhánh a EEU hay Nhánh c sau PR3-Gate), nopStateMachine.service.js thực thi kiểm tra nguyên tử Single Active Case Guard. • Chặn cứng nếu đã tồn tại 01 hồ sơ thuộc ['DRAFT', 'SUBMITTED', 'UNDER_REVIEW', 'NEEDS_REVISION', 'DISPUTED'] (HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED). |

5. Đặc tả Triển khai & Bộ Tiêu chí Nghiệm thu (UAT)

5.1. Yêu cầu Cập nhật trên Frontend & Backend

PreNopTriageWizard.jsx (Nhận diện Nhánh b): Khi !state.isAuthenticatedEeu, hiển thị bước xác nhận tư cách tài khoản: (1) 'Tôi chưa có tài khoản hoặc muốn tạo tài khoản/mật khẩu mới' -> đi tiếp theo Nhánh (c); (2) 'Tôi đã có tài khoản thành viên (EEU) và muốn dùng chung tài khoản đó' -> lưu sessionStorage và hiển thị nút 'Quay về trang Đăng nhập (/auth)' để chuyển sang Nhánh (a).

FtbdAccordionBoard.jsx (Trạng thái Lưu nháp): Mở khóa nút 'Lưu tạm tiến độ khai báo lên máy chủ' đối với Nhánh (a) (EEU đã đăng nhập) và CTX-06 (NEEDS_REVISION); khóa (disabled + giải thích >= 17px) đối với Nhánh (c) chưa vượt qua PR3-Gate.

NopReviewSubmitStep.jsx (Phân nhánh PR3): Nếu state.isAuthenticatedEeu === true (Nhánh a): ẩn khung mật khẩu/Turnstile tạo tài khoản, hiển thị thẻ xanh xác nhận miễn xác thực lại. Nếu state.isAuthenticatedEeu === false (Nhánh c): hiển thị khung Tạo mật khẩu + CaptchaAttentionField + hp_field.

auth.service.js & nopStateMachine.service.js (Backend Guard): Bắt buộc xác minh Turnstile + hp_field rỗng + Rate-Limiter trước khi ghi users / onboarding_cases; thực thi khóa cứng Single SPAF (INV-NOP-06) cho mọi định danh.

5.2. Bảng Tiêu chí Nghiệm thu Kiểm thử (UAT Acceptance Criteria)

| Mã Kiểm thử | Kịch bản Kiểm thử (Test Scenario) | Kết quả Mong đợi (Expected Result) |
| --- | --- | --- |
| AC-AMEND-01 | Nhánh (a): EEU đã Login vào Default Tenant -> bấm NOP từ HeaderSwitcher | Mở thẳng Pre-NOP với trạng thái đã xác thực; mở khóa nút 'Lưu tạm lên máy chủ' trên FTBD; tại PR3 hiển thị thẻ xanh miễn nhập lại mật khẩu/OTP/Turnstile. |
| AC-AMEND-02 | Nhánh (b): User bấm 'Đăng ký ngay' tại /auth -> chọn đã là EEU & muốn dùng chung account/pwd | Hệ thống lưu trạng thái vào sessionStorage, hiển thị hướng dẫn >= 17px và điều hướng về /auth Login; sau khi Login quay lại NOP theo đúng Nhánh (a). |
| AC-AMEND-03 | Nhánh (c): User bấm 'Đăng ký ngay' tại /auth -> chọn tạo account/pwd mới | Dữ liệu chỉ lưu trên sessionStorage, không ghi DB, khóa nút 'Lưu tạm lên máy chủ' trên FTBD; tại PR3 bắt buộc vượt Turnstile + hp_field + đặt mật khẩu trước khi ghi DB. |
| AC-AMEND-04 | Bot gửi POST /api/auth/register thiếu Turnstile hoặc điền vào hp_field | Backend từ chối ngay (HTTP 400/403), không phát sinh bản ghi mới trong users hoặc onboarding_cases. |
| AC-AMEND-05 | Bất kỳ định danh nào (Nhánh a hoặc Nhánh c) đã có 01 hồ sơ chưa duyệt mà tạo thêm hồ sơ thứ 2 | Single SPAF Guard (INV-NOP-06) chặn cứng tại tầng Service & DB và trả về HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED. |
