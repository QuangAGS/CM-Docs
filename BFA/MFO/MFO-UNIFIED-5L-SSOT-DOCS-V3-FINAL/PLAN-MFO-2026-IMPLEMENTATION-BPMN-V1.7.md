# Quy trình Nghiệp vụ Hợp nhất MFO (Single 5L Pipeline & Adaptive Two-Gate Governance) — Phiên bản 1.7 (Final Frozen)

**Mã tài liệu:** `PLAN-MFO-2026-BPMN-V1.7`  
**Ngày đóng băng (Freeze Date):** 2026-11-29  
**Phiên bản:** 1.7 (Thay thế V1.6 — Đóng băng Kiến trúc Single 5L Pipeline, xóa bỏ Kho UST độc lập)  
**Trạng thái tài liệu:** **FINAL FROZEN** — Nguồn chân lý duy nhất (SSOT) cho BA, FE (`gia-pha-frontend`), BE (`gia-pha-backend`) và QA  
**Tiêu chuẩn áp dụng:** ISO/IEC/IEEE 29148 (Software Requirements Specification) & BPMN 2.0  

---

## Mục lục & Chỉ mục Tra cứu (Document Index)

* **0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)**
  * 0.1 Bảng Từ viết tắt (Acronyms)
  * 0.2 Định nghĩa Thuật ngữ Nghiệp vụ & Kỹ thuật (Definitions)
* **1. Bối cảnh Nghiệp vụ & Kiến trúc Single 5L Pipeline (Business Context & Architectural Principles)**
  * 1.1 Quy tắc Vàng: "Gắn neo trước, gối đầu sau" (No Chaining Before Anchoring)
  * 1.2 Adaptive Two-Gate trên một Form duy nhất (`PLAN` duyệt khung ý đồ $\rightarrow$ `RESULT` duyệt dữ liệu chi tiết)
  * 1.3 Kiểm soát Tính duy nhất Thành viên & Cảnh báo Tái sử dụng (`Member Reuse Alert`)
* **2. Phân loại 3 Chế độ Khởi tạo & Quy trình Cấp/Thu hồi `UNANCHORED_GRANT`**
* **3. Sơ đồ Tổng quan Hệ sinh thái MFO (End-to-End Landscape)**
* **4. Chi tiết 4 Luồng Nghiệp vụ theo Swimlane BPMN 2.0**
  * 4.1 Luồng 1: Khởi tạo Dòng họ mới (`NEW_CLAN_SETUP`)
  * 4.2 Luồng 2: Gia nhập Dòng họ (`Join Clan` — 2 Cửa & Liên thông `Entity Resolution`)
  * 4.3 Luồng 3: Đóng góp Nhánh Phả đồ 5L (`ANCHORED_5L` & `UNANCHORED_5L_LOT`)
  * 4.4 Luồng 4: Rà soát & Hợp nhất Hồ sơ trùng (`Entity Resolution` — 2 Cửa)
* **5. Sơ đồ Máy Trạng thái Vòng đời (State Machine)**
* **6. Rủi ro & Quy ước Triển khai (Risks & Implementation Conventions)**
* **7. Phụ lục: Mã XML Sơ đồ Swimlane BPMN 2.0 (Import trực tiếp vào diagrams.net)**

---

## 0. Định nghĩa, Thuật ngữ & Từ viết tắt (Definitions, Terms & Acronyms)

### 0.1 Bảng Từ viết tắt (Acronyms)

| Từ viết tắt | Thuật ngữ đầy đủ | Ý nghĩa chuẩn trong hệ thống |
| :--- | :--- | :--- |
| **MFO** | My Family Organization | Phân hệ quản lý tổ chức dòng họ và biên tập gia phả trên hệ thống. |
| **5L** | 5-Level Window | Cửa sổ 5 đời trực hệ liên tục (`Line 0` đến `Line 4`) của một lô trình duyệt. |
| **SSOT** | Single Source of Truth | Nguồn dữ liệu chân lý duy nhất (Cây Chính và bộ tài liệu đã đóng băng). |
| **EU** | End User | Người dùng cuối truy cập hệ thống (chưa nhất thiết liên kết vào dòng họ). |
| **EEU** | Existing End User | Người dùng cuối đã có tài khoản và được liên kết hợp lệ vào dòng họ (`DA_DUYET`). |
| **EM** | Existing Member | Hồ sơ thành viên đã tồn tại trong sổ Họ / trên Cây Chính (`members`). |
| **MWL** | Member Who Logs / Declarant | Thành viên trực tiếp lập tờ khai đóng góp phả đồ. |
| **UM** | Unknown Member | Nút giữ chỗ cho thành viên ở đời trung gian chưa rõ tên (do Admin tạo). |
| **CLAN_ADMIN** | Clan Administrator | Quản trị viên dòng họ — người phê duyệt chính thức ở **Cửa 2**. |
| **ELDER** | Clan Elder | Bô lão / người cao tuổi am hiểu lịch sử, thế thứ dòng họ (thẩm định **Cửa 1**). |
| **BRANCH_HEAD** | Branch Head (`TRUONG_CHI`) | Trưởng chi / phái / nhánh nắm rõ vai vế chi mình (thẩm định **Cửa 1**). |
| **SELF** | Self-Declaration Mode | Chế độ tự khai: người khai (`MWL`) có mặt trực tiếp trong 5 đời của tờ khai. |
| **PROXY** | Proxy Declaration Mode | Chế độ khai hộ: người được Admin/Hội đồng ủy quyền khai cho một chi phái nhiều đời. |
| **BPMN** | Business Process Model and Notation | Ký hiệu mô hình hóa quy trình nghiệp vụ chuẩn quốc tế 2.0. |

### 0.2 Định nghĩa Thuật ngữ Nghiệp vụ & Kỹ thuật (Definitions)

* **Cây Chính (`Canonical Tree`):** Đồ thị phả hệ chính thức duy nhất của một dòng họ (`tenant_id`), lưu trữ các bản ghi `members` đã xác thực và các cạnh huyết thống `parentages` (`review_status = ACCEPTED`).
* **Single 5L Pipeline (`proposals`):** Đường ống dữ liệu thống nhất duy nhất của toàn bộ phân hệ MFO. Mọi đóng góp phả đồ (kể cả chưa có điểm neo) đều là **một lô 5L đơn lẻ** lưu trong bảng `proposals`, không tạo thực thể `UST` hay bảng `small_trees` độc lập.
* **Lô 5L Chưa Gắn Neo (`UNANCHORED_5L_LOT`):** Một lô 5L duy nhất (tối đa 5 đời `Line 0..4`) có `origin_member_id = NULL` vì người khai chưa xác định được nhánh nhà mình gắn vào vị trí nào trên Cây Chính. Chỉ được tạo trong chế độ `NEW_CLAN_SETUP` hoặc khi được Admin cấp quyền `UNANCHORED_GRANT`.
* **Ủy quyền Lập Lô Chưa Neo (`UNANCHORED_GRANT`):** Quyết định cấp quyền có thời hạn (`expires_at`, quy định từ `7` đến `30` ngày) và có hạn mức cấu hình được (`max_open_unanchored_lots`, mặc định = `2`) do `CLAN_ADMIN` cấp cho một `EEU` cụ thể để lập lô `UNANCHORED_5L_LOT`.
* **Cửa 1 (`Gate 1` — Thẩm định Khung Ý đồ `PLAN`):** Bước thẩm định của Trưởng chi (`BRANCH_HEAD`) hoặc Bô lão (`ELDER`). Cửa 1 **chỉ xét duyệt khung quan hệ 5 đời** (`Line 0` có điểm neo hay cần xác định, quan hệ cha-con/vợ-chồng/anh-em hợp lý về thế thứ, và đề xuất điểm neo trên Cây Chính nếu là `UNANCHORED_5L_LOT`), **không bắt buộc kiểm tra hay duyệt thông tin chi tiết cá nhân**.
* **Cửa 2 (`Gate 2` — Phê duyệt Hồ sơ Chi tiết `RESULT` & Ghi sổ):** Bước phê duyệt chính thức của `CLAN_ADMIN`. Cửa 2 kiểm tra **100% nút khung đã được điền đủ thông tin chi tiết**, rà soát cảnh báo tái sử dụng thành viên Sổ Họ, chốt điểm neo chính thức (nếu là `UNANCHORED_5L_LOT`) và ghi nhận lên Cây Chính.
* **Cảnh báo Tái sử dụng Thành viên (`Member Reuse Alert`):** Cơ chế tự động cảnh báo cho EU khi tra cứu/nhập thành viên ở bước cụ thể hóa hồ sơ để EU nhận diện `EM` đã có trên Sổ Họ và tái sử dụng lại, đồng thời tự động gắn cờ báo Admin kiểm tra tại Cửa 2.

---

## 1. Bối cảnh Nghiệp vụ & Kiến trúc Single 5L Pipeline (Business Context & Architectural Principles)

### 1.1 Quy tắc Vàng: "Gắn neo trước, gối đầu sau" (No Chaining Before Anchoring)
Để triệt tiêu hoàn toàn rủi ro phát sinh các đồ thị tạm nhiều lát cắt trước khi có điểm neo (vốn gây phức tạp khi kiểm tra vòng lặp, tái sử dụng thành viên và tính lại đời):
* Một lô `UNANCHORED_5L_LOT` (`origin_member_id = NULL`) chỉ được phép tồn tại dưới dạng **một lô 5L độc lập duy nhất** (tối đa 5 đời từ `Line 0` đi xuống `Line 4`).
* **Cấm gối đầu khi chưa gắn neo:** Không cho phép tạo lô 5L thứ hai nối vào một nút nằm trong lô `UNANCHORED_5L_LOT` đang chờ duyệt.
* **Gối đầu sau khi gắn neo:** Ngay sau khi lô 1 được Cửa 2 gắn điểm neo và ghi lên Cây Chính (`APPROVED`), toàn bộ thành viên của lô 1 đã trở thành `EM` chính thức trên Cây Chính. Khi đó, người dùng mở lô 5L tiếp theo theo chế độ `ANCHORED_5L` bình thường để khai tiếp đời thứ 6 trở đi.

### 1.2 Adaptive Two-Gate trên một Form duy nhất
Nhằm giữ trọn kỷ luật kiểm soát 2 cửa mà **không ép người cao tuổi (`EEU`) phải quay lại biểu mẫu nhiều lần**:
* **Trên cùng một giao diện biên tập 5L**, mỗi nút có 2 lớp dữ liệu: **Lớp Khung quan hệ (`PLAN`)** và **Lớp Hồ sơ chi tiết (`RESULT`)**.
* EU có thể chọn 1 trong 2 cách thao tác tùy theo sự sẵn sàng của mình:
  * **Cách 1 (Làm tuần tự 2 chặng):** Chỉ dựng khung quan hệ `Line 0..4` rồi bấm **Trình Cửa 1**; sau khi Cửa 1 duyệt khung mới quay lại điền chi tiết từng nút và bấm **Trình Cửa 2**.
  * **Cách 2 (Nhập đủ ngay từ đầu — Adaptive):** Nhập luôn cả khung quan hệ lẫn thông tin chi tiết thành viên ngay từ lần mở form đầu tiên và bấm **Trình duyệt**. Khi đó, hệ thống tự động đưa phiếu qua **Cửa 1** trước, và sau khi Cửa 1 duyệt khung ý đồ, phiếu tự động chuyển tiếp sang hàng đợi **Cửa 2** mà **EU không cần mở lại form hay bấm trình lại lần thứ hai**.
* **Ranh giới trách nhiệm bất biến:** Dù EU chọn Cách 1 hay Cách 2, **Cửa 1 luôn chỉ duyệt khung ý đồ (không duyệt chi tiết), và Cửa 2 luôn kiểm tra 100% nút đủ thông tin chi tiết trước khi ghi sổ**.

### 1.3 Kiểm soát Tính duy nhất Thành viên & Cảnh báo Tái sử dụng (`Member Reuse Alert`)
* Trong mọi thao tác nhập/tra cứu thành viên, hệ thống quét Sổ Họ (Cây Chính) và hiển thị cảnh báo kèm thông tin đối chiếu (Họ tên, năm sinh, tên Cha/Mẹ, đời thứ, chi/nhánh) để EU quyết định tái sử dụng `EM` có sẵn thay vì tạo bản ghi trùng.
* Khi EU chọn tái sử dụng `EM` có sẵn, hệ thống tự động gắn cờ `is_reused_existing_member = true` để cảnh báo trực tiếp cho `CLAN_ADMIN` tại Cửa 2.

---

## 2. Phân loại 3 Chế độ Khởi tạo & Quy trình Cấp/Thu hồi `UNANCHORED_GRANT`

| Tiêu chí | 1. `NEW_CLAN_SETUP` *(Lập họ mới)* | 2. `ANCHORED_5L` *(Đã có điểm neo)* | 3. `UNANCHORED_5L_LOT` *(Lô 5L chưa neo)* |
| :--- | :--- | :--- | :--- |
| **Đối tượng được phép tạo** | Duy nhất `CLAN_ADMIN` khi Cây Chính rỗng (`0` thành viên). | Mọi thành viên `EEU` (`SELF` hoặc `PROXY`). | Chỉ `EEU` (`SELF`) đang có **`UNANCHORED_GRANT`** còn hiệu lực. *(Cấm dùng cho `PROXY`)*. |
| **Lựa chọn tại `Line 0`** | Admin khởi tạo Thủy tổ / Cụ tổ (`origin_member_id = NULL`). | Bắt buộc **[Chọn từ Sổ Họ]** (`origin_member_id != NULL`). | Chọn **[Cần xác định]** (`origin_member_id = NULL`), nhập tên gợi nhớ lô & nguồn sử liệu. |
| **Gối đầu nhiều đời** | Gối đầu trực tiếp trên Cây Chính sau khi lưu lô trước. | Gối đầu trực tiếp trên Cây Chính sau khi duyệt lô trước. | **Cấm gối đầu trước khi gắn neo.** Chỉ được gối đầu sau khi Cửa 2 đã gắn neo và ghi lô này lên Cây Chính. |
| **Quy trình 2 Cửa** | **Qua 2 cửa** (Cửa 1 chốt khung $\rightarrow$ Cửa 2 chốt hồ sơ & ghi thẳng Cây Chính). | **Qua 2 cửa** (Cửa 1 duyệt khung $\rightarrow$ Cửa 2 duyệt chi tiết & ghi dưới điểm neo). | **Qua 2 cửa** (Cửa 1 duyệt khung & gợi ý neo $\rightarrow$ Cửa 2 duyệt chi tiết, chốt điểm neo & ghi Cây Chính). |

### Quy trình Cấp & Thu hồi `UNANCHORED_GRANT`
1. **Cấp quyền:** `CLAN_ADMIN` mở hồ sơ thành viên `EEU`, bật quyền `UNANCHORED_GRANT` với 2 tham số:
   * `max_open_unanchored_lots`: Hạn mức số lô `UNANCHORED` đang mở cùng lúc (giá trị cấu hình theo tenant/user, **mặc định = `2`** để đủ cho cả nhánh bên nội và bên ngoại).
   * `expires_at`: Thời hạn hiệu lực của quyền (**tối thiểu `7` ngày, tối đa `30` ngày** kể từ lúc cấp).
2. **Thu hồi & Hết hạn:**
   * `CLAN_ADMIN` có thể bấm **Thu hồi quyền** bất cứ lúc nào (các lô đã nộp trước thời điểm thu hồi vẫn được xử lý tiếp, nhưng EU không thể tạo lô `UNANCHORED` mới).
   * Khi quá `expires_at`, hệ thống tự động khóa quyền tạo mới; xem chi tiết xử lý các lô đang dở dang tại **Mục 6 (Rủi ro & Quy ước Triển khai)**.

---

## 3. Sơ đồ Tổng quan Hệ sinh thái MFO (End-to-End Landscape)

```mermaid
flowchart LR
    classDef startEnd fill:#1e293b,stroke:#0f172a,color:#fff
    classDef gate1 fill:#fef3c7,stroke:#d97706,color:#92400e
    classDef gate2 fill:#eff6ff,stroke:#2563eb,color:#1e3a8a
    classDef core fill:#ecfdf5,stroke:#059669,color:#065f46,stroke-width:2px

    Start((Bắt đầu)):::startEnd --> Mode{Chế độ khởi tạo<br/>Lô 5L?}

    Mode -->|CLAN_ADMIN lập họ mới| M_Setup[NEW_CLAN_SETUP<br/>Line 0 = Thủy tổ]:::gate1
    Mode -->|Mặc định EEU| M_Anch[ANCHORED_5L<br/>Line 0 = EM Sổ Họ]:::gate1
    Mode -->|Có UNANCHORED_GRANT| M_Unanch[UNANCHORED_5L_LOT<br/>Line 0 = Cần xác định]:::gate1

    M_Setup & M_Anch & M_Unanch --> Form[Adaptive 5L Form<br/>Vẽ khung Line 0..4 + Nhập chi tiết nếu sẵn sàng]:::gate1

    Form --> G1[CỬA 1: Elder / Trưởng chi<br/>Chỉ duyệt Khung Ý đồ & Đề xuất neo]:::gate1
    G1 -->|Khung đạt plan_ok=true| CheckFull{Đã điền đủ<br/>100% nút?}
    CheckFull -->|Chưa đủ| FillDetail[EU bổ sung hồ sơ nút trống<br/>+ Cảnh báo Reuse EM]:::gate2
    FillDetail --> CheckFull
    CheckFull -->|Đủ 100% nút| G2[CỬA 2: CLAN_ADMIN<br/>Duyệt chi tiết, Cảnh báo Reuse & Gắn neo]:::gate2

    G2 -->|Nếu Line 0 trùng EM Sổ Họ| ER[Entity Resolution<br/>Gộp về Canonical ID]:::core
    G2 -->|Gắn neo & Ghi sổ| MainTree[(CÂY CHÍNH<br/>Canonical SSOT)]:::core
    ER --> MainTree

    MainTree -->|Mở lô 5L tiếp theo| Mode
```

---

## 4. Chi tiết 4 Luồng Nghiệp vụ theo Swimlane BPMN 2.0

### 4.1 Luồng 1: Khởi tạo Dòng họ mới (`NEW_CLAN_SETUP`)
* `CLAN_ADMIN` khởi tạo Tenant mới (Cây Chính rỗng), lập lô 5L đầu tiên bắt đầu từ `Line 0` (Thủy tổ/Cụ tổ) đi xuống `Line 1..4`, hoàn tất 2 bước khung & chi tiết để ghi nhận khung gốc lên Cây Chính (`LEGACY_BASELINE`), sau đó dùng cơ chế gối đầu (`ANCHORED_5L`) để nhập tiếp các thế hệ sâu hơn.

### 4.2 Luồng 2: Gia nhập Dòng họ (`Join Clan` — 2 Cửa & Liên thông `Entity Resolution`)
* `EU` gửi yêu cầu gia nhập $\rightarrow$ **Cửa 1** (Elder/Trưởng chi thẩm định vai vế) $\rightarrow$ **Cửa 2** (`CLAN_ADMIN` phê duyệt gắn `user_member_links`).
* Khi phát hiện hồ sơ `EM` nghi trùng trên Cây Chính, Admin chuyển sang `/admin/entity-resolution?sourceId=...&targetId=...&fromJoinRequest=:requestId` để gộp về `Canonical ID` rồi quay lại tự động điền `mergedTargetId` và hoàn tất phê duyệt.

### 4.3 Luồng 3: Đóng góp Nhánh Phả đồ 5L Hợp nhất (`ANCHORED_5L` & `UNANCHORED_5L_LOT`)

```mermaid
flowchart TD
    classDef event fill:#1e293b,stroke:#0f172a,color:#fff
    classDef task fill:#f8fafc,stroke:#475569,color:#0f172a
    classDef gate1 fill:#fffbeb,stroke:#d97706,color:#92400e
    classDef gate2 fill:#eff6ff,stroke:#2563eb,color:#1e3a8a
    classDef core fill:#ecfdf5,stroke:#059669,color:#065f46

    subgraph EULane [Thành viên khai báo - EEU]
        S3((Bắt đầu)):::event --> L0{Line 0 chọn<br/>thế nào?}
        L0 -->|Chọn từ Sổ Họ - Mặc định| A0[ANCHORED_5L: Gắn origin_member_id]:::task
        L0 -->|Cần xác định - Có Grant| U0[UNANCHORED_5L_LOT: origin_member_id = NULL]:::task
        A0 & U0 --> F1[Lập khung quan hệ Line 0..4<br/>+ Có thể điền luôn chi tiết thành viên]:::task
        F1 --> SUB1[Trình duyệt -> SUBMITTED_PLAN]:::task
        SUB1 -.-> WD[Rút yêu cầu trước khi duyệt -> CANCELLED]:::task
    end

    subgraph Gate1Lane [Cửa 1: Elder / Trưởng chi - Chỉ duyệt Khung Ý đồ]
        SUB1 --> G1_R[Xem khung quan hệ & Line 0<br/>Không bắt buộc kiểm tra chi tiết cá nhân]:::gate1
        G1_R --> G1_U{Là lô<br/>UNANCHORED?}
        G1_U -->|Có| G1_P[Gợi ý điểm neo trên Cây Chính<br/>+ Chạy Early DFS Cycle Check]:::gate1
        G1_U -->|Không| G1_V[Xác nhận đúng khung điểm neo]:::gate1
        G1_P & G1_V --> G1_OK[Duyệt Khung Cửa 1 -> plan_ok = true]:::gate1
    end

    subgraph AdaptiveCheck [Điều phối Tự động Adaptive Two-Gate]
        G1_OK --> HAS_FULL{EU đã điền đủ<br/>100% nút từ đầu?}
        HAS_FULL -->|Chưa đủ| EU_FILL[EU bổ sung chi tiết các nút khung trống<br/>+ Cảnh báo đối chiếu Reuse EM Sổ Họ]:::task
        EU_FILL --> HAS_FULL
        HAS_FULL -->|Đủ 100% nút| SUB2[Tự động / Bấm chuyển sang Cửa 2<br/>SUBMITTED_RESULT]:::gate2
    end

    subgraph Gate2Lane [Cửa 2: CLAN_ADMIN - Duyệt Chi tiết & Gắn neo]
        SUB2 --> G2_CHK[Kiểm tra 100% nút đủ thông tin<br/>& Rà soát cờ cảnh báo Reuse EM]:::gate2
        G2_CHK --> G2_U{Là lô<br/>UNANCHORED?}
        G2_U -->|Có| G2_ANC[Chốt điểm neo chính thức & Kiểu quan hệ<br/>Giải trình >= 15 ký tự nếu khác Cửa 1]:::gate2
        G2_U -->|Không| G2_DIRECT[Xác nhận ghi dưới origin_member_id]:::gate2
        G2_ANC --> SAME_P{Kiểu quan hệ là<br/>SAME_PERSON?}
        SAME_P -->|Có| ER_FLOW[Mở Entity Resolution Wizard FE-01]:::core
        SAME_P -->|Không| COMMIT[Phê duyệt Cửa 2 -> APPROVED]:::core
        G2_DIRECT --> COMMIT
        ER_FLOW --> COMMIT
    end

    COMMIT --> SYS_END((Ghi Cây Chính + USER_CONTRIBUTION<br/>Sẵn sàng gối đầu lô 5L tiếp theo)):::event
```

### 4.4 Luồng 4: Rà soát & Hợp nhất Hồ sơ trùng (`Entity Resolution` — 2 Cửa)
* Giữ nguyên quy chuẩn kiểm soát 2 cửa của `AMEND-MFO-2026-02` (v2.2): bắt buộc tích chọn xác nhận đã tham vấn Elder/Trưởng chi + nhập ghi chú đối chứng $\ge 15$ ký tự lưu `audit_log`; bảo toàn toàn bộ `member_generation_assertions` (Tầng 2) và bật `Canonical Redirect`.

---

## 5. Sơ đồ Máy Trạng thái Vòng đời (State Machine)

```mermaid
stateDiagram-v2
    [*] --> DRAFT: Khởi tạo lô 5L (ANCHORED hoặc UNANCHORED có Grant)
    DRAFT --> DRAFT: Chỉnh sửa khung quan hệ / hồ sơ chi tiết
    DRAFT --> [*]: Chủ sở hữu xóa mềm bản nháp (deleted_at != NULL)
    DRAFT --> SUBMITTED_PLAN: Trình duyệt Cửa 1 (Khung ý đồ)

    SUBMITTED_PLAN --> NEEDS_REVISION_PLAN: Cửa 1 trả về chỉnh sửa khung
    NEEDS_REVISION_PLAN --> SUBMITTED_PLAN: EU sửa khung và trình lại
    SUBMITTED_PLAN --> CANCELLED: Chủ sở hữu rút yêu cầu (USER_WITHDRAWN) / Cửa 1 từ chối / Grant hết hạn

    SUBMITTED_PLAN --> PLAN_APPROVED: Cửa 1 duyệt khung (Nếu chưa đủ chi tiết)
    SUBMITTED_PLAN --> SUBMITTED_RESULT: Cửa 1 duyệt khung & EU đã điền đủ 100% chi tiết từ đầu (Adaptive)

    PLAN_APPROVED --> SUBMITTED_RESULT: EU điền đủ 100% nút chi tiết & trình Cửa 2
    SUBMITTED_RESULT --> NEEDS_REVISION_RESULT: Cửa 2 trả về bổ sung hồ sơ
    NEEDS_REVISION_RESULT --> SUBMITTED_RESULT: EU sửa và trình lại

    SUBMITTED_RESULT --> APPROVED: Cửa 2 chốt điểm neo (nếu UNANCHORED) & Phê duyệt ghi Cây Chính
    SUBMITTED_RESULT --> REJECTED: Cửa 2 từ chối

    APPROVED --> [*]
    CANCELLED --> [*]
    REJECTED --> [*]
```

---

## 6. Rủi ro & Quy ước Triển khai (Risks & Implementation Conventions)

1. **Tham số hóa Hạn mức `UNANCHORED_GRANT` (`max_open_unanchored_lots`):**
   * Giá trị mặc định **`2`** (đáp ứng đồng thời tối đa 2 nhánh chưa rõ điểm nối, ví dụ 1 nhánh bên nội và 1 nhánh bên ngoại) **phải được lưu dưới dạng cấu hình động** trong `system_configs` (`MFO_DEFAULT_UNANCHORED_QUOTA = 2`) và cho phép `CLAN_ADMIN` điều chỉnh riêng trên từng phiếu cấp quyền `UNANCHORED_GRANT`, tuyệt đối **không hard-code** trong mã nguồn FE/BE.
2. **Quy định Thời hạn & Xử lý Hết hạn của `UNANCHORED_GRANT`:**
   * Thời hạn cấp quyền (`duration_days`) bắt buộc nằm trong khoảng **tối thiểu `7` ngày và tối đa `30` ngày** (mặc định `14` ngày).
   * Hành vi tự động khi quá thời điểm `expires_at` (do worker quét định kỳ mỗi giờ thực thi):
     * **Nếu lô đang ở trạng thái `DRAFT` (chưa trình Cửa 1):** Hệ thống tự động chuyển trạng thái sang **`CANCELLED`** với lý do `GRANT_EXPIRED` (bảo toàn bản ghi mềm để đối chiếu) và gửi thông báo cho EU.
     * **Nếu lô đã trình duyệt (`SUBMITTED_PLAN`, `PLAN_APPROVED`, hoặc `SUBMITTED_RESULT`):** **Không tự động hủy** mà giữ nguyên trên hàng đợi để Cửa 1 / Cửa 2 hoàn tất thẩm định phần công sức EU đã nộp; đồng thời khóa quyền tạo mới lô `UNANCHORED` tiếp theo.
3. **Ranh giới Thẩm định rõ ràng trên Form Thích ứng (Adaptive Two-Gate Boundary):**
   * Khi EU nhập sẵn đầy đủ thông tin thành viên ngay từ bước lập phiếu đầu tiên, **Cửa 1 (`ELDER` / `BRANCH_HEAD`) chỉ có trách nhiệm và giao diện hiển thị tập trung vào Khung quan hệ 5 đời + Điểm neo `Line 0`** (không bắt buộc Cửa 1 phải rà soát từng trường tiểu sử/ngày sinh).
   * Việc kiểm tra 100% độ đầy đủ dữ liệu chi tiết cá nhân, rà soát cờ cảnh báo tái sử dụng thành viên Sổ Họ (`Member Reuse Alert`) và phê duyệt ghi sổ **thuộc hoàn toàn thẩm quyền của Cửa 2 (`CLAN_ADMIN`)**.

---

## 7. Phụ lục: Mã XML Sơ đồ Swimlane BPMN 2.0 (Import trực tiếp vào diagrams.net)

Mở [app.diagrams.net](https://app.diagrams.net/) $\rightarrow$ **Arrange** $\rightarrow$ **Insert** $\rightarrow$ **Advanced** $\rightarrow$ **From Text...** và dán mã XML dưới đây để hiển thị sơ đồ Swimlane 4 làn chuẩn cho **Single 5L Pipeline & Adaptive Two-Gate**:

```xml
<mxGraphModel dx="1320" dy="860" grid="1" gridSize="10" guides="1" tooltips="1" connect="1" arrows="1" fold="1" page="1" pageScale="1" pageWidth="1280" pageHeight="860" math="0" shadow="0">
  <root>
    <mxCell id="0" />
    <mxCell id="1" parent="0" />
    <mxCell id="pool_v17" value="SINGLE 5L PIPELINE &amp; ADAPTIVE TWO-GATE GOVERNANCE (V1.7 FINAL FROZEN)" style="swimlane;childLayout=stackLayout;resizeParent=1;resizeParentMax=0;horizontal=0;startSize=36;horizontalStack=0;fillColor=#f8fafc;strokeColor=#475569;fontStyle=1;fontSize=14;" vertex="1" parent="1">
      <mxGeometry x="30" y="30" width="1220" height="700" as="geometry" />
    </mxCell>
    <mxCell id="lane_eu" value="1. Thành viên khai báo&#xa;(EU / EEU)" style="swimlane;startSize=150;horizontal=0;fillColor=#ffffff;strokeColor=#94a3b8;fontStyle=1;fontSize=12;" vertex="1" parent="pool_v17">
      <mxGeometry x="36" y="0" width="1184" height="180" as="geometry" />
    </mxCell>
    <mxCell id="s_start" value="Bắt đầu" style="ellipse;whiteSpace=wrap;html=1;aspect=fixed;fillColor=#dcfce7;strokeColor=#16a34a;strokeWidth=2;fontStyle=1;" vertex="1" parent="lane_eu">
      <mxGeometry x="165" y="60" width="60" height="60" as="geometry" />
    </mxCell>
    <mxCell id="t_form1" value="Adaptive 5L Form:&#xa;Khung Line 0..4 (+ Chi tiết nếu sẵn sàng)" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#fef9c3;strokeColor=#ca8a04;fontSize=12;" vertex="1" parent="lane_eu">
      <mxGeometry x="260" y="55" width="220" height="70" as="geometry" />
    </mxCell>
    <mxCell id="t_form2" value="Bổ sung 100% chi tiết nút&#xa;+ Cảnh báo Reuse EM Sổ Họ" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#e0f2fe;strokeColor=#0284c7;fontSize=12;" vertex="1" parent="lane_eu">
      <mxGeometry x="550" y="55" width="210" height="70" as="geometry" />
    </mxCell>
    <mxCell id="lane_g1" value="2. CỬA 1: Thẩm định&#xa;(Elder / Trưởng chi)" style="swimlane;startSize=150;horizontal=0;fillColor=#fffbeb;strokeColor=#f59e0b;fontStyle=1;fontSize=12;" vertex="1" parent="pool_v17">
      <mxGeometry x="36" y="180" width="1184" height="170" as="geometry" />
    </mxCell>
    <mxCell id="g1_review" value="Chỉ duyệt Khung Ý đồ 5L&#xa;(&amp; Gợi ý neo + Early Cycle Check)" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#fef3c7;strokeColor=#d97706;fontStyle=1;fontSize=12;" vertex="1" parent="lane_g1">
      <mxGeometry x="260" y="55" width="220" height="60" as="geometry" />
    </mxCell>
    <mxCell id="g1_adapt" value="Đã đủ 100%&#xa;chi tiết?" style="rhombus;whiteSpace=wrap;html=1;fillColor=#fde68a;strokeColor=#b45309;fontStyle=1;fontSize=12;" vertex="1" parent="lane_g1">
      <mxGeometry x="610" y="40" width="90" height="90" as="geometry" />
    </mxCell>
    <mxCell id="lane_g2" value="3. CỬA 2: Phê duyệt&#xa;(CLAN_ADMIN)" style="swimlane;startSize=150;horizontal=0;fillColor=#eff6ff;strokeColor=#3b82f6;fontStyle=1;fontSize=12;" vertex="1" parent="pool_v17">
      <mxGeometry x="36" y="350" width="1184" height="180" as="geometry" />
    </mxCell>
    <mxCell id="g2_approve" value="Kiểm tra 100% nút, Cờ Reuse EM&#xa;&amp; Chốt điểm neo (Nếu UNANCHORED)" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#dbeafe;strokeColor=#2563eb;fontStyle=1;fontSize=12;" vertex="1" parent="lane_g2">
      <mxGeometry x="780" y="60" width="230" height="60" as="geometry" />
    </mxCell>
    <mxCell id="lane_sys" value="4. Hệ thống MFO&#xa;(Cây Chính SSOT)" style="swimlane;startSize=150;horizontal=0;fillColor=#f8fafc;strokeColor=#94a3b8;fontStyle=1;fontSize=12;" vertex="1" parent="pool_v17">
      <mxGeometry x="36" y="530" width="1184" height="170" as="geometry" />
    </mxCell>
    <mxCell id="sys_commit" value="Ghi vào Cây Chính (USER_CONTRIBUTION)&#xa;Bảo toàn Assertions &amp; Mở khóa gối đầu" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#dcfce7;strokeColor=#16a34a;fontStyle=1;fontSize=12;" vertex="1" parent="lane_sys">
      <mxGeometry x="780" y="55" width="230" height="60" as="geometry" />
    </mxCell>
    <mxCell id="s_end" value="Hoàn tất" style="ellipse;whiteSpace=wrap;html=1;aspect=fixed;fillColor=#dcfce7;strokeColor=#16a34a;strokeWidth=3;fontStyle=1;" vertex="1" parent="lane_sys">
      <mxGeometry x="1080" y="55" width="60" height="60" as="geometry" />
    </mxCell>
    <mxCell id="e1" edge="1" parent="lane_eu" source="s_start" target="t_form1"><mxGeometry relative="1" as="geometry" /></mxCell>
    <mxCell id="e2" style="edgeStyle=orthogonalEdgeStyle;" edge="1" parent="pool_v17" source="t_form1" target="g1_review"><mxGeometry relative="1" as="geometry" /></mxCell>
    <mxCell id="e3" edge="1" parent="lane_g1" source="g1_review" target="g1_adapt"><mxGeometry relative="1" as="geometry" /></mxCell>
    <mxCell id="e4" value="Chưa đủ" style="edgeStyle=orthogonalEdgeStyle;" edge="1" parent="pool_v17" source="g1_adapt" target="t_form2"><mxGeometry relative="1" as="geometry" /></mxCell>
    <mxCell id="e5" value="Đủ 100%" style="edgeStyle=orthogonalEdgeStyle;" edge="1" parent="pool_v17" source="g1_adapt" target="g2_approve"><mxGeometry relative="1" as="geometry" /></mxCell>
    <mxCell id="e6" style="edgeStyle=orthogonalEdgeStyle;" edge="1" parent="pool_v17" source="t_form2" target="g2_approve"><mxGeometry relative="1" as="geometry" /></mxCell>
    <mxCell id="e7" style="edgeStyle=orthogonalEdgeStyle;" edge="1" parent="pool_v17" source="g2_approve" target="sys_commit"><mxGeometry relative="1" as="geometry" /></mxCell>
    <mxCell id="e8" edge="1" parent="lane_sys" source="sys_commit" target="s_end"><mxGeometry relative="1" as="geometry" /></mxCell>
  </root>
</mxGraphModel>
```
