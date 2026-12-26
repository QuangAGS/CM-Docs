| HỆ THỐNG GIA PHẢ SỐ TRỰC TUYẾN — MYCLAN.COM.VN MÃ TÀI LIỆU: NOP-AMEND-002   \|   PHIÊN BẢN: v3.1.4-AMENDED PHỤ LỤC ĐIỀU CHỈNH KIẾN TRÚC & QUY TRÌNH NEW ONBOARDING PROCESS (NOP) Context & Architectural Decision Record (ADR): Cấm Guest Truy vấn DB Thành viên (Zero Guest DB Enumeration — INV-NOP-07), Khai báo Định danh Điểm nối Bắt buộc Đủ 06 Trường Cốt lõi trên SPF, và Thẩm định Đối chiếu Song song Hai Cột (Double-Person Side-by-Side) tại /admin/approval |
| --- | --- |

| PHẠM VI HIỆU LỰC & QUY TẮC QUẢN TRỊ CẤU HÌNH (BASELINE GOVERNANCE) • Tính kế thừa & hiệu lực: Văn bản này là Phụ lục điều chỉnh chính thức (Amendment v3.1.4) nối tiếp NOP-AMEND-001 v3.1.3-AMENDED và bổ sung cho bộ 04 tài liệu đóng băng v3.1.0-FINAL-FROZEN: NOP-BPA-001, NOP-DA-001, NOP-UXD-001 và NOP-IP-001. • Nguyên tắc bất biến: Giữ nguyên kiến trúc 03 nhánh đầu vào & PR3-Gate (NOP-AMEND-001), cấu trúc SPAF v2.0-NOP, 06 ngữ cảnh nghiệp vụ (CTX-01..06), Single Active Case Rule (INV-NOP-06), chuẩn giao diện Elder-First (>= 17px, cấm Toast tự tắt) và QX Guard (Q1–Q4). • Trọng tâm điều chỉnh v3.1.4: Loại bỏ hoàn toàn bề mặt truy vấn DB thành viên của Guest ở các luồng khai báo điểm neo ANC-2/3/4 (INV-NOP-07); nâng chuẩn dữ liệu điểm neo trên SPF lên 06 nhóm trường bắt buộc (kèm trường Note); chuẩn hóa bàn thẩm định đối chiếu song song hai cột tại /admin/approval. |
| --- |

| Thuộc tính Quản trị Tài liệu | Giá trị Đặc tả Chi tiết |
| --- | --- |
| Mã định danh tài liệu | NOP-AMEND-002 (Amendment to NOP v3.1.0-FINAL-FROZEN & NOP-AMEND-001 v3.1.3) |
| Phiên bản & Trạng thái | v3.1.4-AMENDED — Phê duyệt Áp dụng (Approved for Implementation) |
| Ngày ban hành | 16/12/2026 (Múi giờ chuẩn Asia/Ho_Chi_Minh +07:00) |
| Lịch sử phiên bản | • v3.1.0 (14/12/2026): Đóng băng bộ đặc tả gốc NOP-BPA-001, NOP-DA-001, NOP-UXD-001, NOP-IP-001. • v3.1.3 (14/12/2026): Ban hành NOP-AMEND-001 (Mô hình 3 nhánh đầu vào, PR3-Gate, Khóa ghi DB & Single SPAF). • v3.1.4 (16/12/2026): Ban hành NOP-AMEND-002 (Zero Guest DB Enumeration INV-NOP-07, Bộ 06 trường bắt buộc điểm neo SPF + Note, Đối chiếu Song song Hai cột tại /admin/approval). |
| Tài liệu gốc chịu tác động | 1. NOP-BPA-001 v3.1.0 (Mục 1 INV-NOP-07, Mục 2 Bảng điểm neo ANC-0..4 & Quy trình Admin Approval) 2. NOP-DA-001 v3.1.0 (Mục 1 Schema SPF 12 trường, trường Note & anchor_spec) 3. NOP-UXD-001 v3.1.0 (Mục 1 Giao diện FTBD Mục III & Form Đối chiếu Hai cột /admin/approval) 4. NOP-IP-001 v3.1.0 (Mục 2 Ma trận UAT — Cập nhật UAT-05 & Bổ sung AC-AMEND-06..10) |
| Tiêu chuẩn tuân thủ | ISO/IEC/IEEE 29148:2018 (Requirements Engineering), ISO/IEC/IEEE 42010 & ADR, Zero Guest DB Enumeration (INV-NOP-07), WCAG 2.1 AA Elder-First, QX Guard (Q1–Q4) |

1. Context, Problem Statement & Architectural Rationale (Bối cảnh & Lý do Điều chỉnh)

1.1. Bối cảnh Hệ thống Gốc (As-Is Baseline v3.1.0)

Trong bộ tài liệu đóng băng v3.1.0-FINAL-FROZEN (NOP-BPA-001 Mục 2 và NOP-IP-001 UAT-05), đối với các ngữ cảnh gia nhập khai báo thành viên mới có chỉ định mối liên hệ trên cây gia phả (ANC-2, ANC-3, ANC-4), quy trình giao diện từng dự kiến cung cấp cho người khai báo (Guest / ứng viên chưa được phê duyệt) công cụ tra cứu trực tiếp danh sách thành viên của dòng họ trên cơ sở dữ liệu (GET /api/public/tenants/:tenantId/members/claim-search) để tự chọn nút điểm neo (approved_ep_member_id).

1.2. Các Vấn đề Thực tế Phát sinh về An ninh Dữ liệu & Nghiệp vụ (Why This Document Exists)

Vấn đề 1 — Rủi ro Lộ lọt Dữ liệu Thành viên cho Người ngoài Dòng họ (Guest DB Enumeration Risk): Việc cho phép người dùng chưa được xác thực tư cách thành viên (Guest) gửi truy vấn tìm kiếm vào bảng members của một dòng họ tạo ra bề mặt dò quét dữ liệu phả hệ (enumeration). Ngay cả khi API công khai chỉ trả về các trường rút gọn, kẻ xấu vẫn có thể tự động hóa truy vấn để thu thập cấu trúc họ tên, đời thứ và chi/phái của thành viên trong dòng họ.

Vấn đề 2 — Nguy cơ Chọn nhầm Người trùng tên trên Cây Gia phả: Để bảo vệ quyền riêng tư (PII), API tìm kiếm công khai buộc phải ẩn số điện thoại, email, địa chỉ quê quán/cư trú và ngày tháng sinh chi tiết. Trong các dòng họ lớn có nhiều thành viên trùng họ tên và cùng thế hệ, việc bắt Guest chọn từ một danh sách ít thông tin rất dễ dẫn đến chọn nhầm người, gây sai lệch vị trí huyết thống nếu hệ thống tin cậy lựa chọn của Guest.

Vấn đề 3 — Thiếu Dữ liệu Nhân thân Chi tiết của Người Neo để Ban Quản trị Thẩm định: Nếu Guest chỉ nhập sơ sài họ tên hoặc chọn trạng thái 'Không biết' ngay trên người thân mà mình chỉ định làm điểm nối cây, Ban Quản trị dòng họ (Clan Admin) tại trang phê duyệt (/admin/approval) không có đủ căn cứ nhân thân (tình trạng sống/chết, huyết thống nội/ngoại tộc, thân phận con, quê quán và ghi chú nhận diện) để đối chiếu chính xác với sổ gốc.

1.3. Quyết định Kiến trúc & Phân tích Đánh đổi (Architectural Decision & Trade-offs)

Chuyển toàn bộ cơ chế xác định điểm neo (ANC-2, ANC-3, ANC-4) sang kiến trúc: 'Guest Khai báo Thuần túy (Zero DB Search) -> Admin Đối chiếu Song song Hai Cột (Double-Person Side-by-Side) -> Admin Quyết định Cuối cùng':

Phân tách Trách nhiệm Tuyệt đối (INV-NOP-07): Guest tuyệt đối không được phép truy vấn DB thành viên để tìm điểm nối cây. Guest chỉ tập trung khai báo thông tin người thân mà mình chỉ định làm điểm nối. Clan Admin (người đã được xác thực thẩm quyền quản trị dòng họ) là chủ thể duy nhất có quyền tìm kiếm thành viên trong DB nội bộ, đối chiếu song song hai hồ sơ và chốt quyết định cuối cùng.

Khóa Chất lượng Dữ liệu Đầu vào tại NOP: Bù đắp cho việc Guest không tìm kiếm DB bằng cách bắt buộc Guest khai báo đầy đủ 06 nhóm trường nhân thân cốt lõi (kèm trường Note / Ghi chú) cho đúng người thân được chỉ định làm điểm nối; đây là điều kiện bắt buộc để mở khóa nút 'Lưu & Nộp hồ sơ'.

Cơ chế Hạ cấp An toàn (Safe Downgrade to ANC-0): Nếu sau khi đối chiếu song song, Admin không thể khẳng định người Guest khai báo là một thành viên xác thực trên cây, Admin có quyền hạ cấp hồ sơ từ ANC-2/3/4 về ANC-0 (tạo cụm gia đình độc lập tối đa 5 đời) thay vì gắn nhầm vào cây chính thức.

2. Bảng Ánh xạ Điều chỉnh So với Tài liệu Gốc (DELTA-05 đến DELTA-09)

| Mã Điều chỉnh | Tài liệu & Chỉ mục Gốc | Quy định Gốc (v3.1.0-FROZEN) | Quy định Điều chỉnh (NOP-AMEND-002 v3.1.4) |
| --- | --- | --- | --- |
| DELTA-05 (Bổ sung nguyên lý bất biến INV-NOP-07) | NOP-BPA-001 v3.1.0 Mục 1 (INV-NOP-01..06) | Chưa có quy định cấm tuyệt đối Guest truy vấn DB thành viên khi khai báo điểm neo ANC-2/3/4. | Bổ sung INV-NOP-07 (Zero Guest DB Enumeration & Admin Final Anchor Authority): Cấm tuyệt đối Guest truy vấn danh sách members trong DB ở các luồng khai báo mới (ANC-2, ANC-3, ANC-4). Guest chỉ khai báo thông tin nhân thân; Admin là người duy nhất tìm kiếm DB, đối chiếu và quyết định điểm neo cuối cùng. |
| DELTA-06 (Chuẩn hóa mã ANC-2/3/4/0 & Khóa nút Nộp) | NOP-BPA-001 Mục 2 & NOP-UXD-001 Mục 1 | Cho phép Guest chọn nút trên cây; chưa khóa nút 'Lưu & Nộp hồ sơ' theo mức độ đầy đủ thông tin của người neo. | Chuẩn hóa bảng ánh xạ điểm neo: • ANC-2 (PARENT_ANCHOR): Nối dưới Cha (CHA) hoặc Mẹ (ME) đã có trên cây. • ANC-3 (SPOUSE_ANCHOR): Nối qua Vợ hoặc Chồng (VO_CHONG) đã có trên cây. • ANC-4 (ANCESTOR_ANCHOR): Nối qua Ông (ONG) hoặc Bà (BA) đời trên đã có trên cây. • ANC-0 (UNANCHORED_5L): Chưa xác định được người thân trên cây (bắt buộc Người giới thiệu ở Mục IV). Khi chọn ANC-2/3/4 và chỉ định vai trò người neo (CHA / ME / VO_CHONG / ONG / BA), thẻ nhân thân của người đó cấm tích 'Không biết' và bắt buộc điền đủ 06 nhóm trường cốt lõi mới mở khóa nút 'Lưu & Nộp hồ sơ'. |
| DELTA-07 (Bổ sung trường Note & 06 trường bắt buộc SPF) | NOP-DA-001 v3.1.0 Mục 1 (StandardPersonForm & anchor_spec) | Khối thân nhân dùng form rút gọn, chưa bắt buộc trường note (Ghi chú) trên từng người thân được chỉ định làm điểm neo. | Cập nhật biểu mẫu SPF cho thân nhân (SamfSpafWrapper / StandardMemberForm): hiển thị đầy đủ trường note (Ghi chú) để Guest mô tả thông tin nhận diện. Với người thân làm điểm neo (declared_anchor_role), bắt buộc hợp lệ đủ 06 nhóm trường: (1) Họ tên, (2) Tình trạng sống/chết, (3) Nội tộc/Ngoại tộc, (4) Thân phận con, (5) Quê quán, (6) Ghi chú (note). Cập nhật anchor_spec lưu thêm declared_anchor_role ('CHA' \| 'ME' \| 'VO_CHONG' \| 'ONG' \| 'BA' \| null) và anchor_resolution_status ('PENDING_ADMIN_VERIFY' \| 'CONFIRMED_ANCHOR' \| 'DOWNGRADED_TO_ANC0'). |
| DELTA-08 (Form Đối chiếu Hai Cột tại /admin/approval) | NOP-UXD-001 v3.1.0 & NOP-IP-001 Slice 4 (WF-06) | Trang duyệt Admin hiển thị thông tin hồ sơ dạng danh sách phẳng thông thường, chưa có khung đối chiếu hai người song song. | Tại /admin/approval (Mục III / Khối Điểm neo), nếu hồ sơ có anchor_level thuộc ANC-2 / ANC-3 / ANC-4: • Đóng khung cảnh báo nổi bật thông báo vai trò điểm neo Guest chỉ định. • Hiển thị Form Đối chiếu Song song Hai Cột (Double-Person Side-by-Side):   – Cột Trái (Guest Khai báo): Toàn bộ thông tin SPF của người thân mà Guest chỉ định làm điểm nối.   – Cột Phải (Member DB): Ô tìm kiếm thành viên nội bộ của Admin + thẻ hiển thị chi tiết thành viên được chọn đặt ngang hàng từng trường để đối chiếu. |
| DELTA-09 (Ma trận 3 Quyết định Phê chuẩn của Admin) | NOP-BPA-001 Mục 2 & NOP-DA-001 Mục 2 | Chỉ có hành động APPROVE với approvedAnchorMemberId hoặc NEEDS_REVISION chung. | Admin có 03 lựa chọn xử lý rõ ràng đối với hồ sơ khai báo điểm neo ANC-2/3/4: 1. Xác nhận Điểm nối Thật (CONFIRMED_ANCHOR): Chốt approvedAnchorMemberId trỏ tới member thật trong DB và phê duyệt hồ sơ. 2. Còn Nghi ngờ / Yêu cầu Giải trình (NEEDS_REVISION): Ghi bút phê chi tiết vào chỉ mục tương ứng và trả hồ sơ về trạng thái NEEDS_REVISION để Guest bổ sung/giải trình cho tới khi kết luận được. 3. Không Khẳng định được Điểm neo (DOWNGRADE_TO_ANC0): Chuyển anchor_type sang ANC-0 (UNANCHORED_5L) và phê duyệt theo cơ chế tạo cụm gia đình độc lập tối đa 5 đời. |

3. Đặc tả Chi tiết Bộ 06 Trường Bắt buộc & Luồng Thẩm định Song song

3.1. Điều kiện Mở khóa Nút 'Lưu & Nộp hồ sơ' tại FTBD (FtbdAccordionBoard.jsx)

Khi người dùng chọn một trong các phương án nối cây có chỉ định người neo (ANC-2, ANC-3, ANC-4) và xác định vai trò điểm neo (declared_anchor_role thuộc {'CHA', 'ME', 'VO_CHONG', 'ONG', 'BA'}):

1. Định hướng & Khóa nút 'Không biết': Thẻ nhân thân tương ứng trong Mục III tự động mở rộng, hiển thị khung cảnh báo nổi bật: 'Người thân được chỉ định làm điểm nối cây (Bắt buộc khai báo đầy đủ 06 mục bên dưới)' và vô hiệu hóa / ẩn nút 'Không biết' trên chính thẻ đó.

2. Bộ 06 tiêu chí bắt buộc trên thẻ nhân thân điểm neo: Hàm kiểm tra hoàn thành Mục III (isStep3Complete) chỉ trả về true khi thẻ nhân thân của declared_anchor_role thỏa mãn đồng thời cả 06 điều kiện:    (i) Họ và tên (full_name): Chuỗi sau khi cắt khoảng trắng có độ dài >= 2 ký tự.    (ii) Tình trạng sống / chết (is_alive): Đã xác định rõ Còn sống (true) hoặc Đã mất (false).    (iii) Huyết thống Nội tộc / Ngoại tộc (is_clan): Đã chọn rõ true (Nội tộc) hoặc false (Ngoại tộc), không để trạng thái null.    (iv) Thân phận con (child_type): Có giá trị hợp lệ (CON_DE, CON_NUOI, CON_DAU, CON_RE, KHAC).    (v) Quê quán (origin_address_obj / birth_place): Đã chọn ít nhất Tỉnh/Thành phố (hoặc chuỗi địa danh quê quán hợp lệ >= 2 ký tự).    (vi) Ghi chú (note): Đã nhập thông tin ghi chú nhận diện (>= 2 ký tự, ví dụ: đời thứ mấy, chi/phái, tên bố/mẹ của người đó, nơi sinh sống hoặc an táng...).

3. Phản hồi khóa nút Nộp (>= 17px): Nếu thiếu bất kỳ tiêu chí nào trong 06 tiêu chí trên, nút 'Lưu & Nộp hồ sơ' bị khóa (disabled) và liệt kê chính xác tên các trường còn thiếu ngay bên dưới bằng tiếng Việt phổ thông cỡ chữ >= 17px.

3.2. Ma trận Xử lý của Clan Admin tại Trang Phê duyệt (/admin/approval)

| Trạng thái Thẩm định của Admin | Thao tác trên Form Đối chiếu Hai Cột | Kết quả Chuyển trạng thái & Dữ liệu Hệ thống |
| --- | --- | --- |
| 1. Khớp & Khẳng định Điểm nối Thật (CONFIRMED_ANCHOR) | Admin tìm đúng thành viên trong DB ở Cột Phải, đối chiếu khớp với Cột Trái (Guest khai báo) và bấm 'Xác nhận đây là điểm nối thật' -> Phê duyệt. | • anchor_resolution_status = 'CONFIRMED_ANCHOR' • approvedAnchorMemberId = <id thành viên DB> • Hồ sơ chuyển APPROVED, lưu MFO_BOOTSTRAP_SEED gắn sẵn tọa độ điểm neo trên cây. |
| 2. Chưa đủ Căn cứ / Còn Nghi ngờ (NEEDS_REVISION) | Admin thấy thông tin mâu thuẫn hoặc chưa đủ cơ sở kết luận -> Ghi bút phê chi tiết vào chỉ mục tương ứng và bấm 'Yêu cầu bổ sung / giải trình'. | • Hồ sơ chuyển NEEDS_REVISION kèm bút phê tại chỉ mục Mục III. • Guest nhận thông báo, sửa bổ sung thông tin và nộp lại để Admin tiếp tục đối chiếu. |
| 3. Không tìm thấy / Không Khẳng định được (DOWNGRADE_TO_ANC0) | Sau khi tra cứu không thấy thành viên tương ứng trên sổ họ (hoặc Guest không giải trình được) -> Admin bấm 'Không xác định điểm neo -> Chuyển về cụm độc lập (ANC-0)'. | • anchor_type được hạ cấp từ ANC-2/3/4 về 'ANC-0' • anchor_resolution_status = 'DOWNGRADED_TO_ANC0' • approvedAnchorMemberId = null; phê duyệt theo chế độ tạo cụm gia đình độc lập tối đa 5 đời. |

4. Bộ Tiêu chí Nghiệm thu Kiểm thử Bổ sung (AC-AMEND-06 đến AC-AMEND-10)

| Mã Kiểm thử | Kịch bản Kiểm thử (Test Scenario) | Kết quả Mong đợi (Expected Result) |
| --- | --- | --- |
| AC-AMEND-06 | Guest chọn ANC-2 (Nối dưới Cha hoặc Mẹ) tại Mục III trên /onboarding/nop | Không gọi bất kỳ API tìm kiếm DB nào (Zero Guest DB Search); mở lựa chọn vai trò 'Cha' hoặc 'Mẹ', tự động mở rộng thẻ nhân thân tương ứng và khóa nút 'Không biết'. |
| AC-AMEND-07 | Guest chỉ nhập Họ tên của người neo nhưng bỏ trống Tình trạng sống/chết, Nội/Ngoại tộc, Thân phận con, Quê quán hoặc Ghi chú (note) | Nút 'Lưu & Nộp hồ sơ' giữ trạng thái khóa (disabled) và hiển thị rõ từng trường còn thiếu trong bộ 06 nhóm trường bắt buộc. |
| AC-AMEND-08 | Admin mở hồ sơ khai báo ANC-2/3/4 tại trang /admin/approval | Khu vực điểm neo đóng khung nổi bật, hiển thị Form Đối chiếu Song song Hai Cột: Cột Trái hiện đủ 06 nhóm trường + chi tiết SPF Guest khai báo; Cột Phải cho phép Admin tìm member trong DB và đối chiếu ngang hàng. |
| AC-AMEND-09 | Admin đối chiếu thấy nghi ngờ và bấm trả sửa (NEEDS_REVISION) | Hồ sơ chuyển sang NEEDS_REVISION kèm bút phê chỉ mục; Guest đăng nhập lại chỉnh sửa, bổ sung và nộp lại để Admin đối chiếu tiếp. |
| AC-AMEND-10 | Admin không khẳng định được điểm neo thật trên cây và chọn hạ cấp về ANC-0 | Hệ thống ghi nhận anchor_type = 'ANC-0' (DOWNGRADED_TO_ANC0), phê duyệt hồ sơ theo chế độ tạo cụm gia đình độc lập tối đa 5 đời, tuyệt đối không gắn nhầm vào cây chính thức. |
