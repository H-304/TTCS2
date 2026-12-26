library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_crc_checker_serial is
end tb_crc_checker_serial;

architecture sim of tb_crc_checker_serial is

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '0';
    signal start     : std_logic := '0';
    signal frame_in  : std_logic_vector(39 downto 0) := (others => '0');
    signal remainder : std_logic_vector(7 downto 0);
    signal crc_ok    : std_logic;
    signal crc_error : std_logic;
    signal busy      : std_logic;
    signal done      : std_logic;

    constant T : time := 10 ns;
    signal stop_clk : boolean := false;

begin

    uut: entity work.crc_checker_serial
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

    -- Tao clock 100 MHz
    clk <= not clk after T/2 when not stop_clk else '0';

    process

        variable frame_temp : std_logic_vector(39 downto 0);

        procedure check(
            frame : std_logic_vector(39 downto 0);
            error : std_logic
        ) is
        begin
            wait until falling_edge(clk);
            frame_in <= frame;
            start <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            assert busy = '1' and done = '0'
                report "FAIL: Tin hieu busy hoac done sai"
                severity failure;

            assert crc_ok = '0' and crc_error = '0'
                report "FAIL: Trang thai khi bat dau sai"
                severity failure;

            wait until falling_edge(clk);
            start <= '0';

            -- Kiem tra 39 chu ky dau
            for i in 1 to 39 loop
                wait until rising_edge(clk);
                wait for 1 ns;

                assert busy = '1' and done = '0'
                    report "FAIL: Ket thuc qua som"
                    severity failure;
            end loop;

            -- Kiem tra chu ky thu 40
            wait until rising_edge(clk);
            wait for 1 ns;

            assert busy = '0' and done = '1'
                report "FAIL: Sai so chu ky xu ly"
                severity failure;

            if error = '0' then

                assert crc_ok = '1' and crc_error = '0'
                    report "FAIL: Khung dung bi bao loi"
                    severity failure;

                assert remainder = x"00"
                    report "FAIL: So du khung dung khac 0"
                    severity failure;

            else

                assert crc_ok = '0' and crc_error = '1'
                    report "FAIL: Khong phat hien loi"
                    severity failure;

                assert remainder /= x"00"
                    report "FAIL: So du khung loi bang 0"
                    severity failure;

            end if;

            -- Kiem tra do rong xung done
            wait until rising_edge(clk);
            wait for 1 ns;

            assert done = '0'
                report "FAIL: Tin hieu done sai"
                severity failure;

        end procedure;

    begin

        -- Test reset
        rst <= '1';
        wait for 2*T;

        assert remainder = x"00" and
               crc_ok = '0' and crc_error = '0' and
               busy = '0' and done = '0'
            report "FAIL: Reset sai"
            severity failure;

        rst <= '0';

        report "PASS: Reset" severity note;

        -- Test khung dung
        check(x"123456781C", '0');
        report "PASS: Khung khong co loi" severity note;

        -- Test loi 1 bit data
        check(x"123456791C", '1');
        report "PASS: Loi 1 bit data" severity note;

        -- Test loi 1 bit CRC
        check(x"123456781D", '1');
        report "PASS: Loi 1 bit CRC" severity note;

        -- Test loi 2 bit data
        check(x"1234567B1C", '1');
        report "PASS: Loi 2 bit data" severity note;

        -- Test cac khung dung khac
        check(x"0000000000", '0');
        report "PASS: Data 00000000" severity note;

        check(x"FFFFFFFFDE", '0');
        report "PASS: Data FFFFFFFF" severity note;

        check(x"AAAAAAAA69", '0');
        report "PASS: Data AAAAAAAA" severity note;

        check(x"55555555B7", '0');
        report "PASS: Data 55555555" severity note;

        -- Test loi don tai 40 vi tri bit
        for i in 0 to 39 loop

            frame_temp := x"123456781C";
            frame_temp(i) := not frame_temp(i);

            check(frame_temp, '1');

        end loop;

        report "PASS: Phat hien loi don tai 40/40 vi tri"
            severity note;

        -- Test start khi dang busy
        wait until falling_edge(clk);
        frame_in <= x"123456781C";
        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait for 5*T;

        frame_in <= x"123456781D";
        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait until done = '1' for 50*T;
        wait for 1 ns;

        assert done = '1' and crc_ok = '1' and
               crc_error = '0' and remainder = x"00"
            report "FAIL: Start khi busy"
            severity failure;

        report "PASS: Start khi busy" severity note;

        -- Test reset khi dang xu ly
        wait until falling_edge(clk);
        frame_in <= x"123456781D";
        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait for 5*T;

        rst <= '1';
        wait until rising_edge(clk);
        wait for 1 ns;

        assert busy = '0' and done = '0' and
               crc_ok = '0' and crc_error = '0' and
               remainder = x"00"
            report "FAIL: Reset khi busy"
            severity failure;

        rst <= '0';

        report "PASS: Reset khi busy" severity note;

        -- Test hoat dong lai sau reset
        check(x"123456781C", '0');

        report "PASS: Hoat dong lai sau reset" severity note;

        report "===== ALL TESTS PASSED =====" severity note;

        stop_clk <= true;
        wait;

    end process;

end sim;
