| TÀI LIỆU ĐẶC TẢ KIẾN TRÚC QUY TRÌNH NGHIỆP VỤ (FINAL FROZEN BASELINE) NOP-BPA-001: KIẾN TRÚC NGHIỆP VỤ TIẾN TRÌNH GIA NHẬP MỚI (v3.1.0) Hợp nhất LP + PR1–PR4 • Pre-NOP Triage (Câu 0 -> Câu n) & Flow to be done (FTBD) Single Active Case Rule (Tối đa 1 hồ sơ chưa duyệt) • EEU Proxy Guard • Điểm neo ANC-0..4 |
| --- |

MỤC 0. KIỂM SOÁT TÀI LIỆU & HỢP NHẤT KIẾN TRÚC CUỐI CÙNG

| Thuộc tính | Thông tin Đặc tả Chính thức |
| --- | --- |
| Mã & Tên Tài liệu | NOP-BPA-001 — Business Process Architecture (Tiến trình Gia nhập Mới — NOP) |
| Phiên bản & Trạng thái | v3.1.0-FINAL-FROZEN (Đồng bộ hoàn toàn với NOP-UXD-001, NOP-DA-001, NOP-IP-001 v3.1.0) |
| Ngày đóng băng | 14/12/2026 |
| Cập nhật Chốt v3.1.0 | Siết chặt quy tắc chống Bot & rác (INV-NOP-06): Tại một thời điểm, mỗi định danh (cả Guest lẫn EEU) chỉ được phép có TỐI ĐA 1 HỒ SƠ CHƯA DUYỆT (DRAFT / SUBMITTED / UNDER_REVIEW / NEEDS_REVISION / DISPUTED) trên toàn hệ thống. Chỉ sau khi hồ sơ hiện tại kết thúc (APPROVED / SOFT_REJECTED / PERMANENT_REJECTED / CANCELLED) mới được phép khởi tạo hồ sơ tiếp theo. |

MỤC 1. NGUYÊN LÝ KIẾN TRÚC BẤT BIẾN (INV-NOP-01 ĐẾN INV-NOP-06)

INV-NOP-01 (Cổng LP Duy nhất & Phân lập Khai hộ EEU): Chỉ tồn tại một cổng LP (/auth) duy nhất. Nghiệp vụ Khai hộ (Proxy Register) chỉ mở cho EEU (Existing End-User đã gắn với ít nhất 1 member trong hệ thống); cấm tuyệt đối Guest vãng lai khai hộ.

INV-NOP-02 (Pre-NOP Triage -> FTBD): Mọi hành trình đăng ký/gia nhập mới đều đi qua chuỗi hỏi đáp đời thường Pre-NOP: Câu 0 (Nguồn biết tới hệ thống) -> Câu 1 (Mục đích; Khai hộ chỉ mở cho EEU) -> Câu 2 (Quan hệ dòng họ: Nội/Ngoại/Vợ-Chồng/Con Dâu-Rể) -> Câu 3 (Hiện trạng trên cây) -> Câu n (Cam kết Quy chế hệ thống vô điều kiện) để sinh ra danh sách việc FTBD tương ứng.

INV-NOP-03 (Bất biến Trạng thái Bảng Chính thức): Hồ sơ NOP lưu trọn vẹn dưới dạng SPAF v2.0-NOP trong onboarding_cases; tuyệt đối không sinh bản ghi DU_BI trong bảng members hay gắn chi tạm vào branches trước khi Clan Admin bấm APPROVE.

INV-NOP-04 (Bảo toàn Dữ liệu Người đã khuất / Chưa có tài khoản): Cho phép neo và khai báo tiền nhân/hôn phối (Cha, Mẹ, Ông, Bà, Vợ / Chồng) kể cả khi người đó đã khuất hoặc chưa có tài khoản đăng nhập.

INV-NOP-05 (Ràng buộc Kép CLAN_SETUP): Người sáng lập dòng họ mới (CLAN_SETUP / CTX-05) mặc định là CLAN_ADMIN đầu tiên và bắt buộc cung cấp, xác thực đồng thời cả Số điện thoại VÀ Email.

INV-NOP-06 (Single Active Case Rule & Thoát Tranh chấp DISPUTED): Tại một thời điểm, mỗi Guest hoặc EEU chỉ được phép có duy nhất 01 hồ sơ chưa duyệt (DRAFT / SUBMITTED / UNDER_REVIEW / NEEDS_REVISION / DISPUTED) trên toàn hệ thống (HTTP 429 ACTIVE_CASE_LIMIT_EXCEEDED). Khi >= 2 hồ sơ cùng Claim/Neo một nút trên cây, hồ sơ vào DISPUTED và chỉ Clan Admin / System Admin được chọn 1 hồ sơ thắng (tự động SOFT_REJECT bên còn lại).

MỤC 2. CHUỖI QUY TRÌNH 4 PHA (PR1–PR4) & ĐIỂM NEO ANC-0..4

| Pha Quy trình | Tên & Phạm vi Nghiệp vụ | Đầu ra & Điều kiện Chuyển pha |
| --- | --- | --- |
| LP (/auth) | Cổng Xác thực Hợp nhất (Identifier quốc tế +84 + Mật khẩu + Turnstile tích xanh). | • Đăng nhập đúng -> Vào hệ thống (hoặc điều hướng thẳng 1-1 vào hồ sơ chưa duyệt duy nhất nếu HTTP 423). • Bấm 'Đăng ký ngay' -> Chuyển sang PR1 kèm Identifier đã nhập. |
| PR1 | Đăng ký Tài khoản (Kế thừa Identifier + Mật khẩu + Nhắc lại MK + Turnstile + Anti-Bot LP). Bỏ qua nếu đã đăng nhập. | • Tạo tài khoản mới và mở thẳng Pre-NOP mà không bắt đăng nhập lại qua LP. |
| PR2 (Pre-NOP -> FTBD) | • Pre-NOP: Câu 0 -> Câu 1 [EEU Guard] -> Câu 2 [Quan hệ dòng họ] -> Câu 3 -> Câu n [Cam kết Quy chế hệ thống]. • FTBD: Sinh danh sách công việc hàng dọc mở rộng tại chỗ (Vertical Row Accordion) và nhập liệu bằng Form Atomic (tái sử dụng SAMF). | • Hoàn thành 100% các mục công việc bắt buộc trong FTBD (nếu chọn ANC-0 thì bắt buộc có Người giới thiệu). |
| PR3 & PR4 | • PR3: Rà soát toàn bộ kết quả PR2 (kèm Diff Highlight nếu sửa bổ sung & Read-Back TTS). • PR4: Thông báo kết quả gửi hồ sơ (SUBMITTED Chờ duyệt / DISPUTED Đối soát / APPROVED Vào MFO Sandbox). | • Khóa hồ sơ ở trạng thái SUBMITTED (hoặc DISPUTED) và gửi thông báo cho Ban Quản trị dòng họ. |

| Cấp Điểm neo | Ý nghĩa & Quan hệ Dòng họ | Trạng thái Sau APPROVE | Hành động Tiếp theo tại MFO |
| --- | --- | --- | --- |
| ANC-0 (UNANCHORED_5L) | Chưa tìm thấy người thân trên cây (Bắt buộc Referrer). | user_member_links = DRAFT (Sandbox); approved_ep_member_id = null. | Dựng cụm gia đình độc lập tối đa 5 đời bằng MFO_BOOTSTRAP_SEED. |
| ANC-1 (SELF_ANCHOR) | Tự nhận hồ sơ của chính mình có sẵn trên cây (CTX-02). | user_member_links = DA_DUYET; approved_ep_member_id = target_member_id. | Vào thẳng cây chính thức (kèm tờ trình PROFILE_CORRECTION nếu có Diff cấu trúc). |
| ANC-2 (SPOUSE_ANCHOR) | Nối qua Vợ hoặc Chồng đã có trên cây (Bên Vợ/Chồng). | user_member_links = DRAFT; approved_ep_member_id = spouse_member_id. | MFO gợi ý nối quan hệ hôn nhân (marriages) với spouse_member_id. |
| ANC-3 (PARENT_ANCHOR) | Nối dưới Cha hoặc Mẹ đã có trên cây (Bên Nội / Ngoại). | user_member_links = DRAFT; approved_ep_member_id = parent_member_id. | MFO gợi ý nối quan hệ huyết thống dưới parent_member_id. |
| ANC-4 (ANCESTOR_ANCHOR) | Nối qua Ông hoặc Bà đời trên đã có trên cây. | user_member_links = DRAFT; approved_ep_member_id = ancestor_member_id. | MFO dùng SPF Cha/Mẹ trong seed làm nút cầu nối trung gian. |
