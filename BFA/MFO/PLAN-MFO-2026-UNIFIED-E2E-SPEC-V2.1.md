# Đặc tả Kiến trúc Hợp nhất Đầu-Cuối: RP/OP Onboarding, Standard Profile & Single 5L Pipeline (`PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1`)

**Mã tài liệu:** `PLAN-MFO-2026-UNIFIED-E2E-SPEC-V2.1`  
**Ngày đóng băng (Freeze Date):** 2026-12-01  
**Phiên bản:** 2.1 (Final Frozen — Thay thế V2.0, vá toàn bộ 8 điểm phản biện kiến trúc & chống deadlock)  
**Trạng thái tài liệu:** **FINAL FROZEN (APPROVED FOR IMPLEMENTATION)** — Nguồn chân lý duy nhất (SSOT) cho BA, Product Owner, Frontend (`gia-pha-frontend`), Backend (`gia-pha-backend`), Database & QA  
**Tiêu chuẩn áp dụng:** ISO/IEC/IEEE 29148:2018, BPMN 2.0, ITU-T E.164  
**Tài liệu nền tảng tham chiếu:**
1. `AMEND-MFO-2026-01-UNIFIED-5L-SPEC-V3.2.md` (Kiến trúc Single 5L Pipeline & Adaptive Two-Gate)
2. `AMEND-MFO-2026-02-ENTITY-RESOLUTION-2.2-Final-Frozen.md` (Động cơ Hợp nhất Thực thể & Bảo toàn Assertions)
3. `PLAN-MFO-2026-SCREEN-DESIGN-V2.3.md` (Chuỗi Màn hình & Mobile-First Elder Support)

---

## Mục lục & Chỉ mục Tra cứu (Document Index)

* **0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)**
* **1. Bối cảnh Nghiệp vụ & Bốn Nguyên tắc Kiến trúc Cốt lõi**
* **2. Chuẩn Hồ sơ Dùng chung Toàn hệ thống (`Standard Profile`: `SP-EU`, `SP-CORE`, `SP-EXTENDED`)**
  * 2.1 Cấu trúc Chuẩn `SP-EU` (End User / Account Identity Profile)
  * 2.2 Cấu trúc Chuẩn `SP-MEMBER` Phân tầng (`SP-CORE` Bắt buộc vs `SP-EXTENDED` Mở rộng)
  * 2.3 Ma trận Tái sử dụng `Standard Profile` Giữa Các Phân hệ
* **3. Động cơ Phát hiện Trùng Đa chiều (`Multi-Factor Deduplication Engine`)**
  * 3.1 Phát hiện Trùng Tài khoản Đăng nhập (`EU Deduplication` & Ngưỡng Bắt buộc Xác minh)
  * 3.2 Phát hiện Trùng Thành viên Sổ Họ & Tứ giác Chống `Same-Name Trap`
  * 3.3 Ma trận Phân ngưỡng Điểm Tương đồng & Hành động Xử lý
* **4. Bộ Câu hỏi Sàng lọc & Kế thừa Hạt giống (`RAP` & `BUAD`)**
  * 4.1 Cấu trúc Bộ Câu hỏi `Clan-Setup RAP` (Nhóm `G1`, `G2.1/G2.2`, `G3`)
  * 4.2 Cấu trúc Bộ Câu hỏi `Clan-Join RAP` (Nhóm `G1.1–G1.4`, `G2`, `G3 BUAD`, `G4`)
  * 4.3 Quy tắc SSOT & Vòng đời Sử dụng `rap_seed` (Chống Nhân bản Dữ liệu)
* **5. Quy trình Điều phối & 3 Chế độ Ràng buộc Hướng Vẽ Canvas 5L**
  * 5.1 Ma trận Điều phối 3 Chế độ (`UN-EP`, `EP` Chỉ định sẵn, `Clan-Setup` Auto-Pass Cửa 1)
  * 5.2 Phân tách "Dotted Box" (Cửa 1) và "Solid Box" (Cửa 2)
  * 5.3 Xử lý Cổng `EP Ready?` & Các Lối thoát Chống Deadlock tại Cửa 2
* **6. Hợp đồng Dữ liệu & API Kết nối RP/OP $\leftrightarrow$ MFO**
* **7. Tiêu chí Nghiệm thu & Ma trận Kiểm thử Đầu-Cuối (`QA-E2E-01` $\rightarrow$ `QA-E2E-12`)**

---

## 0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)

| Thuật ngữ / Viết tắt | Tên đầy đủ | Định nghĩa chuẩn trong tài liệu |
| :--- | :--- | :--- |
| **RP / OP** | Registration Process / Onboarding Process | Quy trình đăng ký tài khoản, xin gia nhập dòng họ (`Clan-Join`) hoặc khởi tạo dòng họ mới (`Clan-Setup`). |
| **RAP** | Register Application Form | Biểu mẫu khai báo thông tin ban đầu thu thập mục đích, phạm vi hoạt động và dữ liệu tiền nhân để ra quyết định. |
| **BUAD** | Bottom-Up Anchor Discovery | Nguyên tắc dò tìm điểm neo từ dưới lên: Bản thân $\rightarrow$ Cha/Mẹ $\rightarrow$ Ông/Bà $\rightarrow$ Cụ cho đến khi chạm vào một nút đã có trên Cây Chính. |
| **SP-EU** | Standard Profile — End User | Chuẩn cấu trúc hồ sơ định danh tài khoản người dùng dùng chung toàn hệ thống. |
| **SP-CORE** | Standard Profile — Core Member | 5 trường định danh nhân thân tối thiểu bắt buộc ở bước RAP để tránh rào cản nhập liệu cho người cao tuổi. |
| **SP-EXTENDED** | Standard Profile — Extended Member | Nhóm thông tin mở rộng (tên tự, ngày/tháng sinh âm lịch, quê quán, địa chỉ hiện tại, MXH, tiểu sử) có thể điền ở RAP hoặc bổ sung sau ở MFO Cửa 2 / `/me/profile`. |
| **`rap_seed`** | RAP Seed Payload | Gói dữ liệu hạt giống lưu duy nhất tại `onboarding_cases.metadata.rap_seed`, tự động kế thừa cho lô MFO 5L đầu tiên sau khi duyệt RP/OP. |
| **EP** | Anchored Point | Điểm neo đã được xác định rõ ràng trên Cây Chính (`members.id`). |
| **UN-EP** | Unanchored Point | Trạng thái chưa xác định được điểm neo trên Cây Chính (`origin_member_id = NULL`), yêu cầu có `UNANCHORED_GRANT` và vẽ Top-down từ `Line 0`. |
| **Auto-Pass Gate 1** | Tự động qua Cửa 1 (`Clan-Setup`) | Cơ chế dành riêng cho luồng `Clan-Setup`: hệ thống tự đặt `gate1.plan_ok = true` kèm chạy kiểm tra kỹ thuật (`Early Cycle Check` & `total_depth <= 5`) khi trình duyệt, chuyển thẳng sang Cửa 2 mà không bắt Trưởng họ tự thẩm định chính mình. |
| **Dotted Box** | Đề xuất Điểm neo Cửa 1 | Trạng thái giả thuyết điểm neo (`proposedAnchorMemberId`) do Trưởng chi / Elder đề xuất ở Cửa 1, chưa ghi sổ chính thức. |
| **Solid Box** | Điểm neo Chính thức Cửa 2 | Trạng thái điểm neo (`resolvedAnchorMemberId`) đã được `CLAN_ADMIN` chốt và ghi nhận chính thức vào Cây Chính. |

---

## 1. Bối cảnh Nghiệp vụ & Bốn Nguyên tắc Kiến trúc Cốt lõi

1. **Single Source of Profile (`SP-EU` & `SP-MEMBER`):** Thống nhất cấu trúc dữ liệu thành viên trên toàn hệ thống (RP/OP, MFO, Member Profile, Search, Entity Resolution), phân tầng rõ **`SP-CORE`** (bắt buộc tối thiểu) và **`SP-EXTENDED`** (mở rộng).
2. **Multi-Factor Deduplication & Mandatory Gate:** Phát hiện trùng tài khoản EU và trùng thành viên Member bằng chấm điểm trọng số đa chiều; bắt buộc Quản trị viên xác nhận thủ công khi nghi trùng cao (`score >= 75`).
3. **Single-Truth Seed Inheritance (`RAP -> MFO`):** `onboarding_cases.metadata.rap_seed` là nguồn chân lý duy nhất; tự động cấp quyền gợi ý (Pre-checked Grant) và điền sẵn dữ liệu mồi cho lô MFO 5L đầu tiên sau khi duyệt RP/OP.
4. **Context-Locked Canvas & Technical Gate Integrity:** Khóa hướng vẽ trên Canvas 5L theo đúng ngữ cảnh (`UN-EP` Top-down, `EP` Top-down từ mốc chỉ định, `Clan-Setup` 2 chiều trong khung 5 đời + `Auto-Pass Gate 1`), đồng thời luôn duy trì các chốt kiểm tra kỹ thuật trước khi ghi sổ.

---

## 2. Chuẩn Hồ sơ Dùng chung Toàn hệ thống (`Standard Profile`)

### 2.1 Cấu trúc Chuẩn `SP-EU` (End User / Account Identity Profile)

```json
{
  "schema_version": "SP-EU-1.0",
  "user_id": "uuid-or-null",
  "primary_phone": "+84912345678",
  "phone_country": "VN",
  "primary_email": "nguyenvana@example.com",
  "display_name": "Nguyễn Văn A",
  "account_status": "GUEST | CHO_DUYET | DA_DUYET | BI_KHOA",
  "rules_agreement": {
    "agreed": true,
    "tos_version": "1.0",
    "clan_rules_version": 1,
    "agreed_at": "2026-12-01T08:00:00Z"
  },
  "active_tenant_context": {
    "tenant_id": "uuid",
    "member_id": "uuid-or-null",
    "role_in_tenant": "USER | TRUONG_CHI | ELDER | CLAN_ADMIN | SYSTEM_ADMIN",
    "link_type": "PRIMARY_PATERNAL | MATERNAL | SPOUSE_FAMILY | GUARDIAN"
  }
}
```

### 2.2 Cấu trúc Chuẩn `SP-MEMBER` Phân tầng (`SP-CORE` vs `SP-EXTENDED`)
Để tránh gây quá tải và bỏ cuộc cho người cao tuổi ở bước đăng ký ban đầu (`RAP`), `SP-MEMBER` được tách làm 2 tầng:

```json
{
  "schema_version": "SP-MEMBER-1.1",
  "member_id": "uuid-or-null",
  "sp_core": {
    "full_name": "Nguyễn Văn A",
    "normalized_name": "nguyen van a",
    "gender": "NAM | NU | KHAC",
    "birth_year": 1975,
    "is_alive": true,
    "is_clan": true,
    "primary_parent_name": "Nguyễn Văn B"
  },
  "sp_extended": {
    "alias": "Tự Phúc An",
    "birth_day": 15,
    "birth_month": 8,
    "is_birth_lunar": false,
    "death_day": null,
    "death_month": null,
    "death_year": null,
    "is_death_lunar": true,
    "generation": 8,
    "branch_name": "Chi 2 - Phái Giáp",
    "child_type": "CON_DE | CON_DAU | CON_RE | CON_NUOI | CON_DO_DAU | CON_RIENG | KHAC",
    "father_id": "uuid-or-null",
    "father_name": "Nguyễn Văn B",
    "mother_id": "uuid-or-null",
    "mother_name": "Trần Thị C",
    "spouse_names": ["Lê Thị D"],
    "grandfather_name": "Nguyễn Văn E",
    "grandmother_name": "Phạm Thị F",
    "birth_place": "Xã Phương Cáp, Tỉnh Thái Bình",
    "current_address": "Quận Cầu Giấy, Thành phố Hà Nội",
    "contact_phone": "0912345678",
    "contact_email": "nguyenvana@example.com",
    "social_links": [
      { "type": "Zalo", "value": "0912345678" }
    ],
    "source_citation": "Gia phả chép tay chi Giáp năm 1998",
    "note": "Ghi chú đối chiếu phả hệ"
  },
  "provenance": {
    "is_reused_existing_member": false,
    "reused_existing_member_id": null
  }
}
```

* **Quy tắc áp dụng `SP-CORE` vs `SP-EXTENDED`:**
  * **Tại bước RAP (RP/OP):** Chỉ bắt buộc nhập đủ **5 trường `sp_core`** (`full_name`, `gender`, `birth_year` hoặc năm ước lượng, `is_alive`, và `primary_parent_name` — tên Cha hoặc Mẹ); toàn bộ nhóm `sp_extended` nằm trong Card thu gọn tùy chọn (riêng chuỗi tiền nhân đi ngược lên chỉ mở khi người dùng chọn phạm vi tạo nhánh phả hệ `G1.3`).
  * **Tại MFO Cửa 2 & Hồ sơ Thành viên:** Yêu cầu đủ `sp_core` + `child_type` (đối với nút con) trước khi ghi sổ vào Cây Chính (`INV-05`).

### 2.3 Ma trận Tái sử dụng `Standard Profile` Giữa Các Phân hệ

| Phân hệ / Màn hình | Thành phần sử dụng | Quy tắc ánh xạ & Kế thừa |
| :--- | :--- | :--- |
| **RP/OP (`JoinClanForm`, `ClaimMemberPage`, `ClanSetupPage`)** | `SP-EU` + `SP-CORE` *(Bắt buộc)* + `SP-EXTENDED` *(Tùy chọn)* | Lưu duy nhất tại `onboarding_cases.metadata.rap_seed`. |
| **MFO 5L (`OpMfoPlanPage`, `MfoPersonProfileSheet`)** | `SP-CORE` + `SP-EXTENDED` | Tự động điền `Line 0` hoặc nút bản thân từ `rap_seed` cho lô MFO đầu tiên. |
| **Hồ sơ Thành viên (`MemberProfilePage`)** | `SP-EU` + `SP-CORE` + `SP-EXTENDED` | Đồng bộ trực tiếp với bảng `members` và `member_biographies`. |
| **Entity Resolution (`EntityResolutionWizard`)** | `SP-CORE` + `SP-EXTENDED` | Hiển thị đối chiếu song song từng nhóm thuộc tính của 2 hồ sơ nguồn/đích. |

---

## 3. Động cơ Phát hiện Trùng Đa chiều (`Multi-Factor Deduplication Engine`)

### 3.1 Phát hiện Trùng Tài khoản Đăng nhập (`EU Deduplication` & Ngưỡng Xác minh Bắt buộc)
1. **Tầng 1 — Chuẩn hóa Định danh Kỹ thuật (Exact Canonical Match):**
   * Chuẩn hóa SĐT theo chuẩn quốc tế **ITU-T E.164** (`+84912345678`) và dạng nội địa (`0912345678`), chuẩn hóa Email (`lowercase`).
   * Nếu trùng với `users` đang tồn tại: Chặn tạo tài khoản mới và chuyển sang luồng **Đăng nhập tài khoản sẵn có** hoặc **Gia nhập thêm dòng họ (`Multi-Home C1`)**.
2. **Tầng 2 — Khóa Hồ sơ Thành viên Đã Gắn Chủ (`Claimed Profile Lock`):**
   * Kiểm tra xem nút `EM` mà Guest chọn (hoặc khớp được qua BUAD) đã có bản ghi `user_member_links` ở trạng thái `DA_DUYET` hoặc `CHO_DUYET` gắn với một tài khoản khác chưa. Nếu đã có, chặn ngay và thông báo rõ *"Hồ sơ thành viên này đã được liên kết với một tài khoản khác"*.
3. **Tầng 3 — Chấm điểm Tương đồng Nhân thân Tài khoản (`Soft Identity Similarity Score`):**
   * So khớp với các `users` hiện có trong cùng `tenant_id` hoặc cùng cụm tên chuẩn hóa:
     * Trùng `normalized_name`: **+40 điểm**
     * Trùng `birth_year` ($\pm 1$ năm): **+25 điểm**
     * Trùng `father_name` hoặc `mother_name` chuẩn hóa: **+25 điểm**
     * Trùng `birth_place` (Tỉnh/Xã): **+10 điểm**
   * **Hành động bắt buộc khi `score >= 75`:**
     * Hiển thị cảnh báo nghi trùng tài khoản cho Guest (gợi ý đăng nhập tài khoản cũ nếu quên mật khẩu).
     * Tại màn hình duyệt RP/OP (`UserApprovalForm`), hệ thống **khóa nút Phê duyệt** cho đến khi Quản trị viên tích vào ô xác nhận bắt buộc: **"Tôi đã kiểm tra và xác nhận đây là hai người khác nhau trùng tên (không phải 1 người lập 2 tài khoản)"**.

### 3.2 Phát hiện Trùng Thành viên Sổ Họ & Tứ giác Chống `Same-Name Trap`
Mọi màn hình tra cứu thành viên (RP/OP `ClaimMemberWizard`, MFO `MemberReuseAlert`, Admin `AdminClanLookupDrawer`) **bắt buộc hiển thị đầy đủ Tứ giác nhận diện** trên từng thẻ kết quả:
1. **Họ và tên** (kèm Tên tự / Tên hiệu nếu có).
2. **Năm sinh** (và tình trạng Sống / Đã mất).
3. **Tên Cha / Mẹ và Tên Vợ / Chồng** (`father_name`, `mother_name`, `marriages[].partner`).
4. **Thông tin mở rộng** (`branch_name` — Chi/Phái, `generation` — Đời thứ, `birth_place` / `note`).

### 3.3 Ma trận Phân ngưỡng Điểm Tương đồng Thành viên

| Mức độ khớp (`Match Score`) | Điều kiện nhận diện | Hành động của Hệ thống (UI & Backend) |
| :--- | :--- | :--- |
| **Khớp Tuyệt đối (`>= 90` điểm)** | Trùng `normalized_name` + `birth_year` + (`father_name` hoặc `spouse_name`). | **Khóa tạo mới trực tiếp:** Bắt buộc dùng lại `EM` có sẵn (`is_reused_existing_member = true`) hoặc chuyển qua `Entity Resolution`. |
| **Nghi trùng Cao (`65 – 89` điểm)** | Trùng `normalized_name` + (`birth_year` hoặc `father_name` / `spouse_name`). | Bật **`Member Reuse Alert`** hiển thị Tứ giác nhận diện; cho phép EU chọn *"Dùng lại người này trên Sổ Họ"* hoặc xác nhận *"Người khác trùng tên"* (gắn cờ báo Cửa 2). |
| **Trùng tên Sơ bộ (`40 – 64` điểm)** | Chỉ trùng `normalized_name`, khác năm sinh và tên cha/mẹ. | Hiển thị danh sách tham chiếu gọn bên dưới ô nhập để EU tự đối chiếu. |

---

## 4. Bộ Câu hỏi Sàng lọc & Kế thừa Hạt giống (`RAP` & `BUAD`)

Sau khi `GUEST` (`EM` hoặc `No EM`) tích chọn **Xác nhận đã đọc Quy chế chung và tự nguyện cam kết tuân thủ**, hệ thống mở **Khai báo RAP**:

### 4.1 Nhánh 1: `Clan-Setup RAP` (Khởi tạo Dòng họ mới)
* **Nhóm `G1` — Hiểu biết về dòng họ & Phả liệu gốc:**
  * Tên dòng họ, địa bàn gốc (`clan_origin_place`), tên vị tiền nhân cao nhất được biết (`earliest_ancestor_name` + Giới tính + Tình trạng sống/mất).
  * **Phả liệu đính kèm (`proof_documents`):** Upload ảnh gia phả giấy, sắc phong, bia mộ để `SYSTEM_ADMIN` thẩm định.
* **Nhóm `G2` — Phương pháp xây dựng phả hệ dự kiến:**
  * **`G2.1`:** Tự dựng một mình theo phả liệu chính thức đã có của dòng họ.
  * **`G2.2`:** Xây dựng khung gốc để các thành viên đóng góp dần.
* **Nhóm `G3` — Khai báo nhân thân Trưởng họ sáng lập (`SP-EU` + `SP-CORE` bắt buộc, `SP-EXTENDED` tùy chọn):**
  * Bắt buộc **Số điện thoại**, **Email** quản trị và lời nhắn gửi `SYSTEM_ADMIN`.

### 4.2 Nhánh 2: `Clan-Join RAP` (Xin gia nhập Dòng họ có sẵn)
* **Nhóm `G1` — Phạm vi hoạt động dự kiến:**
  * **`G1.1`:** Tìm hiểu / tra cứu dòng họ; cung cấp thông tin, góp ý $\rightarrow$ *Sau duyệt cấp quyền xem/tương tác chuẩn, không đề xuất `UNANCHORED_GRANT`.*
  * **`G1.2`:** Cập nhật, bổ sung thông tin cho bản thân & gia đình nhỏ $\rightarrow$ *Mở lối tắt `ANCHORED_5L` sau duyệt.*
  * **`G1.3`:** Tạo nhánh phả hệ (chi phái / nhiều đời thành viên) $\rightarrow$ *Mở bộ câu hỏi dò tìm điểm neo ngược `BUAD` ở Nhóm `G3`.*
  * **`G1.4`:** Mục đích khác (ghi rõ trong lời nhắn).
* **Nhóm `G2` — Khai báo nhân thân (`SP-EU` + `SP-CORE` bắt buộc, `SP-EXTENDED` tùy chọn):**
  * Nếu chọn `EM`: Đối chiếu 3 lớp xác minh theo ngữ cảnh quan hệ.
  * Nếu chọn `No EM`: Nhập 5 trường `SP-CORE` bắt buộc (có thể mở rộng `SP-EXTENDED` nếu muốn).
* **Nhóm `G3` — Hiểu biết về Dòng họ & Dò tìm Điểm neo Ngược (`BUAD`):**
  * Khai báo chuỗi tiền nhân trực hệ từ dưới lên: **Cha/Mẹ $\rightarrow$ Ông/Bà nội $\rightarrow$ Cụ / Tiền nhân cao nhất biết tên**, kèm Chi/Phái.
  * **Câu hỏi Chốt Điểm neo (`Anchor Discovery Question`):**
    * **`KNOWN_EP` (Đã xác định được điểm nối trên Cây Chính):** Chọn hoặc mô tả người thân trên Cây Chính để Admin gắn trực tiếp lúc duyệt.
    * **`UNKNOWN_EP` (Chưa xác định được điểm nối — Nhánh thất lạc / khuyết đời trung gian):** Nhập **Tên gợi nhớ nhánh (`lot_title`)** và **Nguồn sử liệu (`source_citation`)** $\rightarrow$ Tự động gắn cờ `needs_unanchored_grant = true`.
* **Nhóm `G4` — Người giới thiệu trong họ (Bắt buộc):**
  * Họ và tên + Số điện thoại của người thân trong họ giới thiệu để Greeter / `CLAN_ADMIN` liên hệ xác minh ngoại tuyến.

### 4.3 Quy tắc SSOT & Vòng đời Sử dụng `rap_seed` (Chống Nhân bản Dữ liệu)
1. **Nguồn sự thật duy nhất (SSOT):** Toàn bộ JSON `rap_seed` chỉ lưu **một bản duy nhất** tại `onboarding_cases.metadata.rap_seed`. Bảng `user_member_links.metadata` chỉ lưu khóa tham chiếu **`source_onboarding_case_id`** và nhánh quyền **`unanchored_grant`**, tuyệt đối không nhân bản dữ liệu.
2. **Cơ chế Cấp quyền Gợi ý (Pre-checked Grant) tại bước Duyệt RP/OP:**
   * Khi `rap_seed.clan_join_plan.needs_unanchored_grant === true`, giao diện duyệt RP/OP hiển thị sẵn khối cấp `UNANCHORED_GRANT` ở trạng thái **đã tích chọn mặc định**, nhưng `CLAN_ADMIN` có toàn quyền **bỏ tích (từ chối cấp grant)** kèm lý do.
   * Nếu người dùng đã có `UNANCHORED_GRANT` còn hiệu lực (`expires_at > NOW()`), hệ thống hiển thị trạng thái hiện tại để Admin chọn *Giữ nguyên* hoặc *Gia hạn / Tăng hạn mức*.
3. **Vòng đời Tiêu thụ Hạt giống (`One-Time Seed Consumption`):**
   * `rap_seed` chỉ tự động nạp (auto-prefill) cho **lô MFO 5L đầu tiên** (`rap_seed.consumed_by_proposal_id`) sau khi duyệt RP/OP; các lô thứ 2 trở đi của user mở ở trạng thái sạch bình thường.

---

## 5. Quy trình Điều phối & 3 Chế độ Ràng buộc Hướng Vẽ Canvas 5L

### 5.1 Ma trận Điều phối 3 Chế độ Sau Khi `Duyệt` RP/OP

| Chế độ MFO | Điều kiện kích hoạt từ `rap_seed` & Duyệt RP/OP | Quyền & Cài đặt `Line 0` | Ràng buộc Hướng Vẽ Canvas 5L | Luồng Thẩm định & Phê duyệt |
| :--- | :--- | :--- | :--- | :--- |
| **1. `UN-EP` (`UNANCHORED`)** | `intent = CLAN_JOIN`, `anchor_discovery_status = UNKNOWN_EP` và Admin duyệt cấp `UNANCHORED_GRANT`. | `Line 0` khóa ở chế độ **"Chưa xác định điểm nối"** (`origin_member_id = NULL`), điền sẵn `lot_title` & `source_citation`. *(Lưu ý: Nếu người dùng chọn `Line 0` là một `EM` có sẵn trên Sổ Họ, hệ thống tự động chuyển lô sang chế độ `EP` / `ANCHORED` để không tốn quota grant).* | **Bắt buộc vẽ Top-down từ `Line 0` đi xuống `Line 1..4`.** | **Qua 2 Cửa:**<br>• **Cửa 1:** Trưởng chi/Elder thẩm định thế thứ & gợi ý `EP` (**Dotted Box**) + Early Cycle Check.<br>• **Cửa 2:** `CLAN_ADMIN` chốt `EP` (**Solid Box**) & ghi sổ. |
| **2. `EP` Chỉ định sẵn (`ANCHORED` Locked-Origin)** | `intent = CLAN_JOIN` và đã xác định rõ `EP` (`CLAIM_EM` hoặc Admin đã nối được Cha/Mẹ/Mốc neo lúc duyệt RP/OP). | Khóa cứng `Line 0` vào đúng **`EP` đã chỉ định sẵn** (`origin_member_id = EP.id`). | **Chỉ cho phép triển khai Top-down từ `Line 0` (`EP`) đi xuống `Line 1..4`.** Cấm đổi `Line 0` sang người khác trong lô đầu tiên. | **Qua 2 Cửa (Adaptive):**<br>• **Cửa 1:** Duyệt khung ý đồ (tự động chuyển Cửa 2 nếu EU đã nhập đủ 100% chi tiết).<br>• **Cửa 2:** Kiểm tra `Member Reuse Alert` & ghi sổ. |
| **3. `Clan-Setup` (Lập dòng họ mới)** | `intent = CLAN_SETUP` đã được `SYSTEM_ADMIN` duyệt mở không gian Sandbox 30 ngày. | Không cần `UNANCHORED_GRANT`. Tự động nạp `earliest_ancestor_name` (hoặc chính Trưởng họ) vào `Line 0`. | **Tự do vẽ 2 chiều (cả Top-down lẫn Bottom-up)** trong giới hạn cửa sổ **tối đa 5 đời liên tục (`total_depth <= 5`)**; hệ thống tự chuẩn hóa nút cao nhất thành `Line 0` khi lưu. | **`Auto-Pass Gate 1`:** Bỏ qua bước thẩm định Cửa 1 thủ công vì người sáng lập và người phê duyệt cuối là cùng một người (`CLAN_ADMIN`); hệ thống tự động chạy `Early Cycle Check` + `total_depth <= 5`, đặt `gate1.plan_ok = true` (`mode = 'AUTO_PASS_CLAN_SETUP'`) và chuyển thẳng sang **Cửa 2** để ghi sổ. |

### 5.2 Phân tách "Dotted Box" (Cửa 1) và "Solid Box" (Cửa 2)
* **Tại Cửa 1 (`AdminMfoPlanPage` — Chế độ Thẩm định Khung):**
  * Với lô `UN-EP`, đề xuất điểm neo của Trưởng chi/Elder (`proposedAnchorMemberId`) hiển thị dưới dạng **Dotted Box** (viền nét đứt màu hổ phách, nhãn *"Đề xuất điểm neo Cửa 1 — Chưa ghi sổ"*), kèm kiểm tra vòng lặp sớm `assertEarlyNoCycleWithProposedAnchor`.
* **Tại Cửa 2 (`AdminMfoPlanPage` — Chế độ Phê duyệt & Ghi sổ):**
  * `CLAN_ADMIN` xem xét **Dotted Box** từ Cửa 1; nếu chọn điểm neo khác đề xuất Cửa 1 bắt buộc nhập giải trình $\ge 15$ ký tự (`INV-07`). Khi bấm duyệt ghi sổ, điểm neo chuyển thành **Solid Box** chính thức trên Cây Chính.

### 5.3 Xử lý Cổng `EP Ready?` & Các Lối thoát Chống Deadlock tại Cửa 2
1. **Cổng `EP Ready?` sau Cửa 1 của nhánh `UN-EP`:**
   * **`EP Ready? = Yes`:** Cửa 1 đã gợi ý được `Dotted Box` (`proposedAnchorMemberId != NULL`) $\rightarrow$ Chuyển sang Cửa 2 kèm thông tin gợi ý sẵn.
   * **`EP Ready? = No`:** Cửa 1 chưa nhận diện được điểm neo (`proposedAnchorMemberId = NULL`) $\rightarrow$ Phiếu vẫn chuyển sang Cửa 2 kèm cảnh báo *"Cửa 1 chưa xác định được điểm neo — Cửa 2 cần tham vấn Hội đồng để chốt điểm neo trước khi ghi sổ"*.
2. **Ba lối thoát bắt buộc tại Cửa 2 (Ngăn treo hàng đợi):**
   * **Lối thoát 1 (`Chốt EP & Ghi sổ`):** `CLAN_ADMIN` chọn được `resolvedAnchorMemberId` hợp lệ $\rightarrow$ Mở khóa nút duyệt ghi sổ.
   * **Lối thoát 2 (`Trả về Cửa 1` — `POST /api/mfo/plans/:id/result/return-to-gate1`):** Trả phiếu về hàng đợi Cửa 1 kèm ghi chú yêu cầu Trưởng chi/Elder tiếp tục xác minh điểm neo.
   * **Lối thoát 3 (`Trả về người khai` — `NEEDS_REVISION`):** Yêu cầu EU bổ sung thêm thông tin tiền nhân hoặc phả liệu.
   * **Cảnh báo quá hạn SLA Cửa 2 (`14` ngày):** Phiếu `UN-EP` nằm ở Cửa 2 quá `14` ngày chưa chốt được điểm neo sẽ tự động gắn nhãn nhắc việc ưu tiên trên bảng điều khiển của `CLAN_ADMIN`.

---

## 6. Hợp đồng Dữ liệu & API Kết nối RP/OP $\leftrightarrow$ MFO

| Endpoint | Phương thức | Mô tả mở rộng V2.1 |
| :--- | :---: | :--- |
| `/api/auth/register` & `/api/membership/cases` | `POST` | Tiếp nhận `rap_seed` (`G1..G4`, `sp_eu`, `sp_core`, `sp_extended`), chạy `Multi-Factor Deduplication` và lưu duy nhất tại `onboarding_cases.metadata.rap_seed`. |
| `/api/auth/process-approval` & `/api/membership/cases/:caseId/approve` | `POST` | Khi `newStatus = 'DA_DUYET'`: kiểm tra xác nhận trùng EU (`score >= 75` bắt buộc `confirmDistinctPerson = true`); nếu Admin chấp thuận cấp quyền (`grantUnanchored = true`), gọi `grantUnanchoredAccess` trong cùng transaction ACID và lưu `source_onboarding_case_id` vào `user_member_links.metadata`. |
| `/api/mfo/plans/seed-context` *(Mới)* | `GET` | Đọc `source_onboarding_case_id` $\rightarrow$ `onboarding_cases.metadata.rap_seed` (nếu chưa tiêu thụ) và `unanchored_grant`: trả về chế độ MFO (`UN_EP`, `EP_LOCKED`, hoặc `CLAN_SETUP`), hướng vẽ (`TOP_DOWN_ONLY` vs `BIDIRECTIONAL_5L`), `autoPassGate1` (`true` nếu `CLAN_SETUP`), và dữ liệu `Line 0` điền sẵn. |
| `/api/mfo/plans` & `/api/mfo/plans/draft` | `POST` | Thực thi chốt chặn hướng vẽ (`TOP_DOWN_ONLY` vs `total_depth <= 5`), tự chuyển sang `ANCHORED` nếu `Line 0` chọn `EM` có sẵn, và thực thi **`Auto-Pass Gate 1`** (`gate1.plan_ok = true`, `mode = 'AUTO_PASS_CLAN_SETUP'`) khi `lot_mode === 'CLAN_SETUP'`. |
| `/api/mfo/plans/:id/result/return-to-gate1` *(Mới)* | `POST` | Cho phép Cửa 2 trả phiếu `UN-EP` chưa chốt được điểm neo về lại Cửa 1 để Trưởng chi/Elder đối chiếu thêm. |

---

## 7. Tiêu chí Nghiệm thu & Ma trận Kiểm thử Đầu-Cuối (`QA-E2E-01` $\rightarrow$ `QA-E2E-12`)

| Mã QA | Kịch bản kiểm thử End-to-End | Tiêu chí Đạt chuẩn (Pass Criteria) |
| :--- | :--- | :--- |
| **QA-E2E-01** | **Phát hiện trùng EU đa chiều (`score >= 75`):** Guest đăng ký mới với SĐT khác nhưng trùng `Họ tên + Năm sinh + Tên Cha` với một tài khoản đã duyệt. | Hệ thống cảnh báo nghi trùng và khóa nút Phê duyệt của Admin cho đến khi tích xác nhận *"Đây là 2 người khác nhau trùng tên"*. |
| **QA-E2E-02** | **Khóa hồ sơ `EM` đã có chủ:** Guest chọn `EM` đã gắn với một tài khoản đang hoạt động (`DA_DUYET`). | Hệ thống cảnh báo rõ hồ sơ đã có chủ quản và ngăn tạo tài khoản trùng lặp nhận cùng 1 nút. |
| **QA-E2E-03** | **Tứ giác chống `Same-Name Trap`:** Tìm kiếm trên Sổ Họ hoặc `Member Reuse Alert` có 2 người trùng tên. | Thẻ kết quả hiển thị đầy đủ 4 thông tin: *Họ tên + Năm sinh + Tên Cha/Mẹ & Vợ/Chồng + Chi phái/Quê quán*. |
| **QA-E2E-04** | **Phân tầng `SP-CORE` ở RAP:** Người cao tuổi chỉ điền 5 trường `SP-CORE` ở RAP mà bỏ trống `SP-EXTENDED`. | Hệ thống cho phép nộp hồ sơ RP/OP hợp lệ mà không chặn lỗi thiếu trường mở rộng. |
| **QA-E2E-05** | **Pre-checked `UNANCHORED_GRANT` & Quyền từ chối của Admin:** Guest chọn `G1.3` + `UNKNOWN_EP`; Admin duyệt RP/OP. | Khối cấp grant được tích sẵn; nếu giữ tích thì user có grant ngay sau duyệt; nếu Admin bỏ tích thì user được duyệt vào họ nhưng không cấp grant. |
| **QA-E2E-06** | **Tự chuyển `ANCHORED` nếu chọn `EM` làm `Line 0`:** User mở MFO và chọn một `EM` trên Sổ Họ làm `Line 0`. | Hệ thống tự động đặt `lot_mode = 'ANCHORED'`, không tiêu tốn quota `UNANCHORED_GRANT`. |
| **QA-E2E-07** | **Ràng buộc Top-down trên Canvas `UN-EP`:** User mở MFO ở chế độ `UN-EP`. | `Line 0` hiển thị *"Chưa xác định điểm nối"*, chỉ cho vẽ Top-down đi xuống `Line 1..4`. |
| **QA-E2E-08** | **Ràng buộc Top-down từ `EP` chỉ định sẵn:** User đã có `EP` cố định từ RP/OP mở MFO. | `Line 0` khóa cứng vào đúng `EP` đã chỉ định, chỉ cho phép thêm vợ/chồng và con cháu đi xuống `Line 1..4`. |
| **QA-E2E-09** | **`Clan-Setup` 2 chiều & `Auto-Pass Gate 1`:** `CLAN_ADMIN` của họ mới dựng khung phả đồ gốc (vẽ 2 chiều trong giới hạn 5 đời) và trình duyệt. | Hệ thống tự động kiểm tra `Early Cycle Check` & `total_depth <= 5`, tự đặt `gate1.plan_ok = true` (`AUTO_PASS_CLAN_SETUP`) và chuyển thẳng sang **Cửa 2**. |
| **QA-E2E-10** | **Dotted Box (Cửa 1) $\rightarrow$ Solid Box (Cửa 2):** Lô `UN-EP` qua Cửa 1 được gợi ý điểm neo (`EP Ready? = Yes`), sau đó Cửa 2 duyệt ghi sổ. | Cửa 1 hiển thị điểm neo dạng **Dotted Box**; Cửa 2 duyệt xong chuyển thành **Solid Box** chính thức trên Cây Chính. |
| **QA-E2E-11** | **Lối thoát chống Deadlock khi `EP Ready? = No`:** Phiếu `UN-EP` sang Cửa 2 khi Cửa 1 chưa gợi ý được điểm neo. | Nút ghi sổ Cửa 2 khóa nếu chưa chọn `EP`; Admin có thể **Trả về Cửa 1** hoặc **Trả về người khai** để bổ sung sử liệu. |
| **QA-E2E-12** | **Tiêu thụ `rap_seed` 1 lần:** User lập xong lô MFO đầu tiên rồi mở lô MFO thứ 2. | Lô 1 tự động điền sẵn từ `rap_seed`; lô 2 mở trạng thái sạch mới, không lặp lại dữ liệu của lô 1. |