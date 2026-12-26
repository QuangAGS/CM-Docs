HỆ THỐNG GIA PHẢ SỐ TRỰC TUYẾN — MYCLAN.COM.VN

MÃ TÀI LIỆU: NOP-AMEND-001  |  PHIÊN BẢN: v3.1.1-AMENDED

PHỤ LỤC ĐIỀU CHỈNH KIẾN TRÚC & QUY TRÌNH NEW ONBOARDING PROCESS (NOP)

Cơ chế Xác thực Sau (Deferred Verification / PR3-Gate), Khóa Ghi Cơ sở Dữ liệu Trước Xác thực, Hàng rào Chống Bot Kế thừa từ Cổng LP và Phòng thủ Đa tầng Single SPAF (INV-NOP-06)

| PHẠM VI HIỆU LỰC & QUY TẮC QUẢN TRỊ CẤU HÌNH (BASELINE GOVERNANCE) • Văn bản này là Phụ lục điều chỉnh chính thức (Amendment) bổ sung cho bộ 04 tài liệu đóng băng v3.1.0-FINAL-FROZEN: NOP-DA-001, NOP-UXD-001, NOP-BPA-001 và Interactive Wireframe Prototype v2.2. • Nguyên tắc bất biến: Toàn bộ mô hình dữ liệu SPAF v2.0-NOP, 06 ngữ cảnh nghiệp vụ (CTX-01..06), 05 cấp điểm neo (ANC-0..4 / ANC-ROOT), chuẩn giao diện Elder-First (>= 17px) và các nguyên lý INV-NOP-01..06 được bảo toàn nguyên vẹn. • Thay đổi trọng tâm: Dời chốt xác thực chống bot & khởi tạo bản ghi DB (users, onboarding_cases) từ pha PR1 sang chốt PR3-Gate nhằm chống tạo tài khoản/hồ sơ rác tự động và tối ưu trải nghiệm cho người cao tuổi. |
| --- |

| Thuộc tính Quản trị Tài liệu | Giá trị Đặc tả Chi tiết |
| --- | --- |
| Mã định danh tài liệu | NOP-AMEND-001 (Amendment to NOP v3.1.0-FINAL-FROZEN) |
| Phiên bản & Trạng thái | v3.1.1-AMENDED — Phê duyệt Áp dụng (Approved for Implementation) |
| Ngày ban hành | 14/12/2026 (Múi giờ chuẩn Asia/Ho_Chi_Minh +07:00) |
| Tài liệu gốc chịu tác động | 1. NOP-BPA-001 v3.1.0 (Mục 0, Mục 1, Mục 2) 2. NOP-DA-001 v3.1.0 (Mục 0, Mục 1, Mục 2) 3. NOP-UXD-001 v3.1.0 (Mục 0, Mục 1) & Prototype v2.2 |
| Tiêu chuẩn tuân thủ | ISO/IEC/IEEE 29148:2018 (Requirements Engineering), WCAG 2.1 AA Elder-First, QX Guard (Q1–Q4) |
| Phân hệ mã nguồn áp dụng | Backend: gia-pha-backend/src/modules/{auth,onboarding,public} Frontend: FrontEnd/gia-pha-frontend/src/features/nop-onboarding |

1. Bối cảnh, Mục tiêu & Cơ sở Kỹ thuật Điều chỉnh

1.1. Bối cảnh vận hành thực tế (Smoke-Bug2 Analysis)

Trong thiết kế gốc NOP-BPA-001 v3.1.0 (Mục 2), luồng đăng ký mới đi theo trình tự tuần tự: Cổng LP (/auth) -> Pha PR1 (Tạo tài khoản + Mật khẩu + Turnstile + Anti-Bot LP) -> Pha PR2 (Pre-NOP Triage & FTBD) -> Pha PR3 (Rà soát) -> Pha PR4 (Kết quả). Tuy nhiên, qua kiểm thử vận hành thực tế (Smoke-Bug2) với đối tượng người dùng chính là người cao tuổi và các kịch bản tấn công tự động (automated bot attacks), hai vấn đề cốt lõi được xác định:

Rủi ro bơm rác tài khoản & cạn kiệt hạn mức OTP tại cửa ngõ PR1: Nếu cho phép tạo bản ghi tài khoản (users) và khởi tạo bản ghi hồ sơ nháp trên cơ sở dữ liệu (onboarding_cases) ngay tại đầu vào trước khi người dùng hoàn tất khai báo nghiệp vụ, tác nhân tự động (bot) có thể gửi yêu cầu hàng loạt với chi phí thấp để tạo tài khoản rỗng hoặc làm phình bảng onboarding_cases.

Rào cản tâm lý đối với người cao tuổi (Drop-off Rate): Khi người cao tuổi bấm nút 'Đăng ký ngay' trên /auth, việc chặn ngay bằng biểu mẫu tạo mật khẩu và xác minh kỹ thuật trước khi giải đáp nhu cầu gia phả làm tăng tỷ lệ bỏ cuộc ngay ở màn hình đầu tiên.

1.2. Mục tiêu của Phụ lục NOP-AMEND-001

Mục tiêu 1 — Áp dụng mô hình Xác thực Sau (Deferred Verification / PR3-Gate): Cho phép người dùng đi thẳng từ nút 'Đăng ký ngay' (/auth) vào Pre-NOP Triage và FTBD ở chế độ Phiên cục bộ (Local-Only Session) để nhập liệu tự nhiên, sau đó dời toàn bộ hàng rào xác thực chống bot và thiết lập tài khoản sang chốt PR3-Gate ngay trước thời điểm ghi dữ liệu xuống cơ sở dữ liệu.

Mục tiêu 2 — Triệt tiêu 100% dữ liệu rác trên onboarding_cases: Nghiêm cấm ghi bất kỳ bản ghi DRAFT hay SUBMITTED nào vào bảng onboarding_cases khi phiên làm việc chưa vượt qua chốt xác thực PR3-Gate; vô hiệu hóa (disable) nút 'Lưu tạm tiến độ khai báo' trên máy chủ cho tới khi xác thực hoàn tất.

Mục tiêu 3 — Kết hợp Phòng thủ Đa tầng (LP Anti-Bot + Single SPAF INV-NOP-06): Tái sử dụng nguyên bản bộ công cụ chống bot đã kiểm chứng tại cổng LP (/auth) (Cloudflare Turnstile, Honeypot hp_field, Rate-Limiter nguyên tử) kết hợp với cơ chế khóa cứng Single SPAF (mỗi định danh chỉ được phép có tối đa 01 hồ sơ chưa duyệt tại một thời điểm).

2. Bảng Ánh xạ Điều chỉnh So với Tài liệu Gốc v3.1.0

Bảng dưới đây xác định chính xác từng điều khoản trong bộ 04 tài liệu v3.1.0-FINAL-FROZEN được sửa đổi, bổ sung hoặc thay thế bởi NOP-AMEND-001:

| Mã Điều chỉnh | Tài liệu & Chỉ mục Gốc | Quy định Gốc (v3.1.0-FROZEN) | Quy định Điều chỉnh (NOP-AMEND-001 v3.1.1) |
| --- | --- | --- | --- |
| DELTA-01 (Luồng chuyển tiếp LP -> PR2) | NOP-BPA-001 v3.1.0 Mục 2 (Pha LP & Pha PR1) | Bấm 'Đăng ký ngay' ở LP chuyển sang PR1 để tạo tài khoản + Turnstile + Anti-Bot LP rồi mới mở PR2. | Bấm 'Đăng ký ngay' ở LP mở thẳng PR2 (Pre-NOP Triage) ở chế độ Phiên cục bộ (Local-Only Session). Pha PR1 được sáp nhập thành chốt PR3-Gate ở cuối giai đoạn nhập liệu. |
| DELTA-02 (Cơ chế Lưu nháp & Khóa ghi DB) | NOP-DA-001 v3.1.0 Mục 2 (Form Lifecycle & Draft API) | Cho phép gọi POST /api/auth/register-draft để ghi bản ghi DRAFT vào onboarding_cases ngay trong quá trình điền FTBD. | Toàn bộ dữ liệu Pre-NOP và FTBD của phiên chưa xác thực chỉ lưu tạm trên sessionStorage trình duyệt. Nút 'Lưu tạm tiến độ khai báo' bị khóa (disabled + giải thích >= 17px) và không gọi API ghi DB cho tới khi vượt qua PR3-Gate. |
| DELTA-03 (Chốt Chống Bot PR3-Gate) | NOP-BPA-001 Mục 2 & NOP-UXD-001 Mục 1 | Không đặt widget Turnstile hay trường bẫy chống bot tại màn hình Rà soát PR3. | Tại màn hình PR3 (NopReviewSubmitStep.jsx), tích hợp đầy đủ bộ Anti-Bot của cổng LP: Cloudflare Turnstile (CaptchaAttentionField + useCaptchaZone), Honeypot (hp_field), kiểm tra thời gian tương tác tối thiểu và thiết lập mật khẩu (nếu chưa có tài khoản). |
| DELTA-04 (Phòng thủ Kép Single SPAF) | NOP-BPA-001 Mục 1 (INV-NOP-06) & NOP-DA-001 Mục 0 | Single Active Case Guard kiểm tra tối đa 1 hồ sơ chưa duyệt khi tạo draft hoặc submit. | Duy trì khóa cứng Single SPAF (INV-NOP-06) ngay sau khi PR3-Gate hợp lệ: chỉ cho phép ghi 01 bản ghi onboarding_cases duy nhất cho mỗi định danh (phone/email/user_id) thuộc 5 trạng thái chưa duyệt (HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED). |

3. Kiến trúc Phòng thủ Đa tầng (Defense-in-Depth Architecture)

Để đảm bảo hệ thống vừa thân thiện tuyệt đối với người cao tuổi, vừa miễn nhiễm với các cuộc tấn công tự động (bot flooding, credential stuffing, spam hồ sơ), kiến trúc NOP v3.1.1 tổ chức thành 03 tầng phòng thủ nối tiếp:

| Tầng Phòng thủ | Cơ chế Kỹ thuật & Ràng buộc Nghiệp vụ Bắt buộc |
| --- | --- |
| Tầng 1: Cách ly Dữ liệu Cục bộ (Pre-NOP & FTBD) | • Không ghi DB: Mọi thao tác chọn ngữ cảnh (CTX-01..06) và điền biểu mẫu SPAF v2.0-NOP chỉ lưu trên RAM / sessionStorage của trình duyệt. • Bảo vệ tra cứu công khai (NFR-02): Các API tìm dòng họ (/public/tenants/search) và tìm thành viên (/claim-search) được bảo vệ bởi Rate-Limiter Redis Lua nguyên tử (logicRateLimiter.service.js) kết hợp Turnstile Fail-Closed (useTurnstileFailClosed.js). • Nút 'Lưu tạm tiến độ khai báo' hiển thị ở trạng thái khóa (disabled) kèm thông báo tiếng Việt tự nhiên (>= 17px) giải thích cần hoàn tất xác thực ở bước cuối trước khi lưu lên máy chủ. |
| Tầng 2: Chốt Xác thực Anti-Bot PR3-Gate (Tái sử dụng chuẩn LP /auth) | Khi người dùng hoàn tất rà soát thông tin ở PR3 và thực hiện xác nhận, hệ thống kích hoạt trọn bộ 05 lớp bảo vệ của cổng LP: 1. Cloudflare Turnstile (CaptchaAttentionField + useCaptchaZone): Bắt buộc mã xác thực hợp lệ từ Cloudflare (chế độ Fail-Closed). 2. Honeypot Trap (hp_field): Trường ẩn trên DOM; nếu có giá trị bất kỳ, máy chủ lập tức từ chối yêu cầu. 3. Minimum Dwell Time Check: Kiểm tra thời gian tối thiểu từ lúc mở phiên NOP đến lúc gửi nhằm loại bỏ script tự động điền form siêu tốc. 4. Chuẩn hóa Định danh Quốc tế (+84 / Email) & Kiểm tra Sớm Trùng lặp: Đối chiếu định danh với bảng users và onboarding_cases. 5. Thiết lập Mật khẩu Tài khoản (nếu chưa đăng nhập EEU): Tạo đồng thời tài khoản users (trạng thái chờ duyệt) và liên kết 1-1 với hồ sơ. |
| Tầng 3: Khóa Cứng Single SPAF (INV-NOP-06 Backend Guard) | Ngay tại thời điểm PR3-Gate được thông qua và chuẩn bị ghi dữ liệu xuống cơ sở dữ liệu: • nopStateMachine.service.js thực thi truy vấn nguyên tử kiểm tra bảng onboarding_cases theo định danh chuẩn hóa (phone, email, user_id). • Nếu đã tồn tại bất kỳ bản ghi nào thuộc nhóm trạng thái chưa kết thúc ['DRAFT', 'SUBMITTED', 'UNDER_REVIEW', 'NEEDS_REVISION', 'DISPUTED'], hệ thống chặn cứng giao dịch và trả về HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED kèm active_case_id. • Kết quả: Một bot (hoặc người dùng) không bao giờ có thể tạo bản ghi thứ hai trong onboarding_cases khi hồ sơ đầu tiên chưa được Ban Quản trị dòng họ xử lý xong. |

| TRƯỜNG HỢP NGOẠI LỆ ĐƯỢC PHÉP MỞ KHÓA LƯU NHÁP SỚM (AUTHENTICATED EEU & NEEDS_REVISION) • Đối với người dùng đã đăng nhập sẵn bằng tài khoản thành viên hợp lệ (EEU — áp dụng cho CTX-03 Khai hộ và CTX-04 Xin gia nhập thêm dòng họ khác) hoặc hồ sơ đang mở lại để bổ sung theo bút phê của Ban Quản trị (CTX-06 / HTTP 423 NEEDS_REVISION): • Phiên làm việc đã được xác thực danh tính và có sẵn draftToken / caseId hợp lệ trên máy chủ; do đó nút 'Lưu tạm tiến độ khai báo' được mở khóa (enabled) ngay trên FTBD và tuân thủ cơ chế Optimistic Locking (HTTP 409 DRAFT_VERSION_CONFLICT + force_overwrite). |
| --- |

4. Chuỗi Quy trình Nghiệp vụ Điều chỉnh (Updated Process Flow)

| Giai đoạn Quy trình | Diễn biến Nghiệp vụ & Kiểm soát An ninh | Trạng thái Dữ liệu & DB |
| --- | --- | --- |
| Pha 1: LP (/auth) Cổng Khởi đầu | Người dùng bấm 'Đăng ký ngay' trên /auth -> Điều hướng thẳng tới /onboarding/nop ở chế độ Phiên cục bộ (Local-Only Session). Chưa ghi DB. | Trạng thái phiên cục bộ khởi tạo (stage = 'TRIAGE', draftToken = null). |
| Pha 2A: Pre-NOP Triage (Câu 0 -> Câu n) | Thực hiện tuần tự Câu 0 (Kênh biết tới hệ thống) -> Câu 1 (Mục đích + EEU Guard) -> Câu 2 (Quan hệ họ tộc) -> Câu 3 (Hiện trạng trên cây, bỏ qua khi setup/proxy) -> Câu n (Checkbox cam kết Quy chế 34px). | Xác định chính xác ngữ cảnh CTX-01..06 & cấp điểm neo ANC-0..4 / ANC-ROOT. |
| Pha 2B: FTBD Accordion (6 Ngữ cảnh CTX-01..06) | Hiển thị danh sách mục công việc xếp dọc theo từng ngữ cảnh (Chọn dòng họ, Tìm hồ sơ sẵn CTX-02 + 3 câu hỏi gia mật, Nhân thân SPF, Tiền nhân, Người giới thiệu bắt buộc khi ANC-0). Dữ liệu tự động lưu tạm vào sessionStorage. Nút 'Lưu tạm lên máy chủ' khóa (disabled) với khách chưa xác thực. | Hoàn thiện gói dữ liệu chuẩn SPAF v2.0-NOP trên bộ nhớ phiên. |
| Pha 3: Rà soát (PR3) & Chốt PR3-Gate | Người dùng nghe lại nội dung đã nhập (Read-Back TTS), hoàn thành xác thực chống bot chuẩn LP (Turnstile tích xanh + hp_field) và nhập mật khẩu tạo tài khoản (nếu chưa có tài khoản). | Xác thực hợp lệ -> Kiểm tra Single SPAF (INV-NOP-06) -> Ghi DB. |
| Pha 4: Tiếp nhận (PR4) & Hàng đợi Thẩm định | Hệ thống tạo bản ghi onboarding_cases ở trạng thái SUBMITTED (hoặc DISPUTED nếu trùng claim), gửi thông báo cho Ban Quản trị dòng họ và hiển thị màn hình xác nhận hoàn tất. | Hồ sơ chính thức nằm trong hàng đợi thẩm định của dòng họ. |

5. Đặc tả Kỹ thuật Triển khai & Tiêu chí Nghiệm thu

5.1. Yêu cầu sửa đổi trên Frontend (gia-pha-frontend)

useNopDraft.js & nopOnboardingStore.js: Bổ sung đồng bộ hóa trạng thái chưa xác thực vào sessionStorage (khóa key 'nop_local_draft_v31') để người cao tuổi không bị mất dữ liệu nếu vô tình tải lại trình duyệt; tự động xóa sessionStorage ngay sau khi nộp hồ sơ thành công.

FtbdAccordionBoard.jsx: Khóa (disabled) nút 'Lưu tạm tiến độ khai báo' khi !state.isAuthenticatedEeu && !state.draftToken; hiển thị giải thích cỡ chữ >= 17px: 'Chức năng lưu bản nháp lên máy chủ sẽ mở sau khi Bác hoàn tất bước xác nhận bảo mật ở màn hình tiếp theo. Dữ liệu hiện tại đã được giữ tạm trên trình duyệt.'

NopReviewSubmitStep.jsx (PR3-Gate): Tích hợp trực tiếp CaptchaAttentionField, useCaptchaZone và trường ẩn hp_field (tái sử dụng từ features/elder-doctrine và shared/hooks); bổ sung ô nhập Mật khẩu & Nhắc lại Mật khẩu (cỡ chữ >= 17px, chiều cao >= 54px) khi người dùng chưa đăng nhập EEU; khóa nút 'Xác nhận & Gửi hồ sơ duyệt' cho tới khi Turnstile đạt trạng thái xác thực thành công.

5.2. Yêu cầu kiểm soát trên Backend (gia-pha-backend)

auth.routes.js & auth.service.js (POST /api/auth/register): Bắt buộc kiểm tra verifyTurnstileToken() + kiểm tra trường bẫy hp_field rỗng + Rate-Limiter trước khi thực hiện bất kỳ thao tác ghi nào vào users hoặc onboarding_cases.

nopStateMachine.service.js (Single Active Case Guard — INV-NOP-06): Thực thi kiểm tra Single SPAF cho mọi định danh (phone chuẩn hóa +84, email chữ thường, user_id). Nếu tồn tại hồ sơ thuộc 5 trạng thái chưa duyệt, trả về mã lỗi HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED.

5.3. Bảng Tiêu chí Nghiệm thu Kiểm thử (UAT Acceptance Criteria)

| Mã Kiểm thử | Kịch bản Kiểm thử (Test Scenario) | Kết quả Mong đợi (Expected Result) |
| --- | --- | --- |
| AC-AMEND-01 | Khách vãng lai bấm 'Đăng ký ngay' trên /auth và điền thông tin ở FTBD | Không có bản ghi nào được tạo trong bảng users hoặc onboarding_cases; nút 'Lưu tạm tiến độ khai báo' ở trạng thái disabled kèm giải thích >= 17px. |
| AC-AMEND-02 | Bot tự động gửi POST /api/auth/register thiếu Turnstile hoặc điền vào hp_field | Backend từ chối ngay lập tức (HTTP 400/403), không phát sinh bản ghi mới trong users hay onboarding_cases. |
| AC-AMEND-03 | Người dùng vượt qua PR3-Gate nhưng định danh đã có 01 hồ sơ DRAFT/SUBMITTED/UNDER_REVIEW/NEEDS_REVISION/DISPUTED | Single SPAF Guard chặn tạo hồ sơ thứ 2 và trả về HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED; FE hiển thị thông báo tiếng Việt đời thường >= 17px. |
| AC-AMEND-04 | Người cao tuổi hoàn thành PR3-Gate hợp lệ lần đầu tiên | Tạo đồng thời tài khoản users (chờ duyệt) và đúng 01 bản ghi onboarding_cases chuẩn SPAF v2.0-NOP; dọn sạch sessionStorage cục bộ. |
| AC-AMEND-05 | Thành viên EEU (CTX-03/04) hoặc hồ sơ NEEDS_REVISION (CTX-06) mở FTBD | Nút 'Lưu tạm tiến độ khai báo' được mở khóa (enabled) và lưu nháp thành công với kiểm soát phiên bản Optimistic Locking (HTTP 409). |
