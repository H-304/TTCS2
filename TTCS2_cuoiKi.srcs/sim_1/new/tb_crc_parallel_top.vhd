
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_crc_parallel_top is
end tb_crc_parallel_top;

architecture sim of tb_crc_parallel_top is

    -- Tin hieu dau vao
    signal clk         : STD_LOGIC := '0';
    signal rst         : STD_LOGIC := '0';
    signal start       : STD_LOGIC := '0';
    signal data_in     : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
    signal error_mode  : STD_LOGIC_VECTOR(1 downto 0) := (others => '0');
    signal error_pos1  : STD_LOGIC_VECTOR(5 downto 0) := (others => '0');
    signal error_pos2  : STD_LOGIC_VECTOR(5 downto 0) := (others => '0');

    -- Tin hieu dau ra
    signal crc_tx      : STD_LOGIC_VECTOR(7 downto 0);
    signal frame_tx    : STD_LOGIC_VECTOR(39 downto 0);
    signal frame_rx    : STD_LOGIC_VECTOR(39 downto 0);
    signal remainder   : STD_LOGIC_VECTOR(7 downto 0);

    signal crc_ok      : STD_LOGIC;
    signal crc_error   : STD_LOGIC;
    signal busy        : STD_LOGIC;
    signal done        : STD_LOGIC;

    signal state_out   : STD_LOGIC_VECTOR(3 downto 0);
    signal cycle_count : STD_LOGIC_VECTOR(15 downto 0);

    -- Tham so mo phong
    constant T : time := 10 ns;
    signal stop_clk : boolean := false;

    -- Ham tinh CRC-8 tham chieu
    function crc8_ref(
        data : STD_LOGIC_VECTOR(31 downto 0)
    ) return STD_LOGIC_VECTOR is
        variable crc : STD_LOGIC_VECTOR(7 downto 0) := x"00";
        variable feedback : STD_LOGIC;
    begin
        for i in 31 downto 0 loop
            feedback := crc(7) xor data(i);
            crc := crc(6 downto 0) & '0';

            if feedback = '1' then
                crc := crc xor x"07";
            end if;
        end loop;

        return crc;
    end function;

    -- Ham tinh phan du cua khung 40 bit
    function remainder_ref(
        frame : STD_LOGIC_VECTOR(39 downto 0)
    ) return STD_LOGIC_VECTOR is
        variable crc : STD_LOGIC_VECTOR(7 downto 0) := x"00";
        variable feedback : STD_LOGIC;
    begin
        for i in 39 downto 0 loop
            feedback := crc(7) xor frame(i);
            crc := crc(6 downto 0) & '0';

            if feedback = '1' then
                crc := crc xor x"07";
            end if;
        end loop;

        return crc;
    end function;

begin

    -- Khoi can kiem tra
    DUT: entity work.crc_parallel_top
        port map (
            clk         => clk,
            rst         => rst,
            start       => start,
            data_in     => data_in,
            error_mode  => error_mode,
            error_pos1  => error_pos1,
            error_pos2  => error_pos2,

            crc_tx      => crc_tx,
            frame_tx    => frame_tx,
            frame_rx    => frame_rx,
            remainder   => remainder,

            crc_ok      => crc_ok,
            crc_error   => crc_error,
            busy        => busy,
            done        => done,

            state_out   => state_out,
            cycle_count => cycle_count
        );

    -- Tao xung clock 100 MHz
    clk_process: process
    begin
        while not stop_clk loop
            clk <= '0';
            wait for T/2;

            clk <= '1';
            wait for T/2;
        end loop;

        wait;
    end process;

    -- Qua trinh kiem thu
    stim_process: process

        variable fail_count : integer := 0;
        variable parallel_cycles : integer := 0;
        variable measured_cycles : integer := 0;

        -- Thu tuc kiem tra PASS/FAIL
        procedure check_result(
            condition : boolean;
            test_name : string;
            show_pass : boolean := true
        ) is
        begin
            if condition then
                if show_pass then
                    report "PASS: " & test_name
                        severity note;
                end if;
            else
                fail_count := fail_count + 1;

                report "FAIL: " & test_name
                    severity error;
            end if;
        end procedure;

        -- Thu tuc reset he thong
        procedure reset_system is
        begin
            wait until falling_edge(clk);

            rst   <= '1';
            start <= '0';

            wait until rising_edge(clk);
            wait for 1 ns;

            wait until falling_edge(clk);
            rst <= '0';
        end procedure;

        -- Thu tuc khoi dong he thong
        procedure start_system(
            test_data : STD_LOGIC_VECTOR(31 downto 0);
            mode      : STD_LOGIC_VECTOR(1 downto 0);
            pos1      : integer;
            pos2      : integer
        ) is
        begin
            wait until falling_edge(clk);

            data_in    <= test_data;
            error_mode <= mode;
            error_pos1 <= STD_LOGIC_VECTOR(to_unsigned(pos1, 6));
            error_pos2 <= STD_LOGIC_VECTOR(to_unsigned(pos2, 6));
            start      <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            check_result(
                busy = '1',
                "Busy sau start",
                false
            );

            wait until falling_edge(clk);
            start <= '0';
        end procedure;

        -- Thu tuc cho he thong xu ly xong
        procedure wait_done is
        begin
            if done /= '1' then
                wait until done = '1' for 200*T;
            end if;

            assert done = '1'
                report "FAIL: Timeout cho done"
                severity failure;

            wait for 1 ns;
        end procedure;

        -- Thu tuc kiem tra mot khung truyen
        procedure run_test(
            test_data : STD_LOGIC_VECTOR(31 downto 0);
            mode      : STD_LOGIC_VECTOR(1 downto 0);
            pos1      : integer;
            pos2      : integer;
            test_name : string;
            show_pass : boolean := true
        ) is

            variable expected_crc : STD_LOGIC_VECTOR(7 downto 0);
            variable expected_tx  : STD_LOGIC_VECTOR(39 downto 0);
            variable expected_rx  : STD_LOGIC_VECTOR(39 downto 0);
            variable expected_rem : STD_LOGIC_VECTOR(7 downto 0);

            variable old_fail_count : integer;

        begin
            old_fail_count := fail_count;

            -- Tinh ket qua mong doi
            expected_crc := crc8_ref(test_data);
            expected_tx  := test_data & expected_crc;
            expected_rx  := expected_tx;

            case mode is

                when "00" =>
                    null;

                when "01" =>
                    if pos1 >= 0 and pos1 < 32 then
                        expected_rx(pos1 + 8) :=
                            not expected_rx(pos1 + 8);
                    end if;

                when "10" =>
                    if pos1 >= 0 and pos1 < 8 then
                        expected_rx(pos1) :=
                            not expected_rx(pos1);
                    end if;

                when "11" =>
                    if pos1 >= 0 and pos1 < 32 and
                       pos2 >= 0 and pos2 < 32 and
                       pos1 /= pos2 then

                        expected_rx(pos1 + 8) :=
                            not expected_rx(pos1 + 8);

                        expected_rx(pos2 + 8) :=
                            not expected_rx(pos2 + 8);
                    end if;

                when others =>
                    null;

            end case;

            expected_rem := remainder_ref(expected_rx);

            -- Khoi dong va cho ket qua
            start_system(test_data, mode, pos1, pos2);

            wait_done;

            -- Kiem tra CRC Generator
            check_result(
                crc_tx = expected_crc,
                test_name & " - CRC TX",
                false
            );

            -- Kiem tra khung truyen
            check_result(
                frame_tx = expected_tx,
                test_name & " - Frame TX",
                false
            );

            -- Kiem tra khung sau tao loi
            check_result(
                frame_rx = expected_rx,
                test_name & " - Frame RX",
                false
            );

            -- Kiem tra phan du
            check_result(
                remainder = expected_rem,
                test_name & " - Remainder",
                false
            );

            -- Kiem tra co bao loi
            if expected_rem = x"00" then

                check_result(
                    crc_ok = '1' and crc_error = '0',
                    test_name & " - CRC OK",
                    false
                );

            else

                check_result(
                    crc_ok = '0' and crc_error = '1',
                    test_name & " - CRC ERROR",
                    false
                );

            end if;

            -- Kiem tra trang thai ket thuc
            check_result(
                busy = '0' and done = '1',
                test_name & " - Busy Done",
                false
            );

            -- Kiem tra so chu ky xu ly
            measured_cycles :=
                to_integer(unsigned(cycle_count));

            if parallel_cycles = 0 then
                parallel_cycles := measured_cycles;
            end if;

            check_result(
                measured_cycles = parallel_cycles and
                measured_cycles = 8,
                test_name & " - Cycle count",
                false
            );

            -- Thong bao ket qua test
            if show_pass and fail_count = old_fail_count then
                report "PASS: " & test_name
                    severity note;
            end if;

            -- Cho FSM tro ve IDLE
            wait until rising_edge(clk);
            wait for 1 ns;

            check_result(
                busy = '0' and done = '0' and
                state_out = "0000",
                test_name & " - Tro ve IDLE",
                false
            );

            wait for 2*T;

        end procedure;

        variable old_fail_count : integer;

    begin

        -- TEST 1: Reset
        reset_system;

        check_result(
            crc_tx = x"00" and
            frame_tx = x"0000000000" and
            frame_rx = x"0000000000" and
            remainder = x"00" and
            crc_ok = '0' and
            crc_error = '0' and
            busy = '0' and
            done = '0' and
            state_out = "0000" and
            cycle_count = x"0000",
            "Reset"
        );

        -- TEST 2: Khung khong co loi
        run_test(
            x"12345678", "00", 0, 0,
            "Khung khong co loi"
        );

        -- TEST 3: Loi 1 bit data
        run_test(
            x"12345678", "01", 0, 0,
            "Loi 1 bit data"
        );

        -- TEST 4: Loi 1 bit CRC
        run_test(
            x"12345678", "10", 0, 0,
            "Loi 1 bit CRC"
        );

        -- TEST 5: Loi 2 bit data
        run_test(
            x"12345678", "11", 0, 1,
            "Loi 2 bit data"
        );

        -- TEST 6: Cac mau du lieu dac biet
        run_test(
            x"00000000", "00", 0, 0,
            "Data 00000000"
        );

        run_test(
            x"FFFFFFFF", "00", 0, 0,
            "Data FFFFFFFF"
        );

        run_test(
            x"AAAAAAAA", "00", 0, 0,
            "Data AAAAAAAA"
        );

        run_test(
            x"55555555", "00", 0, 0,
            "Data 55555555"
        );

        -- TEST 7: Loi don tai 32 vi tri data
        old_fail_count := fail_count;

        for i in 0 to 31 loop

            run_test(
                x"12345678", "01", i, 0,
                "Loi data bit " & integer'image(i),
                false
            );

        end loop;

        if fail_count = old_fail_count then
            report "PASS: Phat hien loi don tai 32/32 vi tri data"
                severity note;
        end if;

        -- TEST 8: Loi don tai 8 vi tri CRC
        old_fail_count := fail_count;

        for i in 0 to 7 loop

            run_test(
                x"12345678", "10", i, 0,
                "Loi CRC bit " & integer'image(i),
                false
            );

        end loop;

        if fail_count = old_fail_count then
            report "PASS: Phat hien loi don tai 8/8 vi tri CRC"
                severity note;
        end if;

        -- TEST 9: Vi tri tao loi khong hop le
        run_test(
            x"12345678", "01", 32, 0,
            "Vi tri data khong hop le"
        );

        run_test(
            x"12345678", "10", 8, 0,
            "Vi tri CRC khong hop le"
        );

        run_test(
            x"12345678", "11", 5, 5,
            "Hai vi tri trung nhau"
        );

        -- TEST 10: Start khi busy
        start_system(
            x"12345678", "00", 0, 0
        );

        wait for 2*T;

        wait until falling_edge(clk);

        data_in    <= x"FFFFFFFF";
        error_mode <= "01";
        error_pos1 <= "000101";
        start      <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait_done;

        check_result(
            crc_tx = x"1C" and
            frame_tx = x"123456781C" and
            frame_rx = x"123456781C" and
            remainder = x"00" and
            crc_ok = '1' and
            crc_error = '0' and
            to_integer(unsigned(cycle_count)) = parallel_cycles,
            "Start khi busy"
        );

        wait until rising_edge(clk);
        wait for 1 ns;
        wait for 2*T;

        -- TEST 11: Reset khi busy
        start_system(
            x"12345678", "01", 0, 0
        );

        wait for 2*T;

        reset_system;

        check_result(
            busy = '0' and
            done = '0' and
            state_out = "0000" and
            cycle_count = x"0000" and
            crc_tx = x"00" and
            frame_tx = x"0000000000" and
            frame_rx = x"0000000000" and
            remainder = x"00" and
            crc_ok = '0' and
            crc_error = '0',
            "Reset khi busy"
        );

        -- TEST 12: Hoat dong lai sau reset
        run_test(
            x"12345678", "00", 0, 0,
            "Hoat dong lai sau reset"
        );

        -- Thong bao so chu ky xu ly
        report "PARALLEL CYCLE COUNT = " &
            integer'image(parallel_cycles)
            severity note;

        report "PARALLEL PROCESSING TIME = " &
            integer'image(parallel_cycles * 10) & " ns"
            severity note;

        -- Tong ket qua kiem thu
        if fail_count = 0 then

            report "===== ALL TESTS PASSED ====="
                severity note;

        else

            report "===== TESTS FAILED: " &
                integer'image(fail_count) & " ====="
                severity error;

        end if;

        stop_clk <= true;

        wait;

    end process;

end sim;
