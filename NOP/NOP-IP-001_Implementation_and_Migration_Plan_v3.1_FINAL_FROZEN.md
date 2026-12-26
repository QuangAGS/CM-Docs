| KẾ HOẠCH TRIỂN KHAI, CHUYỂN ĐỔI & NGHIỆM THU (FINAL FROZEN BASELINE) NOP-IP-001: LỘ TRÌNH 5 LÁT CẮT, KẾ THỪA SAMF, MIGRATION IN-FLIGHT & UAT (v3.1.0) Bảo toàn 100% Dữ liệu Đã đóng & Hồ sơ Đang mở (QX Q1–Q4) • Single Active Case Guard Tái sử dụng Component SAMF hiện có • Cô lập Rollback • Ma trận UAT 12 Kịch bản |
| --- |

MỤC 0. KIỂM SOÁT TÀI LIỆU & NGUYÊN TẮC TRIỂN KHAI

| Thuộc tính | Thông tin Đặc tả Chính thức |
| --- | --- |
| Mã & Tên Tài liệu | NOP-IP-001 — Implementation, Migration & UAT Plan (NOP) |
| Phiên bản & Trạng thái | v3.1.0-FINAL-FROZEN (Sẵn sàng bắt đầu lập trình Slice 1 ngay lập tức) |
| Ngày đóng băng | 14/12/2026 |
| Tài sản Tái sử dụng | Kế thừa trực tiếp Component SAMF hiện có (xử lý Âm/Dương lịch & Địa chỉ 3 cấp), PersistentMessageBanner, MfoAlarmOverlay, audit/bpl.service.js và logicRateLimiter.service.js. |

MỤC 1. LỘ TRÌNH TRIỂN KHAI 5 LÁT CẮT & CÔ LẬP ROLLBACK

| Lát cắt (Slice) | Phạm vi Kỹ thuật & Sản phẩm Bàn giao | Tiêu chí Hoàn thành (DoD) & Cơ chế Rollback |
| --- | --- | --- |
| Slice 1: Foundation & SPF/SPAF Core (BE) | • Tạo spafSchema.js (v2.0-NOP), spafMapper.service.js và legacyToSpafAdapter.js (hỗ trợ cả bản ghi đã đóng lẫn hồ sơ đang mở In-Flight: DRAFT/CHO_DUYET/NEEDS_REVISION). • Chạy script verify-nop-migration.js kiểm tra checksum 100% trường dữ liệu. | • DoD: Khớp 100% dữ liệu lịch sử & In-Flight (bao gồm tài khoản test 0888888888). • Rollback: Tắt USE_SPAF_V2_ADAPTER=false. |
| Slice 2: State Machine, Security & Handoff (BE) | • Triển khai nopStateMachine.service.js (10 chuyển đổi trạng thái, Single Active Case Guard tối đa 1 hồ sơ chưa duyệt [HTTP 429], Guard EEU cho Proxy Register, Ràng buộc kép Phone+Email cho CLAN_SETUP, Optimistic Locking 409, tách 423 khỏi login lock, xuất MFO_BOOTSTRAP_SEED). | • DoD: Pass 100% integration test cho Single Active Case Guard, ANC-0..4, DISPUTED, REOPEN và MFO Handoff. • Rollback: Cô lập tuyến /api/v2/nop/* qua cờ ENABLE_NOP_V2=false. |
| Slice 3: Tokens, Pre-NOP & SAMF Wrapper (FE) | • Tạo nopDesignTokens.js, nopTerminology.js (EGAL-CED), 3 UI Primitives (cấm Toast tự tắt), PreNopTriageWizard (Câu 0 -> Câu n) và SamfSpafWrapper.jsx bọc trực tiếp Component SAMF hiện có. | • DoD: SAMF chạy mượt trong luồng Atomic; đủ AudioHelpButton, Read-Back TTS và cặp nút '← Quay lại' / '✕ Thoát' đầu & cuối trang. • Rollback: Cô lập trong src/features/nop-onboarding/. |
| Slice 4: FTBD Vertical Accordion & Admin Console (FE) | • Lắp ráp danh sách FTBD dạng Hàng dọc Mở rộng tại chỗ (Vertical Row Accordion), nút '✓ Lưu & Sang việc tiếp theo →', màn hình PR3/PR4 và Bàn thẩm định Admin (WF-06). | • DoD: Pass toàn bộ 12 kịch bản UAT và đạt 4 ngưỡng KPI Elder UX (>= 85% tự hoàn thành, <= 8 phút). • Rollback: Tắt cờ VITE_ENABLE_NOP_WIZARD=false. |
| Slice 5: Cleanup & QX Guard Verification | • Gỡ bỏ dead-code RP/OP cũ (JoinClanForm monolithic, merge endpoint cũ DEP-01/DEP-02). • Cập nhật mốc neo vào scripts/qx-anchors.json và chạy verify-qx-guard.js. | • DoD: Build FE & BE xanh 100%; verify-qx-guard.js đạt chuẩn toàn bộ anchor. |

MỤC 2. MA TRẬN NGHIỆM THU UAT (12 KỊCH BẢN TRỌNG YẾU)

| Mã UAT | Kịch bản Kiểm thử | Khẳng định Kết quả Kỳ vọng (DB & UI) |
| --- | --- | --- |
| UAT-01 | Pre-NOP Câu 0 -> Câu n & Guest vs EEU Guard | Guest mới không thấy lựa chọn Khai hộ; EEU đã gắn member thấy mở Khai hộ; bắt buộc tích Quy chế hệ thống ở Câu n mới sinh FTBD. |
| UAT-02 | Single Active Case Guard (Tối đa 1 hồ sơ chưa duyệt) | Guest hoặc EEU đang có 1 hồ sơ DRAFT/SUBMITTED/NEEDS_REVISION cố tạo hồ sơ thứ 2 sẽ bị chặn (HTTP 429) và điều hướng thẳng vào hồ sơ đang mở. |
| UAT-03 | CTX-01 (New Profile) x ANC-0 (UNANCHORED_5L) | Khóa nộp nếu thiếu Referrer; sau APPROVE tạo members (DU_BI), upsert addresses 3 cấp, link DRAFT (EP=null), xuất MFO_BOOTSTRAP_SEED. |
| UAT-04 | CTX-02 (Self-Claim) x ANC-1 (SELF_ANCHOR) | Tìm được cả Dâu/Rể; khớp 3 câu gia mật; sau APPROVE lên thẳng DA_DUYET (kèm PROFILE_CORRECTION nếu có Diff cấu trúc). |
| UAT-05 | CTX-01 x ANC-2 (Vợ/Chồng đã khuất) & ANC-3 (Cha đã khuất) | Cho phép chọn người đã khuất; sau APPROVE tạo link DRAFT kèm approved_ep_member_id trỏ đúng nút Vợ/Chồng hoặc Cha/Mẹ. |
| UAT-06 | CTX-04 (Multi-Home — Quan hệ Bên Ngoại / Vợ-Chồng) | Kế thừa SPF gốc, tạo link mới tại dòng họ thứ 2 mà không ảnh hưởng quyền ở dòng họ cũ. |
| UAT-07 | CTX-05 (CLAN_SETUP — Sáng lập dòng họ mới) | Bắt buộc CLAN_ADMIN có đồng thời cả Phone VÀ Email; sau APPROVE tạo tenant mới và gán quyền CLAN_ADMIN + DA_DUYET. |
| UAT-08 | Tái sử dụng Form SAMF (Âm/Dương lịch & Địa chỉ 3 cấp) | Chọn Âm lịch / Dương lịch ngày sinh & ngày mất và địa chỉ Tỉnh/Huyện/Xã lưu chính xác vào SPAF và đọc lại mượt qua Read-Back TTS. |
| UAT-09 | Vertical Row Accordion FTBD & 'Lưu & Sang việc tiếp theo' | Bấm hàng nào mở rộng ngay dưới hàng đó; bấm 'Lưu & Sang việc tiếp theo' chuyển liền mạch sang mục kế tiếp. |
| UAT-10 | NEEDS_REVISION (Vòng N<=3 / 7 ngày) & REOPEN | Khóa vùng ngoài Rectification Scope; quá 7 ngày tự chuyển SOFT_REJECTED; Admin bấm REOPEN mở lại thành công. |
| UAT-11 | Tranh chấp DISPUTED, Concurrency 409 & Offline Session | Duyệt 1 hồ sơ thắng tự động SOFT_REJECT bên còn lại; sửa 2 tab bật Modal 409 (force_overwrite); rớt mạng lưu an toàn sessionStorage. |
| UAT-12 | Đo lường KPI Elder UX trên Thiết bị Di động | Đạt >= 85% người cao tuổi tự hoàn thành, <= 8 phút, < 5% bấm nhầm, 0 xuất hiện Toast tự tắt. |
