library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_crc_controller is
end tb_crc_controller;

architecture sim of tb_crc_controller is

    signal clk           : STD_LOGIC := '0';
    signal rst           : STD_LOGIC := '0';
    signal start         : STD_LOGIC := '0';
    signal gen_done      : STD_LOGIC := '0';
    signal checker_done  : STD_LOGIC := '0';

    signal load_data     : STD_LOGIC;
    signal gen_start     : STD_LOGIC;
    signal inject_error  : STD_LOGIC;
    signal checker_start : STD_LOGIC;
    signal busy          : STD_LOGIC;
    signal done          : STD_LOGIC;
    signal state_out     : STD_LOGIC_VECTOR(3 downto 0);

    constant T : time := 10 ns;
    signal stop_clk : boolean := false;

begin

    -- Khoi can kiem thu
    DUT: entity work.crc_controller
        port map (
            clk           => clk,
            rst           => rst,
            start         => start,
            gen_done      => gen_done,
            checker_done  => checker_done,
            load_data     => load_data,
            gen_start     => gen_start,
            inject_error  => inject_error,
            checker_start => checker_start,
            busy          => busy,
            done          => done,
            state_out     => state_out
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

        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        procedure check_state(
            expected_state : STD_LOGIC_VECTOR(3 downto 0);
            expected_busy  : STD_LOGIC;
            expected_done  : STD_LOGIC
        ) is
        begin
            assert state_out = expected_state
                report "FAIL: Sai trang thai FSM"
                severity failure;

            assert busy = expected_busy
                report "FAIL: Sai tin hieu busy"
                severity failure;

            assert done = expected_done
                report "FAIL: Sai tin hieu done"
                severity failure;
        end procedure;

    begin

        -- Test reset
        rst <= '1';
        tick;

        check_state("0000", '0', '0');

        assert load_data = '0' and
               gen_start = '0' and
               inject_error = '0' and
               checker_start = '0'
            report "FAIL: Tin hieu dieu khien sau reset"
            severity failure;

        report "PASS: Reset" severity note;

        rst <= '0';
        tick;

        -- Test khoi dong he thong
        start <= '1';
        tick;
        start <= '0';

        check_state("0001", '1', '0');

        assert load_data = '1'
            report "FAIL: Load data"
            severity failure;

        report "PASS: LOAD" severity note;

        -- Test khoi dong CRC Generator
        tick;

        check_state("0010", '1', '0');

        assert gen_start = '1'
            report "FAIL: Generator start"
            severity failure;

        report "PASS: START_GENERATOR" severity note;

        -- Test cho CRC Generator
        tick;

        check_state("0011", '1', '0');

        assert gen_start = '0'
            report "FAIL: Generator start pulse"
            severity failure;

        for i in 1 to 5 loop
            tick;
            check_state("0011", '1', '0');
        end loop;

        report "PASS: WAIT_GENERATOR" severity note;

        -- Test start khi busy
        start <= '1';
        tick;
        start <= '0';

        check_state("0011", '1', '0');

        report "PASS: Start khi busy" severity note;

        -- Test tao loi
        gen_done <= '1';
        tick;
        gen_done <= '0';

        check_state("0100", '1', '0');

        assert inject_error = '1'
            report "FAIL: Inject error"
            severity failure;

        report "PASS: INJECT" severity note;

        -- Test khoi dong CRC Checker
        tick;

        check_state("0101", '1', '0');

        assert checker_start = '1'
            report "FAIL: Checker start"
            severity failure;

        assert inject_error = '0'
            report "FAIL: Inject error pulse"
            severity failure;

        report "PASS: START_CHECKER" severity note;

        -- Test cho CRC Checker
        tick;

        check_state("0110", '1', '0');

        assert checker_start = '0'
            report "FAIL: Checker start pulse"
            severity failure;

        for i in 1 to 5 loop
            tick;
            check_state("0110", '1', '0');
        end loop;

        report "PASS: WAIT_CHECKER" severity note;

        -- Test ket thuc
        checker_done <= '1';
        tick;
        checker_done <= '0';

        check_state("0111", '0', '1');

        report "PASS: FINISH" severity note;

        -- Test quay ve IDLE
        tick;

        check_state("0000", '0', '0');

        report "PASS: Tro ve IDLE" severity note;

        -- Test reset khi busy
        start <= '1';
        tick;
        start <= '0';

        tick;
        tick;

        check_state("0011", '1', '0');

        rst <= '1';
        tick;

        check_state("0000", '0', '0');

        rst <= '0';

        report "PASS: Reset khi busy" severity note;

        -- Test hoat dong lai sau reset
        start <= '1';
        tick;
        start <= '0';

        check_state("0001", '1', '0');

        tick;
        check_state("0010", '1', '0');

        tick;
        check_state("0011", '1', '0');

        gen_done <= '1';
        tick;
        gen_done <= '0';

        check_state("0100", '1', '0');

        tick;
        check_state("0101", '1', '0');

        tick;
        check_state("0110", '1', '0');

        checker_done <= '1';
        tick;
        checker_done <= '0';

        check_state("0111", '0', '1');

        tick;
        check_state("0000", '0', '0');

        report "PASS: Hoat dong lai sau reset"
            severity note;

        report "===== ALL TESTS PASSED ====="
            severity note;

        stop_clk <= true;
        wait;

    end process;

end sim;