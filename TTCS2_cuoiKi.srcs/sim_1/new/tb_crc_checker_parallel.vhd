
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_crc_checker_parallel is
end tb_crc_checker_parallel;

architecture sim of tb_crc_checker_parallel is

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '1';
    signal start     : std_logic := '0';
    signal frame_in  : std_logic_vector(39 downto 0) := (others => '0');
    signal remainder : std_logic_vector(7 downto 0);
    signal crc_ok    : std_logic;
    signal crc_error : std_logic;
    signal busy      : std_logic;
    signal done      : std_logic;

    signal stop_clk : boolean := false;
    constant T      : time := 10 ns;

begin

    uut: entity work.crc_checker_parallel
        port map (
            clk       => clk,
            rst       => rst,
            start     => start,
            frame_in  => frame_in,
            remainder => remainder,
            crc_ok    => crc_ok,
            crc_error => crc_error,
            busy      => busy,
            done      => done
        );

    process
    begin
        while not stop_clk loop
            clk <= '0';
            wait for T/2;
            clk <= '1';
            wait for T/2;
        end loop;
        wait;
    end process;

    process

        variable frame_test : std_logic_vector(39 downto 0);

        procedure check_frame(
            frame_data : std_logic_vector(39 downto 0);
            error_test : std_logic
        ) is
        begin
            wait until falling_edge(clk);

            frame_in <= frame_data;
            start <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            assert busy = '1' and done = '0'
                report "FAIL: Nap khung truyen"
                severity failure;

            wait until falling_edge(clk);
            start <= '0';

            wait until rising_edge(clk);
            wait for 1 ns;

            assert busy = '0' and done = '1'
                report "FAIL: Thoi gian xu ly"
                severity failure;

            assert crc_error = error_test
                report "FAIL: Tin hieu crc_error"
                severity failure;

            assert crc_ok = not error_test
                report "FAIL: Tin hieu crc_ok"
                severity failure;

            if error_test = '0' then
                assert remainder = x"00"
                    report "FAIL: So du khung dung"
                    severity failure;
            else
                assert remainder /= x"00"
                    report "FAIL: So du khung loi"
                    severity failure;
            end if;

            wait until rising_edge(clk);
            wait for 1 ns;

            assert done = '0'
                report "FAIL: Tin hieu done"
                severity failure;

        end procedure;

    begin

        -- Test reset
        rst <= '1';
        wait for 20 ns;

        assert remainder = x"00" and
               busy = '0' and done = '0' and
               crc_ok = '0' and crc_error = '0'
            report "FAIL: Reset"
            severity failure;

        report "PASS: Reset" severity note;

        rst <= '0';

        -- Test khung khong co loi
        check_frame(x"123456781C", '0');
        report "PASS: Khung khong co loi" severity note;

        -- Test loi 1 bit data
        check_frame(x"123456791C", '1');
        report "PASS: Loi 1 bit data" severity note;

        -- Test loi 1 bit CRC
        check_frame(x"123456781D", '1');
        report "PASS: Loi 1 bit CRC" severity note;

        -- Test loi 2 bit data
        check_frame(x"1234567B1C", '1');
        report "PASS: Loi 2 bit data" severity note;

        -- Test cac gia tri du lieu
        check_frame(x"0000000000", '0');
        report "PASS: Data 00000000" severity note;

        check_frame(x"FFFFFFFFDE", '0');
        report "PASS: Data FFFFFFFF" severity note;

        check_frame(x"AAAAAAAA69", '0');
        report "PASS: Data AAAAAAAA" severity note;

        check_frame(x"55555555B7", '0');
        report "PASS: Data 55555555" severity note;

        -- Test loi don tai 40 vi tri
        for i in 0 to 39 loop
            frame_test := x"123456781C";
            frame_test(i) := not frame_test(i);

            check_frame(frame_test, '1');
        end loop;

        report "PASS: Phat hien loi don tai 40/40 vi tri"
            severity note;

        -- Test start khi busy
        wait until falling_edge(clk);

        frame_in <= x"123456781C";
        start <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '1'
            report "FAIL: Busy"
            severity failure;

        wait until falling_edge(clk);
        frame_in <= x"123456781D";

        wait until rising_edge(clk);
        wait for 1 ns;

        assert remainder = x"00" and
               crc_ok = '1' and crc_error = '0' and
               busy = '0' and done = '1'
            report "FAIL: Start khi busy"
            severity failure;

        wait until falling_edge(clk);
        start <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '0' and done = '0'
            report "FAIL: Trang thai sau khi busy"
            severity failure;

        report "PASS: Start khi busy" severity note;

        -- Test reset khi busy
        wait until falling_edge(clk);

        frame_in <= x"123456781D";
        start <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '1'
            report "FAIL: Nap khung truoc reset"
            severity failure;

        wait until falling_edge(clk);

        start <= '0';
        rst <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert remainder = x"00" and
               crc_ok = '0' and crc_error = '0' and
               busy = '0' and done = '0'
            report "FAIL: Reset khi busy"
            severity failure;

        report "PASS: Reset khi busy" severity note;

        wait until falling_edge(clk);
        rst <= '0';

        -- Test hoat dong lai sau reset
        check_frame(x"123456781C", '0');

        report "PASS: Hoat dong lai sau reset"
            severity note;

        report "===== ALL TESTS PASSED ====="
            severity note;

        stop_clk <= true;
        wait;

    end process;

end sim;
