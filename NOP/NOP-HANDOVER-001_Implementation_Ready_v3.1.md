| TÀI LIỆU BÀN GIAO TRIỂN KHAI (THREAD HANDOVER SPECIFICATION) NOP-HANDOVER-001: CHUYỂN GIAO SANG LẬP TRÌNH SLICE 1–5 (v3.1.0) Đã nhúng tự động vào Skill 'gia-pha-qx-guard' • Đóng băng bộ 4 tài liệu NOP v3.1.0-FINAL-FROZEN Kỷ luật .cursorrules (QX Q1–Q4) • Tái sử dụng Component SAMF • Bảo toàn dữ liệu In-Flight |
| --- |

| TRẠNG THÁI SẴN SÀNG CHUYỂN THREAD (ZERO-CONTEXT-LOSS HANDOVER) Toàn bộ 18 quy tắc kiến trúc và nghiệp vụ của NOP v3.1.0-FINAL-FROZEN đã được lưu trực tiếp vào Skill cá nhân 'gia-pha-qx-guard'. Khi mở thread mới, hệ thống tự động nạp cả QX Guard (.cursorrules Q1–Q4) lẫn NOP v3.1.0 mà bạn không cần dán lại tài liệu hay nhắc lại quy chuẩn. |
| --- |

MỤC 1. KIỂM KÊ TÀI SẢN & TRẠNG THÁI HIỆN TẠI

| Hạng mục | Trạng thái & Vị trí Lưu trữ |
| --- | --- |
| 1. Bộ 4 Tài liệu Kiến trúc Chuẩn (v3.1.0-FINAL-FROZEN) | Lưu tại /Users/quang.nguyenthanh/QuanLyDongHo-Docs/NOP/: • NOP-BPA-001_Business_Process_Architecture_v3.1_FINAL_FROZEN.docx • NOP-UXD-001_UI_UX_Standard_and_Wireframes_v3.1_FINAL_FROZEN.docx • NOP-DA-001_Technical_Design_Architecture_v3.1_FINAL_FROZEN.docx • NOP-IP-001_Implementation_and_Migration_Plan_v3.1_FINAL_FROZEN.docx |
| 2. Skill Tự động Thực thi | Skill 'gia-pha-qx-guard' đã được cập nhật và kích hoạt (enabled: true), bao gồm trọn vẹn QX Q1–Q4 + NOP v3.1.0-FINAL-FROZEN. |
| 3. Mã nguồn Mục tiêu | • Backend: /Users/quang.nguyenthanh/QuanLyDongHo/gia-pha-backend/ • Frontend: /Users/quang.nguyenthanh/QuanLyDongHo/FrontEnd/gia-pha-frontend/ • Kiểm toán QX: /Users/quang.nguyenthanh/QuanLyDongHo/scripts/verify-qx-guard.js & qx-anchors.json |
| 4. Dữ liệu Thật Cần Bảo toàn (QX Q1 & Q3) | Toàn bộ bản ghi đã đóng (APPROVED/REJECTED) và hồ sơ đang mở In-Flight (DRAFT / SUBMITTED / CHO_DUYET / NEEDS_REVISION, bao gồm tài khoản test 0888888888) trong PostgreSQL. |

MỤC 2. 12 CHỐT KIẾN TRÚC BẮT BUỘC TUÂN THỦ KHI VIẾT CODE

1. Kỷ luật .cursorrules & QX Q1–Q4: Mọi file mới/sửa đều phải có comment 3 phần (Mục đích, Lý do, Cách giải quyết), cập nhật DATETIME (+07:00) & CHANGELOGS, dùng basePrisma.$transaction cho thao tác đa bảng, chạy node --check / npm run build và verify-qx-guard.js sau mỗi bước.

2. Cổng LP Duy nhất (/auth): Không tạo Login thứ hai cho NOP. LP dùng chung AuthPage + Cloudflare Turnstile (chỉ dẫn tích xanh) + Identifier quốc tế (+84) -> bấm 'Đăng ký ngay' sang PR1 rồi vào thẳng Pre-NOP.

3. Pre-NOP Triage (Câu 0 -> Câu n) -> FTBD: Mở đầu bằng Câu 0 (nguồn biết tới hệ thống), Câu 1 (mục đích; Khai hộ chỉ mở cho EEU đã gắn >= 1 member), Câu 2 (quan hệ dòng họ: Nội/Ngoại/Vợ-Chồng/Con Dâu-Rể), Câu 3 (hiện trạng trên cây), Câu n (bắt buộc đồng ý Quy chế hệ thống). Sinh FTBD dạng Hàng dọc Mở rộng tại chỗ (Vertical Row Accordion), đánh số Mục phân cấp (Mục I -> Mục I.1 -> Mục I.1.1), bỏ từ 'Nhóm'.

4. Single Active Case Guard (HTTP 429): Mỗi Guest hoặc EEU chỉ được giữ tối đa 01 hồ sơ chưa duyệt (DRAFT/SUBMITTED/UNDER_REVIEW/NEEDS_REVISION/DISPUTED) trên toàn hệ thống tại một thời điểm.

5. Ràng buộc Kép CLAN_SETUP (CTX-05): Người sáng lập dòng họ mới mặc định là CLAN_ADMIN và bắt buộc có đồng thời cả Phone VÀ Email.

6. Tái sử dụng Component SAMF hiện có: Bọc Component SAMF hiện có bằng SamfSpafWrapper.jsx cho phần nhập liệu SPF (Âm/Dương lịch ngày sinh/mất + Địa chỉ 3 cấp) và 5 vai trò tiền nhân trung tính (Cha, Mẹ, Ông, Bà, Vợ / Chồng + is_unknown).

7. Điều hướng & Âm thanh Chuẩn: Mọi trang/form có AudioHelpButton ('🔊 Nghe hướng dẫn'), ReadBackResultButton ('🔊 Nghe lại chi tiết kết quả đã nhập'), nút '✓ Lưu & Sang việc tiếp theo →', cặp nút '← Quay lại' / '✕ Thoát' nhân đôi đầu & cuối trang; cấm tuyệt đối Toast tự tắt.

8. Clean Handoff sang MFO & Concurrency 409: Không sinh DU_BI trên members trước khi APPROVE. Khi APPROVE, xuất MFO_BOOTSTRAP_SEED và chốt approved_ep_member_id. Kiểm tra expected_draft_version khi lưu nháp (409 + force_overwrite: true với xác nhận phụ).

MỤC 3. LỘ TRÌNH 5 LÁT CẮT & PROMPT KHỞI ĐỘNG THREAD MỚI

| Lát cắt | Mục tiêu Chính | Điều kiện Chuyển Lát cắt |
| --- | --- | --- |
| Slice 1 (Bắt đầu ngay) | BE Foundation & SPF/SPAF Core: spafSchema.js (v2.0-NOP), spafMapper.service.js, legacyToSpafAdapter.js, verify-nop-migration.js. | Pass 100% đối chiếu dữ liệu lịch sử & In-Flight (0888888888); verify-qx-guard.js xanh. |
| Slice 2 | BE State Machine, Security & Handoff: nopStateMachine.service.js (Single Active Case 429, EEU Guard, CLAN_SETUP Phone+Email, 409/423, MFO_BOOTSTRAP_SEED). | Pass API integration test cho cả 5 điểm neo ANC-0..4 & DISPUTED. |
| Slice 3 | FE Tokens, Pre-NOP & SAMF Wrapper: nopDesignTokens.js, nopTerminology.js, PreNopTriageWizard, SamfSpafWrapper.jsx. | SAMF chạy mượt trong luồng Atomic; đủ TTS & cặp nút điều hướng. |
| Slice 4 | FE FTBD Vertical Accordion, PR3/PR4 & Admin Console (WF-06). | Pass 12 kịch bản UAT & 4 ngưỡng KPI Elder UX. |
| Slice 5 | Cleanup dead-code cũ & cập nhật scripts/qx-anchors.json. | Build FE/BE xanh & verify-qx-guard.js xanh 100%. |

| PROMPT KHỞI ĐỘNG THREAD MỚI (COPY & PASTE NGUYÊN VĂN ĐỂ BẮT ĐẦU SLICE 1) Bắt đầu triển khai NOP v3.1.0-FINAL-FROZEN — Slice 1: Foundation & SPF/SPAF Core (Backend). Tuân thủ nghiêm ngặt .cursorrules (QX Q1-Q4) và kiến trúc NOP v3.1.0 đã lưu trong skill.  Nhiệm vụ bước 1: 1. Kiểm tra hiện trạng cấu trúc thư mục và các file liên quan trong `/Users/quang.nguyenthanh/QuanLyDongHo/gia-pha-backend/src/` (đặc biệt `onboarding.service.js`, `prisma/schema.prisma`, `scripts/qx-anchors.json`) và kiểm tra các bản ghi `onboarding_cases` đang mở (In-Flight) trong DB. 2. Đề xuất cấu trúc chi tiết và tạo 3 module lõi của Slice 1:    - `src/schemas/spafSchema.js` (JSON Schema & Validator cho SPF 12 trường + SPAF v2.0-NOP)    - `src/services/spafMapper.service.js` (`normalizeToSpaf` / `hydrateFromSpaf` đối xứng)    - `src/services/legacyToSpafAdapter.js` (nâng cấp an toàn dữ liệu cũ & In-Flight mà không làm mất dữ liệu gốc) 3. Viết script kiểm chứng không phá hủy `scripts/verify-nop-migration.js` và chạy kiểm tra `node --check` + `verify-qx-guard.js`. |
| --- |
