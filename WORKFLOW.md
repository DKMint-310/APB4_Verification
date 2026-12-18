# Workflow theo dõi project APB UVM

Cập nhật: 2026-12-19. Smoke, error và byte-write test đã chạy đạt trên DUT
sau khi sửa lỗi giữ byte của RTL. Các mục kiểm chứng còn lại
được theo dõi ở phần 6.

## 1. Đường đi của một giao dịch

```mermaid
flowchart LR
  Test --> Sequence --> Sequencer --> Driver
  Driver --> Interface --> Adapter --> DUT
  DUT -->|PREADY / PRDATA / PSLVERR| Interface
  Interface --> Monitor
  Monitor -->|transaction hoàn tất| Scoreboard
  Monitor -->|reset_port| Scoreboard
  Monitor --> Coverage
  Interface --> ProtocolChecks
```

`tb_top` tạo clock/reset và interface. Test lấy interface vào `cfg`, agent
truyền `cfg` cho driver/monitor. Env nối các port. Driver phát yêu cầu;
scoreboard chỉ sử dụng giao dịch monitor quan sát được, không lấy intended
traffic từ driver làm bằng chứng DUT đã hoàn tất.

## 2. Checklist triển khai

| Bước | File cần đọc | Trạng thái triển khai | Điều cần hiểu |
|---|---|---|---|
| Contract | `README.md` | Có | Map, RW/RO, reset, lỗi và byte strobes |
| Interface | `tb/top/apb_if.sv` | Có | Clocking block, hướng tín hiệu, modport |
| Transaction/config | `tb/agent/apb_txn.sv`, `apb_agent_cfg.sv` | Có | Request/response, alignment, timeout |
| Driver | `tb/agent/apb_driver.sv` | Có | Idle → SETUP → ACCESS → phản hồi; reset/timeout |
| Monitor | `tb/agent/apb_monitor.sv` | Có | Lấy mẫu độc lập, tạo item mới, thông báo reset |
| Scoreboard | `tb/env/apb_scoreboard.sv` | Có | Mô hình độc lập, byte mask, lỗi, đếm giao dịch |
| Agent | `tb/agent/apb_agent.sv` | Có | Create và connect sequencer/driver/monitor |
| Env | `tb/env/apb_env.sv` | Có | Nối transaction và reset đến scoreboard |
| DUT/top | `tb/top/apb_dut_adapter.sv`, `tb_top.sv` | Có | Wiring, clock 10 ns, reset ban đầu, watchdog |
| Base sequence | `tb/sequences/apb_base_seq.sv` | Có | Helper tạo và gửi một item |
| Base test | `tb/tests/apb_base_test.sv` | Có | Tạo cfg/env, lấy vif, kiểm tra kết nối; lớp nền cho các test |
| Smoke sequence | `tb/sequences/apb_write_read_seq.sv` | Có | Đọc 4 giá trị reset, ghi/đọc 3 RW: 10 giao dịch |
| Smoke test | `tb/tests/apb_smoke_test.sv` | PASS, seed 1 | Kế thừa base test, giữ objection, chạy smoke sequence, kiểm count |
| Các test mở rộng | `tb/tests/apb_error_test.sv`, `apb_byte_write_test.sv` | Có code | Kiểm tra lỗi/no-op và giữ byte sau partial write |
| Protocol checker | `tb/assertions/apb_protocol_assertions.sv` | Có | Kiểm tra tại sample clock: pha, stable, X/Z |
| Coverage | `tb/env/apb_coverage.sv` | Có bản đầu | Direction, region, response, strobes, cross |

Trạng thái “Có” nói về code; kết quả chạy nằm ở phần 4. Chưa có tuyên bố coverage closure.

### Thứ tự triển khai và đọc code

```text
Contract → Interface → Transaction/config → Driver/Monitor
    → Scoreboard → Agent → Env → Adapter/Top
    → Base sequence → Base test → Smoke sequence → Smoke test
    → Compile/elaborate → Chạy smoke → Debug đến khi PASS
    → Test mở rộng → Random regression → Coverage closure
```

`apb_base_test` là lớp cha chứa phần thiết lập dùng chung: lấy interface,
tạo cấu hình/env, kiểm tra kết nối và chờ monitor xử lý giao dịch cuối.
Nó không chứa kịch bản smoke; chạy trực tiếp base test sẽ báo fatal yêu cầu
chọn test cụ thể.

`apb_smoke_test extends apb_base_test` dùng lại phần thiết lập đó. Trong
`run_phase()`, nó raise objection, chờ nhả reset, chạy `apb_write_read_seq`
trên sequencer, chờ monitor rồi drop objection. Test đặt số giao dịch mong
đợi là 10; scoreboard kiểm tra kết quả và count.

Smoke là mốc chạy end-to-end đầu tiên sau khi có đủ kết nối tối thiểu.
Các test mở rộng dùng lại base test. Phần protocol checker và coverage có
thể phát triển tiếp sau smoke; trạng thái triển khai không đồng nghĩa đã
chạy đạt các mốc này.

## 3. Cách chạy

Từ thư mục gốc project, trong PowerShell có Vivado 2024.2 trên PATH:

```powershell
# Compile source (chưa chạy mô phỏng).
.\sim\compile_tb.ps1

# Compile + elaborate + chạy với DUT thật.
.\sim\run_tb.ps1 -TestName apb_smoke_test -Seed 1

# Chỉ tái sử dụng snapshot sau khi build thành công và source chưa đổi.
.\sim\run_tb.ps1 -TestName apb_error_test -Seed 1 -SkipBuild
.\sim\run_tb.ps1 -TestName apb_byte_write_test -Seed 1 -SkipBuild
```

Có thể truyền `-VivadoBin 'C:\Xilinx\Vivado\2024.2\bin'` nếu PATH chưa có công cụ.
Log compile/elaborate: `results/tb_compile/`. Log mỗi test:
`results/runs/<test>_seed<seed>/simulate.log`.

Runner chỉ báo PASS khi có đủ summary UVM và scoreboard, không có UVM_ERROR/FATAL,
đã thấy reset, số giao dịch > 0, đã kiểm toàn bộ và bằng số dự kiến.
Không dùng exit code 0 của simulator làm tiêu chí PASS duy nhất.

## 4. Các test và bằng chứng

| Test | Nội dung | Số giao dịch hoàn tất dự kiến |
|---|---|---:|
| `apb_smoke_test` | Đọc 4 giá trị reset; ghi/đọc đủ 32 bit từng RW | 10 |
| `apb_error_test` | Đọc/ghi RO; ngoài map; zero-strobe no-op và đọc lại | 10 |
| `apb_byte_write_test` | Full write rồi partial write, kiểm giữ byte cũ | 4 |

Kết quả ngày 2026-12-19, Vivado 2024.2, seed 1, sau bản vá RTL:

- `apb_smoke_test`: PASS, 10 giao dịch, 0 UVM_ERROR/FATAL, kết thúc tại 365 ns.
- `apb_error_test`: PASS, 10 giao dịch, 0 UVM_ERROR/FATAL, kết thúc tại 365 ns.
- `apb_byte_write_test`: PASS, 4 giao dịch, 0 UVM_ERROR/FATAL, kết thúc tại
  185 ns. Dữ liệu đọc khớp `0x112233DD` sau khi cập nhật byte thấp.

Trước bản vá, ngày 2026-12-18, byte-write test đã FAIL với 1 lỗi
`APB_READ_DATA`: mong đợi `0x112233DD`, DUT trả `0x000000DD`.

Đường compile → elaborate → chạy smoke đã hoàn tất. Lỗi toolchain C trước đây
không tái hiện trong lần build này. Runner đã sửa lỗi truyền plusarg chứa `=`
qua batch wrapper bằng file `xsim.args` và tùy chọn `-f` của XSim.
Log mỗi test được lưu trong thư mục kết quả tương ứng ở phần 3.

Protocol checker của project dùng kiểm tra thủ tục tại `monitor_cb` vì XSim
đã bỏ qua các concurrent assertion trong lần elaboration thử. Các cảnh báo
`assume`/deferred assertion ở vendor không thay thế checker của testbench.

## 5. Các điểm RTL cần theo dõi

RTL APB có bản vá cục bộ được ghi nhận trong `third_party/README.md`.
Scoreboard tiếp tục dự đoán theo contract.

- **Ghi từng byte:** `has_reset_q` dùng chính nó làm D ở `apb_regs.sv`, nên
  giữ 0 sau reset. Việc merge byte dùng `reg_init_i` thay vì dữ liệu trước đó.
  Reproducer: ghi `11223344`, sau đó ghi `AABBCCDD` với strobe `0001`.
  Contract yêu cầu `112233DD`; phân tích RTL dự đoán `000000DD`.
  Test `apb_byte_write_test` đã tái hiện kết quả `000000DD` ngày 2026-12-18.
  Ngày 2026-12-19, đổi đầu vào D của flop từ `has_reset_q` sang `has_reset_d`;
  test byte-write, smoke và error đều PASS sau khi build lại.
- **Cập nhật sớm:** write-enable nội bộ phụ thuộc PSEL/PWRITE/strobe nhưng không
  có PENABLE, nên có thể cập nhật ở cuối SETUP. Monitor chỉ thu giao dịch hoàn tất
  không chứng minh được thời điểm cập nhật nội bộ. Cần test/checker register-side riêng.

## 6. Các bước tiếp theo để hoàn tất verification plan

- [x] Chạy smoke thật thành công, lưu log và waveform.
- [x] Chạy error/no-op test, đối chiếu count và không đổi dữ liệu trên lỗi.
- [x] Tái hiện và ghi nhận lỗi partial-write.
- [x] Áp dụng và ghi nhận bản vá RTL cục bộ cho lỗi partial-write, chạy lại 3 test.
- [ ] Reset giữa SETUP/ACCESS; xác nhận không publish giao dịch bị hủy và phục hồi đúng.
- [ ] Full/partial/sparse/zero masks qua nhiều lần ghi, kiểm address isolation.
- [ ] Back-to-back RR/RW/WR/WW; driver hiện chèn IDLE, chưa hỗ trợ giữ PSEL liên tiếp.
- [ ] Data patterns, idle gaps, constrained random nhiều seed.
- [ ] Fixture riêng cho wait states và timeout; DUT này luôn zero-wait.
- [ ] Cố tình làm sai protocol/response để xác nhận các checker phát hiện được.
- [ ] Mở rộng coverage theo README; phân tích uncovered bins và exclusion trước khi closure.

Giới hạn hiện tại: reset của driver/monitor được nhận biết theo clock sample;
chưa kiểm chứng xung reset rất ngắn nằm hoàn toàn giữa các sample. Transaction
request dùng `bit`, nên protocol checker phải phát hiện X/Z trên bus trước khi
chuyển thành dữ liệu hai trạng thái trong transaction.

## 7. Cách học và debug theo workflow

1. Đọc một transaction trong sequence, xác định address/write/data/strobe.
2. Theo `get_next_item()` trong driver và ba cạnh SETUP/ACCESS/completion.
3. Đối chiếu tín hiệu thực tế trong waveform với monitor.
4. Theo `analysis_port.write()` đến `scoreboard.write()`.
5. Với ghi: tính byte nào đổi. Với đọc: tính giá trị dự đoán trước khi xem DUT.
6. Khi fail: phân loại lỗi stimulus, wiring, protocol, checker hay DUT; sửa đúng bên.
7. Chạy lại test tái hiện trước, sau đó chạy smoke và các test liên quan.
